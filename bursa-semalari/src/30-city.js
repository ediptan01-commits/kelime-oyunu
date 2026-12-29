// ───────────────────────── Şehir: 256 bin gerçek bina, 5000+ km yol, sokak lambaları, trafik ─────────────────────────
G.uDepthOnly = { value: 0 };
const LIT = /* glsl */`uniform float uDepthOnly;
float gRo=.86,gMe=0.,gF0=.04,gEn=1.,gHz=.6; // malzeme: pürüzlülük, metallik, dik yansıma, çevre payı, ufuk kapanması
vec3 shade(vec3 a,vec3 n,vec3 P,float ao,float spec){float d=distance(P,uCam);float nl=max(dot(n,uKeyDir),0.);float sh=nl>0.?cloudShadow(P)*terrShadow(P):0.;if(nl>0.&&d<900.)sh*=nearShadow(P,n*.5);
 vec3 V=(uCam-P)/max(d,1e-3),F0=mix(vec3(gF0),a,gMe),cd=a*(1.-gMe),kl=uKeyE*keyTr(P.y)*sh*nl,hd=headL(P,n);float ro=clamp(mix(gRo,.05,spec),.04,1.),nv=abs(dot(n,V))+1e-3,a2=ro2(ro,n);
 vec3 c=cd*(kl/PI+amb(n)*ao+flashL(P)*.5+hd);
 if(nl*sh>0.)c+=min(kl*ggx(n,V,uKeyDir,a2,F0),vec3(60.));if(hd.r>.001)c+=min(hd*PI*ggx(n,V,normalize(uHead.xyz-P),max(a2,.02),F0),vec3(4.));
 if(gEn>0.)c+=gEn*envL(reflect(-V,n),ro,gHz)*envF(F0,ro,nv)*spO(nv,ao,ro);return c;}
vec3 hsv(float h,float s,float v){vec3 k=abs(fract(h+vec3(0,2./3.,1./3.))*6.-3.)-1.;return v*mix(vec3(1),sat(k),s);}`;
const World = new T3.Scene(); World.matrixWorldAutoUpdate = true;

