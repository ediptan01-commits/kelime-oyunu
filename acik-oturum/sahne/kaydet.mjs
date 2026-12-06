// 3D sahneyi kare kare çizip ffmpeg'e aktarır.
// Kullanım:
//   node kaydet.mjs zaman.json cikti.mp4 [--parca i/n]     → videonun i. parçasını (n parçadan) kaydeder
//   node kaydet.mjs zaman.json onizleme --anlar 5,20,40   → verilen saniyelerden PNG kareler
import { spawn } from 'node:child_process';
import { readFileSync, existsSync } from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { createRequire } from 'node:module';

const require = createRequire(import.meta.url);
let chromium;
try { ({ chromium } = require('playwright')); } catch { ({ chromium } = await import('playwright')); }

const KOK = path.dirname(fileURLToPath(import.meta.url));
const [zamanYolu, cikti, ...secenek] = process.argv.slice(2);
const ZAMAN = JSON.parse(readFileSync(zamanYolu, 'utf8'));
const opt = (ad) => { const i = secenek.indexOf(ad); return i >= 0 ? secenek[i + 1] : undefined; };

const TUR = { '.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.json': 'application/json' };
const sunucu = http.createServer((ist, cev) => {
  const yol = path.join(KOK, decodeURIComponent(new URL(ist.url, 'http://x').pathname));
  if (!yol.startsWith(KOK) || !existsSync(yol)) { cev.writeHead(404); return cev.end(); }
  cev.writeHead(200, { 'Content-Type': TUR[path.extname(yol)] || 'application/octet-stream' });
  cev.end(readFileSync(yol));
});
await new Promise((r) => sunucu.listen(0, '127.0.0.1', r));
const port = sunucu.address().port;

const tarayici = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const sayfa = await tarayici.newPage({ viewport: { width: ZAMAN.genislik, height: ZAMAN.yukseklik }, deviceScaleFactor: 1 });
sayfa.on('pageerror', (h) => { console.error('Sayfa hatası:', h.message); process.exit(1); });
await sayfa.addInitScript((z) => { window.ZAMAN = z; }, ZAMAN);
await sayfa.goto(`http://127.0.0.1:${port}/index.html`);
await sayfa.waitForFunction(() => window.hazir === true, null, { timeout: 120000 });

if (cikti === 'onizleme') {
  for (const s of (opt('--anlar') || '5').split(',').map(Number)) {
    await sayfa.evaluate((t) => window.ciz(t), s);
    const dosya = path.join(path.dirname(zamanYolu), `onizleme_${s}.png`);
    await sayfa.screenshot({ path: dosya });
    console.log(dosya);
  }
} else {
  const toplamKare = Math.ceil(ZAMAN.sure * ZAMAN.fps);
  const [i, n] = (opt('--parca') || '0/1').split('/').map(Number);
  const bas = Math.floor((toplamKare * i) / n), son = Math.floor((toplamKare * (i + 1)) / n);
  const ff = spawn('ffmpeg', ['-y', '-hide_banner', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(ZAMAN.fps),
    '-c:v', 'mjpeg', '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-pix_fmt', 'yuv420p',
    '-r', String(ZAMAN.fps), cikti], { stdio: ['pipe', 'inherit', 'inherit'] });
  // Önceki karelerin durumu (altyazı vb.) kare zamanından hesaplandığı için parçalar bağımsız çizilebilir.
  const baslangic = Date.now();
  for (let k = bas; k < son; k++) {
    await sayfa.evaluate((t) => window.ciz(t), k / ZAMAN.fps);
    const kare = await sayfa.screenshot({ type: 'jpeg', quality: 93 });
    if (!ff.stdin.write(kare)) await new Promise((r) => ff.stdin.once('drain', r));
    if ((k - bas) % 150 === 0) {
      const gecen = (Date.now() - baslangic) / 1000, oran = (k - bas + 1) / (son - bas);
      console.log(`  parça ${i + 1}/${n}: %${Math.round(oran * 100)} (kalan ~${Math.round(gecen / oran - gecen)} sn)`);
    }
  }
  ff.stdin.end();
  await new Promise((r, h) => ff.on('close', (c) => (c === 0 ? r() : h(new Error(`ffmpeg ${c}`)))));
}
await tarayici.close();
sunucu.close();
