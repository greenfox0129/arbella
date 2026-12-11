// 연금공방 작업대 그림(SVG) 만들기. 프로젝트 폴더에서: node tools/workshop_art.js asset/workshop
const fs = require('fs');
const path = require('path');
const out = process.argv[2];
fs.mkdirSync(out, { recursive: true });

const O = '#3b2a20';          // 외곽선
const SW = 4;                 // 외곽선 굵기
const st = (w = SW) => `stroke="${O}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"`;
function svg(name, w, h, body) {
  fs.writeFileSync(path.join(out, name + '.svg'),
    `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">\n${body}\n</svg>\n`);
}

// ---------------- 배경 ----------------
{
  let b = '';
  b += `<rect width="1280" height="720" fill="#4e3a2c"/>`;
  for (let x = 0; x < 1280; x += 74) b += `<line x1="${x}" y1="0" x2="${x}" y2="430" stroke="#3f2e23" stroke-width="3"/>`;
  b += `<circle cx="140" cy="260" r="6" fill="#3f2e23"/><circle cx="610" cy="90" r="5" fill="#3f2e23"/><circle cx="1010" cy="380" r="6" fill="#3f2e23"/>`;
  // 위 들보
  b += `<rect x="-5" y="-5" width="1290" height="62" fill="#34261d" ${st()}/>`;
  const wall = b;  // 여기까지 벽(나무 판자·들보). NAI 벽 그림을 쓸 때는 빼고 그림
  b = '';
  // 선반 두 줄
  for (const y of [200, 345]) {
    b += `<rect x="18" y="${y}" width="800" height="16" rx="3" fill="#9a6b45" ${st()}/>`;
    b += `<rect x="22" y="${y + 12}" width="792" height="4" fill="#7a5235"/>`;
  }
  // 도구 걸이
  b += `<rect x="846" y="78" width="414" height="292" rx="6" fill="#6b4c35" ${st()}/>`;
  for (let y = 98; y < 360; y += 26) for (let x = 866; x < 1250; x += 26) b += `<circle cx="${x}" cy="${y}" r="3" fill="#523a29"/>`;
  // 작업대
  b += `<rect x="-5" y="400" width="1290" height="250" fill="#a87a4f" ${st()}/>`;
  for (const y of [455, 515, 580]) b += `<line x1="0" y1="${y}" x2="1280" y2="${y}" stroke="#95683f" stroke-width="3"/>`;
  b += `<rect x="-5" y="650" width="1290" height="75" fill="#7d5434" ${st()}/>`;
  for (const x of [210, 560, 905, 1180]) b += `<line x1="${x}" y1="650" x2="${x}" y2="720" stroke="#6a452a" stroke-width="3"/>`;
  // 화덕 (가마솥 자리)
  b += `<path d="M450 700 L450 560 Q580 520 710 560 L710 700 Z" fill="#8d8a86" ${st()}/>`;
  for (const [x, y] of [[470, 580], [540, 565], [620, 565], [680, 585], [470, 640], [690, 645]]) b += `<rect x="${x - 18}" y="${y - 12}" width="36" height="24" rx="5" fill="#a3a09b" ${st(3)}/>`;
  b += `<path d="M515 700 L515 640 Q580 600 645 640 L645 700 Z" fill="#241a14" ${st()}/>`;
  // 장작
  b += `<rect x="525" y="672" width="110" height="18" rx="9" fill="#8a5a36" ${st(3)}/>`;
  b += `<rect x="540" y="656" width="80" height="16" rx="8" fill="#9b6a42" ${st(3)}/>`;
  svg('bench_bg', 1280, 720, wall + b);
  svg('bench_fg', 1280, 720, b);  // 벽 없이 선반·걸이·작업대·화덕만 (asset/backgrounds/workshop_wall.png 위에 얹음)
}