const SPACING = [34, 34, 34, 34, 36, 38, 60], HW = [7, 6.2, 5.2, 4.4, 3.8, 3.1, 2.3], ST = 12.5;
// düz ızgara: hücre başına nesne listesi (CSR)
class Grid {
  constructor(cs) { this.cs = cs; this.n = Math.ceil(2 * HALF / cs); }
  fill(N, box) { // box(i) → [x0,z0,x1,z1]
    const { n, cs } = this, c = this.c = new Uint32Array(n * n + 1), q = v => clamp(Math.floor((v + HALF) / cs), 0, n - 1), B = new Uint16Array(N * 4); for (let i = 0; i < N; i++) { const b = box(i); if (!b) { B[i * 4] = 1; continue; } B[i * 4] = q(b[0]); B[i * 4 + 1] = q(b[1]); B[i * 4 + 2] = q(b[2]); B[i * 4 + 3] = q(b[3]); for (let y = B[i * 4 + 1]; y <= B[i * 4 + 3]; y++) for (let x = B[i * 4]; x <= B[i * 4 + 2]; x++) c[y * n + x + 1]++; }
    for (let i = 0; i < n * n; i++) c[i + 1] += c[i]; const p = c.slice(), L = this.L = new Uint32Array(c[n * n]); for (let i = 0; i < N; i++) for (let y = B[i * 4 + 1]; y <= B[i * 4 + 3]; y++) for (let x = B[i * 4]; x <= B[i * 4 + 2]; x++) L[p[y * n + x]++] = i;
    this.st = new Uint32Array(N); this.sn = 0; return this;
  }
  each(x0, z0, x1, z1, f) { const { n, cs, c, L, st } = this, q = v => clamp(Math.floor((v + HALF) / cs), 0, n - 1), s = ++this.sn, X1 = q(x1), Z1 = q(z1); for (let y = q(z0); y <= Z1; y++) for (let x = q(x0); x <= X1; x++) { const k = y * n + x; for (let i = c[k]; i < c[k + 1]; i++) { const e = L[i]; if (st[e] !== s) { st[e] = s; f(e); } } } }
}
const hsh = (a, b = 0) => { let h = Math.imul(a ^ 0x9E3779B9, 0x85EBCA6B) ^ Math.imul(b + 0x7F4A7C15 | 0, 0xC2B2AE35); h ^= h >>> 15; h = Math.imul(h, 0x2C1B3C6D); h ^= h >>> 13; return (h >>> 0) / 4294967296; };
const Roads = {
  async load(step) {
    const b = await Data.inflate('roads'), dv = new DataView(b.buffer), cn = []; for (let i = 0; i < 7; i++) cn.push(dv.getUint32(i * 4, true)); const lA = dv.getUint32(28, true), lB = dv.getUint32(32, true), lN = dv.getUint32(36, true);
    let pa = 40, pb = 40 + lA; const ua = () => { let r = 0, s = 0, c; do { c = b[pa++]; r |= (c & 127) << s; s += 7; } while (c & 128); return r; }, vb = () => { let r = 0, s = 0, c; do { c = b[pb++]; r |= (c & 127) << s; s += 7; } while (c & 128); return r & 1 ? -(r + 1) >> 1 : r >> 1; };
    this.names = new TextDecoder().decode(b.subarray(40 + lA + lB, 40 + lA + lB + lN)).split('\n');
    const nL = this.nL = cn.reduce((a, c) => a + c), lk = this.lk = new Uint8Array(nL), lf = this.lf = new Uint8Array(nL), ln = this.ln = new Uint16Array(nL), ls = this.ls = new Uint32Array(nL + 1), VX = [], VZ = []; let px = 0, pz = 0, l = 0;
    for (let k = 0; k < 7; k++) for (let q = 0; q < cn[k]; q++, l++) { const n = ua() + 2; lk[l] = k; lf[l] = b[pa++]; ln[l] = ua(); ls[l] = VX.length; for (let i = 0; i < n; i++) { px += vb(); pz += vb(); VX.push(px * .5); VZ.push(pz * .5); } } ls[nL] = VX.length;
    const nV = this.nV = VX.length, X = this.VX = new Float32Array(VX), Z = this.VZ = new Float32Array(VZ), VL = this.VL = new Uint32Array(nV), VS = this.VS = new Float32Array(nV); await step('Sokaklar birleştiriliyor');
    Terrain.carve(this);
    // düğümler: aynı noktayı paylaşan köşeler
    const M = new Map(), nd = this.nd = new Int32Array(nV).fill(-1), arms = [], wid = []; for (let l = 0; l < nL; l++) { let s = 0; for (let i = ls[l]; i < ls[l + 1]; i++) { VL[i] = l; if (i > ls[l]) s += Math.hypot(X[i] - X[i - 1], Z[i] - Z[i - 1]); VS[i] = s; const key = (X[i] * 2 + 1e5) * 262144 + Z[i] * 2 + 1e5; let n = M.get(key); if (n === undefined) M.set(key, n = arms.push(0) - 1), wid.push(0); nd[i] = n; if (lk[l] < 6) { arms[n] += (i > ls[l]) + (i < ls[l + 1] - 1); wid[n] = Math.max(wid[n], HW[lk[l]]); } } }
    this.arms = arms; this.wid = wid;
    // her parçada çizgi boyanabilecek aralık (kavşaklarda çizgi kesilir)
    const A = this.VA = new Float32Array(nV), B = this.VB = new Float32Array(nV); for (let l = 0; l < nL; l++) { let p = -1e4; for (let i = ls[l]; i < ls[l + 1]; i++) { if (arms[nd[i]] > 2) p = VS[i] + wid[nd[i]] + 4.6; A[i] = p; } p = 1e5; for (let i = ls[l + 1] - 1; i > ls[l]; i--) { if (arms[nd[i]] > 2) p = VS[i] - wid[nd[i]] - 4.6; B[i - 1] = p; } }
    this.grid = new Grid(80).fill(nV, i => i < ls[VL[i] + 1] - 1 ? [Math.min(X[i], X[i + 1]) - 9, Math.min(Z[i], Z[i + 1]) - 9, Math.max(X[i], X[i + 1]) + 9, Math.max(Z[i], Z[i + 1]) + 9] : null);
    // ışık, lambalar, trafik
    const lit = this.lit = new Float32Array(nL), warm = this.warm = new Float32Array(nL), lamps = [], lpa = [], cars = [], P = [], pl = this.pl = [], rnd = rng(11); let tex = 0;
    for (let l = 0; l < nL; l++) {
      const k = lk[l], a = ls[l], n = ls[l + 1] - a, m = a + (n >> 1), mk = Terrain.mask(X[m], Z[m]); let li = sstep(.04, .4, mk[2]); if (k < 3) li = Math.max(li, .3); else if (k === 3) li = Math.max(li, .12); lit[l] = li;
      const cell = Math.sin(Math.floor(X[a] / 1700) * 12.9898 + Math.floor(Z[a] / 1700) * 78.233) * 43758.5453, ch = cell - Math.floor(cell), wm = warm[l] = clamp((k < 2 ? .75 : ch > .45 ? .85 : .2) + (rnd() - .5) * .25, 0, 1), sp = SPACING[k], tot = VS[a + n - 1];
      if (li > .13 && k < 6 || li > .7) for (let i = a, t = sp / 2; t < tot; t += sp) { while (VS[i + 1] < t) i++; if (li < .4 && rnd() > li * 2.2) continue; if (t < A[i] - 2 || t > B[i] + 2) continue; const d = VS[i + 1] - VS[i], f = (t - VS[i]) / d, dx = (X[i + 1] - X[i]) / d, dz = (Z[i + 1] - Z[i]) / d, sd = (Math.round(t / sp) & 1 ? 1 : -1) * (HW[k] + .55), x = lerp(X[i], X[i + 1], f) - dz * sd, z = lerp(Z[i], Z[i + 1], f) + dx * sd; lamps.push(x, 0, z, ch * .7 + rnd() * .3, wm, (k < 3 ? 1.5 : k < 5 ? 1 : .62) * (.8 + rnd() * .4)); lpa.push(Math.atan2(dx * Math.sign(sd), -dz * Math.sign(sd)), k < 5 ? 1 : .8); }
      if (k < 5 && tot > 120) {
        const c = Math.floor(tot / ST) + 1; for (let p = 0, i = a; p < c; p++) { const t = Math.min(p * ST, tot - .01); while (VS[i + 1] < t) i++; const f = (t - VS[i]) / (VS[i + 1] - VS[i]), x = lerp(X[i], X[i + 1], f), z = lerp(Z[i], Z[i + 1], f); P.push(x, Terrain.h(x, z) + .9, z, 0); }
        const id = pl.length, ow = lf[l] & 1, nc = tot * [1 / 46, 1 / 40, 1 / 32, 1 / 36, 1 / 52][k] * (k === 0 ? 1 : .15 + li), N = Math.floor(nc) + (rnd() < nc % 1 ? 1 : 0), w = HW[k], C = []; for (let q = 0; q < N; q++) { const nl = Math.max(1, Math.round(2 * w / 3.5)), dir = ow || rnd() < .5 ? 1 : -1, off = ow ? -w + (Math.floor(rnd() * nl) + .5) * 2 * w / nl : w * .5; C.push(cars.length / 6); cars.push(tex, c - 1, rnd(), dir * [29, 23, 14.5, 12.5, 10.5][k] * (.82 + rnd() * .36), off, rnd()); }
        pl.push({ s: tex, n: c - 1, l, C, ow, w, v: [29, 23, 14.5, 12.5, 10.5][k], a: nd[a], b: nd[a + n - 1] }); tex += c;
      }
    }
    for (let i = 0; i < lamps.length; i += 6) lamps[i + 1] = Terrain.h(lamps[i], lamps[i + 2]) + (lpa[i / 3 + 1] === 1 ? 7.9 : 6.4);
    this.lampA = new Float32Array(lamps); this.lampD = new Float32Array(lpa); this.P = P; this.cars = new Float32Array(cars); this.nPath = tex; await step('Sokak lambaları bağlanıyor');
  },
  // en yakın sürülebilir yol: { i: parça, t, x, z, d: orta çizgiye uzaklık, side }
  nearest(x, z, R1 = 60, maxK = 5) {
    let best = null; const X = this.VX, Z = this.VZ; for (let r = 40; r <= R1 * 2; r *= 2) { this.grid.each(x - r, z - r, x + r, z + r, i => { const k = this.lk[this.VL[i]]; if (k > maxK) return; const dx = X[i + 1] - X[i], dz = Z[i + 1] - Z[i], L2 = dx * dx + dz * dz, t = clamp(((x - X[i]) * dx + (z - Z[i]) * dz) / L2, 0, 1), px = X[i] + dx * t, pz = Z[i] + dz * t, d = Math.hypot(x - px, z - pz), e = d - HW[k]; if (d < r && (!best || e < best.e)) best = { i, t, x: px, z: pz, d, e, k, dx: dx / Math.sqrt(L2), dz: dz / Math.sqrt(L2), l: this.VL[i] }; }); if (best) break; } return best;
  },
  build(q) {
    const g = this.g = new T3.InstancedBufferGeometry(); g.setAttribute('position', new T3.Float32BufferAttribute([0, -1, 0, 1, -1, 0, 1, 1, 0, 0, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]); this.CAP = 60000;
    this.dyn = new Float32Array(this.CAP * 12); this.ib = new T3.InstancedInterleavedBuffer(this.dyn, 12); this.ib.setUsage(T3.DynamicDrawUsage); ['aS', 'aC', 'aJ'].forEach((n, i) => g.setAttribute(n, new T3.InterleavedBufferAttribute(this.ib, 4, i * 4)));
    this.uW = { value: new V3() };
    this.mat = new T3.ShaderMaterial({
      glslVersion: T3.GLSL3, depthTest: false, depthWrite: false, side: T3.DoubleSide, blending: T3.CustomBlending, blendEquation: T3.MaxEquation, blendSrc: T3.OneFactor, blendDst: T3.OneFactor, uniforms: { uW: this.uW, uPx: { value: 1 } },
      vertexShader: `in vec4 aS,aC,aJ;uniform vec3 uW;uniform float uPx;out vec2 q;flat out vec4 c,j;flat out float hw,ln;void main(){float H[7]=float[7](${HW.map(v => v.toFixed(1)).join()});hw=H[int(aC.x)];c=aC;j=aJ;vec2 a=aS.xy,b=aS.zw,d=b-a;ln=length(d);d/=ln;vec2 n=vec2(-d.y,d.x);float e=max(hw+22.,uPx*2.5);
        float s=mix(-e,ln+e,position.x);q=vec2(s,position.y*e);vec2 p=a+d*s+n*q.y;gl_Position=vec4((p-uW.xy)/uW.z,0.,1.);}`,
      fragmentShader: `in vec2 q;flat in vec4 c,j;flat in float hw,ln;out vec4 o;uniform float uPx;
       // yakın pencerede çizgiler kenara uzaklık olarak saklanır (0.5 = kenar): eğik çizgi tırtıklanmaz
       float ed(float d){return uPx<.5?clamp(.5+d/(4.*uPx),0.,1.):step(0.,d);}
       float bar(float x,float w){return uPx<.5?ed(w+.018-abs(x)):1.-smoothstep(w,w+uPx,abs(x));}
       void main(){float ex=max(max(-q.x,q.x-ln),0.);float r=length(vec2(ex,q.y));float cov;if(uPx<3.){float d=hw-r;cov=clamp(.5+.59375*d/(abs(d)+1.5),0.,1.);}else{float w=max(hw,uPx*.55);cov=clamp((w-r)/uPx+.5,0.,1.)*min(1.,hw/(uPx*.55));if(c.x>5.5)cov*=.6;}
        float S=c.x<3.5?34.:c.x<4.5?36.:c.x<5.5?38.:60.;float t=q.x+c.z;float fl=mod(t,S)-S*.5;float side=(mod(floor(t/S)+floor(.5),2.)<.5?-1.:1.)*hw*.72;
        float I=c.x<2.5?1.:c.x<4.5?.72:.5;float pool=.66/(1.+pow(length(vec2(fl,q.y-side))/8.5,2.5));float av=.34*exp(-r*r/(420.+uPx*uPx*2.));float g=mix(pool*exp(-ex*ex/60.)+av*.35,av,smoothstep(2.,7.,uPx))*I*c.y;
        float m=0.;if(uPx<2.&&c.x<5.5&&ex<=0.){float y=q.y,ow=j.z,f=ed(min(t-j.x,j.y-t)),lw=.06;
          if(c.x<4.5){float nl=ow>.5?max(1.,floor(2.*hw/3.5+.5)):2.,L=2.*hw/nl,k=floor((y+hw)/L+.5);if(k>.5&&k<nl-.5){float yy=y+hw-k*L;float ds=smoothstep(.0,.1,fract(t/9.))*smoothstep(.45,.35,fract(t/9.));if(ow>.5)m=bar(yy,lw)*ds;else if(c.x<2.5)m=max(bar(yy-.16,lw),bar(yy+.16,lw));else m=bar(yy,lw)*(c.x<3.5?1.:ds);}
            if(c.x<3.5)m=max(m,bar(abs(y)-hw+.35,lw*1.1));m=min(m,f);}
          // yaya geçidi ve dur çizgisi
          if(j.w>.5&&uPx<.5){float a0=t-j.x,b0=j.y-t;float za=ed(min(a0+3.4,-.4-a0)),zb=ed(min(b0+3.4,-.4-b0));float st=min(ed(.275-abs(fract(y/1.1)-.5)*1.1),ed(hw-.3-abs(y)));float odd=mod(j.w,2.);if(odd>.5)m=max(m,min(za,st));if(j.w>1.5)m=max(m,min(zb,st));
            float sa=ed(min(a0-.5,.9-a0))*(ow>.5?0.:step(y,0.)),sb=ed(min(b0-.5,.9-b0))*(ow>.5?1.:step(0.,y));float iy=ed(hw-.3-abs(y));if(odd>.5)m=max(m,min(sa,iy));if(j.w>1.5)m=max(m,min(sb,iy));}
          m*=min(1.,.45/uPx+.15);}
        o=vec4(cov,g,g*c.w,m);}`
    });
    this.scene = new T3.Scene(); this.mesh = new T3.Mesh(g, this.mat); this.mesh.frustumCulled = false; this.scene.add(this.mesh);
    this.RT = new T3.WebGLArrayRenderTarget(2048, 2048, 4, { depthBuffer: false, generateMipmaps: true, magFilter: T3.LinearFilter, minFilter: T3.LinearMipmapLinearFilter, anisotropy: Math.max(4, Main.an) });
    G.tRd.value = this.RT.texture;
    this.render(3, 0, 0, HALF); this.RT.texture.generateMipmaps = false; G.uR0.value.set(1e9, 0, 150); G.uR1.value.set(1e9, 0, 1200); G.uR2.value.set(1e9, 0, 9000);
    this.lamps(); this.traffic(q);
  },
  render(k0, x, z, h) {
    const d = this.dyn, { VX: X, VZ: Z, VS: S, VA: A, VB: B, VL, lk, lf, lit, warm, ls, nd, arms } = this; let n = 0, first = true;
    const flush = () => { this.g.instanceCount = n; this.ib.clearUpdateRanges(); this.ib.addUpdateRange(0, n * 12); this.ib.needsUpdate = true; R.setRenderTarget(this.RT, k0); if (first) { R.setClearColor(0, 0); R.clear(); first = false; } R.render(this.scene, fsCam); n = 0; };
    this.uW.value.set(x, z, h); this.mat.uniforms.uPx.value = 2 * h / 2048;
    const put = i => { const l = VL[i]; if (i >= ls[l + 1] - 1) return; const o = n * 12, k = lk[l]; d[o] = X[i]; d[o + 1] = Z[i]; d[o + 2] = X[i + 1]; d[o + 3] = Z[i + 1]; d[o + 4] = k; d[o + 5] = lit[l]; d[o + 6] = S[i]; d[o + 7] = warm[l]; d[o + 8] = A[i]; d[o + 9] = B[i]; d[o + 10] = lf[l] & 1; let zb = 0; if (k > 1 && k < 6 && lit[l] > .45 && B[i] - A[i] > 16) { if (A[i] > -1e3 && hsh(l, Math.round(A[i])) < (k < 5 ? .6 : .16)) zb |= 1; if (B[i] < 9e4 && hsh(l, Math.round(B[i])) < (k < 5 ? .6 : .16)) zb |= 2; } d[o + 11] = zb; if (++n === this.CAP) flush(); };
    if (h >= HALF) for (let i = 0; i < this.nV; i++) put(i); else this.grid.each(x - h - 20, z - h - 20, x + h + 20, z + h + 20, put); flush(); if (k0 < 3) this.mips(k0);
  },
  mips(k) { // yalnız değişen katmanın küçük kopyaları (üç katmanı birden üretmek takılma yapıyordu)
    const g = R.getContext(), T = R.properties.get(this.RT.texture).__webglTexture, F = this.fb ||= [g.createFramebuffer(), g.createFramebuffer()]; g.bindFramebuffer(g.READ_FRAMEBUFFER, F[0]); g.bindFramebuffer(g.DRAW_FRAMEBUFFER, F[1]);
    for (let l = 0, s = 2048; s > 1; l++, s >>= 1) { g.framebufferTextureLayer(g.READ_FRAMEBUFFER, g.COLOR_ATTACHMENT0, T, l, k); g.framebufferTextureLayer(g.DRAW_FRAMEBUFFER, g.COLOR_ATTACHMENT0, T, l + 1, k); g.blitFramebuffer(0, 0, s, s, 0, 0, s >> 1, s >> 1, g.COLOR_BUFFER_BIT, g.LINEAR); }
    R.state.bindFramebuffer(g.FRAMEBUFFER, null); g.bindFramebuffer(g.FRAMEBUFFER, null); R.setRenderTarget(null);
  },
  update(c, f) { // kayan pencereler, kare başına en çok biri yenilenir
    const cx = c.x + f.x * 40, cz = c.z + f.z * 40, W = [[G.uR0.value, 5, 26, 150], [G.uR1.value, 100, 260, 1200], [G.uR2.value, 1000, 1800, 9000]]; for (let k = 0; k < 3; k++) { const [u, s, d, h] = W[k], o = k ? c : { x: cx, z: cz }; if (Math.max(Math.abs(u.x - o.x), Math.abs(u.y - o.z)) > d) { const x = Math.round(o.x / s) * s, z = Math.round(o.z / s) * s, far = u.x > 1e8; u.set(x, z, h); this.render(k, x, z, h); if (!far) return; } }
  },
  lamps() {
    const extra = [], add = (x, z, h, col, I) => extra.push(x, Terrain.h(x, z) + h, z, .05, col, I);
    // Yunuseli pisti: kenar (beyaz), eşik (yeşil), son (kırmızı), taksi (mavi), PAPI
    const x0 = -5318, x1 = -3958, zc = x => -3685 - (x - x0) / 1360 * 15;
    for (let x = x0; x <= x1; x += 45) { add(x, zc(x) - 17, 1.3, 4, .55); add(x, zc(x) + 17, 1.3, 4, .55); add(x, -3742, 1.2, 5, .4); }
    for (let i = -7; i <= 7; i++) { add(x0 - 6, zc(x0) + i * 2.3, 1.3, 3, .5); add(x1 + 6, zc(x1) + i * 2.3, 1.3, 2, .5); }
    for (let k = 1; k < 9; k++) for (let i = -2; i <= 2; i++) add(x0 - 40 * k, zc(x0) + i * 1.6, 1.6, 4, .7);
    // dış dünya: yerleşim maskesinden uzak kasaba ışıkları (İstanbul'a kadar)
    const r = rng(5), M = Terrain.MO; let n = 0; for (let t = 0; t < 400000 && n < 42000; t++) { const u = r(), v = r(), x = (u - .5) * 2 * HOUT, z = (v - .5) * 2 * HOUT; if (Math.max(Math.abs(x), Math.abs(z)) < 40200) continue; const b = M[(((v * 1024) | 0) * 1024 + ((u * 1024) | 0)) * 4 + 2] / 255; if (b > .12 && r() < b * 1.5) { add(x, z, 12, r() < .5 ? .8 : .3, 5 + r() * 7); n++; } }
    const all = new Float32Array(this.lampA.length + extra.length); all.set(this.lampA); all.set(extra, this.lampA.length); const LA = this.lampA; this.lampGrid = new Grid(60).fill(LA.length / 6, i => [LA[i * 6], LA[i * 6 + 2], LA[i * 6], LA[i * 6 + 2]]);
    const g = new T3.BufferGeometry(), b = new T3.InterleavedBuffer(all, 6); g.setAttribute('position', new T3.InterleavedBufferAttribute(b, 3, 0)); g.setAttribute('aL', new T3.InterleavedBufferAttribute(b, 3, 3)); this.nLamp = all.length / 6;
    this.lampM = new T3.Points(g, wmat(POINTV + `in vec3 aL;void main(){vec3 p=position;float on=smoothstep(aL.x*.85,aL.x*.85+.12,uLamp);vec3 c=aL.y<=1.?mix(LED,SOD,aL.y):aL.y<2.5?vec3(1.,.05,.02):aL.y<3.5?vec3(.05,1.,.25):aL.y<4.5?vec3(1.,.93,.8):vec3(.1,.25,1.);
        float d=distance(p,uCam);float tw=1.-.35*smoothstep(4000.,26000.,d)*sin(uTime*(5.+aL.x*9.)+aL.x*311.);emit(p,c*aL.z*on*tw*13.,.38);}`, POINTF, { transparent: true, depthWrite: false, blending: T3.CustomBlending, blendSrc: T3.OneFactor, blendDst: T3.OneFactor }));
    this.lampM.frustumCulled = false; this.lampM.renderOrder = 5; World.add(this.lampM);
  },
  traffic(q) {
    const W = 1024, Ht = Math.ceil(this.nPath / W), a = new Float32Array(W * Ht * 4); a.set(this.P); this.P = a; const t = new T3.DataTexture(a, W, Ht, T3.RGBAFormat, T3.FloatType); t.needsUpdate = true;
    const g = new T3.BufferGeometry(), b = this.carB = new T3.InterleavedBuffer(this.cars, 6); g.setAttribute('position', new T3.InterleavedBufferAttribute(b, 3, 0)); g.setAttribute('aK', new T3.InterleavedBufferAttribute(b, 3, 3));
    const vs = POINTV + /* glsl */`in vec3 aK;uniform highp sampler2D tP;vec3 P(float i){int k=int(i+.5);return texelFetch(tP,ivec2(k%1024,k/1024),0).xyz;}
      void main(){if(aK.z>5.){gl_Position=vec4(2,2,2,1);return;}float N=position.y;float s=fract(position.z+uTime*aK.x/(N*12.5));float x=s*N;float i=min(floor(x),N-1.);vec3 a=P(position.x+i),b=P(position.x+i+1.);vec3 p=mix(a,b,x-i);vec3 d=normalize(b-a+1e-4)*sign(aK.x);p+=vec3(-d.z,0.,d.x)*aK.y;
       vec3 v=normalize(uCam-p);float f=dot(v,d);float dist=distance(p,uCam);
       vec3 head=vec3(1.,.90,.74)*(pow(sat(f),2.5)*34.+3.*sat(f+.3)),tail=vec3(1.,.035,.012)*(pow(sat(-f),.8)*7.+.4);
       vec3 night=(head+tail)*uLamp;vec3 body=aK.z<.45?vec3(.5):aK.z<.7?vec3(.05):aK.z<.85?vec3(.3,.03,.02):vec3(.04,.09,.25);
       vec3 day=body*(uKeyE*keyTr(p.y)*max(uKeyDir.y,0.)/PI*cloudShadow(p)+amb(vec3(0,1,0)))*(1.-uLamp)*step(dist,2600.);
       emit(p,night+day*0.,.36);if(dist<170.){gl_Position=vec4(2,2,2,1);return;}if(uLamp<.02){vP=1.;float sz=max(3.6*uRes.y*uPl/dist,0.);gl_PointSize=clamp(sz,1.,40.);vC=(uLamp<.02?day:night*.16+day)*min(1.,sz);if(dist>2600.&&uLamp<.02)gl_Position=vec4(2,2,2,1);}}`;
    this.carM = new T3.Points(g, wmat(vs, POINTF, { transparent: true, depthWrite: false, blending: T3.CustomBlending, blendSrc: T3.OneFactor, blendDst: T3.OneMinusSrcAlphaFactor, uniforms: { tP: { value: t } } })); this.carM.frustumCulled = false; this.carM.renderOrder = 4; World.add(this.carM);
  }
};
G.uPl = { value: 1 };
// ışık noktası: uzakta alt-piksel enerjisini koruyan gauss
const POINTV = /* glsl */`uniform float uPl;out vec3 vC;out float vP;
 void emit(vec3 p,vec3 c,float rad){float d=distance(p,uCam);vP=0.;gl_Position=projectionMatrix*viewMatrix*vec4(curve(p),1.);float px=uRes.y*uPl/d;float s=max(rad*7.*px,2.6);float fl=smoothstep(.006,.03,s/uRes.y);
  float E=px*px*1.4+px*.05;vC=c*min(E*7./(s*s),1.3)*(1.-fl*.88);if(dot(vC,vec3(1))<.004)gl_Position=vec4(2,2,2,1);gl_PointSize=min(s,uRes.y*.034);gl_Position.z-=.00002*gl_Position.w;}`;
const POINTF = /* glsl */`in vec3 vC;in float vP;out vec4 o;void main(){vec2 q=gl_PointCoord*2.-1.;float r=dot(q,q);if(vP>.5){if(abs(q.x)>.9||abs(q.y)>.55)discard;o=vec4(vC,1.);return;}if(r>1.)discard;o=vec4(vC*(exp(-r*6.5)*1.25-.0019),0.);}`;

const Buildings = {
  async load(step) {
    const b = await Data.inflate('bld'), N = 256, cnt = new Uint16Array(b.buffer.slice(0, N * N * 2)); let n = 0; for (const c of cnt) n += c;
    const o = N * N * 2, X = b.subarray(o, o + n), Z = b.subarray(o + n, o + 2 * n), W = b.subarray(o + 2 * n, o + 3 * n), D = b.subarray(o + 3 * n, o + 4 * n), A = b.subarray(o + 4 * n, o + 5 * n), H = b.subarray(o + 5 * n, o + 6 * n), F = b.subarray(o + 6 * n, o + 7 * n);
    const all = this.all = new Float32Array(n * 7), fl = this.fl = new Uint8Array(n); const cs = 80000 / N, C = this.cells = Array.from({ length: 1024 }, () => []), r = rng(3); let i = 0; this.n = n;
    for (let c = 0; c < N * N; c++) {
      const gx = c % N, gz = (c / N) | 0, L = C[(gz >> 3) * 32 + (gx >> 3)]; for (let k = 0; k < cnt[c]; k++, i++) {
        const x = (gx + (X[i] * 4 + (F[i] & 3) + .5) / 1024) * cs - HALF, z = (gz + (Z[i] * 4 + (F[i] >> 2 & 3) + .5) / 1024) * cs - HALF, h = H[i] * .75, ind = A[i] >> 7; let w = (W[i] / 16) ** 2, d = (D[i] / 16) ** 2, a = (A[i] & 127) / 128 * Math.PI; const e = Math.min(w, 40) * .35, y0 = Math.min(Terrain.h(x - e, z - e), Terrain.h(x + e, z + e), Terrain.h(x - e, z + e), Terrain.h(x + e, z - e)) - .5; const pre = i > 0 && F[i] & 32; const s = pre ? this.ls_ : r() * .998; this.ls_ = s; const y = pre ? this.ly_ : y0; this.ly_ = y; if (w < d) { const q = w; w = d; d = q; a += Math.PI / 2; } fl[i] = (F[i] >> 4 & 1) | (pre ? 2 : 0) | (ind ? 4 : 0); if (x > -5480 && x < -3800 && Math.abs(z + 3692) < 85) continue;
        all.set([x, y, z, a, w, d, h], i * 7); L.push(x, y, z, a, w, d, h, s + (ind ? 2 : h > 24 || (s > .72 && h > 10) ? 1 : 0) + (F[i] & 16 ? 4 : 0)); // tür: 0 kiremit çatı, 1 düz çatı, 2 sanayi
      }
    }
    this.grid = new Grid(50).fill(n, i => { const o = i * 7; if (!all[o + 4]) return null; const e = Math.hypot(all[o + 4], all[o + 5]) / 2; return [all[o] - e, all[o + 2] - e, all[o] + e, all[o + 2] + e]; });
    await step('305 bin bina parçası yerleştiriliyor');
  },
  // (x,z,r) dairesi binaya giriyorsa f(nx,nz,derinlik,yükseklik)
  hit(x, z, r, f) { const A = this.all; this.grid.each(x - r, z - r, x + r, z + r, i => { const o = i * 7, c = Math.cos(A[o + 3]), s = Math.sin(A[o + 3]), dx = x - A[o], dz = z - A[o + 2], u = c * dx + s * dz, v = -s * dx + c * dz, W = A[o + 4] / 2, D = A[o + 5] / 2, qu = clamp(u, -W, W), qv = clamp(v, -D, D); let nu = u - qu, nv = v - qv, d = Math.hypot(nu, nv), p; if (d > r) return; if (d > 1e-4) { nu /= d; nv /= d; p = r - d; } else { const a = W - Math.abs(u), b = D - Math.abs(v); if (a < b) { nu = Math.sign(u) || 1; nv = 0; p = a + r; } else { nu = 0; nv = Math.sign(v) || 1; p = b + r; } } f(c * nu - s * nv, s * nu + c * nv, p, A[o + 1] + A[o + 6], i); }); },
  inside(x, z, r) { let k = false; this.hit(x, z, r, () => { k = true; }); return k; },
  // ışın: engele kadar uzaklık (yoksa L)
  ray(x, y, z, dx, dy, dz, L) { const A = this.all; let best = L; for (let t0 = 0; t0 < best; t0 += 45) { const t1 = Math.min(t0 + 45, best), xa = x + dx * t0, xb = x + dx * t1, za = z + dz * t0, zb = z + dz * t1; this.grid.each(Math.min(xa, xb), Math.min(za, zb), Math.max(xa, xb), Math.max(za, zb), i => { const o = i * 7, c = Math.cos(A[o + 3]), s = Math.sin(A[o + 3]), px = x - A[o], pz = z - A[o + 2], u = c * px + s * pz, v = -s * px + c * pz, du = c * dx + s * dz, dv = -s * dx + c * dz; let a = 0, b = best; for (const [p, d, lo, hi] of [[u, du, -A[o + 4] / 2, A[o + 4] / 2], [v, dv, -A[o + 5] / 2, A[o + 5] / 2], [y, dy, A[o + 1] - 9, A[o + 1] + A[o + 6] + 1.5]]) { if (Math.abs(d) < 1e-6) { if (p < lo || p > hi) return; continue; } let m = (lo - p) / d, M = (hi - p) / d; if (m > M) [m, M] = [M, m]; a = Math.max(a, m); b = Math.min(b, M); if (a > b) return; } best = Math.min(best, a); }); } return best; },
  build() {
    const P = [], U = [], I = []; const quad = (a, b, c, d, u) => { const k = P.length / 3; P.push(...a, ...b, ...c, ...d); for (let i = 0; i < 4; i++) U.push(u); I.push(k, k + 1, k + 2, k, k + 2, k + 3); };
    // y: 0 taban, 1 saçak, 2 mahya; yüz kodu: 0..3 duvar, 4..7 çatı
    const c = [[-.5, 0, .5], [.5, 0, .5], [.5, 0, -.5], [-.5, 0, -.5]], up = v => [v[0], 1, v[2]]; for (let i = 0; i < 4; i++) { const a = c[i], b = c[(i + 1) % 4]; quad(a, b, up(b), up(a), i); }
    const e = c.map(up), r0 = [-1, 2, 0], r1 = [1, 2, 0]; quad(e[0], e[1], r1, r0, 4); quad(e[1], e[2], r1, r1, 5); quad(e[2], e[3], r0, r1, 6); quad(e[3], e[0], r0, r0, 7);
    const pos = new T3.Float32BufferAttribute(P, 3), face = new T3.Float32BufferAttribute(U, 1);
    this.mat = wmat(LIT + /* glsl */`in float aF;in vec4 iA,iB;out vec3 vW,vN;out vec4 vU;flat out vec4 vB;flat out float vF;flat out vec2 vG;
      void main(){float c=cos(iA.w),s=sin(iA.w);float shf=step(4.,iB.w),ty=floor(iB.w)-4.*shf;float w=iB.x,d=iB.y,h=iB.z;float rh=ty<.5?min(d*.24,5.):0.;vec3 q;float base=-9.;
       if(position.y<.5)q=vec3(position.x*w,base,position.z*d);else if(position.y<1.5)q=vec3(position.x*w,h,position.z*d);else q=vec3(position.x*(w*.5-d*.45),h+rh,0.);
       int f=int(aF+.5);vec3 n;if(f==0)n=vec3(0,0,1);else if(f==1)n=vec3(1,0,0);else if(f==2)n=vec3(0,0,-1);else if(f==3)n=vec3(-1,0,0);else{n=f==4?vec3(0,d*.5,rh):f==6?vec3(0,d*.5,-rh):f==5?vec3(rh,d*.45,0):vec3(-rh,d*.45,0);n=normalize(n);}
       float u=(f==0||f==2||f==4||f==6)?q.x*(f==0||f==4?1.:-1.)+w*.5:q.z*(f==1||f==5?-1.:1.)+d*.5;
       vU=vec4(u,q.y,(f==0||f==2||f==4||f==6)?w:d,h);mat2 r=mat2(c,s,-s,c);q.xz=r*q.xz;n.xz=r*n.xz;vN=n;vB=vec4(iB.xyz,fract(iB.w));vF=ty+(f>3?10.:0.)+shf*100.;vW=q+iA.xyz;vG=uDepthOnly>.5?vec2(0):distance(iA.xyz,uCam)>2500.?textureLod(tRd,vec3(iA.xz/80000.+.5,3.),0.).gb:roads(iA.xz).gb;gl_Position=projectionMatrix*viewMatrix*vec4(curve(vW),1.);}`,
      LIT + /* glsl */`in vec3 vW,vN;in vec4 vU;flat in vec4 vB;flat in float vF;flat in vec2 vG;out vec4 o;
      void main(){if(uDepthOnly>.5){o=vec4(1);return;}
       float s=vB.w,ty=mod(vF,10.);vec3 n=normalize(vN),a,em=vec3(0);float dist=distance(vW,uCam),spec=0.,ao=1.,mao=1.;gHz=1.;vec3 lc=mix(LED,SOD,vG.y/max(vG.x,.02));
       float dk=step(99.,vF);if(mod(vF,100.)>9.){ // çatı
        if(ty<.5){a=mix(vec3(.235,.075,.042),vec3(.33,.135,.075),h11(s*77.));a=mix(a,vec3(.16,.10,.08),step(.86,h11(s*31.)));vec2 q=vec2(vU.x,(vU.y-vU.w)*2.3)/3.7+s*3.;vec4 t=ph(q,6.);a*=t.rgb*(.62+.76*t.a);gRo=.80;if(dist<160.){float kk=smoothstep(160.,70.,dist);vec4 b=pm(q,6.);vec3 tg=normalize(cross(vec3(0,1,0),n));n=normalize(n+(tg*b.x+cross(n,tg)*b.y)*1.1*kk);gRo=mix(gRo,b.z*.92,kk);mao=mix(1.,b.w,kk);}a*=.8+.4*texture(tN2,vW.xz/21.).r;}
        else{a=ty>1.5?mix(vec3(.36,.37,.38),vec3(.50,.51,.52),h11(s*9.)):vec3(.20,.195,.19);if(ty>1.5&&h11(s*5.)>.8)a=vec3(.12,.20,.32);a*=.7+.6*texture(tN2,vW.xz/33.).r;if(ty>1.5){gRo=.42;gMe=.65;}else{a*=ph(vW.xz/3.4,10.).rgb;gRo=.88;}vec2 e=min(vU.xy*0.+vec2(vU.x,vU.z-vU.x),20.);float pk=ty>1.5?0.:step(.92,h21(floor(vW.xz/3.)+s))*exp(-dist/900.);a=mix(a,vec3(.03,.05,.09),pk);gRo=mix(gRo,.10,pk);}
        float line=snowLine();{float sk=smoothstep(line-100.,line+250.,vW.y)*(.80+.2*h11(s*13.));a=mix(a,vec3(.78,.81,.86),sk);gRo=mix(gRo,.62,sk);gMe*=1.-sk;n=normalize(mix(n,normalize(vN),sk*.8));}
        em=a*lc*vG.x*uLamp*.16;
       }else{
        float v=vU.y,u=vU.x,W=vU.z,H=vU.w;float k=h11(s*53.);
        a=k<.24?vec3(.56,.50,.39):k<.42?vec3(.62,.59,.53):k<.55?vec3(.55,.38,.27):k<.68?vec3(.58,.46,.25):k<.80?vec3(.42,.42,.42):k<.9?vec3(.36,.42,.40):vec3(.47,.27,.21);if(ty>1.5)a=mix(vec3(.45,.46,.47),vec3(.28,.34,.42),step(.7,k));a*=.82;
        if(ty<1.5){float bw=W/max(floor(W/3.1),1.),fh=H/max(floor(H/3.05),1.);vec2 g=vec2(u/bw,v/fh),id=floor(g),f=fract(g);vec2 aa=fwidth(g)*.75+1e-4;float far=smoothstep(.35,1.1,max(aa.x,aa.y));
         float wx=smoothstep(.20-aa.x,.20+aa.x,f.x)*(1.-smoothstep(.80-aa.x,.80+aa.x,f.x)),wy=smoothstep(.30-aa.y,.30+aa.y,f.y)*(1.-smoothstep(.82-aa.y,.82+aa.y,f.y));float win=wx*wy*step(0.,v);
         float bal=step(.62,h21(vec2(id.x,s*91.)))*(1.-far);win=mix(win,step(.0,v)*smoothstep(.06,.1,f.x)*(1.-smoothstep(.9,.94,f.x))*smoothstep(.32,.36,f.y)*(1.-smoothstep(.93,.96,f.y)),bal);
         float rl=(1.-smoothstep(.0,.05+aa.y,abs(f.y-.02)))*(1.-far)*.25;a*=1.-rl;a*=.86+.22*texture(tN2,vec2(u*.03+s*7.,v*.03)).r;
         float wa=mix(win,.33,far);vec3 wl=a;a=mix(a,vec3(.022,.028,.034),wa);spec=wa*1.0;float nk=1.-smoothstep(110.,230.,dist),shp=0.,ml=k>=.9?9.:k>=.68&&k<.80?10.:5.,wq=0.;vec2 mq=vec2(u,v)/(ml>9.5?2.7:ml>8.5?3.:2.8)+s*7.;vec3 sgc=vec3(0);
         if(nk>0.&&v>0.){vec3 tg=cross(vec3(0,1,0),n),Vd=(vW-uCam)/dist;vec2 lv=vec2(dot(Vd,tg),Vd.y)/max(-dot(Vd,n),.12),c=f*vec2(bw,fh),lo=vec2(.22*bw,.30*fh),hi=vec2(.78*bw,.84*fh);float q=h21(id+s*37.),px=max(fwidth(u),.002),sid=floor(u/(bw*2.));bool gf=id.y<.5;shp=gf&&dk>.5&&W>2.8?1.:0.;float B=shp>.5?0.:step(.62,h21(vec2(id.x,s*91.)))*(gf?0.:1.);
          if(B>.5){lo=vec2(.12*bw,.03*fh);hi=vec2(.88*bw,.86*fh);}if(shp>.5){lo=vec2(.05*bw,.10);hi=vec2(.95*bw,.74*fh);}
          float sk=smoothstep(.46,.72,texture(tN2,vec2(u*.10+s*5.,v*.012)).g)*(.35+.65*smoothstep(.2,.9,1.-c.y/fh))+.6*smoothstep(H-1.1,H,v)*smoothstep(.35,.7,texture(tN2,vec2(u*.3,s)).g);vec3 w=wl*ph(mq,ml).rgb*(1.-.30*smoothstep(1.1,.0,v+.5*texture(tN2,vec2(u*.2,s)).r-.2))*mix(vec3(1),vec3(.78,.75,.71),sk*.55),fc=h11(s*47.)>.45?vec3(.62,.62,.60):vec3(.17,.09,.05);float in1=min(min(c.x-lo.x,hi.x-c.x),min(c.y-lo.y,hi.y-c.y)),gm=0.;
          if(in1>0.){float dp=shp>.5?.30:.17;vec2 g=c+lv*dp;float in2=min(min(g.x-lo.x,hi.x-g.x),min(g.y-lo.y,hi.y-g.y));if(in2<0.)w*=g.y>hi.y?.38:.60;else{float mx=(lo.x+hi.x)*.5,fr=smoothstep(.052+px,.052-px,in2);fr=max(fr,smoothstep(.030+px,.030-px,abs(g.x-mx)));if(shp<.5)fr=max(fr,smoothstep(.022+px,.022-px,abs(g.y-mix(lo.y,hi.y,.72)))*step(.5,h11(s*61.)));
            vec3 gl=vec3(.020,.025,.029);float cu=step(.42,q)*(1.-shp);float cx=abs(g.x-mx)/(hi.x-lo.x)*2.,cv=smoothstep(.30+.5*fract(q*7.),.36+.5*fract(q*7.),cx)+step(.85,q);gl=mix(gl,mix(vec3(.46,.42,.35),vec3(.38,.20,.14),step(.8,fract(q*13.)))*(.72+.28*sin(g.x*34.+q*9.)),sat(cv)*cu*.55);
            if(shp>.5){float sq=h11(sid+s*17.);if(sq>.80&&uLit<.5||sq>.93){gl=vec3(.30,.31,.32)*(.75+.35*smoothstep(.2,.8,abs(fract(g.y*9.)*2.-1.)));}else{gl=mix(vec3(.03),vec3(.22,.17,.11)*(.5+h21(floor(g*vec2(4.,3.))+sid)),step(g.y,1.15)*.8);}}
            w=mix(gl,fc,fr);gm=(1.-fr)*(1.-.45*sat(cv)*cu);}}
          else{wq=1.;float sl=step(lo.x-.06,c.x)*step(c.x,hi.x+.06)*smoothstep(lo.y-.10-px,lo.y-.10+px,c.y)*step(c.y,lo.y);if(B<.5&&shp<.5){w=mix(w,vec3(.55,.53,.49),sl);wq*=1.-sl;}w=mix(w,w*.62,step(c.y,.0+.05)*(1.-step(c.y,.0-.05)));if(q>.88&&!gf&&B<.5){vec2 k=c-vec2(hi.x+.02,lo.y-.42);if(abs(k.x)<.36&&abs(k.y)<.24){float rr=length(k-vec2(-.08,0.));w=vec3(.66)*(.55+.45*smoothstep(.185,.20,rr))*(.9+.1*step(.5,fract(rr*22.)));}}}
          if(B>.5){float slb=step(c.y,.14)+step(fh-.02,c.y);w=mix(w,wl*1.12,sat(slb));gm*=1.-sat(slb);if(c.y>.14&&c.y<1.08&&c.x>.03*bw&&c.x<.97*bw){float solid=step(.66,h11(s*83.));float br=max(smoothstep(.016+px,.016,abs(fract(c.x/.13)-.5)*.13),smoothstep(.03+px,.03,abs(c.y-1.05)));br=mix(br,1.,solid);br=mix(br,.4*(1.-solid)+solid,smoothstep(.03,.10,px));w=mix(w,mix(vec3(.07),mix(wl*.8,vec3(.14,.24,.22),step(.5,h11(s*29.))),solid),br);gm*=1.-br;}}
          if(shp>.5){float sq=h11(sid+s*77.);sgc=sq<.22?vec3(.75,.05,.03):sq<.40?vec3(.04,.18,.55):sq<.55?vec3(.04,.36,.16):sq<.75?vec3(.80,.78,.70):sq<.88?vec3(.82,.42,.03):vec3(.05,.05,.06);if(c.y>.77*fh&&c.y<.97*fh){float gx=fract(u/(bw*2.)),tx=step(.14,gx)*step(gx,.14+.5*h11(sid*3.+s)+.2)*step(.82*fh,c.y)*step(c.y,.92*fh)*step(.32,h21(vec2(floor(u*5.),sid)))*(.4+.6*step(.3,fract(u*5.)));w=mix(wl*.8,vec3(.10),.6);gm=0.;}else if(in1>0.)gm*=.7;}
          if(wq>0.&&dist<130.){float kk=wq*smoothstep(130.,55.,dist);vec4 b=pm(mq,ml);n=normalize(n+(tg*b.x+vec3(0,1,0)*b.y)*1.35*kk);gRo=mix(gRo,b.z*.96,kk);mao=mix(1.,b.w,kk);}
          a=mix(a,w,nk);win=mix(win,gm,nk);spec=mix(spec,gm,nk);}
         if(spec>.01){gF0=mix(.04,.17,spec);gHz=mix(1.,.35,spec);vec2 hq=h22(id+s*61.)-.5;float wv=texture(tN2,vec2(u,v)*.07+s*3.).r-.5;n=normalize(n+(cross(vec3(0,1,0),n)*(hq.x*.05+wv*.05)+vec3(0,hq.y*.03+wv*.04,0))*spec);}
         if(uLit>.003&&v>0.){float r=h31(vec3(id,s*517.+vF*3.+floor(n.x*2.)));float on=step(r,uLit*(.55+.9*h11(s*19.)));float t=h31(vec3(id.yx,s*217.));vec3 c=t<.62?vec3(1.,.52,.20):t<.86?vec3(1.,.72,.42):t<.96?vec3(.72,.88,1.):vec3(.35,.5,1.)*(.7+.3*sin(uTime*7.+t*900.));
          float b=(.35+1.1*h21(id+s*3.));vec3 near=c*on*b*win*(.55+.45*f.y);vec3 mean=vec3(1.,.72,.44)*uLit*.13;em+=mix(near*.62,mean*(.25+1.5*h11(s*23.)),far)*.62;
          if(shp>.5&&nk>0.){float si=floor(u/(bw*2.)),sq=h11(si+s*17.);vec2 g=vec2(u,id.y+f.y)*vec2(1.,fh);float rf=.35+.65*smoothstep(.0,.12,abs(fract(g.y*2.1)-.5))*(.55+.45*h21(floor(g*vec2(5.,2.1))+si));em+=mix(vec3(1.,.72,.42),vec3(.80,.92,1.),step(.62,h11(si*3.+s)))*win*sat(uLit*3.)*nk*step(sq,.80)*rf*mix(1.,.55,step(1.2,g.y)*step(.5,sq))*.20;}if(nk<1.&&id.y<.5&&dk>.5){float sg=h11(floor(u/6.)+s*77.);vec3 q=sg<.5?vec3(1.,.85,.62):sg<.68?vec3(1.,.12,.06):sg<.82?vec3(.1,.5,1.):vec3(.15,1.,.45);em+=q*(1.-nk)*smoothstep(.55,.6,f.y+far)*sat(uLit*3.)*(sg<.5?.8:1.1)*.8;}}
        }else{vec2 mq=vec2(u,v)/2.7;a*=mix(vec3(1),ph(mq,11.).rgb,.55*exp(-dist/300.));gRo=k>.7?.46:.40;gMe=k>.7?0.:.70;if(k<=.7)a*=1.25;if(dist<200.){float kk=smoothstep(200.,70.,dist);vec4 b=pm(mq,11.);n=normalize(n+(cross(vec3(0,1,0),n)*b.x+vec3(0,1,0)*b.y)*1.1*kk);mao=mix(1.,b.w,kk);}float g=step(.78,h11(floor(u/7.)+s*7.))*step(2.,v)*step(v,4.5);em+=vec3(1.,.8,.5)*g*uLamp*.4;}
        em+=a*lc*vG.x*uLamp*.17*exp(-max(v,0.)/7.);ao=mix(.45,1.,smoothstep(0.,12.,v));}
       o=vec4(shade(a,n,vW,ao*mao,spec)+em,1.);}`, { side: T3.FrontSide });
    this.meshes = []; this.cells.forEach((L, i) => {
      if (!L.length) return; const g = new T3.InstancedBufferGeometry(); g.setAttribute('position', pos); g.setAttribute('aF', face); g.setIndex(I);
      // büyükten küçüğe sırala: uzaktaki parçada yalnız görünecek kadar büyük binalar çizilir
      const nb = L.length / 8, S = new Float32Array(nb), ord = new Uint32Array(nb); for (let k = 0; k < nb; k++) { ord[k] = k; S[k] = Math.max(L[k * 8 + 4], L[k * 8 + 5]) + L[k * 8 + 6] * 1.4; } ord.sort((a, b) => S[b] - S[a]); const F = new Float32Array(L.length); for (let k = 0; k < nb; k++) for (let q = 0; q < 8; q++) F[k * 8 + q] = L[ord[k] * 8 + q]; const cut = new Float32Array(nb); for (let k = 0; k < nb; k++) cut[k] = S[ord[k]];
      const ib = new T3.InstancedInterleavedBuffer(F, 8); g.setAttribute('iA', new T3.InterleavedBufferAttribute(ib, 4, 0)); g.setAttribute('iB', new T3.InterleavedBufferAttribute(ib, 4, 4)); g.instanceCount = L.length / 8;
      const x = (i % 32 + .5) * 2500 - HALF, z = (((i / 32) | 0) + .5) * 2500 - HALF, y = Terrain.h(x, z); g.boundingSphere = new T3.Sphere(new V3(x, y, z), 2100); const m = new T3.Mesh(g, this.mat); m.layers.enable(1); m.userData.c = g.boundingSphere.center; m.userData.cut = cut; this.meshes.push(m); World.add(m);
    }); this.cells = null;
  },
  update(c, far, px) { // px: bir metrenin 1 m uzakta kapladığı piksel; ~2.6 pikselden küçük kalan bina çizilmez
    for (const m of this.meshes) { const p = m.userData.c, d = Math.hypot(p.x - c.x, p.z - c.z, (p.y - c.y)); m.visible = d < far; if (!m.visible) continue; m.renderOrder = -4 + d / 1e5;
      const near = Math.max(0, d - 1500), C = m.userData.cut, s = near * 2.6 / px; let a = 0, b = C.length; while (a < b) { const k = (a + b) >> 1; C[k] > s ? a = k + 1 : b = k; } m.geometry.instanceCount = Math.max(a, 1); m.visible = a > 0; } }
};

// ── yakın gölge haritası
const Shadow = {
  init(q) { this.on = q >= 2; const s = q >= 3 ? 4096 : 2048; this.rt = new T3.WebGLRenderTarget(this.on ? s : 4, this.on ? s : 4, { depthTexture: new T3.DepthTexture(this.on ? s : 4, this.on ? s : 4, T3.UnsignedIntType) }); this.dummy = new T3.DataTexture(new Uint8Array([255, 255, 255, 255]), 1, 1); this.dummy.needsUpdate = true; G.tSh.value = this.dummy; this.cam = new T3.OrthographicCamera(-240, 240, 240, -240, 10, 2400); this.cam.layers.set(1); },
  update(cam, fwd) {
    const on = this.on && G.uKeySun.value > .5 && G.uKeyDir.value.y > .035 && cam.y - Terrain.h(cam.x, cam.z) < 3500; G.uShOn.value = on ? 1 : 0; G.tSh.value = this.dummy; if (!on) return;
    const half = 240, L = G.uKeyDir.value, c = new V3(cam.x + fwd.x * half * .6, 0, cam.z + fwd.z * half * .6), t = half * 2 / this.rt.width; c.y = Terrain.h(c.x, c.z);
    if (this.lc && this.lc.distanceTo(c) < 22 && this.ld.distanceTo(L) < .003) { G.tSh.value = this.rt.depthTexture; return; } this.lc = c.clone(); this.ld = L.clone(); // sahne durağan: harita ancak kayınca yenilenir
    const k = this.cam; k.up.set(0, 1, 0); k.position.copy(L).multiplyScalar(1200).add(c); k.lookAt(c); k.updateMatrixWorld(); const v = c.clone().applyMatrix4(k.matrixWorldInverse), ox = Math.round(v.x / t) * t - v.x, oy = Math.round(v.y / t) * t - v.y; k.position.add(new V3(ox, oy, 0).applyQuaternion(k.quaternion).negate()); k.updateMatrixWorld();
    G.uShM.value.multiplyMatrices(k.projectionMatrix, k.matrixWorldInverse); G.uDepthOnly.value = 1; R.setRenderTarget(this.rt); R.clear(); R.render(World, k); G.uDepthOnly.value = 0; G.tSh.value = this.rt.depthTexture;
  }
};

// ── ağaçlar: kamerayı izleyen sonsuz ızgara
const Trees = {
  build(q) {
    Flora.init(q); Flora.grass(q); const n = [0, 80, 150, 220][q], sp = 11; this.on = n > 0; if (!n) return; const g = Flora.quad(); const id = new Float32Array(n * n * 2); for (let i = 0; i < n * n; i++) { id[i * 2] = i % n - n / 2; id[i * 2 + 1] = ((i / n) | 0) - n / 2; } g.setAttribute('iG', new T3.InstancedBufferAttribute(id, 2)); g.instanceCount = n * n;
    this.mat = Flora.mat(/* glsl */`in vec2 iG;out vec3 vW;out vec2 vU;flat out vec4 vI;flat out vec3 vR;uniform vec2 uGr;uniform vec3 uNr;${Flora.IMV}
      void main(){vec2 c=floor(uCam.xz/uGr.x)+iG;vec2 h=h22(c),h2=h22(c+71.3);vec2 p=(c+h)*uGr.x;{vec2 e=p-uCam.xz;if(length(e)>uGr.x*uGr.y*.5||length(p-uNr.xy)<uNr.z*.86||uDepthOnly<.5&&dot(e,uF.xz)<length(e)*.35*length(uF.xz)-30.&&uF.y>-.6){gl_Position=vec4(2,2,2,1);return;}}vec2 uv=p/80000.+.5;vec4 m=textureLod(tMk,vec3(uv,0.),0.);vec4 r=roads(p);
       float den=smoothstep(.15,.75,m.g)*.96+.045*(1.-m.g);den*=step(m.r,.3)*step(r.r,.15)*step(.5,max(abs(p.x+4638.)/760.,abs(p.y+3692.)/95.)-.5);float y=heightAt(p);den*=1.-smoothstep(1850.,2150.,y+h.x*200.);float d=length(p-uCam.xz);float fade=1.-smoothstep(uGr.x*uGr.y*.40,uGr.x*uGr.y*.5,d);
       fade*=smoothstep(uNr.z*.86,uNr.z*1.02,length(p-uNr.xy));float ex=step(h2.x,den)*fade;if(ex<.02){gl_Position=vec4(2,2,2,1);return;}
       float con=smoothstep(700.,1400.,y+(h2.y-.5)*700.);float H=mix(8.+7.*h.y,12.+12.*h.y,con)*(.5+.5*smoothstep(.1,.6,m.g))*ex;imp(vec3(p.x,y-.4,p.y),H,mix(H*.42,H*.24,con),step(.5,con),h2.y,position.xy);}`, Flora.IMF, { uniforms: { uGr: { value: new V2(sp, n) }, uNr: this.uNr = { value: new V3(0, 0, 0) }, tIm: Flora.tIm } });
    this.mesh = new T3.Mesh(g, this.mat); this.mesh.frustumCulled = false; this.mesh.layers.enable(1); this.mesh.renderOrder = -4.5; World.add(this.mesh);
  },
  update(agl) { if (this.on) this.mesh.visible = agl < 1500; }
};
