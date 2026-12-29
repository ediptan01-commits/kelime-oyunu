// Kaynakları ve verileri tek HTML dosyasında birleştirir: node build.mjs
import { readFileSync as r, writeFileSync as w } from 'node:fs';
const d = new URL('.', import.meta.url), f = p => new URL(p, d), b = p => r(f('data/' + p)).toString('base64');
const js = ['10-core', '20-terrain', '30-city', '40-sky', '45-props', '47-flora', '48-places', '50-car', '55-street', '56-people', '57-signs', '60-env', '70-game', '75-dunya', '80-ui', '90-main'].map(n => r(f(`src/${n}.js`), 'utf8')).join('\n');
const blobs = { hin: 'hin.bin', hout: 'hout.bin', cin: 'cin.webp', ccity: 'ccity.webp', cout: 'cout.webp', mask: 'mask.webp', masko: 'masko.webp', foto: 'foto.webp', fotoh: 'fotoh.webp', fotonx: 'fotonx.webp', fotony: 'fotony.webp', fotor: 'fotor.webp', kul: 'kullanim.webp', tabela: 'tabela.bin', mahalle: 'mahalle.bin', agac: 'agac.bin', roads: 'roads.bin', bld: 'bld.bin', mosque: 'mosque.bin' };
const data = Object.entries(blobs).map(([k, v]) => `<script type="text/plain" id="d-${k}">${b(v)}</script>`).join('\n') + `\n<script type="application/json" id="d-aerial">${r(f('data/aerial.json'), 'utf8')}</script>`;
const font = [['a', 'U+20-7E,U+A0-FF,U+2013-2026'], ['b', 'U+11E-11F,U+130-131,U+15E-15F']].map(([k, u]) => `@font-face{font-family:Archivo;font-weight:100 900;font-stretch:62% 125%;font-display:block;src:url(data:font/woff2;base64,${b(`archivo-${k}.woff2`)}) format("woff2");unicode-range:${u}}`).join('\n');
const put = (s, k, v) => s.split(k).join(v);
let h = r(f('src/index.html'), 'utf8'); h = put(h, '/*FONTS*/', font); h = put(h, '<!--DATA-->', data); h = put(h, '/*THREE*/', r(f('data/three.iife.min.js'), 'utf8').replaceAll('</script', '<\\/script')); h = put(h, '/*GAME*/', js);
w(f('bursa-semalari.html'), h); console.log((h.length / 1048576).toFixed(2) + ' MB');