// ---------------- 도구·그릇 ----------------
svg('mortar', 170, 116, `
<path d="M10 34 Q14 104 85 106 Q156 104 160 34 Z" fill="#a39d92" ${st()}/>
<path d="M40 104 L44 112 L126 112 L130 104" fill="#8b857b" ${st()}/>
<ellipse cx="85" cy="34" rx="76" ry="22" fill="#b8b2a6" ${st()}/>
<ellipse cx="85" cy="36" rx="62" ry="15" fill="#5b554d"/>
<path d="M30 60 Q40 88 70 96" fill="none" stroke="#c4beb2" stroke-width="5" stroke-linecap="round"/>`);

svg('pestle', 44, 160, `
<rect x="15" y="6" width="14" height="110" rx="7" fill="#c99d68" ${st()}/>
<path d="M8 112 Q6 152 22 154 Q38 152 36 112 Z" fill="#b6b0a4" ${st()}/>
<line x1="19" y1="16" x2="19" y2="100" stroke="#ddb985" stroke-width="3"/>`);

svg('cauldron', 250, 200, `
<path d="M50 186 l-10 12 M200 186 l10 12" ${st(8)}/>
<path d="M18 52 Q8 186 125 188 Q242 186 232 52 Z" fill="#45434b" ${st()}/>
<path d="M44 90 Q48 150 100 168" fill="none" stroke="#5f5d66" stroke-width="8" stroke-linecap="round"/>
<path d="M14 62 q-14 4 -8 22 M236 62 q14 4 8 22" fill="none" ${st(6)}/>
<ellipse cx="125" cy="50" rx="114" ry="32" fill="#57555e" ${st()}/>
<ellipse cx="125" cy="52" rx="98" ry="24" fill="#1d1b20"/>`);

svg('still', 230, 300, `
<path d="M128 70 Q190 64 206 120 L206 210" fill="none" ${st(14)}/>
<path d="M128 70 Q190 64 206 120 L206 210" fill="none" stroke="#c98048" stroke-width="7" stroke-linecap="round"/>
<path d="M199 212 L213 212 L213 234 Q230 244 228 266 Q226 292 206 292 Q186 292 184 266 Q182 244 199 234 Z" fill="#cfe6ee" fill-opacity="0.55" ${st()}/>
<path d="M30 168 Q24 112 86 108 Q148 112 142 168 Q150 238 86 240 Q22 238 30 168 Z" fill="#cfe6ee" fill-opacity="0.45" ${st()}/>
<path d="M64 108 L64 74 Q64 44 86 40 Q108 44 108 74 L108 108 Z" fill="#c98048" ${st()}/>
<ellipse cx="86" cy="40" rx="30" ry="12" fill="#d99460" ${st()}/>
<path d="M44 150 Q46 128 64 122" fill="none" stroke="#ffffff" stroke-opacity="0.7" stroke-width="6" stroke-linecap="round"/>
`);

// 증류기 버너 (누르면 불): 놋쇠 등잔과 오른쪽의 큼직한 손잡이
svg('burner', 176, 72, `
<path d="M136 48 L154 48" ${st(8)}/>
<circle cx="158" cy="48" r="13" fill="#d99460" ${st()}/>
<path d="M151 48 L165 48 M158 41 L158 55" stroke="#8f5534" stroke-width="3" stroke-linecap="round"/>
<path d="M12 68 L140 68 L130 34 Q76 16 22 34 Z" fill="#c9973a" ${st()}/>
<path d="M18 56 L134 56" stroke="#a37a3a" stroke-width="5"/>
<path d="M30 40 Q50 30 70 28" fill="none" stroke="#f2d080" stroke-width="5" stroke-linecap="round"/>
<rect x="64" y="10" width="24" height="18" rx="4" fill="#8a6a3a" ${st()}/>
<path d="M76 2 L76 10" ${st(5)}/>`);

