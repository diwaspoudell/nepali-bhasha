// Every picture is drawn here as SVG. Light comes from the left throughout.
const flags = (x1, y1, x2, y2, sag, n, s = 1) => {
  const cs = ["#2456C9", "#FFFFFF", "#D4152F", "#2F8F5B", "#FFC42E"], cx = (x1 + x2) / 2, cy = (y1 + y2) / 2 + sag * 2;
  let o = `<path d="M${x1} ${y1}Q${cx} ${cy} ${x2} ${y2}" fill="none" stroke="#2B2140" stroke-width="${1.2 * s}"/>`;
  for (let i = 0; i < n; i++) {
    const t = (i + .5) / n, u = 1 - t, x = u * u * x1 + 2 * u * t * cx + t * t * x2, y = u * u * y1 + 2 * u * t * cy + t * t * y2;
    const w = Math.abs(x2 - x1) / n * .74, h = w * 1.05, k = i % 2 ? 2 : -2;
    o += `<path d="M${x - w / 2} ${y}h${w}l${k} ${h}q${-w / 2} ${k * 1.5} ${-w} 0z" fill="${cs[i % 5]}"/>`;
  }
  return o;
};
const PEAK = `<g>
  <path d="M-20 450L34 392 72 366 108 322 146 286 176 240 200 196 214 152 236 118 252 150 262 188 284 220 300 226 318 196 334 184 350 226 372 272 410 312V460H-20Z" fill="#5661B4"/>
  <path d="M236 118L214 152 200 196 176 240 146 286 108 322 72 366 34 392-20 450H96L132 402 170 372 188 326 214 298 212 262 232 236 224 206 238 172Z" fill="#FFD3C4"/>
  <path d="M236 118L214 152 204 184 222 170 226 190 238 172Z" fill="#FFF3EC"/>
  <path d="M334 184L318 196 300 226 284 220 296 262 286 300 312 336 316 288 332 262 326 228Z" fill="#F7B3AE"/>
  <path d="M200 196L190 226 204 214 198 250 178 282 184 254 160 292 128 330 150 286 176 240Z" fill="#E88F92" opacity=".75"/>
  <path d="M238 172L224 206 232 236 212 262 214 298 188 326 170 372 210 340 232 300 230 270 250 240 244 206Z" fill="#434C9E"/>
  <path d="M262 188L268 240 256 286 276 330 262 372 300 404 296 340 286 300 282 250Z" fill="#6E78C6"/>
</g>`;
const chorten = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s})">
  <path d="M-46 0h92v-10h-92zM-38-10h76v-9h-76z" fill="#E6DDE9"/><path d="M-32-19C-34-52-18-62 0-62S34-52 32-19Z" fill="#FFF9F5"/>
  <path d="M6-62C22-60 33-50 32-19H12C20-34 16-52 6-62Z" fill="#CFC3DC"/><path d="M-11-62h22v-15h-22z" fill="#FFC42E"/><path d="M3-62h8v-15h-8z" fill="#DE9A12"/>
  <path d="M-8-72q3-3 6 0M2-72q3-3 6 0" stroke="#2B2140" stroke-width="1.6" fill="none"/>
  <path d="M-9-77L0-108 9-77Z" fill="#F0AE1D"/><path d="M0-108L9-77H1Z" fill="#C98510"/><path d="M0-108v-9" stroke="#C98510" stroke-width="2"/></g>`;
const house = (x, y, s, roof = "#2F5FC4") => `<g transform="translate(${x} ${y}) scale(${s})"><path d="M-18 0v-20h36V0z" fill="#F6E9DD"/><path d="M6 0v-20h12V0z" fill="#D9C2B8"/><path d="M-23-19L-14-32h28l9 13z" fill="${roof}"/><path d="M-12-14h7v7h-7zM-1-14h6V0h-6z" fill="#6B3A35"/></g>`;
const pine = (x, y, s, c = "#1F5A45") => `<g transform="translate(${x} ${y}) scale(${s})"><path d="M0-34L10-16H5L13-3H-13L-5-16H-10Z" fill="${c}"/><path d="M0-34L10-16H5L13-3H2Z" fill="#123D31"/><path d="M-1.5-3h3v5h-3z" fill="#4A2D2A"/></g>`;
const rhodo = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s})"><path d="M-2 0q1-10-4-14M1 0q0-10 6-16" stroke="#5B3730" stroke-width="3" fill="none"/><ellipse cx="0" cy="-22" rx="20" ry="14" fill="#2A6B47"/><path d="M4-35Q24-32 19-16 12-8 2-9 14-20 4-35Z" fill="#1C4F38"/>${[[-11, -24], [-3, -31], [7, -27], [-4, -17], [12, -19]].map(p => `<circle cx="${p[0]}" cy="${p[1]}" r="4.4" fill="#E0213C"/><circle cx="${p[0] - 1.2}" cy="${p[1] - 1.2}" r="1.7" fill="#FF7E86"/>`).join("")}</g>`;
const yak = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s})"><path d="M-22 0v-8h6v8zM12 0v-8h6v8z" fill="#1F1626"/><path d="M-28-20Q-24-36-4-33 4-40 14-32 26-30 26-16L24-5 18-9 14-4 8-8 2-3-4-8-10-3-16-8-22-3-27-10Z" fill="#35263A"/><path d="M-28-20Q-24-36-4-33-16-28-14-12L-22-3-27-10Z" fill="#54405A"/><path d="M22-30Q36-34 38-22 38-14 30-12 23-16 22-30Z" fill="#35263A"/><path d="M26-31q-4-9 3-13M35-29q8-5 6-12" stroke="#F1E3CF" stroke-width="2.6" fill="none" stroke-linecap="round"/><path d="M-14-34h22v9h-22z" fill="#D4152F"/><path d="M-14-30h22" stroke="#FFC42E" stroke-width="2"/></g>`;

