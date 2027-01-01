// Uygulama simgelerini ve açılış görsellerini üretir. Çalıştırma: cd app && node arac/simge.js
// Playwright ve Chromium gerekir. Çizim: docs/tasarim/kaynak/uret.py içindeki cat().
const fs = require('fs');
const yol = require('path');
const { chromium } = require('playwright');

const kok = yol.join(__dirname, '..');
const SARI = '#FFC928', SARI_KOYU = '#F5B400', MUREKKEP = '#1C2B5A', GOLGE = '#D9E6F2';

// Mırnav'ın büstü, 200 birimlik tuvalde. Gövde alta doğru uzar ki simgenin kenarında kesilsin.
const govde = `<path d="M24 330q0-190 76-194 76 4 76 194z" fill="#fff"/><path d="M128 142q50 34 48 188h-44q24-92-4-188z" fill="${GOLGE}"/>
<path d="M46 122q54 30 108 0l7 26q-61 30-122 0z" fill="#F2503B"/><path d="M122 150l26-8 12 50-27 7z" fill="#CF3A27"/>`;
const bas = `<path d="M36 70L38 14q2-8 10-4l34 24zM164 70l-2-56q-2-8-10-4l-34 24z" fill="#F08A2C"/><path d="M47 48l1-22 17 14zM153 48l-1-22-17 14z" fill="#FFB8A8"/>
<path d="M100 26c48 0 74 26 74 62 0 38-32 58-74 58s-74-20-74-58c0-36 26-62 74-62z" fill="#fff"/>
<path d="M146 38c18 12 28 29 28 50 0 38-32 58-74 58-10 0-20-1-28-3 62-2 92-46 74-105z" fill="${GOLGE}"/>
<path d="M82 27q-4 24-28 30-12 2-19-1 12-24 47-29zM118 27q4 24 28 30 12 2 19-1-12-24-47-29z" fill="#F08A2C"/>
<ellipse cx="68" cy="88" rx="15" ry="18" fill="#2A9FE8"/><ellipse cx="132" cy="88" rx="15" ry="18" fill="#F0A21C"/><ellipse cx="69" cy="89" rx="8" ry="13" fill="${MUREKKEP}"/><ellipse cx="131" cy="89" rx="8" ry="13" fill="${MUREKKEP}"/><circle cx="73" cy="82" r="5" fill="#fff"/><circle cx="135" cy="82" r="5" fill="#fff"/>
<ellipse cx="46" cy="112" rx="11" ry="7" fill="#FFB8A8"/><ellipse cx="154" cy="112" rx="11" ry="7" fill="#FFA997"/>
<path d="M93 105h14q2 1 0 3l-7 7-7-7q-2-2 0-3z" fill="#F2503B"/><path d="M84 117q16 8 32 0-2 21-16 21t-16-21z" fill="#8E2231"/><path d="M90 131q10-7 20 0-4 7-10 7t-10-7z" fill="#FF8C7C"/>`;

// Kedi, [b] kenarlı tuvalde [oran] genişliğinde; [y]: başın merkezinin yüksekliği
const kedi = (b, oran, y, govdeli = true) => {
  const s = (b * oran) / 148;
  return `<g transform="translate(${b / 2} ${b * y}) scale(${s}) translate(-100 -78)">${govdeli ? govde : ''}${bas}</g>`;
};
// Güneş ışınları: düz, tek ton koyu
const isin = (b) => {
  let d = '';
  for (let i = 0; i < 12; i++) {
    const a = (i * Math.PI) / 6, e = Math.PI / 13, R = b, m = b / 2, c = b * 0.53;
    d += `M${m} ${c}L${m + R * Math.cos(a - e / 2)} ${c + R * Math.sin(a - e / 2)}L${m + R * Math.cos(a + e / 2)} ${c + R * Math.sin(a + e / 2)}z`;
  }
  return `<path d="${d}" fill="${SARI_KOYU}" opacity=".5"/>`;
};
const zemin = (b, r = 0) => `<clipPath id="k"><rect width="${b}" height="${b}" rx="${r}"/></clipPath><g clip-path="url(#k)"><rect width="${b}" height="${b}" fill="${SARI}"/>${isin(b)}`;
const svg = (b, ic) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${b} ${b}" width="100%" height="100%">${ic}</svg>`;

const B = 1000;
const tam = svg(B, `${zemin(B)}${kedi(B, 0.76, 0.47)}</g>`);
const yuvarlak = svg(B, `${zemin(B, 220)}${kedi(B, 0.76, 0.47)}</g>`);
// Uyarlanan simge ve "maskable": yüz, ortadaki güvenli dairede kalır
const onPlan = svg(B, kedi(B, 0.5, 0.48));
const arkaPlan = svg(B, `${zemin(B)}</g>`);
const maske = svg(B, `${zemin(B)}${kedi(B, 0.6, 0.47)}</g>`);
const acilis = svg(B, kedi(B, 0.94, 0.5, false));
const acilis12 = svg(B, kedi(B, 0.5, 0.5, false));

const isler = [];
const ekle = (dosya, boy, cizim, saydam = false) => isler.push({ dosya: yol.join(kok, dosya), boy, cizim, saydam });

for (const [ad, k] of [['mdpi', 1], ['hdpi', 1.5], ['xhdpi', 2], ['xxhdpi', 3], ['xxxhdpi', 4]]) {
  const r = 'android/app/src/main/res';
  ekle(`${r}/mipmap-${ad}/ic_launcher.png`, 48 * k, yuvarlak, true);
  ekle(`${r}/mipmap-${ad}/ic_launcher_on.png`, 108 * k, onPlan, true);
  ekle(`${r}/mipmap-${ad}/ic_launcher_arka.png`, 108 * k, arkaPlan);
  ekle(`${r}/drawable-${ad}/acilis.png`, 144 * k, acilis, true);
  ekle(`${r}/drawable-${ad}/acilis_12.png`, 288 * k, acilis12, true);
}
const ios = 'ios/Runner/Assets.xcassets';
for (const g of JSON.parse(fs.readFileSync(yol.join(kok, ios, 'AppIcon.appiconset/Contents.json'))).images) {
  if (g.filename) ekle(`${ios}/AppIcon.appiconset/${g.filename}`, Math.round(parseFloat(g.size) * parseInt(g.scale)), tam);
}
for (const [ek, k] of [['', 1], ['@2x', 2], ['@3x', 3]]) ekle(`${ios}/LaunchImage.imageset/LaunchImage${ek}.png`, 160 * k, acilis, true);
ekle('web/favicon.png', 64, yuvarlak, true);
ekle('web/acilis.png', 320, acilis, true);
for (const b of [192, 512]) {
  ekle(`web/icons/Icon-${b}.png`, b, yuvarlak, true);
  ekle(`web/icons/Icon-maskable-${b}.png`, b, maske);
}

(async () => {
  const t = await chromium.launch();
  const s = await t.newPage();
  for (const i of isler) {
    fs.mkdirSync(yol.dirname(i.dosya), { recursive: true });
    await s.setViewportSize({ width: i.boy, height: i.boy });
    await s.setContent(`<style>*{margin:0}html,body{width:100%;height:100%;overflow:hidden;background:${i.saydam ? 'transparent' : SARI}}svg{display:block}</style>${i.cizim}`);
    // omitBackground yoksa Chromium alfasız (RGB) PNG yazar: App Store simgede alfa kabul etmez
    await s.screenshot({ path: i.dosya, omitBackground: i.saydam });
  }
  await t.close();
  console.log(`${isler.length} görsel yazıldı`);
})();
