// Records the gameplay clips of the promo video from the web build.
// usage: node record.js URL OUT_DIR
// Every scene runs in a fresh page with the sample player of the store
// screenshots. Frames come from the Chrome screencast (780x1688 JPEG) and
// OUT_DIR/<scene>/frames.json lists each frame with its time in seconds, and
// the taps and found words, so make_video.py can add their sounds.
const { chromium } = require('playwright');
const fs = require('fs');

const day = d => d.toISOString().slice(0, 10);
const today = new Date();
const yesterday = new Date(Date.now() - 864e5);
const stars = {};
for (let i = 0; i < 471; i++) stars[i] = i % 7 === 3 ? 2 : 3;
const state = {
  coins: 1250, score: 21000, unlocked: 471, stars,
  puzzles: { L471: { s: ['YENİ', 'NET', 'NİYE'], b: [], r: [], h: 0 } },
  sound: false, haptics: false, tutorial: true, words: 2930, bonus: 342, jar: 7, perfect: 380, hints: 40,
  streak: 6, bestStreak: 9, dailyDone: 14, lastDaily: day(yesterday), postcards: [...Array(29).keys()],
  questDay: day(today), questCounts: { levels: 4, words: 18 }, questsClaimed: [], questChest: false,
  loginDay: day(today), loginStep: 4, spinDay: '', freeHints: 1, bestCombo: 6, timeBest: 34,
  quizAnswered: [...Array(20).keys()], quizCorrect: 17, rewardedLevel: 12,
  themes: ['klasik', 'gece', 'lale'], theme: 'klasik', intro: true, reminders: true, reminderAsked: true,
};

const sleep = ms => new Promise(r => setTimeout(r, ms));
let events = [], start = 0;
const mark = name => events.push([name, +(Date.now() / 1000 - start).toFixed(3)]);
async function tap(page, x, y) {
  mark('tap');
  await page.mouse.click(x, y);
}

// Positions of the wheel letters, read from Flutter's accessibility tree.
async function wheelLetters(page) {
  return page.evaluate(() => {
    const out = {};
    for (const e of document.querySelectorAll('flt-semantics')) {
      const label = (e.getAttribute('aria-label') || e.textContent || '').trim();
      const r = e.getBoundingClientRect();
      const y = r.y + r.height / 2;
      if (label.length === 1 && y > 560) out[label] = [r.x + r.width / 2, y];
    }
    return out;
  });
}

// Drags a finger through the letters of `word` at a readable pace.
async function drag(page, word) {
  const at = await wheelLetters(page);
  const letters = [...word];
  const [x0, y0] = at[letters[0]];
  await page.mouse.move(x0, y0);
  await page.mouse.down();
  await sleep(180);
  for (const ch of letters.slice(1)) {
    const [x, y] = at[ch];
    await page.mouse.move(x, y, { steps: 9 });
    await sleep(170);
  }
  await page.mouse.up();
  mark('success');
  await sleep(1100);
}

// Each scene: what to do once the home screen is up, and how long it lasts.
const SCENES = {
  home: { run: async () => {}, hold: 3200 },
  game: {
    run: async page => {
      await tap(page, 195, 518);
      await sleep(2200);
      await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
      await sleep(900);
      for (const w of ['ZEYTİN', 'NİYET', 'YEN', 'TEN']) await drag(page, w);
      events[events.length - 1][0] = 'complete'; // the last word finishes the level
    },
    hold: 4200,
  },
  map: { run: async page => { await tap(page, 120, 800); }, hold: 3600 },
  album: {
    run: async page => {
      await tap(page, 195, 800);
      await sleep(1500);
      for (let i = 0; i < 12; i++) {
        await page.mouse.wheel(0, 45);
        await sleep(60);
      }
    },
    hold: 2200,
  },
  spin: {
    run: async page => {
      await tap(page, 195, 710);
      await sleep(1600);
      await tap(page, 195, 302); // the ÇEVİR button in the middle of the wheel
    },
    hold: 6500,
  },
};

(async () => {
  const [url, out] = process.argv.slice(2);
  const only = process.argv[4];
  const browser = await chromium.launch();
  for (const [name, scene] of Object.entries(SCENES)) {
    if (only && only !== name) continue;
    const dir = `${out}/${name}`;
    fs.mkdirSync(dir, { recursive: true });
    const page = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 });
    await page.addInitScript(s => localStorage.setItem('flutter.v2_state', JSON.stringify(s)), JSON.stringify(state));
    await page.goto(url, { waitUntil: 'networkidle' });
    await page.waitForTimeout(8000);
    const cdp = await page.context().newCDPSession(page);
    const frames = [];
    events = [];
    start = Date.now() / 1000;
    cdp.on('Page.screencastFrame', async f => {
      const t = Math.max(0, f.metadata.timestamp - start);
      const file = `${String(frames.length).padStart(5, '0')}.jpg`;
      fs.writeFileSync(`${dir}/${file}`, Buffer.from(f.data, 'base64'));
      frames.push([file, +t.toFixed(3)]);
      await cdp.send('Page.screencastFrameAck', { sessionId: f.sessionId }).catch(() => {});
    });
    await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 92, everyNthFrame: 1 });
    await sleep(600);
    await scene.run(page);
    await sleep(scene.hold);
    await cdp.send('Page.stopScreencast');
    const length = Date.now() / 1000 - start;
    fs.writeFileSync(`${dir}/frames.json`, JSON.stringify({ length, frames, events }));
    console.log('recorded', name, frames.length, 'frames,', length.toFixed(1), 's');
    await page.close();
  }
  await browser.close();
})();