svg('jar', 140, 150, `
<path d="M28 30 Q4 60 14 110 Q24 146 70 146 Q116 146 126 110 Q136 60 112 30 Z" fill="#b9744a" ${st()}/>
<path d="M18 80 Q70 92 122 80" fill="none" stroke="#8f5534" stroke-width="7"/>
<path d="M30 54 Q22 84 30 110" fill="none" stroke="#d09068" stroke-width="6" stroke-linecap="round"/>
<ellipse cx="70" cy="30" rx="46" ry="14" fill="#c98656" ${st()}/>
<ellipse cx="70" cy="31" rx="36" ry="9" fill="#2a1d15"/>`);

svg('jar_lid', 110, 46, `
<path d="M6 34 Q55 4 104 34 Z" fill="#a9653e" ${st()}/>
<ellipse cx="55" cy="34" rx="50" ry="8" fill="#b9744a" ${st()}/>
<circle cx="55" cy="14" r="9" fill="#c98656" ${st()}/>`);

svg('brazier', 180, 110, `
<path d="M36 70 L22 106 M144 70 L158 106 M90 76 L90 106" ${st(8)}/>
<path d="M8 30 Q16 82 90 84 Q164 82 172 30 Z" fill="#4b464a" ${st()}/>
<ellipse cx="90" cy="30" rx="82" ry="16" fill="#5d585c" ${st()}/>
<ellipse cx="90" cy="31" rx="70" ry="10" fill="#3a2620"/>
<circle cx="64" cy="31" r="6" fill="#e0794f"/><circle cx="96" cy="29" r="7" fill="#f0a040"/><circle cx="120" cy="32" r="5" fill="#e0794f"/>`);

svg('pan', 200, 56, `
<rect x="120" y="22" width="78" height="12" rx="6" fill="#8a5a36" ${st()}/>
<path d="M6 18 L10 42 Q60 54 110 42 L124 18 Z" fill="#3d3a3e" ${st()}/>
<ellipse cx="65" cy="18" rx="60" ry="10" fill="#57535a" ${st()}/>`);

svg('spatula', 44, 160, `
<rect x="16" y="6" width="12" height="100" rx="6" fill="#c99d68" ${st()}/>
<path d="M8 100 Q22 92 36 100 L34 150 Q22 158 10 150 Z" fill="#d7ae78" ${st()}/>
<line x1="22" y1="112" x2="22" y2="142" stroke="#b98d58" stroke-width="3"/>`);

svg('cloth', 100, 76, `
<path d="M8 20 Q30 8 52 16 Q74 6 92 18 L88 64 Q66 72 48 64 Q28 74 10 64 Z" fill="#e6dcc2" ${st()}/>
<path d="M22 22 L20 62 M38 18 L36 66 M60 16 L62 64 M76 16 L76 66 M12 34 Q50 26 90 34 M12 50 Q50 44 90 50" fill="none" stroke="#c4b796" stroke-width="2"/>`);

svg('flask', 60, 96, `
<path d="M22 8 L38 8 L38 34 Q56 46 54 66 Q52 90 30 90 Q8 90 6 66 Q4 46 22 34 Z" fill="#d8ecf2" fill-opacity="0.6" ${st()}/>
<rect x="20" y="2" width="20" height="12" rx="3" fill="#b98d58" ${st(3)}/>
<path d="M14 58 Q14 48 22 44" fill="none" stroke="#ffffff" stroke-width="4" stroke-linecap="round"/>`);
// 물약이 담긴 병 (흰 액체를 코드가 물약 색으로 칠함)
svg('flask_liquid', 60, 96, `<path d="M9 60 Q30 54 51 60 Q52 88 30 88 Q8 88 9 60 Z" fill="#ffffff"/>`);

svg('basin', 160, 70, `
<path d="M8 18 L20 62 L140 62 L152 18 Z" fill="#9b6a42" ${st()}/>
<path d="M14 40 L146 40" stroke="#7a5235" stroke-width="5"/>
<ellipse cx="80" cy="18" rx="72" ry="12" fill="#8fc6e8" ${st()}/>
<path d="M50 16 q8 -4 16 0 M92 20 q8 -4 16 0" fill="none" stroke="#ffffff" stroke-width="3" stroke-linecap="round"/>`);