const HERO = `<svg viewBox="0 228 390 520" aria-hidden="true">
  <g transform="translate(0 150)"><path d="M-10 420L30 330 66 352 104 300 150 350 200 310 260 350 310 296 352 340 400 300V460H-10Z" fill="#A9A6E2"/><g transform="translate(-8 -30)">${PEAK}</g></g>
  <path d="M-10 545Q40 500 96 522T200 510 300 530 400 494V700H-10Z" fill="#3B4590"/>
  <path d="M-10 592Q70 540 150 572T300 566 400 548V760H-10Z" fill="#245348"/>
  ${[20, 44, 70, 98, 300, 326, 352, 378].map((x, i) => pine(x, 590 - (i % 3) * 7, .9 + (i % 2) * .3)).join("")}
  <path d="M-10 640Q90 586 190 616T400 590V844H-10Z" fill="#3E8A56"/>
  <g stroke="#2F7448" stroke-width="2.4" fill="none"><path d="M-10 662Q90 612 190 640T400 614M-10 686Q90 640 190 664T400 640"/></g>
  <path d="M-10 712Q120 660 230 690T400 668V844H-10Z" fill="#2C6E4B"/>
  ${house(66, 640, .9)}${house(104, 634, .7, "#D4152F")}${chorten(300, 676, .8)}
  ${flags(300, 588, 150, 664, 22, 11, 1)}${flags(300, 588, 402, 628, 12, 7, 1)}
  ${rhodo(34, 726, 1.25)}${rhodo(360, 742, 1.4)}</svg>`;

const FLAG = `<path d="M-1 0V-38" stroke="#5B3730" stroke-width="3" stroke-linecap="round"/><path d="M0-38L27-23H10L29-5H0Z" fill="#D4152F" stroke="#12398F" stroke-width="2.6" stroke-linejoin="round"/><circle cx="8" cy="-26" r="2.4" fill="#fff"/><circle cx="9" cy="-11.500" r="3" fill="#fff"/>`;

