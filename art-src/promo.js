// Website presentation assets from the 3D renders: home-screen icons and the 1200x630 share image.
// usage: node promo.js   (after render.sh; writes the icons and og.png into the site folder above, previews into out/)
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const SITE = path.join(__dirname, '..'), PREV = path.join(__dirname, 'out');
const uri = f => 'data:image/png;base64,' + fs.readFileSync(f).toString('base64');
const BUST = uri(path.join(__dirname, 'out/sprites/bust-0.png'));
const OGBG = uri(path.join(__dirname, 'out/og-bg.png'));
const FONT = '<link href="https://fonts.googleapis.com/css2?family=Nunito:wght@800;900&family=Chiron+GoRound+TC:wght@700..900&display=block" rel="stylesheet">';

// the otter bust over a sky gradient with a soft sun; `ot` is the otter's size out of 512
const icon = (size, round, ot) => `<div style="position:relative;width:${size}px;height:${size}px;overflow:hidden;border-radius:${round ? Math.round(size * .22) : 0}px;
background:radial-gradient(circle at 80% 20%,rgba(255,240,166,.55) 0,rgba(255,240,166,0) 34%),linear-gradient(#0b6f7a,#45bfc6 64%,#bdece6)">
<div style="position:absolute;right:${size * .12}px;top:${size * .1}px;width:${size * .17}px;height:${size * .17}px;border-radius:50%;background:#ffd64f;box-shadow:0 0 ${size * .08}px ${size * .03}px rgba(255,214,79,.45)"></div>
<img src="${BUST}" style="position:absolute;left:50%;bottom:0;width:${size * ot / 512}px;height:${size * ot / 512}px;margin-left:${-size * ot / 1024}px"></div>`;

(async () => {
  const b = await chromium.launch();
  const p = await b.newPage();
  for (const [name, size, round, ot, dir] of [['icon-512.png', 512, 1, 470, SITE], ['icon-192.png', 192, 1, 470, SITE], ['icon-180.png', 180, 0, 470, SITE], ['icon-maskable-512.png', 512, 0, 380, SITE], ['icon-preview.png', 512, 1, 470, PREV]]) {
    await p.setViewportSize({ width: size, height: size });
    await p.setContent(`<html><body style="margin:0;background:transparent">${icon(size, round, ot)}</body></html>`);
    await p.waitForTimeout(150);
    await p.screenshot({ path: dir + '/' + name, omitBackground: true });
  }
  await p.setViewportSize({ width: 1200, height: 630 });
  await p.setContent(`<!DOCTYPE html><html lang="zh-Hant"><head>${FONT}<style>
  *{margin:0;box-sizing:border-box}
  body{width:1200px;height:630px;overflow:hidden;background:#0b6f7a;font-family:"Nunito","Chiron GoRound TC",sans-serif;color:#fff}
  .og{position:relative;height:630px;background:url(${OGBG}) center/cover no-repeat}
  .t{position:absolute;left:0;right:0;top:40px;text-align:center}
  h1{font-size:100px;line-height:1;font-weight:900;letter-spacing:.04em;text-shadow:0 4px 18px rgba(0,40,46,.35)}
  p{margin-top:16px;font-size:36px;font-weight:800;opacity:.96;text-shadow:0 2px 10px rgba(0,40,46,.3)}
  .tags{display:flex;justify-content:center;gap:14px;margin-top:20px}
  .tags span{padding:7px 22px;border-radius:99px;background:rgba(255,255,255,.18);box-shadow:inset 0 0 0 2px rgba(255,255,255,.3);font-size:25px;font-weight:900}
  </style></head><body><div class="og"><div class="t"><h1>英文小島</h1><p>每天 5 分鐘，跟小水獺把英文練起來</p><div class="tags"><span>免費</span><span>不用下載</span><span>不用註冊</span></div></div></div></body></html>`);
  await p.evaluate(() => document.fonts.ready);
  await p.waitForTimeout(600);
  await p.screenshot({ path: SITE + '/og.png' });
  await p.screenshot({ path: PREV + '/og-preview.png' });
  await b.close();
  console.log('ok');
})();
