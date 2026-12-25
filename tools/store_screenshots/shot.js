// Captures the screens for the Play Store listing from the web build.
// usage: node shot.js URL OUT_DIR
// A sample player (level 12, at Pamukkale) is written to local storage first,
// so every screen shows real progress. Taps use logical pixels of a 390x844
// phone; captures are 1170x2532.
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

const SHOTS = {
  home: [],
  game: [[195, 518]],
  map: [[120, 800], 2500],
  album: [[195, 800], 2500],
  daily: [[195, 610]],
  spin: [[195, 710]],
  time: [[310, 710]],
  quests: [[80, 710]],
};

(async () => {
  const [url, out] = process.argv.slice(2);
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch();
  for (const [name, steps] of Object.entries(SHOTS)) {
    const page = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3 });
    await page.addInitScript(s => localStorage.setItem('flutter.v2_state', JSON.stringify(s)), JSON.stringify(state));
    await page.goto(url, { waitUntil: 'networkidle' });
    await page.waitForTimeout(8000);
    for (const step of steps) {
      if (typeof step === 'number') await page.waitForTimeout(step);
      else { await page.mouse.click(...step); await page.waitForTimeout(2500); }
    }
    await page.screenshot({ path: `${out}/${name}.png` });
    await page.close();
    console.log('captured', name);
  }
  await browser.close();
})();