function trailArt(cur) {
  const pts = STOPS.map(s => [s.x, s.y]);
  let d = `M60 1690Q90 1610 ${pts[0]}`;
  for (let i = 1; i < pts.length; i++) { const a = pts[i - 1], b = pts[i], m = (a[1] + b[1]) / 2; d += `C${a[0]} ${m} ${b[0]} ${m} ${b}`; }
  const P = [[20, 1420], [52, 1408], [346, 1398], [372, 1412], [30, 1290], [66, 1278], [184, 1262], [214, 1272], [350, 1240], [376, 1256], [24, 1202], [356, 1130], [330, 1118], [30, 1096], [60, 1084], [196, 1090], [168, 1078]];
  return `<svg viewBox="0 0 390 1700" aria-hidden="true"><defs><linearGradient id="s2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#16338F"/><stop offset="1" stop-color="#7F9BEA"/></linearGradient></defs>
  <path d="M0 0h390v1700H0z" fill="url(#s2)"/>
  <path d="M-10 420L50 300 92 330 130 268 180 330 250 300 330 330 400 250V600H-10Z" fill="#8EA5EC"/>
  <path d="M-10 470L60 372 118 300 150 226 196 150 214 128 236 152 262 214 312 268 346 330 400 384V640H-10Z" fill="#5870CC"/>
  <path d="M214 128L196 150 150 226 118 300 60 372-10 470V560H110L160 440 150 392 190 330 180 280 212 232 202 190Z" fill="#F4F7FF"/>
  <path d="M202 190L212 232 180 280 190 330 150 392 160 440 200 390 220 330 214 290 236 240 226 200Z" fill="#3E55B0"/>
  <path d="M262 214L254 262 274 300 262 350 300 400 296 340 312 268Z" fill="#7C92E2"/>
  <path d="M-10 520Q70 420 160 450T300 400 400 440V760H-10Z" fill="#E3EAFB"/><path d="M160 450Q230 440 300 400T400 440V560Q290 500 160 450Z" fill="#C4D0F3"/>
  <path d="M-10 640Q90 560 200 600T400 560V880H-10Z" fill="#B9BEE0"/><path d="M-10 640Q90 560 200 600 120 620 60 700Z" fill="#DDE2F6"/>
  <path d="M-10 770Q110 690 220 730T400 700V1010H-10Z" fill="#8F8DBB"/><path d="M40 748l22-20 18 22zM322 716l24-22 20 26z" fill="#6C699B"/>
  <path d="M-10 910Q100 840 210 880T400 846V1140H-10Z" fill="#6F8F86"/><path d="M210 880Q300 890 400 846V930Q300 950 210 880Z" fill="#587870"/>
  <path d="M-10 1070Q90 1000 200 1040T400 1000V1330H-10Z" fill="#2F6F58"/><path d="M-10 1240Q100 1180 210 1220T400 1180V1520H-10Z" fill="#25604A"/>
  ${P.map((p, i) => i % 4 == 2 ? rhodo(p[0], p[1], .95) : pine(p[0], p[1], .95 + (i % 3) * .2)).join("")}
  <path d="M-10 1420Q90 1370 200 1400T400 1370V1700H-10Z" fill="#5DA45C"/>
  <g stroke="#478A4B" stroke-width="3" fill="none"><path d="M-10 1446Q90 1396 200 1426T400 1396M-10 1474Q90 1424 200 1452T400 1424M-10 1504Q90 1454 200 1482T400 1454M-10 1536Q90 1486 200 1512T400 1486"/></g>
  <path d="M-10 1590Q110 1530 220 1556T400 1530V1700H-10Z" fill="#3F8A4E"/>
  <path d="${d}" fill="none" stroke="#00000030" stroke-width="15" stroke-linecap="round" transform="translate(2 4)"/>
  <path d="${d}" fill="none" stroke="#FFF4E2" stroke-width="10" stroke-linecap="round"/>
  <path d="${d}" fill="none" stroke="#C9A27C" stroke-width="2" stroke-dasharray="3 9" stroke-linecap="round"/>
  ${house(300, 1592, 1.2)}${house(336, 1604, .95, "#D4152F")}${house(262, 1604, .9, "#C9782B")}${chorten(214, 1606, .62)}
  ${house(46, 1378, .9)}${house(330, 1206, .8, "#2F8F5B")}${house(36, 1168, 1, "#2F5FC4")}${house(66, 1180, .8, "#D4152F")}
  ${chorten(74, 990, .7)}${flags(74, 916, 200, 960, 14, 9)}${yak(330, 860, .9)}${yak(56, 880, .65)}
  ${flags(20, 560, 150, 540, 16, 9)}
  <g transform="translate(292 392)"><path d="M-22 0Q0-32 22 0Z" fill="#FFC42E"/><path d="M0-17Q14-13 22 0H4Z" fill="#DE9A12"/></g><g transform="translate(332 404)"><path d="M-18 0Q0-28 18 0Z" fill="#F2552C"/><path d="M0-15Q12-12 18 0H3Z" fill="#B93A19"/></g>
  </svg>`;
}

