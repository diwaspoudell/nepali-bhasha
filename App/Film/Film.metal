#include <metal_stdlib>
using namespace metal;

// The same picture as design/mockup/film.js: it arrives as printed dots and settles into the real thing, then breathes,
// blinks, speaks in time with the voice, and lets it rain.
struct Sheet { float4 fit, size, mouth, mouthAt, eyes, eyesAt, depth; };
struct Look { Sheet a, b; float4 mix, weather, screen, paper, ink, tone; }; // mix: crossfade, mouth, lid, print. screen: width, height, time, dot size. paper.w: light
struct Corner { float4 at [[position]]; };

vertex Corner filmCorner(uint i [[vertex_id]]) { float2 p[3] = { float2(-1, -1), float2(3, -1), float2(-1, 3) }; return { float4(p[i], 0, 1) }; }

constexpr sampler smooth(coord::normalized, address::clamp_to_edge, filter::linear);
static float hash(float2 p) { p = fract(p * float2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
// whole numbers, because neighbouring squares have to agree on a corner exactly or the steam shows its grid
static float corner(int2 i) { uint n = uint(i.x) * 374761393u + uint(i.y) * 668265263u; n = (n ^ (n >> 13)) * 1274126177u; return float((n ^ (n >> 16)) & 0xffffu) / 65535.0; }
static float cloud(float2 p) { float2 f = fract(p); int2 i = int2(floor(p)); f = f * f * (3 - 2 * f); return mix(mix(corner(i), corner(i + int2(1, 0)), f.x), mix(corner(i + int2(0, 1)), corner(i + 1), f.x), f.y); }
static float depthAt(texture2d<float> t, float2 u, Sheet s) { return s.depth.z <= 0 ? 0.5 : t.sample(smooth, (s.depth.xy + clamp(u, 0.01, 0.99) * s.depth.zw) * s.size.xy).r; }
static float3 part(texture2d<float> t, float3 c, float2 u, Sheet s, float4 box, float4 at, float amount) {
    if (amount <= 0 || box.z <= 0) return c;
    float2 q = (u * s.size.zw - box.xy) / box.zw; if (any(q < 0) || any(q > 1)) return c;
    float w = 1 - smoothstep(0.62, 1.0, length((q - 0.5) * 2)); return mix(c, t.sample(smooth, (at.xy + q * box.zw) * s.size.xy).rgb, w * amount);
}
static float3 look(texture2d<float> t, float2 p, Sheet s, float mouth, float lid, float time, float alive) {
    float2 u = s.fit.xy + p * s.fit.zw; float z = depthAt(t, u, s); // near things move more, so the picture has room in it
    u += alive * float2(sin(time * 0.31) * 0.0052 + sin(time * 0.83) * 0.0014, cos(time * 0.27) * 0.0032) * (z - 0.45);
    float body = smoothstep(0.45, 0.8, z) * alive; u.y += body * 0.0021 * sin(time * 1.45) * (1 - u.y); u.x += body * 0.0016 * sin(time * 0.61 + 1); u = clamp(u, 0.002, 0.998);
    float3 c = t.sample(smooth, u * s.size.zw * s.size.xy).rgb; c = part(t, c, u, s, s.eyes, s.eyesAt, lid); return part(t, c, u, s, s.mouth, s.mouthAt, mouth);
}
static float drops(float2 p, float s, float v, float time) {
    p.x += p.y * 0.06; float2 g = float2(p.x * s, p.y * s * 0.09 - time * v), i = floor(g), f = fract(g); float r = hash(i);
    return step(0.90, r) * (1 - smoothstep(0.0, 0.09, abs(f.x - 0.2 - 0.6 * fract(r * 17)))) * smoothstep(0.0, 0.3, f.y) * (1 - smoothstep(0.55, 1.0, f.y));
}

fragment float4 film(Corner in [[stage_in]], texture2d<float> A [[texture(0)]], texture2d<float> B [[texture(1)]], constant Look &k [[buffer(0)]]) {
    float2 R = k.screen.xy, at = in.at.xy, p = at / R; float time = k.screen.z, x = k.mix.x, print = k.mix.w;
    float3 c = look(A, p, k.a, k.mix.y * (1 - x), k.mix.z, time, k.weather.w); if (x > 0) c = mix(c, look(B, p, k.b, k.mix.y * x, k.mix.z, time, k.weather.w), x);
    float wide = R.x / R.y; float2 w = float2(p.x * wide, p.y);
    if (k.weather.x > 0) {
        float z = x < 0.5 ? depthAt(A, k.a.fit.xy + p * k.a.fit.zw, k.a) : depthAt(B, k.b.fit.xy + p * k.b.fit.zw, k.b);
        float r = drops(w, 34, 2.1, time) * 0.5 + drops(w + 3.7, 60, 1.7, time) * 0.3 * step(z, 0.55) + drops(w + 9, 16, 2.9, time) * 0.45; c += r * k.weather.x * (0.035 + 0.38 * dot(c, float3(0.33))) * float3(0.95, 0.98, 1);
    }
    if (k.weather.y > 0) {
        float2 b = (w - float2(0.42 * wide, 0.82)) * float2(3.2, 1); float s = cloud(float2(b.x * 2.4 + sin(time * 0.4 + b.y * 4) * 0.5, b.y * 5 + time * 0.55)) * cloud(float2(b.x * 4 + 7, b.y * 8 + time * 0.9));
        c += k.weather.y * s * (1 - smoothstep(0.0, 0.9, abs(b.x))) * smoothstep(-0.75, -0.1, b.y) * (1 - smoothstep(-0.12, 0.12, b.y)) * float3(0.5, 0.46, 0.4);
    }
    c *= 1 + k.weather.z * (0.03 * sin(time * 9) * sin(time * 2.3) + 0.02 * sin(time * 23));
    float l = dot(c, float3(0.3, 0.55, 0.15)); c = mix(float3(l), c, 0.94); c *= 1 - 0.42 * pow(distance(p, float2(0.55, 0.42)), 1.7);
    c = mix(k.tone.rgb * (0.35 + l), c, smoothstep(0.0, 0.30, l) * 0.45 + 0.55); c *= k.paper.w; c += (hash(at + fract(time) * 61) - 0.5) * 0.035;
    if (print < 1) { // dots on paper, growing until they join up
        float2 g = float2x2(float2(0.7071, -0.7071), float2(0.7071, 0.7071)) * at / k.screen.w, f = fract(g) - 0.5; float r = sqrt(clamp(l * 0.95 - 0.01, 0.0, 1.0)) * 0.74, on = 1 - smoothstep(-0.06, 0.06, length(f) - r - print * print * 1.5);
        float3 dots = mix(k.paper.rgb, mix(k.ink.rgb, c, smoothstep(0.0, 0.42, print)), on); c = mix(dots, c, smoothstep(0.72, 1.0, print));
    }
    return float4(c, 1);
}
