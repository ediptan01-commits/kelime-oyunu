// ───────────────────────── Zaman, güneş, ay, hava ─────────────────────────
const WX = {
  acik: { n: 'Açık', cov: .16, base: 1700, top: 2900, dens: .8, type: 0, mist: .04, haze: 1.1, rain: 0, snowfall: 0, wet: 0 },
  parcali: { n: 'Parçalı bulutlu', cov: .42, base: 1250, top: 3300, dens: 1, type: 0, mist: .07, haze: 1.5, rain: 0, snowfall: 0, wet: 0 },
  deniz: { n: 'Bulut denizi', cov: .82, base: 560, top: 1150, dens: 1.1, type: 1, mist: .35, haze: 1.3, rain: 0, snowfall: 0, wet: .1 },
  firtina: { n: 'Fırtına', cov: .74, base: 950, top: 5200, dens: 1.35, type: .35, mist: .3, haze: 3, rain: 1, snowfall: 0, wet: 1 },
  kar: { n: 'Kar', cov: .72, base: 1000, top: 3000, dens: 1, type: .7, mist: .5, haze: 2.6, rain: 0, snowfall: 1, wet: .3 }
};
const Env = {
  h: 18.4, wx: 'parcali', cur: { ...WX.parcali }, snow: .55, elev: 0, exp: 1, bolt: 0, next: 6, speed: 1,
  dir(H, dec) { const f = 40.2 * Math.PI / 180, d = dec * Math.PI / 180, y = Math.sin(f) * Math.sin(d) + Math.cos(f) * Math.cos(d) * Math.cos(H); return new V3(-Math.cos(d) * Math.sin(H), y, -(Math.cos(f) * Math.sin(d) - Math.sin(f) * Math.cos(d) * Math.cos(H))).normalize(); },
  table(e, T) { for (let i = 1; i < T.length; i++) if (e < T[i][0]) { const a = T[i - 1], b = T[i], t = clamp((e - a[0]) / (b[0] - a[0]), 0, 1); return Math.exp(lerp(Math.log(a[1]), Math.log(b[1]), t)); } return T[T.length - 1][1]; },
  update(dt, cam, snap) {
    this.h = (this.h + dt * this.speed / 3600 * 6 + 24) % 24; const W = WX[this.wx], c = this.cur, k = snap ? 1 : 1 - Math.exp(-dt * .35); for (const q in W) if (typeof W[q] === 'number') c[q] = lerp(c[q], W[q], k);
    const H = (this.h - 12.15) / 12 * Math.PI, S = this.dir(H, 3), M = this.dir(H - Math.PI + .62, 14); const e = this.elev = Math.asin(S.y) * 57.2958, day = sstep(-3.4, -1.2, e), nt = sstep(-2.6, -8, e); G.uSunDir.value.copy(S); G.uMoonDir.value.copy(M);
    const over = 1 - .35 * c.cov * c.cov; const ov = G.uOver.value; G.uSunE.value.set(10 * lerp(1, .30, ov), 9.7 * lerp(1, .42, ov), 9.3 * lerp(1, .66, ov)); const mk = nt * sstep(-.05, .12, M.y); G.uMoonE.value.set(.036, .046, .072).multiplyScalar(mk);
    if (day > .001) { G.uKeyDir.value.copy(S); G.uKeyE.value.copy(G.uSunE.value).multiplyScalar(day); G.uKeySun.value = 1; } else { G.uKeyDir.value.copy(M); G.uKeyE.value.copy(G.uMoonE.value); G.uKeySun.value = 0; }
    { const tw = sstep(.8, -3.4, e) * sstep(-11, -4.6, e); G.uNightSky.value.set(.0009 * nt + .0075 * tw, .0014 * nt + .0165 * tw, .0030 * nt + .040 * tw); } G.uLamp.value = sstep(1.8, -3.2, e) + (c.rain > .5 ? .25 * sstep(14, 3, e) : 0); G.uLamp.value = Math.min(1, G.uLamp.value);
    const h = this.h, late = h > 12 ? sstep(25, 21.5, h) : sstep(4.6, 6.6, h) * .75; G.uLit.value = G.uLamp.value * (.06 + .38 * (h < 4.6 ? 0 : late));
    G.uOver.value = sstep(.5, .74, c.cov) * (1 - c.type * .75) * sstep(c.base + 900, c.base - 200, cam.y); G.uHaze.value = c.haze * (1 + .3 * sstep(12, 0, Math.abs(e))); G.uCloud.value.set(c.base, c.top, c.cov, c.dens); G.uCType.value = c.type; G.uMist.value = c.mist * (1 + 1.6 * sstep(6, 0, Math.abs(e)) * (h < 12 ? 1 : .15)); G.uSnow.value = lerp(this.snow, .95, c.snowfall); G.uWet.value = c.wet; G.uWind.value.x += dt * 9; G.uWind.value.y += dt * 4;
    this.exp = this.table(e, [[-30, 6.4], [-9, 6.4], [-5, 6.0], [-2, 4.2], [0, 2.9], [4, 1.80], [12, 1.18], [30, .98], [60, .90]]) * lerp(1, 1.35, c.cov * sstep(-2, 6, e) * (cam.y < c.base ? 1 : 0)) * lerp(1, 1.9, sstep(.6, .8, c.cov) * sstep(-3, 3, e) * sstep(c.base - 60, c.base + 60, cam.y) * sstep(c.top + 60, c.top - 200, cam.y));
    // şimşek
    this.next -= dt; const f = G.uFlash.value; f.w *= Math.exp(-dt * 7); if (c.rain > .6 && this.next < 0) { this.next = 3 + Math.random() * 9; const a = Math.random() * 6.28, d = 2500 + Math.random() * 9000, x = cam.x + Math.cos(a) * d, z = cam.z + Math.sin(a) * d; this.fx = [x, z, d]; f.set(x, 1500 + Math.random() * 1500, z, 1); this.seq = [1, .3, .9, .2, .6]; this.st = 0; if (window.Snd) Snd.thunder(d); Bolt.strike(x, z); }
    if (this.seq) { this.st += dt; const i = (this.st / .055) | 0; if (i < 5) f.w = this.seq[i] * lerp(.9, 9, sstep(-4, 8, e)); else this.seq = null; }
    Bolt.m && (Bolt.m.visible = f.w > .12);
  }
};
const Bolt = {
  init() { this.a = new T3.BufferAttribute(new Float32Array(900 * 3), 3); const g = new T3.BufferGeometry(); g.setAttribute('position', this.a); this.m = new T3.LineSegments(g, wmat('void main(){gl_Position=projectionMatrix*viewMatrix*vec4(curve(position),1.);}', 'out vec4 o;void main(){o=vec4(vec3(.7,.8,1.)*26.*uFlash.w,1.);}', {})); this.m.frustumCulled = false; this.m.visible = false; World.add(this.m); },
  strike(x, z) { const A = this.a.array; let n = 0; const go = (x, y, z, k) => { while (y > Terrain.h(x, z) && n < 890 && k > 0) { const s = 26 + Math.random() * 40, nx = x + (Math.random() - .5) * 62, nz = z + (Math.random() - .5) * 62, ny = y - s; A.set([x, y, z, nx, ny, nz], n * 3); n += 2; x = nx; y = ny; z = nz; if (Math.random() < .07) go(x, y, z, 9); if (k < 99) k--; } }; go(x, Env.cur.base + 300, z, 100); this.m.geometry.setDrawRange(0, n); this.a.needsUpdate = true; }
};