// Portraits. mood: "ok", "glad", "hmm"
function face(id, mood = "ok") {
  const K = {
    didi: { skin: "#C98A62", sh: "#A96C49", hair: "#1E1522", top: "#C4123A", wrap: "#1F7F78", bg: "#FFD27A" },
    dai: { skin: "#B97A53", sh: "#97603F", hair: "#1E1522", top: "#2F5FC4", wrap: "#1B3E8C", bg: "#BFE3D0" },
    grandma: { skin: "#C48C68", sh: "#A36D4C", hair: "#D9D5E0", top: "#7A1F4C", wrap: "#E8A33A", bg: "#D9D0F2" },
    friend: { skin: "#D09A72", sh: "#AF7853", hair: "#2A1A20", top: "#F0F1F6", wrap: "#F2552C", bg: "#BFD6FF" }
  }[id];
  const w = id != "dai" && id != "friend", old = id == "grandma";
  const mouth = { ok: "M50 77q10 6 20 0", glad: "M47 74q13 15 26 0z", hmm: "M52 79q8-4 16-1" }[mood];
  const br = mood == "hmm" ? ["M39 50q6-3 12 1", "M68 45q7-4 13 0"] : ["M39 50q6-5 12-2", "M69 48q6-3 12 2"];
  return `<svg viewBox="0 0 120 120" aria-hidden="true"><path d="M0 0h120v120H0z" fill="${K.bg}"/>
  ${w ? `<circle cx="60" cy="${old ? 18 : 16}" r="13" fill="${K.hair}"/><path d="M28 62Q24 18 60 18T92 62Q92 84 84 88H36Q28 84 28 62Z" fill="${K.hair}"/>` : ""}
  <path d="M50 80h20v22H50z" fill="${K.sh}"/><path d="M8 124Q12 98 46 94L60 104 74 94Q108 98 112 124Z" fill="${K.top}"/>
  ${w ? `<path d="M8 124Q12 98 46 94L88 124Z" fill="${K.wrap}"/><path d="M22 124Q30 106 47 98M40 124Q44 112 54 104" stroke="#ffffff66" stroke-width="2.500" fill="none"/>` : id == "dai" ? `<path d="M46 94L60 116 74 94 82 97 64 124H56L38 97Z" fill="${K.wrap}"/>` : `<path d="M44 95Q60 112 76 95L84 98Q60 128 36 98Z" fill="${K.wrap}"/>`}
  <ellipse cx="60" cy="60" rx="25" ry="29" fill="${K.skin}"/><path d="M64 32Q88 36 85 62 82 84 62 89 80 76 76 56 74 40 64 32Z" fill="${K.sh}" opacity=".55"/>
  ${w ? `<path d="M34 54Q36 30 60 28 84 30 86 54 78 38 60 35 42 38 34 54Z" fill="${K.hair}"/>` : id == "dai" ? `<path d="M33 46Q34 22 62 20 86 22 87 45L83 40H37Z" fill="#D9CFC2"/><path d="M33 46Q34 22 62 20 50 28 48 40H37Z" fill="#F2EADD"/><path d="M40 34l8-6M54 38l10-9M70 38l8-6" stroke="#C4123A" stroke-width="3"/>` : `<path d="M33 56Q26 24 58 22 92 18 87 56 84 44 74 40 56 46 42 40 36 46 33 56Z" fill="${K.hair}"/>`}
  <path d="${br[0]}M0 0${br[1]}" stroke="${old ? "#8C8494" : "#2A1A20"}" stroke-width="2.600" fill="none" stroke-linecap="round"/>
  <ellipse cx="46" cy="59" rx="2.900" ry="3.500" fill="#20141C"/><ellipse cx="74" cy="59" rx="2.900" ry="3.500" fill="#20141C"/><path d="M60 58l-3 9q3 2 6 0" stroke="${K.sh}" stroke-width="2.200" fill="none" stroke-linecap="round"/>
  <path d="${mouth}" ${mood == "glad" ? 'fill="#fff" stroke="#7A2A2A" stroke-width="2.2"' : 'fill="none" stroke="#7A2A2A" stroke-width="2.6"'} stroke-linecap="round" stroke-linejoin="round"/>
  ${w ? `<circle cx="60" cy="45" r="2.800" fill="#D4152F"/><circle cx="35" cy="69" r="2.800" fill="#FFC42E"/><circle cx="85" cy="69" r="2.800" fill="#FFC42E"/>` : ""}${id == "didi" ? '<circle cx="56" cy="68" r="1.300" fill="#FFC42E"/>' : ""}
  ${old ? `<path d="M37 65q4 2 7 1M76 66q4 1 7-1M43 74q2 4 1 7M77 74q-2 4-1 7" stroke="${K.sh}" stroke-width="1.600" fill="none"/>` : ""}
  ${id == "dai" ? '<path d="M47 73q13-8 26 0-13-1-26 0z" fill="#2A1A20"/>' : ""}</svg>`;
}

