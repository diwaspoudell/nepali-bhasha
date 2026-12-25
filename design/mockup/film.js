// The places and the people. Each pose is a picture made for this app of someone who doesn't exist, with the shape of the
// mouth, the closed eyes and the depth of the scene kept in a strip below it. This file makes the picture live: it arrives
// as printed dots and settles into the real thing, breathes, blinks, speaks in time with the voice, and lets it rain.
const FILMS = window.FILMS = window.FILMS || {}; // name: { s: jpeg as text, w, h, H, m: [x, y, w, h, strip x, strip y], e: same, d: [x, y, w, h] }
const Film = (() => {
  const VS = "attribute vec2 p;varying vec2 v;void main(){v=p*.5+.5;gl_Position=vec4(p,0.,1.);}";
  const FS = `precision highp float;varying vec2 v;uniform sampler2D A,B;uniform vec2 R;uniform vec4 fa,fb,sa,sb;uniform vec4 ma,mb,oa,ob,ea,eb,qa,qb,da,db;uniform vec4 k;uniform vec4 fx;uniform vec3 paper,ink,tone;uniform float t,cell,dark;
  float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
  float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.,1.)),f.x),f.y);}
  // s: 1/size of the sheet, share of it that is picture. f: how the picture covers the window
  float depth(sampler2D T,vec2 u,vec4 s,vec4 d){return d.z<=0.?.5:texture2D(T,(d.xy+clamp(u,.01,.99)*d.zw)*s.xy).r;}
  vec3 part(sampler2D T,vec3 c,vec2 u,vec4 s,vec4 m,vec4 o,float a){ if(a<=0.||m.z<=0.)return c; vec2 q=(u*s.zw-m.xy)/m.zw; if(q.x<0.||q.y<0.||q.x>1.||q.y>1.)return c; vec2 e=(q-.5)*2.; float w=smoothstep(1.,.62,length(e*vec2(1.,1.)));return mix(c,texture2D(T,(o.xy+q*m.zw)*s.xy).rgb,w*a); }
  vec3 look(sampler2D T,vec2 p,vec4 f,vec4 s,vec4 m,vec4 o,vec4 e,vec4 q,vec4 d,float mouth,float lid){
    vec2 u=f.xy+p*f.zw; float z=depth(T,u,s,d); // near things move more, so the picture has room in it
    vec2 sway=vec2(sin(t*.31)*.0052+sin(t*.83)*.0014,cos(t*.27)*.0032); u+=sway*(z-.45); float body=smoothstep(.45,.8,z); u.y+=body*.0021*sin(t*1.45)*(1.-u.y)*fx.w; u.x+=body*.0016*sin(t*.61+1.)*fx.w; u=clamp(u,.002,.998);
    vec3 c=texture2D(T,u*s.zw*s.xy).rgb; c=part(T,c,u,s,e,q,lid); return part(T,c,u,s,m,o,mouth); }
  float rain(vec2 p,float s,float v){p.x+=p.y*.06;vec2 g=vec2(p.x*s,p.y*s*.09-t*v);vec2 i=floor(g);float r=hash(i);vec2 f=fract(g);return step(.90,r)*smoothstep(.09,.0,abs(f.x-.2-.6*fract(r*17.)))*smoothstep(0.,.3,f.y)*smoothstep(1.,.55,f.y);}
  void main(){ vec2 p=vec2(v.x,1.-v.y);
    vec3 c=look(A,p,fa,sa,ma,oa,ea,qa,da,k.y*(1.-k.x),k.z); if(k.x>0.)c=mix(c,look(B,p,fb,sb,mb,ob,eb,qb,db,k.y*k.x,k.z),k.x);
    float asp=R.x/R.y; vec2 w=vec2(p.x*asp,p.y);
    if(fx.x>0.){ float z=k.x<.5?depth(A,fa.xy+p*fa.zw,sa,da):depth(B,fb.xy+p*fb.zw,sb,db); float r=rain(w,34.,2.1)*.5+rain(w+3.7,60.,1.7)*.3*step(z,.55)+rain(w+9.,16.,2.9)*.45; c+=r*fx.x*(.035+.38*dot(c,vec3(.33)))*vec3(.95,.98,1.); }
    if(fx.y>0.){ vec2 b=(w-vec2(.42*asp,.82))*vec2(3.2,1.); float s=n2(vec2(b.x*2.4+sin(t*.4+b.y*4.)*.5,b.y*5.+t*.55))*n2(vec2(b.x*4.+7.,b.y*8.+t*.9)); c+=fx.y*s*smoothstep(.9,.0,abs(b.x))*smoothstep(-.75,-.1,b.y)*smoothstep(.12,-.12,b.y)*vec3(.5,.46,.4); }
    c*=1.+fx.z*(.03*sin(t*9.)*sin(t*2.3)+.02*sin(t*23.));
    float l=dot(c,vec3(.3,.55,.15)); c=mix(vec3(l),c,.94); c=c*(1.-.42*pow(distance(p,vec2(.55,.42)),1.7)); c=mix(tone*(.35+l),c,smoothstep(.0,.30,l)*.45+.55); c*=dark; c+=(hash(gl_FragCoord.xy+fract(t)*61.)-.5)*.035;
    if(k.w<1.){ mat2 q=mat2(.7071,-.7071,.7071,.7071); vec2 g=q*gl_FragCoord.xy/cell; vec2 f=fract(g)-.5; float r=sqrt(clamp(l*.95-.01,0.,1.))*.74; float grow=k.w*k.w*1.5; float on=smoothstep(.06,-.06,length(f)-r-grow); vec3 pr=mix(paper,mix(ink,c,smoothstep(.0,.42,k.w)),on); c=mix(pr,c,smoothstep(.72,1.,k.w)); }
    gl_FragColor=vec4(c,1.); }`;
  // the pictures come in a few files, fetched when a scene needs them
  const files = {}, file = n => window.FILMFILES?.[n] || (/^[abc]-/.test(n) ? (n[0] == "c" && /^c-(intro|clinic|tea|third)$/.test(n) ? "covers" : "street-" + n[0]) : /^(?:[vf]-(?:tea|ear|window|laugh)|me-)/.test(n) ? "shots" : /^[vf]-|^welcome$/.test(n) ? "calls" : n[1] == "-" ? "kitchen" : "places");
  const load = k => files[k] ||= new Promise((ok, no) => document.head.append(Object.assign(document.createElement("script"), { src: k + ".js", onload: ok, onerror: () => { files[k] = null; no(new Error("not loaded " + k)); } })));
  const pics = {}, get = n => pics[n] ||= load(file(n)).then(() => new Promise((ok, no) => { const f = FILMS[n]; if (!f) return no(new Error("no picture " + n)); const im = new Image(); im.onload = () => { f.img = im; ok(f); }; im.onerror = no; im.src = "data:image/jpeg;base64," + f.s; })).catch(e => { pics[n] = null; throw e; });
  // cover the window, keeping the focus point of the picture in view
  const fit = (f, W, H, z = 1) => { const a = W / H, b = f.w / f.h, w = (a > b ? 1 : a / b) / z, h = (a > b ? b / a : 1) / z, [cx, cy] = f.c || [.6, .4]; return [Math.max(0, Math.min(1 - w, cx - w * .56)), Math.max(0, Math.min(1 - h, f.c?.[2] ?? cy - h * .42)), w, h]; };
  function make(cv) {
    const gl = cv.getContext("webgl", { antialias: false, alpha: false, preserveDrawingBuffer: true }); if (!gl) return null; const sh = (t, s) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(x)); return x; };
    const P = gl.createProgram(); gl.attachShader(P, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(P, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(P); if (!gl.getProgramParameter(P, gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(P)); gl.useProgram(P);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW); const a = gl.getAttribLocation(P, "p"); gl.enableVertexAttribArray(a); gl.vertexAttribPointer(a, 2, gl.FLOAT, false, 0, 0);
    const loc = {}, U = n => loc[n] ??= gl.getUniformLocation(P, n), tex = {}, max = 10, order = [], hex = h => h.match(/\w\w/g).map(x => parseInt(x, 16) / 255);
    gl.uniform1i(U("A"), 0); gl.uniform1i(U("B"), 1);
    const texture = n => { if (tex[n]) return tex[n]; const f = FILMS[n]; if (!f?.img) return null; if (order.length >= max) { const o = order.shift(); gl.deleteTexture(tex[o]); delete tex[o]; } const x = gl.createTexture(); gl.activeTexture(gl.TEXTURE2); gl.bindTexture(gl.TEXTURE_2D, x); gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, f.img); for (const [k, v] of [[gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR]]) gl.texParameteri(gl.TEXTURE_2D, k, v); order.push(n); return tex[n] = x; };
    return { canvas: cv, draw(o) {
      const W = Math.max(2, Math.round(o.w * o.k)), H = Math.max(2, Math.round(o.h * o.k)); if (cv.width != W || cv.height != H) { cv.width = W; cv.height = H; } gl.viewport(0, 0, W, H);
      const a = texture(o.a), b = o.b && texture(o.b); if (!a) return false; gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, a); gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, b || a);
      for (const [n, f] of [["a", FILMS[o.a]], ["b", FILMS[b ? o.b : o.a]]]) { gl.uniform4f(U("f" + n), ...fit(f, o.w, o.h, o.zoom)); gl.uniform4f(U("s" + n), 1 / f.w, 1 / f.H, f.w, f.h); const m = f.m || [0, 0, 0, 0, 0, 0], e = f.e || [0, 0, 0, 0, 0, 0]; gl.uniform4f(U("m" + n), ...m.slice(0, 4)); gl.uniform4f(U("o" + n), m[4], m[5], 0, 0); gl.uniform4f(U("e" + n), ...e.slice(0, 4)); gl.uniform4f(U("q" + n), e[4], e[5], 0, 0); gl.uniform4f(U("d" + n), ...(f.d || [0, 0, 0, 0])); }
      gl.uniform4f(U("k"), b ? o.mix : 0, o.mouth || 0, o.lid || 0, o.print ?? 1); gl.uniform4f(U("fx"), o.rain || 0, o.steam || 0, o.flicker || 0, o.still ? 0 : 1); gl.uniform2f(U("R"), W, H); gl.uniform1f(U("t"), o.t || 0); gl.uniform1f(U("cell"), (o.cell || 4) * o.k); gl.uniform1f(U("dark"), o.dark ?? 1);
      gl.uniform3f(U("paper"), ...hex(o.paper || "#16050B")); gl.uniform3f(U("ink"), ...hex(o.ink || "#D9304A")); gl.uniform3f(U("tone"), ...hex(o.tone || "#5A1420")); gl.drawArrays(gl.TRIANGLES, 0, 3); return true; }, end: () => gl.getExtension("WEBGL_lose_context")?.loseContext() };
  }
  return { make, get, load, fit };
})();
