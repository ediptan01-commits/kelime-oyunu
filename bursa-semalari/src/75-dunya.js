// ───────────────────────── Açık dünya: yürümek, araç değiştirmek, şehirdeki işler, kayıt ─────────────────────────
const Foc = () => Walk.on ? Walk : Drive; // dünyanın çevresinde kurulduğu kişi ya da araba
const wrap = a => Math.atan2(Math.sin(a), Math.cos(a));

// ── Yaya
const Walk = {
  on: false, foot: true, p: new V3(), hdg: 0, vf: 0, vx: 0, vz: 0, vy: 0, kmh: 0, f: new V3(0, 0, -1), road: 0, nr: null, ph: 0, w: 0, az: 0, el: .16, len: 3, fp: false, hurt: 0, kx: 0, kz: 0, wave: 0, safe: [0, 0], air: false, top: [.05, .13, .11], bot: [.03, .05, .11],
  get x() { return this.p.x; }, get z() { return this.p.z; },
  start(x, z, h) {
    this.on = true; this.p.set(x, 0, z); this.hdg = this.az = h; this.el = .16; this.vf = this.vx = this.vz = this.vy = this.kx = this.kz = this.hurt = this.w = this.wave = 0; this.air = false; this.solid(); this.p.y = Terrain.g(this.x, this.z); this.safe = [this.x, this.z]; this.look(); Cam.snap = true; Cam.yaw = Cam.pit = 0; document.body.classList.add('foot');
  },
  stop() { this.on = false; People.me = null; document.body.classList.remove('foot'); Input.unlock(); Cam.snap = true; Cam.yaw = Cam.pit = 0; },
  look() { this.f.set(Math.sin(this.hdg), 0, -Math.cos(this.hdg)); },
  box(a, r) { // araçla çakışma: dışarı itme yönü ve derinliği
    const dx = this.x - a.x, dz = this.z - a.z, R1 = a.l / 2 + r; if (dx * dx + dz * dz > R1 * R1 + 4 || Math.abs((a.y ?? this.p.y) - this.p.y) > 2.4) return null; const c = Math.cos(a.h), s = Math.sin(a.h), u = dx * c + dz * s, w = dx * s - dz * c, W = a.w / 2, L = a.l / 2, qu = clamp(u, -W, W), qw = clamp(w, -L, L); let nu = u - qu, nw = w - qw, d = Math.hypot(nu, nw), p; if (d > r) return null; if (d > 1e-4) { nu /= d; nw /= d; p = r - d; } else if (W - Math.abs(u) < L - Math.abs(w)) { nu = Math.sign(u) || 1; nw = 0; p = W - Math.abs(u) + r; } else { nu = 0; nw = Math.sign(w) || 1; p = L - Math.abs(w) + r; } return [nu * c + nw * s, nu * s - nw * c, p];
  },
  solid() {
    const P = this.p, y = this.p.y || Terrain.g(P.x, P.z); for (let k = 0; k < 2; k++) Buildings.hit(P.x, P.z, .32, (nx, nz, d, top) => { if (y > top - .3) return; P.x += nx * d; P.z += nz * d; });
    for (const a of Street.pk) { const h = this.box(a, .32); if (h) { P.x += h[0] * h[2]; P.z += h[1] * h[2]; } }
    for (const a of Street.act.values()) { const h = this.box(a, .34); if (!h) continue; P.x += h[0] * h[2]; P.z += h[1] * h[2]; const v = Math.abs(a.v); if (v > 2.2 && this.hurt <= 0) { this.hurt = 2.5; this.kx = h[0] * v * .55 + Math.sin(a.h) * v * .35; this.kz = h[1] * v * .55 - Math.cos(a.h) * v * .35; a.v = 0; a.hit = 2.2; Snd.thud(.7); Cam.shake = 3; UI.toast('Araba çarptı, yola çıkarken bak', 2.4); } }
    const post = (x, z, r) => { const dx = P.x - x, dz = P.z - z, d = Math.hypot(dx, dz); if (d < r && d > 1e-4) { P.x += dx / d * (r - d); P.z += dz / d * (r - d); } }; for (const e of Street.poL) { if (e[0] > 40) break; if (!Street.fall.has(e[1])) post(e[2], e[3], .42); } for (const e of Street.trS) { const T = e.ib.array; for (let i = 0; i < e.n; i++) if (T[i * 8 + 3] > 2.5) post(T[i * 8], T[i * 8 + 2], .5); }
  },
  step(dt, I) {
    if (!(dt > 1e-5)) return; this.hurt = Math.max(0, this.hurt - dt); const m = Math.min(1, Math.hypot(I.x, I.y)), mv = m > .08 && this.hurt < 1.6; let sp = mv ? m * (I.run ? 6 : 2.3) : 0;
    if (mv) this.hdg += wrap(this.az + Math.atan2(I.x, I.y) - this.hdg) * (1 - Math.exp(-dt * 11)); this.look(); const g0 = Terrain.g(this.x, this.z);
    if (sp) { const gr = (Terrain.g(this.x + this.f.x * .8, this.z + this.f.z * .8) - g0) / .8; sp *= clamp(1.05 - Math.max(0, gr) * .75, .12, 1); } this.vf = lerp(this.vf, sp, 1 - Math.exp(-dt * (mv ? 9 : 13))); if (this.vf < .02) this.vf = 0;
    const kf = Math.exp(-dt * 3.2); this.kx *= kf; this.kz *= kf; this.vx = this.f.x * this.vf + this.kx; this.vz = this.f.z * this.vf + this.kz; const L = HALF - 320; this.p.x = clamp(this.p.x + this.vx * dt, -L, L); this.p.z = clamp(this.p.z + this.vz * dt, -L, L); this.solid();
    const g = Terrain.g(this.x, this.z); if (I.jump && !this.air) { this.air = true; this.vy = 4.1; } if (this.air) { this.vy -= 11 * dt; this.p.y += this.vy * dt; if (this.p.y <= g) { this.p.y = g; this.air = false; this.vy = 0; this.foots = 1; } } else this.p.y = lerp(this.p.y, g, 1 - Math.exp(-dt * 24));
    this.kmh = this.vf * 3.6; const a = Math.floor(this.ph / Math.PI); this.ph += dt * (this.vf > .15 ? 2.2 + this.vf * 2.05 : 0); if (Math.floor(this.ph / Math.PI) !== a && !this.air) this.foots = Math.min(1, .35 + this.vf * .1); this.w = lerp(this.w, clamp(this.vf / 1.5, 0, 1.55), 1 - Math.exp(-dt * 9)); this.wave = Math.max(0, this.wave - dt);
  },
  after() {
    const n = Roads.nearest(this.x, this.z, 40, 6); this.nr = n && n.d < 24 ? n : null; this.road = n && n.d < HW[n.k] + 4 ? 1 : 0; if (Terrain.mask(this.x, this.z)[0] > .5 && !this.road) { this.p.x = this.safe[0]; this.p.z = this.safe[1]; this.vf = 0; } else this.safe = [this.x, this.z]; if (this.foots) { Snd.step?.(this.foots, this.road); this.foots = 0; }
  },
  cam(c, dt, t, sn) { // omuz arkası; C ile göz hizası
    this.az += Cam.yaw; this.el = clamp(this.el + Cam.pit, -1.1, 1.25); if (Cam.yaw || Cam.pit) this.free = t; Cam.yaw = Cam.pit = 0; const wide = c.aspect < 1 ? 1.25 : 1; if (!Input.drag && !Input.locked && this.vf > .4 && !(t - this.free < 1.2)) this.az += Math.sin(wrap(this.hdg - this.az)) * dt * 1.15; const s = Math.sin(this.az), k = Math.cos(this.az), P = this.p; this.ey = sn ? P.y : lerp(this.ey, P.y, 1 - Math.exp(-dt * 16));
    if (this.fp) { const e = Math.cos(this.el); c.position.set(P.x + s * .10, this.ey + 1.62 + Math.abs(Math.sin(this.ph)) * .03 * this.w, P.z - k * .10); c.lookAt(c.position.x + s * e, c.position.y - Math.sin(this.el - .16), c.position.z - k * e); this.len = 0; People.me = null; return 68; }
    const sd = .34, o = new V3(P.x + k * sd, this.ey + 1.5, P.z + s * sd), e = Math.cos(this.el), d = new V3(-s * e, Math.sin(this.el), k * e), D = 3.0 * Cam.dist * wide, L = Math.min(D, Math.max(.4, Buildings.ray(o.x, o.y, o.z, d.x, d.y, d.z, D + .4) - .35)); this.len = sn || L < this.len ? L : lerp(this.len, L, 1 - Math.exp(-dt * 4)); c.position.copy(o).addScaledVector(d, this.len); const g = Terrain.g(c.position.x, c.position.z) + .3; if (c.position.y < g) c.position.y = g; c.lookAt(o.x - d.x * 4, o.y - d.y * 4 + .1, o.z - d.z * 4);
    People.me = this.len > .75 ? this : null; return 58 + clamp(this.vf - 2.5, 0, 4) * 1.6;
  }
};