const glass = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s})"><path d="M-10-26h20L8 0H-8Z" fill="#ffffff55"/><path d="M-9.300-20H9.300L8 0H-8Z" fill="#C27A3E"/><path d="M3-20H9.300L8 0H3Z" fill="#9C5A28"/><path d="M-9.300-20H9.300v3H-9z" fill="#E7B27B"/><path d="M-6-24v18" stroke="#ffffff99" stroke-width="1.800"/></g>`;
function stall(mood) {
  const inner = face("didi", mood).replace(/<svg[^>]*>|<\/svg>|<path d="M0 0h120v120H0z"[^>]*>/g, "");
  return `<svg viewBox="0 0 390 270" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
  <path d="M0 0h390v270H0z" fill="#17877F"/><g stroke="#0F6F69" stroke-width="2">${[30, 82, 134, 186, 238, 290, 342].map(x => `<path d="M${x} 0v270"/>`).join("")}</g>
  <path d="M250 96h126v7H250z" fill="#7A4426"/>${[["#D4152F", 262], ["#FFC42E", 288], ["#2456C9", 314], ["#F2EADD", 340]].map(p => `<path d="M${p[1]} 68h19v28h-19z" fill="${p[0]}"/><path d="M${p[1] + 12} 68h7v28h-7z" fill="#00000026"/><path d="M${p[1] - 1} 64h21v6h-21z" fill="#E6DDE9"/>`).join("")}
  <g transform="translate(66 66) scale(.76)"><path d="M0 0h118v52H0z" fill="#7A1022"/><path d="M4 4h110v44H4z" fill="#D4152F"/><text x="59" y="35" text-anchor="middle" font-family="Anek Devanagari,sans-serif" font-weight="800" font-size="25" fill="#FFF3D6">चिया पसल</text></g>
  <g transform="translate(118 66) scale(1.450)">${inner}</g>
  <path d="M0 214h390v56H0z" fill="#8E5230"/><path d="M0 214h390v9H0z" fill="#C98A58"/><path d="M0 240h390" stroke="#74401F" stroke-width="2"/>
  <g transform="translate(66 216)"><path d="M-30 0Q-36-34 0-36 36-34 30 0Z" fill="#B9BDC9"/><path d="M6-36Q36-32 30 0H8Q22-18 6-36Z" fill="#858B9E"/><path d="M29-22q14-2 18-14l5 3q-4 18-22 22z" fill="#9CA1B2"/><path d="M-22-34q22-30 44 0" fill="none" stroke="#2B2140" stroke-width="4"/><path d="M-9-36h18v-5h-18z" fill="#6C7288"/><path d="M-22-10q-2-14 8-18" stroke="#fff" stroke-width="3" fill="none" stroke-linecap="round"/></g>
  <g class="steam" fill="none" stroke="#ffffffb0" stroke-width="4" stroke-linecap="round"><path d="M118 172q8-10 0-20t2-20"/><path d="M306 184q7-9 0-17t2-16"/></g>
  ${glass(300, 220, 1.100)}${glass(332, 222, 1.100)}
  <path d="M0 0h390v34H0z" fill="#8A94A8"/>${Array.from({ length: 20 }, (_, i) => `<path d="M${i * 20} 0h10v38q-5 6-10 0z" fill="#A9B2C4"/><path d="M${i * 20 + 10} 0h10v36q-5 5-10 0z" fill="#6D768C"/>`).join("")}</svg>`;
}