svg('book', 140, 92, `
<path d="M10 22 L118 8 L132 66 L22 84 Z" fill="#7a3b2e" ${st()}/>
<path d="M22 84 L24 90 L134 72 L132 66" fill="#efe2c0" ${st(3)}/>
<path d="M30 30 L106 20 L114 58 L38 70 Z" fill="none" stroke="#c9963f" stroke-width="3"/>
<circle cx="72" cy="45" r="9" fill="#c9963f"/>`);

svg('bucket', 120, 120, `
<path d="M14 30 Q60 -14 106 30" fill="none" ${st(5)}/>
<path d="M12 34 L24 114 L96 114 L108 34 Z" fill="#8a5a36" ${st()}/>
<path d="M14 54 L106 54 M20 94 L100 94" stroke="#5e5e64" stroke-width="7"/>
<ellipse cx="60" cy="34" rx="48" ry="12" fill="#9b6a42" ${st()}/>
<ellipse cx="60" cy="35" rx="40" ry="8" fill="#3a2a20"/>`);

svg('fire', 80, 90, `
<path d="M40 86 Q6 84 10 54 Q14 34 28 22 Q26 40 38 44 Q34 20 50 4 Q52 28 64 38 Q78 54 70 74 Q62 86 40 86 Z" fill="#f08a3a" ${st(3)}/>
<path d="M40 80 Q24 78 26 62 Q28 50 38 44 Q40 56 50 58 Q58 66 54 74 Q50 80 40 80 Z" fill="#ffd25a"/>`);

// 빻는 중 조각, 빻은 가루 (흰색으로 그리고 코드가 재료 색을 입힘)
svg('crushed', 64, 40, `
<path d="M8 30 l10 -10 l8 8 z M24 34 l12 -14 l10 12 z M40 30 l10 -12 l8 10 z M16 22 l8 -8 l6 6 z M34 18 l8 -8 l7 9 z" fill="#ffffff" stroke="#8a8a8a" stroke-width="2" stroke-linejoin="round"/>`);
svg('powder', 64, 40, `
<path d="M4 36 Q14 10 32 8 Q50 10 60 36 Z" fill="#ffffff" stroke="#8a8a8a" stroke-width="2.5" stroke-linejoin="round"/>
<circle cx="22" cy="24" r="2" fill="#bdbdbd"/><circle cx="38" cy="18" r="2" fill="#bdbdbd"/><circle cx="44" cy="28" r="2" fill="#bdbdbd"/>`);