// ── Şehir: cüzdan, araçlar, gerçek dükkânlardaki işler
const KIND = {
  kurye: { c: '#ff9a3c', n: 'Kurye işi' }, benzin: { c: '#7fb2ff', n: 'Benzin istasyonu' }, tamir: { c: '#c9a2ff', n: 'Oto tamir' }, taksi: { c: '#ffd84a', n: 'Taksi durağı' }, yolcu: { c: '#ffd84a', n: 'Yolcu' }, tirmanis: { c: '#ffffff', n: 'Uludağ tırmanışı' }, araba: { c: '#ffffff', n: 'Araban' }
};
const City = {
  live: false, money: 0, day: 0, hoods: new Set(), st: { teslim: 0, yolcu: 0, km: 0 }, J: null, own: null, L: [], c: new V3(1e9, 0, 0), T: -9, off: new Set(), done: new Set(), W: new Map(), hail: null, ht: 30, at: 0, base: 0,
  prep() { // gerçek adlardan istasyon, tamirci ve durakları bul
    const S = Signs, nz = t => t.toLocaleLowerCase('tr').replaceAll('ı', 'i'), F = this.fuel = [], G0 = this.fix = [], X = this.stand = [];
    for (let i = 0; i < S.n; i++) { const k = S.K[i] & 31, t = nz(S.N[i]); let L = null, q; if (/\btaksi\b/.test(t) && k !== 0) { L = X; q = 'taksi'; } else if (k === 7) { if (/petrol|\bopet\b|\bshell\b|lukoil|aytemiz|akaryakit|totalenergies|^total$|^bp$/.test(t) && !/tost|market|performance|motosiklet/.test(t)) { L = F; q = 'benzin'; } else if (/tamir|servis|kaporta|oto boya|oto lastik|lastikci|oto sanayi|oto elektrik|mekanik/.test(t) && !/kiralama|rent|yikama|galeri/.test(t)) { L = G0; q = 'tamir'; } } if (L) L.push({ k: q, i, x: S.X[i], z: S.Z[i], name: S.N[i] }); }
    this.nh = new Set(S.hn.filter(Boolean)).size;
    const b = PLACES.find(p => p.id === 'oteller').s, a = Roads.nearest(1979, 3202, 600), r = Nav.path(a, b), u0 = Math.max(0, r.L - 9000), q = r.at(u0), q2 = r.at(u0 + 8); this.cl = { k: 'tirmanis', r, u0, b, x: q[0], z: q[1], h: Math.atan2(q2[0] - q[0], -(q2[1] - q[1])), name: 'Uludağ tırmanışı' };
    this.marks = Array.from({ length: 12 }, () => Marker.make()); this._p = { p: new V3(), q: new T3.Quaternion(), f: new V3(0, 0, -1), r: new V3(1, 0, 0), hdg: 0, vf: 0, vx: 0, vz: 0, steer: 0, wh: [0, 0, 0, 0], hb: false, bob: 0, bp: 0, br: 0, ax: 0, ay: 0, pass: false, lights: false, brake: 0, sig: 0, haz: false, vdot: 0, gear: 0, shade: 1, parked: true };
  },
  // ── araçlar
  pose() { if (!Walk.on && Drive.T < 0) return Drive; const e = this.own; if (!e || Math.hypot(e.x - Foc().x, e.z - Foc().z) > 180) return null; const P = this._p; P.p.set(e.x, e.y, e.z); P.hdg = e.h; P.q.setFromEuler(new T3.Euler(e.pt, -e.h, -e.rl, 'YXZ')); P.f.set(0, 0, -1).applyQuaternion(P.q); P.r.set(1, 0, 0).applyQuaternion(P.q); P.shade = e.shade ?? 1; return P; },
  ent(x, z, h, T, col, o = {}) { const t = T < 0 ? { l: 4.3, w: 1.72 } : Street.TYPES[T], H = 1.25, s = Math.sin(h), c = Math.cos(h), A = Terrain.g(x + s * H, z - c * H), B = Terrain.g(x - s * H, z + c * H); return { T: T < 0 ? 0 : T, col, own: T < 0, keep: true, x, z, y: (A + B) / 2, h, pt: Math.atan2(A - B, 2 * H), rl: Math.atan2(Terrain.g(x - c * .8, z - s * .8) - Terrain.g(x + c * .8, z + s * .8), 1.6), l: t.l, w: t.w, vx: 0, vz: 0, vh: 0, d: 0, fuel: 1, dmg: 0, shade: 1, ...o }; },
  drop(e) { Street.keep.push(e); Street.pk.push(e); if (e.own) this.own = e; const old = Street.keep.filter(k => !k.own); if (old.length > 5) this.lift(old[0]); },
  lift(e) { for (const L of [Street.keep, Street.pk]) { const i = L.indexOf(e); if (i >= 0) L.splice(i, 1); } if (e.k !== undefined) Street.taken.add(e.k); if (e.own) this.own = null; },
  out() {
    const D = Drive; if (Math.abs(D.vf) > 2.2 || D.air) return UI.toast('Önce dur, sonra in', 1.6); if (Game.T?.st) return UI.toast('Arabada yolcu var, önce onu bırak', 2); if (Game.C) Game.quit(); const s = Math.sin(D.hdg), c = Math.cos(D.hdg), o = D.W / 2 + .5; let P = null; for (const [sd, bk] of [[-1, -.3], [1, -.3], [-1, 1.4], [1, 1.4]]) { const x = D.x + c * o * sd - s * bk, z = D.z + s * o * sd + c * bk; if (!Buildings.inside(x, z, .32)) { P = [x, z, sd]; break; } } if (!P) P = [D.x - s * (D.L / 2 + .6), D.z + c * (D.L / 2 + .6)];
    this.drop({ ...this.ent(D.x, D.z, D.hdg, D.T, D.col, { fuel: D.fuel, dmg: D.dmg, shade: D.shade }), y: D.p.y, pt: D.pitch, rl: D.roll }); D.vf = D.vl = D.vx = D.vz = D.yr = D.boost = D.thr = D.slip = 0; D.sig = 0; Snd.thud(.22); const h = D.hdg; Walk.start(P[0], P[1], h); Walk.az = h - (P[2] ?? -1) * .6; Input.used = Math.min(Input.used, this.hint & 1 ? 999 : 0); this.hint |= 1; this.T = -9;
  },
  // binilebilecek en yakın araç
  car() { let b = null, bd = 1.25; for (const a of Street.pk) { if (Math.abs(a.x - Walk.x) > 9 || Math.abs(a.z - Walk.z) > 9 || Math.abs(a.y - Walk.p.y) > 2) continue; const c = Math.cos(a.h), s = Math.sin(a.h), dx = Walk.x - a.x, dz = Walk.z - a.z, d = Math.hypot(Math.max(0, Math.abs(dx * c + dz * s) - a.w / 2), Math.max(0, Math.abs(dx * s - dz * c) - a.l / 2)) - (a.own ? .6 : 0); if (d < bd) { bd = d; b = a; } } return b; },
  into(e) { const D = Drive; this.lift(e); Walk.stop(); D.veh(e.own ? -1 : e.T, e.col, { fuel: e.fuel ?? .35 + .6 * hsh(e.k ?? 1, 77), dmg: e.dmg ?? 0 }); D.set(e.x, e.z, e.h); D.lights = G.uLamp.value > .05 || D.lights; Snd.thud(.26); Snd.start(); if (Cam.mode === 3) Cam.mode = 0; if (!(this.hint & 2)) { this.hint |= 2; Input.used = 0; } this.T = -9; },
  back() { if (Walk.on || Drive.T >= 0) { if (!Walk.on) this.drop(this.ent(Drive.x, Drive.z, Drive.hdg, Drive.T, Drive.col, { fuel: Drive.fuel, dmg: Drive.dmg })); const e = this.own; if (e) { this.lift(e); Walk.stop(); Drive.veh(-1, null, e); Drive.set(e.x, e.z, e.h); } else { Walk.stop(); Drive.veh(-1); } } }, // ışınlanırken kendi arabana dön
  call() { // kendi arabanı en yakın yola getirt
    const e = this.own; if (!e) return UI.toast('Zaten kendi arabandasın', 1.6); const F = Foc(); if (Math.hypot(e.x - F.x, e.z - F.z) < 14) return UI.toast('Araban hemen yanında', 1.6); const n = Roads.nearest(F.x, F.z, 400, 5); if (!n) return UI.toast('Buraya araba giremiyor, bir yola yaklaş', 2); let q = null; for (const d of [4, -4, 9, -9, 14, -14, 20]) { const o = Roads.lf[n.l] & 1 ? 0 : HW[n.k] * .55, x = n.x + n.dx * d - n.dz * o, z = n.z + n.dz * d + n.dx * o; if (Buildings.inside(x, z, 1) || [...Street.act.values(), ...Street.pk].some(a => a !== e && Math.hypot(a.x - x, a.z - z) < 4.6) || !Walk.on && Math.hypot(x - F.x, z - F.z) < 5) continue; q = [x, z]; break; } if (!q) return UI.toast('Buraya sığmadı, biraz ileride dene', 2); const N = this.ent(q[0], q[1], Math.atan2(n.dx, -n.dz), -1, null, { fuel: e.fuel, dmg: e.dmg }); this.lift(e); this.drop(N); UI.toast('Araban geldi', 1.8);
  },
  // ── işler
  face(i) { // tabelanın önünde, yayanın durabileceği nokta
    let w = this.W.get(i); if (w !== undefined) return w; w = null; const s = Signs.snap(i); if (s) { const nx = Math.sin(s.a), nz = -Math.cos(s.a); for (const d of [1, 1.5, 2.2]) { const x = s.x + nx * d, z = s.z + nz * d; if (!Buildings.inside(x, z, .34)) { w = { i, x, z, name: Signs.N[i] }; break; } } } if (w) { const n = Roads.nearest(w.x, w.z, 70, 6); if (n) w.n = n; else w = null; } this.W.set(i, w); return w;
  },
  scan(F, t) {
    this.c.set(F.x, 0, F.z); this.T = t; const L = [], R0 = 900, d = (x, z) => Math.hypot(x - F.x, z - F.z); for (const A of [this.fuel, this.fix, this.stand]) for (const f of A) if (d(f.x, f.z) < R0) { if (f.rx === undefined) { const n = Roads.nearest(f.x, f.z, 90, 6); f.rx = n ? n.x : f.x; f.rz = n ? n.z : f.z; } L.push(f); } if (d(this.cl.x, this.cl.z) < R0) L.push(this.cl);
    if (!this.J && !Game.T && !Game.C) { const C = []; Signs.grid.each(F.x - 700, F.z - 700, F.x + 700, F.z + 700, i => { const K = Signs.K[i], k = K & 31; if (K >> 5 || k !== 0 && k !== 1 && k !== 3 && k !== 4 || this.done.has(i) || d(Signs.X[i], Signs.Z[i]) > 700) return; C.push([this.off.has(i) ? -1 : hsh(i, this.day * 13 + 5), i]); }); C.sort((a, b) => a[0] - b[0]); let n = 0; for (const [r, i] of C) { if (n > 7 || r > .03 && n > 1) break; const w = this.face(i); if (!w) continue; w.k = 'kurye'; this.off.add(i); L.push(w); n++; } }
    this.L = L; this.show(F);
  },
  show(F) { const A = this.L.map(s => [Math.hypot((s.rx ?? s.x) - F.x, (s.rz ?? s.z) - F.z), s]).filter(a => a[0] < 420).sort((a, b) => a[0] - b[0]); this.marks.forEach((m, i) => { const s = A[i]?.[1]; m.visible = !!s && Game.on; if (s) { const x = s.rx ?? s.x, z = s.rz ?? s.z, r = s.k === 'kurye' ? .9 : 3; m.position.set(x, Terrain.g(x, z) - .1, z); m.scale.set(r, 1.9, r); m.material.uniforms.uMc.value.set(KIND[s.k].c); } }); },
  offer(w) { // paketin gideceği gerçek apartman; yoksa adı bilinen sokak
    if (w.o && w.od === this.day) return w.o; const C = []; Signs.grid.each(w.x - 2200, w.z - 2200, w.x + 2200, w.z + 2200, j => { if ((Signs.K[j] & 31) !== 12) return; const d = Math.hypot(Signs.X[j] - w.x, Signs.Z[j] - w.z); if (d > 320 && d < 2200) C.push(j); }); let o = null; for (let q = 0; q < 14 && C.length && !o; q++) { const e = this.face(C[hsh(w.i * 3 + q, this.day + 1) * C.length | 0]); if (e) o = { x: e.x, z: e.z, n: e.n, name: e.name }; } if (!o) { const n = Game.rspot(w.x, w.z, 450, 1700); if (!n) return null; const f = HW[n.k] + 1; o = { x: n.x - n.dz * f, z: n.z + n.dx * f, n, name: Roads.names[Roads.ln[n.l]] || 'Yol kenarı' }; }
    o.d = Math.hypot(o.x - w.x, o.z - w.z); o.pay = Math.round(50 + o.d * .055); w.o = o; w.od = this.day; return o;
  },
  take(w) { const o = this.offer(w); if (!o) return; this.done.add(w.i); this.J = { from: w.name, ...o, t: 0, b0: Drive.bump }; if (!this.aim()) { this.J = null; return; } this.J.lim = Nav.r.L / 7.5 + 75; Snd.chime(); UI.card('Paket sende', `${w.name} → ${o.name}`, `${UI.km(Nav.r.L)}, ${o.pay} lira, ${Math.round(this.J.lim)} saniyede götürürsen bahşiş`); this.T = -9; },
  aim() { const J = this.J; if (!J || !Nav.go(J.x, J.z, J.name, Foc(), { snap: J.n, job: 1, door: [J.x, J.z] })) return false; Marker.at(J.x, J.z, .9); return true; },
  give() { const J = this.J, late = J.t > J.lim, tip = late ? 0 : Math.round(J.pay * .5 * clamp(1.15 - J.t / J.lim, 0, 1)); this.J = null; Nav.clear(); Marker.hide(); this.pay(J.pay + tip); this.st.teslim++; Snd.good(); UI.card(J.pay + tip + ' lira', `${J.name} teslim alındı.` + (late ? ' Geç geldi ama ücretin tam.' : tip ? ` Bahşiş ${tip} lira.` : ''), 'Cüzdan ' + this.tl(this.money)); this.T = -9; this.save(1); },
  pay(n) { this.money = Math.max(0, Math.round(this.money + n)); }, tl(n) { return Math.round(n).toLocaleString('tr-TR') + ' lira'; },
  fill() { const D = Drive, c = Math.ceil((1 - D.fuel) * 380), p = Math.min(c, this.money); if (p < 5) return UI.toast('Cüzdan boş. Turuncu işaretli dükkânlardan paket taşı', 3); D.fuel = Math.min(1, D.fuel + p / 380); this.pay(-p); Snd.chime(); UI.toast(D.fuel > .985 ? `Depo doldu, ${p} lira` : `${p} liralık benzin aldın, param bu kadardı`, 2.6); this.save(); },
  mend() { const D = Drive, c = Math.ceil(D.dmg * 600), p = Math.min(c, this.money); if (p < 5) return UI.toast('Tamire para yetmiyor, önce bir iş yap', 2.6); D.dmg = Math.max(0, D.dmg - p / 600); this.pay(-p); Snd.good(); UI.toast(D.dmg < .01 ? `Araba gıcır gıcır, ${p} lira` : `${p} liralık tamir yapıldı`, 2.6); this.save(); },
  // elindeki tuşa göre yapılabilecek şey
  act() {
    if (!Game.on || Game.paused || Game.photo || Game.sinema || Game.fade < .4) return null; const F = Foc(), J = this.J;
    if (Walk.on) {
      if (J && Math.hypot(J.x - F.x, J.z - F.z) < 2.6) return { k: 'E', t: 'Paketi teslim et', f: () => this.give() }; for (const s of this.L) if (s.k === 'kurye' && Math.abs(s.x - F.x) < 2.3 && Math.abs(s.z - F.z) < 2.3) { const o = this.offer(s); if (o) return { k: 'E', t: `Paketi al: ${o.name}, ${UI.km(o.d)}, ${o.pay} lira`, f: () => this.take(s) }; }
      const e = this.car(); return e ? { k: 'F', t: e.own ? 'Arabana bin' : ['Sedana bin', 'Hatchback’e bin', 'SUV’a bin', 'Minibüse bin', 'Otobüse bin', 'Taksiye bin'][e.T], f: () => this.into(e) } : null;
    }
    if (Math.abs(F.vf) > 1.6 || Game.C || Game.T?.st) return null; if (J && Math.hypot(J.x - F.x, J.z - F.z) < 45) return { k: 'F', t: 'İn ve paketi kapıya götür', f: () => this.out() };
    for (const s of this.L) { const d = Math.hypot(s.x - F.x, s.z - F.z), r = s.rx === undefined ? d : Math.min(d, Math.hypot(s.rx - F.x, s.rz - F.z)); if (r > 22) continue; if (s.k === 'benzin' && F.fuel < .97) return { k: 'E', t: `Depoyu doldur: ${Math.ceil((1 - F.fuel) * 380)} lira`, f: () => this.fill() }; if (s.k === 'tamir' && F.dmg > .015) return { k: 'E', t: `Tamir ettir: ${Math.ceil(F.dmg * 600)} lira`, f: () => this.mend() }; if (Game.T || J) continue; if (s.k === 'taksi' && F.T < 0) return { k: 'E', t: 'Taksi vardiyasına başla', f: () => Game.shift() }; if (s.k === 'tirmanis') return { k: 'E', t: 'Tırmanışa başla: 9 km, süreye karşı', f: () => Game.climbGo() }; if (s.k === 'kurye') return { k: 'F', t: 'İn ve paketi al', f: () => this.out() }; }
    return null;
  },
  step(dt, t) {
    const F = Foc(), D = Drive; if (Env.h < (this.lh ?? 0) - 12) { this.day++; this.off.clear(); this.done.clear(); this.T = -9; } this.lh = Env.h; if (Math.hypot(this.c.x - F.x, this.c.z - F.z) > 45 || t - this.T > 6 || t < this.T) this.scan(F, t);
    if (!Walk.on) { const v = Math.abs(D.vf); this.st.km += v * dt / 1000; const f0 = D.fuel; D.fuel = Math.max(0, D.fuel - v * dt / 26000 * (1 + D.boost * 1.5)); if (f0 >= .15 && D.fuel < .15 || f0 > 0 && !D.fuel) { const s = this.near(this.fuel); UI.toast((D.fuel ? 'Benzin azaldı' : 'Benzin bitti, araba zor gidiyor') + (s ? `. En yakın istasyon ${s[1].name}, ${UI.km(s[0])}` : ''), 5); } if (D.dmg > .65 && Math.random() < dt * 14) Street.puff(new V3(D.x + D.f.x * 1.5, D.p.y + .95, D.z + D.f.z * 1.5), new V3(D.vx * .4, 1.1, D.vz * .4), .3, 1.6, 1.5, .2, .30); }
    const o = this.own; if (o && t - (this.sh || 0) > 1.5 && Math.hypot(o.x - F.x, o.z - F.z) < 150) { this.sh = t; o.shade = Drive.sun(new V3(o.x, o.y, o.z)); }
    const J = this.J; if (J) { J.t += dt; if (!Nav.r) { this.ra = (this.ra || 0) - dt; if (this.ra <= 0) { this.ra = 3; this.aim(); } } }
    // yol kenarında el eden yolcu
    if (!Game.T && !Game.C && !J && !Walk.on) { const H = this.hail; if (!H) { this.ht -= dt; if (this.ht < 0 && !Game.sinema) { this.ht = 25 + Math.random() * 40; const n = Game.rspot(F.x, F.z, 150, 380); if (!n || Math.hypot(n.x - F.x, n.z - F.z) < 80) this.ht = 2; else { const f = HW[n.k] + 1.1; this.hail = { k: 'yolcu', n, x: n.x - n.dz * f, z: n.z + n.dx * f, name: 'Yolcu el ediyor', h: Math.atan2(n.dz, -n.dx) }; } } } else { const d = Math.hypot(H.x - F.x, H.z - F.z); People.guest = { x: H.x, z: H.z, h: H.h }; if (d > 700) this.clearHail(); else if (d < 13 && Math.abs(F.vf) < 1.2) { this.clearHail(); Game.T = { n: 0, cash: 0, st: 0, one: true, t: 0, who: WHO[Math.random() * WHO.length | 0] }; Game.board(); } } } else if (this.hail) this.clearHail();
    if (this.live && t - (this.sv || 0) > 6) { this.sv = t; this.save(); }
  },
  clearHail() { this.hail = null; if (!Game.T) People.guest = null; },
  near(A) { const F = Foc(); let b = null; for (const s of A) { const d = Math.hypot(s.x - F.x, s.z - F.z); if (!b || d < b[0]) b = [d, s]; } return b; },
  hood(h) { if (this.live) this.hoods.add(h); },
  // ── kayıt
  pack() { const r = v => Math.round(v * 100) / 100, F = Foc(), D = Drive, o = !Walk.on && D.T < 0 ? { x: D.x, z: D.z, h: D.hdg, fuel: D.fuel, dmg: D.dmg } : this.own; return { v: 1, at: Date.now(), x: r(F.x), z: r(F.z), h: r(F.hdg), foot: Walk.on ? 1 : 0, own: o ? [r(o.x), r(o.z), r(o.h), r(o.fuel), r(o.dmg)] : null, car: !Walk.on && D.T >= 0 ? [D.T, D.col, r(D.fuel), r(D.dmg)] : null, m: this.money, day: this.day, hr: r(Env.h), wx: Env.wx, hd: [...this.hoods], st: { ...this.st, km: r(this.st.km) }, hint: this.hint, yer: Signs.hoodAt(F.x, F.z), renk: Car.paint, gezi: [...Game.seen], zirve: store.get('zirve', null), araz: store.get('araz', null), kasa: store.get('kasa', 0) }; },
  save(now) { if (!this.live || !Game.on) return; const s = this.pack(); this.s = s; store.set('dunya', s); Cloud.put(s, now); },
  has() { return this.s ||= store.get('dunya', null); },
  adopt(s) { // kayıttaki defter ve rekorlar bu cihaza da geçsin
    this.s = s; store.set('dunya', s); for (const p of s.gezi || []) Game.seen.add(p); store.set('gezi', [...Game.seen]); const z = store.get('zirve', null); if (s.zirve && (!z || s.zirve < z)) { store.set('zirve', s.zirve); if (s.araz) store.set('araz', s.araz); } if ((s.kasa || 0) > store.get('kasa', 0)) store.set('kasa', s.kasa); if (s.renk) { store.set('renk', s.renk); Car.setPaint(s.renk); } UI.paint(); UI.sync();
  },
  reset() { this.J = this.own = this.hail = null; this.L = []; this.T = -9; this.ht = 30; this.lh = Env.h; Street.keep.length = 0; Street.taken.clear(); Street.pk = Street.pk.filter(k => !k.keep); this.marks.forEach(m => { m.visible = false; }); Walk.stop(); Drive.veh(-1); People.guest = null; },
  load(s) {
    this.reset(); this.live = true; this.at = Date.now(); const D = Drive; if (!s) { // ilk açılış: Güneştepe'de, arabanın yanında
      this.money = 150; this.day = 0; this.hoods = new Set(); this.st = { teslim: 0, yolcu: 0, km: 0 }; this.hint = 0; const p = PLACES.find(q => q.id === 'gunestepe'), n = p.s; Game.seen.add('gunestepe'); store.set('gezi', [...Game.seen]); Drive.onRoad(n, 1.6); { const c = Math.cos(D.hdg), s = Math.sin(D.hdg), o = Roads.lf[n.l] & 1 ? HW[n.k] : HW[n.k] * .5; for (const e of [o + .95, o - .2]) if (!Buildings.inside(D.x + c * e, D.z + s * e, 2.2)) { D.set(D.x + c * e, D.z + s * e, D.hdg); break; } } Street.pkc.set(1e9, 0, 0); this.hint = 0; this.out(); Input.used = 0; return;
    }
    this.money = s.m || 0; this.day = s.day || 0; this.hoods = new Set(s.hd || []); this.st = { teslim: 0, yolcu: 0, km: 0, ...s.st }; this.hint = s.hint || 0; if (s.hr != null) { Env.target = null; Env.h = this.lh = s.hr; } if (WX[s.wx]) UI.setWx(s.wx); const O = s.own && { fuel: s.own[3], dmg: s.own[4] };
    if (s.foot) { if (s.own) this.drop(this.ent(s.own[0], s.own[1], s.own[2], -1, null, O)); D.set(s.x, s.z, s.h); Walk.start(s.x, s.z, s.h); } else if (s.car && Street.TYPES[s.car[0]]) { if (s.own) this.drop(this.ent(s.own[0], s.own[1], s.own[2], -1, null, O)); D.veh(s.car[0], s.car[1], { fuel: s.car[2], dmg: s.car[3] }); D.set(s.x, s.z, s.h); } else { D.veh(-1, null, O || {}); D.set(s.x, s.z, s.h); }
  }
};
// ── Hesaba kayıt: oyun claude.ai içinde açıldıysa telefon ve bilgisayar aynı yerden sürer
const Cloud = {
  d: null, ok: false, busy: false, last: 0,
  async init() {
    try {
      const c = window.claude; if (!c?.use) return; const [db, us] = await Promise.all([c.use('db'), c.use('user')]); if (!db || !us) return; const id = await us.id(); if (!id) return; this.d = db.doc('data/users/' + id + '/oyun'); const s = await this.d.get(); if (s.metadata?.fromCache) return; this.ok = true; if (!s.exists) return; const v = JSON.parse(s.data().j || 'null'); if (!v || v.v !== 1) return; this.got = v; this.meet();
    } catch (e) { console.warn('kayıt', e?.message); }
  },
  meet() { const v = this.got; if (!v || !City.marks) return; this.got = null; const L = City.has(); if (L && L.at >= v.at && !(City.live && Date.now() - City.at < 90e3 && v.at > City.base)) return; const on = Game.on && City.live; City.adopt(v); City.base = v.at; if (on) { City.load(v); Game.flash(); UI.toast('Kaydın bulundu, kaldığın yerdesin', 3); } }, // geç gelen kayıt yalnız oyunun ilk anlarında uygulanır
  async put(s, now) { if (!this.ok || this.busy || Date.now() - this.last < (now ? 3000 : 25000)) return; this.busy = true; this.last = Date.now(); try { await this.d.set({ at: s.at, j: JSON.stringify(s) }); } catch (e) { console.warn('kayıt', e?.message); this.last += 60000; } this.busy = false; }
};