// The learner's ridge: four peaks whose heights are the four skill scores (0 to 100).
function ridge(sc, label) {
  const W = 358, base = 170, top = base - 26 - Math.max(...sc) * 1.22 - 16, xs = [48, 135, 222, 310];
  let s = `<svg viewBox="0 ${top} ${W} ${210 - top}" role="img" aria-label="${label}">`;
  xs.map((x, i) => ({ x, h: 26 + sc[i] * 1.22 })).sort((a, b) => b.h - a.h).forEach(({ x, h }) => {
    const y = base - h, w = 40 + h * .28;
    s += `<path d="M${x - w} ${base}L${x - w * .42} ${y + h * .46} ${x - w * .24} ${y + h * .4} ${x} ${y} ${x + w * .26} ${y + h * .42} ${x + w * .46} ${y + h * .5} ${x + w} ${base}Z" fill="#4A59B8"/>
    <path d="M${x} ${y}L${x - w * .24} ${y + h * .4} ${x - w * .42} ${y + h * .46} ${x - w} ${base}H${x - w * .1}L${x + w * .06} ${y + h * .62} ${x - w * .06} ${y + h * .34}Z" fill="#8FA0F0"/>`;
    if (h > 62) s += `<path d="M${x} ${y}L${x - w * .24} ${y + h * .4} ${x - w * .1} ${y + h * .32} ${x} ${y + h * .42} ${x + w * .1} ${y + h * .3} ${x + w * .26} ${y + h * .42}Z" fill="#fff"/>`;
  });
  return s + `</svg>`;
}