// ---------------- 재료 (64×64) ----------------
const ING = {};
function leafSprig(c, dark) {
  return `<path d="M32 60 Q30 36 34 8" fill="none" ${st(4)}/>
<path d="M32 60 Q30 36 34 8" fill="none" stroke="${dark}" stroke-width="2"/>
<path d="M33 44 Q14 44 8 30 Q24 26 33 40 Z" fill="${c}" ${st(3)}/>
<path d="M33 34 Q52 34 58 20 Q42 16 33 30 Z" fill="${c}" ${st(3)}/>
<path d="M33 24 Q18 22 16 8 Q30 8 34 20 Z" fill="${c}" ${st(3)}/>
<path d="M34 14 Q44 6 50 2 Q46 14 35 18 Z" fill="${c}" ${st(3)}/>`;
}
function mushroom(cap, stem, dots) {
  return `<path d="M24 34 L22 58 Q32 62 42 58 L40 34 Z" fill="${stem}" ${st(3)}/>
<path d="M4 36 Q6 8 32 6 Q58 8 60 36 Q32 42 4 36 Z" fill="${cap}" ${st(3)}/>
${dots ? `<circle cx="20" cy="22" r="4" fill="${dots}"/><circle cx="40" cy="16" r="3" fill="${dots}"/><circle cx="46" cy="28" r="3" fill="${dots}"/>` : ''}`;
}
function moss(c, light) {
  return `<path d="M4 56 Q2 40 14 38 Q14 24 28 26 Q34 14 46 22 Q60 24 58 40 Q64 50 58 58 Z" fill="${c}" ${st(3)}/>
<circle cx="20" cy="42" r="4" fill="${light}"/><circle cx="34" cy="34" r="5" fill="${light}"/><circle cx="48" cy="44" r="4" fill="${light}"/><circle cx="28" cy="50" r="3" fill="${light}"/>`;
}
ING.moonherb = leafSprig('#9fd8c9', '#5a8a7e');
ING.eyebright = leafSprig('#cde89a', '#7a9a50') + `<circle cx="34" cy="8" r="5" fill="#ffffff" ${st(2)}/>`;
ING.frostmint = leafSprig('#bfe8d8', '#6aa08a') + `<path d="M12 50 l4 4 m0 -4 l-4 4 M50 46 l4 4 m0 -4 l-4 4" stroke="#ffffff" stroke-width="2"/>`;
ING.wormwood = `<path d="M32 60 L32 8" ${st(4)}/>` + [14, 24, 34, 44].map((y, i) =>
  `<path d="M32 ${y} Q${i % 2 ? 54 : 10} ${y - 2} ${i % 2 ? 58 : 6} ${y - 12} Q${i % 2 ? 44 : 20} ${y - 12} 32 ${y - 4} Z" fill="#7f9a6a" ${st(3)}/>`).join('');
ING.lionmane = `<path d="M32 62 L32 30" ${st(4)}/>` + [-30, -15, 0, 15, 30].map(a =>
  `<path d="M32 40 Q${32 + a * 0.6} 20 ${32 + a} 4" fill="none" ${st(7)}/><path d="M32 40 Q${32 + a * 0.6} 20 ${32 + a} 4" fill="none" stroke="#d9a441" stroke-width="3"/>`).join('');
ING.lavender = `<path d="M32 62 L32 20" ${st(4)}/><path d="M32 62 L32 20" stroke="#7a9a6a" stroke-width="2"/>` +
  [8, 16, 24, 32, 40].map((y, i) => `<ellipse cx="${32 + (i % 2 ? 5 : -5)}" cy="${y}" rx="6" ry="5" fill="#a98fd8" ${st(3)}/>`).join('');
ING.frostcap = mushroom('#c9d4f2', '#eef1fa', '#ffffff');
ING.tinder = `<path d="M6 52 Q4 20 34 12 Q60 8 60 24 Q46 26 44 52 Z" fill="#9a6a4a" ${st(3)}/>
<path d="M14 44 Q16 26 36 20 M24 50 Q26 36 44 28" fill="none" stroke="#7a4a2e" stroke-width="3"/>`;
ING.ashroot = `<path d="M30 4 Q22 20 28 32 Q18 40 8 56 M28 32 Q36 44 32 60 M30 34 Q46 38 56 52" fill="none" ${st(10)}/>
<path d="M30 4 Q22 20 28 32 Q18 40 8 56 M28 32 Q36 44 32 60 M30 34 Q46 38 56 52" fill="none" stroke="#8c7f73" stroke-width="5" stroke-linecap="round"/>`;
ING.willowbark = `<path d="M10 10 Q30 4 54 12 L50 56 Q28 62 8 54 Z" fill="#a08060" ${st(3)}/>
<path d="M18 14 L16 54 M28 10 L28 58 M40 10 L38 58" fill="none" stroke="#7a5c40" stroke-width="3"/>`;
ING.dawnbloom = `<path d="M32 62 L32 40" ${st(4)}/>` + [0, 72, 144, 216, 288].map(a =>
  `<ellipse cx="32" cy="14" rx="9" ry="13" fill="#f5d27a" transform="rotate(${a} 32 28)" ${st(3)}/>`).join('') + `<circle cx="32" cy="28" r="7" fill="#e89a3a" ${st(3)}/>`;
ING.soapwort = `<path d="M32 62 L32 30 M32 40 L18 26 M32 40 L46 26" fill="none" ${st(4)}/>` + [[32, 18], [16, 22], [48, 22]].map(([x, y]) =>
  [0, 90, 180, 270].map(a => `<circle cx="${x}" cy="${y - 6}" r="5" fill="#e6d8f0" transform="rotate(${a} ${x} ${y})" ${st(2)}/>`).join('') + `<circle cx="${x}" cy="${y}" r="3" fill="#c99ad8"/>`).join('');
ING.salamander = [[20, 22], [40, 18], [30, 40], [48, 42], [14, 46]].map(([x, y]) =>
  `<path d="M${x} ${y - 12} L${x + 11} ${y} L${x} ${y + 12} L${x - 11} ${y} Z" fill="#e0794f" ${st(3)}/><path d="M${x} ${y - 6} L${x} ${y + 6}" stroke="#f5b07a" stroke-width="2"/>`).join('');
ING.spring = `<path d="M24 6 L40 6 L40 18 Q54 26 54 42 Q54 60 32 60 Q10 60 10 42 Q10 26 24 18 Z" fill="#d8ecf2" fill-opacity="0.7" ${st(3)}/>
<path d="M13 40 Q32 34 51 40 Q52 58 32 58 Q12 58 13 40 Z" fill="#8ab6e8"/>
<rect x="22" y="2" width="20" height="8" rx="2" fill="#b98d58" ${st(2)}/>`;
ING.honey = `<path d="M12 22 Q6 42 14 56 Q32 64 50 56 Q58 42 52 22 Z" fill="#c98656" ${st(3)}/>
<rect x="10" y="14" width="44" height="10" rx="4" fill="#e8b84a" ${st(3)}/>
<path d="M22 24 Q20 34 24 36 Q28 34 26 24" fill="#e8b84a" ${st(2)}/>
<rect x="18" y="34" width="28" height="14" rx="2" fill="#efe2c0" ${st(2)}/>`;
ING.forgetmoss = moss('#7f9a8c', '#a8bdb2');
ING.glowmoss = moss('#7fce78', '#d8ffb0') + `<circle cx="34" cy="34" r="9" fill="#d8ffb0" fill-opacity="0.35"/>`;
ING.barley = `<path d="M32 62 Q30 40 34 6" fill="none" ${st(3)}/>` + [12, 20, 28, 36].map(y =>
  `<ellipse cx="27" cy="${y}" rx="5" ry="7" fill="#d8c08a" transform="rotate(-25 27 ${y})" ${st(2.5)}/><ellipse cx="39" cy="${y + 3}" rx="5" ry="7" fill="#d8c08a" transform="rotate(25 39 ${y + 3})" ${st(2.5)}/>`).join('');
ING.rowan = `<path d="M32 4 L32 22 M32 22 L18 34 M32 22 L46 32" fill="none" ${st(3)}/>` + [[20, 40], [30, 46], [42, 40], [26, 32], [38, 32], [34, 54], [48, 48], [16, 50]].map(([x, y]) =>
  `<circle cx="${x}" cy="${y}" r="7" fill="#d0503a" ${st(2.5)}/><circle cx="${x - 2}" cy="${y - 2}" r="2" fill="#f0907a"/>`).join('');
ING.pineresin = `<path d="M12 40 L20 14 L42 8 L56 26 L50 52 L24 58 Z" fill="#c9973a" fill-opacity="0.9" ${st(3)}/>
<path d="M22 20 L28 34 M40 16 L44 30 L36 46" fill="none" stroke="#f2d080" stroke-width="3" stroke-linecap="round"/>`;
for (const id in ING) svg('ing_' + id, 64, 64, ING[id]);
console.log('done', Object.keys(ING).length);