const ROOM = `<svg viewBox="0 0 390 700" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><path d="M0 0h390v700H0z" fill="#E9B99A"/><path d="M250 0h140v700H250z" fill="#DDA686"/>
 <path d="M228 34h140v176H228z" fill="#7A4426"/><path d="M238 44h120v156H238z" fill="#8FC5F2"/><path d="M238 164Q270 120 300 150T358 130V200H238Z" fill="#4C9A66"/><path d="M268 118l22-34 20 28 14-14 34 44v24H238z" fill="#F4F7FF"/><path d="M290 84l20 28 14-14 34 44v24H296l8-40z" fill="#B7C4EE"/><path d="M294 44h8v156h-8zM238 118h120v7H238z" fill="#7A4426"/>
 <circle cx="70" cy="160" r="42" fill="#7A1022"/><circle cx="70" cy="160" r="34" fill="#FFF6EA"/><path d="M70 136v24l16 10" stroke="#2B2140" stroke-width="5" fill="none" stroke-linecap="round"/>
 <path d="M0 452h390v34H0z" fill="#9A5B33"/><path d="M0 452h390v10H0z" fill="#C98A58"/><path d="M26 486h22v214H26zM342 486h22v214h-22z" fill="#7A4426"/>
 <path d="M52 372h76l-8 78q-2 6-10 6H70q-8 0-10-6z" fill="#D4152F"/><path d="M104 372h24l-8 78q-2 6-10 6h-14z" fill="#A50C22"/><path d="M126 388q30-2 24 24-4 20-32 20" fill="none" stroke="#A50C22" stroke-width="9"/><ellipse cx="90" cy="373" rx="38" ry="9" fill="#C27A3E"/>
 <path d="M148 430h104v24H148z" fill="#2456C9"/><path d="M156 406h92v24h-92z" fill="#FFC42E"/><path d="M152 436h98v12h-98zM158 412h88v12h-88z" fill="#FFF6EA"/>
 <path d="M282 330h36v24q14 10 14 34v62q0 6-6 6h-52q-6 0-6-6v-62q0-24 14-34z" fill="#6FC6C0"/><path d="M304 330h14v24q14 10 14 34v62q0 6-6 6h-22z" fill="#3E9C96"/><path d="M280 316h40v18h-40z" fill="#F4F7FF"/><path d="M268 392h64v30h-64z" fill="#F4F7FF"/>
 <path d="M112 540h150v24H112z" fill="#1F7F78"/><path d="M118 564h14v136h-14zM242 564h14v136h-14z" fill="#145C57"/><path d="M118 480h12v64h-12zM244 480h12v64h-12zM118 492h138v14H118z" fill="#1F7F78"/></svg>`;
function handArt(n) {
  const f = [[104, 178, 96, 78], [140, 170, 140, 52], [176, 174, 184, 66], [208, 190, 226, 98]], up = n >= 5 ? 4 : n, sk = "#D09A72", sh = "#AF7853", jo = [];
  const fin = f.map((p, i) => { const on = i < up, x2 = on ? p[2] : p[0] + (p[2] - p[0]) * .16, y2 = on ? p[3] : p[1] - 14; if (on) jo.push([p[0], p[1]], [(p[0] + x2) / 2, (p[1] + y2) / 2], [x2, y2]); return `<path d="M${p[0]} ${p[1] + 24}L${x2} ${y2}" stroke="${sk}" stroke-width="32" stroke-linecap="round"/>${on ? "" : `<path d="M${x2 - 12} ${y2 + 14}q12 7 24 0" stroke="${sh}" stroke-width="3" fill="none"/>`}`; }).join("");
  const th = n >= 5; if (th) jo.push([82, 246], [52, 212], [34, 184]);
  return `<svg viewBox="0 0 300 380" aria-hidden="true"><path d="M112 300h92v90h-92z" fill="${sk}"/><path d="M108 330h100v60H108z" fill="#2F5FC4"/>${th ? `<path d="M98 262L36 186" stroke="${sk}" stroke-width="32" stroke-linecap="round"/>` : ""}${fin}<path d="M88 196q0-22 22-22h92q22 0 22 22v62q0 52-56 54h-26q-54-4-54-54z" fill="${sk}"/>${th ? "" : `<path d="M92 252q36-26 78-14" stroke="${sk}" stroke-width="32" stroke-linecap="round" fill="none"/><path d="M94 270q36-24 80-12" stroke="${sh}" stroke-width="3" fill="none"/>`}
  ${jo.map((p, i) => (i % 3 ? `<path d="M${jo[i - 1]}L${p}" stroke="#fff" stroke-width="3"/>` : "")).join("")}${jo.map(p => `<circle cx="${p[0]}" cy="${p[1]}" r="6.500" fill="#fff" stroke="#D4152F" stroke-width="3"/>`).join("")}</svg>`;
}
