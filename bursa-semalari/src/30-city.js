// ───────────────────────── Şehir: 256 bin gerçek bina, 5000+ km yol, sokak lambaları, trafik ─────────────────────────
G.uDepthOnly = { value: 0 };
const LIT = /* glsl */`uniform float uDepthOnly;
vec3 shade(vec3 a,vec3 n,vec3 P,float ao,float spec){float d=distance(P,uCam);float nl=max(dot(n,uKeyDir),0.);float sh=nl>0.?cloudShadow(P)*terrShadow(P):0.;if(nl>0.&&d<5000.)sh*=nearShadow(P,n*.4);
 vec3 kl=uKeyE*keyTr(P.y);vec3 c=a/PI*kl*nl*sh+a*amb(n)*ao+a*flashL(P)*.5;
 if(spec>0.){vec3 V=normalize(P-uCam);vec3 r=reflect(V,n);float F=.04+.96*pow(1.-max(dot(n,-V),0.),5.);c+=spec*F*(r.y>0.?sky(r):vec3(0));c+=spec*kl*sh*nl*pow(max(dot(r,uKeyDir),0.),180.)*6.;}return c;}
vec3 hsv(float h,float s,float v){vec3 k=abs(fract(h+vec3(0,2./3.,1./3.))*6.-3.)-1.;return v*mix(vec3(1),sat(k),s);}`;
const World = new T3.Scene(); World.matrixWorldAutoUpdate = true;

const SPACING = [34, 34, 34, 34, 42, 42, 60], HW = [13, 11, 9, 6.5, 4.6, 3.1, 2.2];
const Roads = {
  async load(step) {
    const b = await Data.inflate('roads'), dv = new DataView(b.buffer), cnt = []; for (let i = 0; i < 7; i++) cnt.push(dv.getUint32(i * 4, true));
    let pa = 36, pb = 36 + dv.getUint32(28, true); const va = () => { let r = 0, s = 0, c; do { c = b[pa++]; r |= (c & 127) << s; s += 7; } while (c & 128); return r & 1 ? -(r + 1) >> 1 : r >> 1; }, vb = () => { let r = 0, s = 0, c; do { c = b[pb++]; r |= (c & 127) << s; s += 7; } while (c & 128); return r & 1 ? -(r + 1) >> 1 : r >> 1; };
    const seg = [], lamps = [], paths = [], cars = []; let px = 0, pz = 0, tex = 0; const rnd = rng(11); this.lines = [];
    for (let k = 0; k < 7; k++) for (let q = 0; q < cnt[k]; q++) {
      const n = va() + 2, L = new Float32Array(n * 2); for (let i = 0; i < n; i++) { px += vb(); pz += vb(); L[i * 2] = px * 2.5; L[i * 2 + 1] = pz * 2.5; }
      if (k < 4) this.lines.push([k, L]);
      const mid = (n >> 1) * 2, m = Terrain.mask(L[mid], L[mid + 1]); let lit = sstep(.04, .4, m[2]); if (k < 3) lit = Math.max(lit, .3); else if (k === 3) lit = Math.max(lit, .12);
      const cell = Math.sin(Math.floor(L[0] / 1700) * 12.9898 + Math.floor(L[1] / 1700) * 78.233) * 43758.5453, ch = cell - Math.floor(cell); const warm = clamp((k < 2 ? .75 : ch > .45 ? .85 : .2) + (rnd() - .5) * .25, 0, 1);
      let s = 0; const sp = SPACING[k]; let total = 0;
      for (let i = 0; i < n - 1; i++) {
        const x0 = L[i * 2], z0 = L[i * 2 + 1], x1 = L[i * 2 + 2], z1 = L[i * 2 + 3], len = Math.hypot(x1 - x0, z1 - z0); if (len < .1) continue;
        seg.push(x0, z0, x1, z1, k, lit, s, warm);
        if (lit > .13 && k < 6 || lit > .7) for (let t = (Math.floor(s / sp) + .5) * sp; t < s + len; t += sp) if (t >= s) {
          if (lit < .4 && rnd() > lit * 2.2) continue;
          const f = (t - s) / len, dx = (x1 - x0) / len, dz = (z1 - z0) / len, side = (Math.round(t / sp) & 1 ? 1 : -1) * (HW[k] + .5), x = x0 + (x1 - x0) * f - dz * side, z = z0 + (z1 - z0) * f + dx * side;
          lamps.push(x, 0, z, ch * .7 + rnd() * .3, warm, (k < 3 ? 1.5 : k < 5 ? 1 : .62) * (.8 + rnd() * .4));
        }
        s += len;
      }
      total = s;
      if (k < 5 && total > 160) { // trafik yolları
        const st = 25, cntp = Math.floor(total / st) + 1, start = tex; let i = 0, acc = 0, len = Math.hypot(L[2] - L[0], L[3] - L[1]);
        for (let p = 0; p < cntp; p++) { const t = Math.min(p * st, total - .01); while (t > acc + len && i < n - 2) { acc += len; i++; len = Math.hypot(L[i * 2 + 2] - L[i * 2], L[i * 2 + 3] - L[i * 2 + 1]); } const f = len ? (t - acc) / len : 0, x = lerp(L[i * 2], L[i * 2 + 2], f), z = lerp(L[i * 2 + 1], L[i * 2 + 3], f); paths.push(x, Terrain.h(x, z) + .9, z, 0); tex++; }
        const dens = [1 / 70, 1 / 60, 1 / 48, 1 / 75, 1 / 240][k] * (k === 0 ? 1 : .22 + lit), nc = total * dens, N = Math.floor(nc) + (rnd() < nc % 1 ? 1 : 0);
        for (let c = 0; c < N; c++) { const dir = rnd() < .5 ? 1 : -1; cars.push(start, cntp - 1, rnd(), dir * [30, 24, 15, 13, 10][k] * (.8 + rnd() * .45), HW[k] * (.25 + .5 * rnd()), rnd()); }
      }
    }
    for (let i = 0; i < lamps.length; i += 6) lamps[i + 1] = Terrain.h(lamps[i], lamps[i + 2]) + 8;
    this.seg = new Float32Array(seg); this.lampA = new Float32Array(lamps); this.paths = paths; this.cars = new Float32Array(cars); this.nPath = tex; await step('Sokak lambaları bağlanıyor');
  },
  build(q) {
    const n = this.seg.length / 8, g = this.g = new T3.InstancedBufferGeometry(); g.setAttribute('position', new T3.Float32BufferAttribute([0, -1, 0, 1, -1, 0, 1, 1, 0, 0, 1, 0], 3)); g.setIndex([0, 1, 2, 0, 2, 3]);
    this.dyn = new Float32Array(this.seg.length); this.ib = new T3.InstancedInterleavedBuffer(this.dyn, 8); this.ib.setUsage(T3.DynamicDrawUsage); g.setAttribute('aS', new T3.InterleavedBufferAttribute(this.ib, 4, 0)); g.setAttribute('aC', new T3.InterleavedBufferAttribute(this.ib, 4, 4));
    this.uW = { value: new V3() };
    this.mat = new T3.ShaderMaterial({
      glslVersion: T3.GLSL3, depthTest: false, depthWrite: false, side: T3.DoubleSide, blending: T3.CustomBlending, blendEquation: T3.MaxEquation, blendSrc: T3.OneFactor, blendDst: T3.OneFactor, uniforms: { uW: this.uW, uPx: { value: 1 } },
      vertexShader: `in vec4 aS,aC;uniform vec3 uW;uniform float uPx;out vec2 q;flat out vec4 c;flat out float hw,ln;void main(){float H[7]=float[7](13.,11.,9.,6.5,4.6,3.1,2.2);hw=H[int(aC.x)];c=aC;vec2 a=aS.xy,b=aS.zw,d=b-a;ln=length(d);d/=ln;vec2 n=vec2(-d.y,d.x);float e=max(hw+24.,uPx*2.5);
        float s=mix(-e,ln+e,position.x);q=vec2(s,position.y*e);vec2 p=a+d*s+n*q.y;gl_Position=vec4((p-uW.xy)/uW.z,0.,1.);}`,
      fragmentShader: `in vec2 q;flat in vec4 c;flat in float hw,ln;out vec4 o;uniform float uPx;
       void main(){float ex=max(max(-q.x,q.x-ln),0.);float r=length(vec2(ex,q.y));float w=max(hw,uPx*.55);float cov=clamp((w-r)/uPx+.5,0.,1.)*min(1.,hw/(uPx*.55));if(c.x>5.5)cov*=.6;
        float S=c.x<3.5?34.:c.x<5.5?42.:60.;float t=q.x+c.z;float fl=mod(t,S)-S*.5;float side=(mod(floor(t/S)+floor(.5),2.)<.5?-1.:1.)*hw*.8;
        float I=c.x<2.5?1.:c.x<4.5?.72:.5;float pool=1.15/(1.+pow(length(vec2(fl,q.y-side))/8.5,2.5));float av=.34*exp(-r*r/(420.+uPx*uPx*2.));float g=mix(pool*exp(-ex*ex/60.)+av*.35,av,smoothstep(2.,7.,uPx))*I*c.y;
        float ln=0.;if(uPx<3.&&c.x<4.5&&ex<=0.){float y=abs(q.y);ln=(1.-smoothstep(.2,.2+uPx*.7,abs(y-hw*.5)))*step(.45,fract(t/12.))*.7;ln=max(ln,(1.-smoothstep(.15,.15+uPx*.7,abs(y-hw*.94))));if(c.x<3.5)ln=max(ln,1.-smoothstep(.5,.5+uPx*.6,y));ln*=min(1.,.45/uPx+.15);}
        o=vec4(cov,g,g*c.w,ln);}`
    });
    this.scene = new T3.Scene(); this.mesh = new T3.Mesh(g, this.mat); this.mesh.frustumCulled = false; this.scene.add(this.mesh);
    this.RT = new T3.WebGLArrayRenderTarget(2048, 2048, 3, { depthBuffer: false, generateMipmaps: true, minFilter: T3.LinearMipmapLinearFilter, anisotropy: Main.an });
    G.tRd.value = this.RT.texture;
    this.render(2, 0, 0, HALF); this.RT.texture.generateMipmaps = false; G.uR0.value.set(1e9, 0, 1600); G.uR1.value.set(1e9, 0, 9000);
    this.lamps(); this.traffic(q);
  },
  render(k0, x, z, h) {
    const s = this.seg, d = this.dyn, e = h + 40; let n = 0;
    for (let i = 0; i < s.length; i += 8) { const a = s[i] - x, b = s[i + 1] - z, c = s[i + 2] - x, f = s[i + 3] - z; if ((a > e && c > e) || (a < -e && c < -e) || (b > e && f > e) || (b < -e && f < -e)) continue; for (let k = 0; k < 8; k++) d[n++] = s[i + k]; }
    this.g.instanceCount = n / 8; this.ib.clearUpdateRanges(); this.ib.addUpdateRange(0, n); this.ib.needsUpdate = true; this.uW.value.set(x, z, h); this.mat.uniforms.uPx.value = 2 * h / 2048;
    R.setRenderTarget(this.RT, k0); R.setClearColor(0, 0); R.clear(); R.render(this.scene, fsCam); if (k0 < 2) this.mips(k0);
  },
  mips(k) { // yalnız değişen katmanın küçük kopyaları (üç katmanı birden üretmek takılma yapıyordu)
    const g = R.getContext(), T = R.properties.get(this.RT.texture).__webglTexture, F = this.fb ||= [g.createFramebuffer(), g.createFramebuffer()]; g.bindFramebuffer(g.READ_FRAMEBUFFER, F[0]); g.bindFramebuffer(g.DRAW_FRAMEBUFFER, F[1]);
    for (let l = 0, s = 2048; s > 1; l++, s >>= 1) { g.framebufferTextureLayer(g.READ_FRAMEBUFFER, g.COLOR_ATTACHMENT0, T, l, k); g.framebufferTextureLayer(g.DRAW_FRAMEBUFFER, g.COLOR_ATTACHMENT0, T, l + 1, k); g.blitFramebuffer(0, 0, s, s, 0, 0, s >> 1, s >> 1, g.COLOR_BUFFER_BIT, g.LINEAR); }
    R.state.bindFramebuffer(g.FRAMEBUFFER, null); g.bindFramebuffer(g.FRAMEBUFFER, null); R.setRenderTarget(null);
  },
  update(c) { // kayan pencereler
    const a = G.uR0.value, b = G.uR1.value, ax = Math.round(c.x / 200) * 200, az = Math.round(c.z / 200) * 200, bx = Math.round(c.x / 1000) * 1000, bz = Math.round(c.z / 1000) * 1000;
    if (Math.max(Math.abs(a.x - c.x), Math.abs(a.y - c.z)) > 380) { a.set(ax, az, 1600); this.render(0, ax, az, 1600); }
    else if (Math.max(Math.abs(b.x - c.x), Math.abs(b.y - c.z)) > 1800) { b.set(bx, bz, 9000); this.render(1, bx, bz, 9000); }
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
    const all = new Float32Array(this.lampA.length + extra.length); all.set(this.lampA); all.set(extra, this.lampA.length); this.lampA = null;
    const g = new T3.BufferGeometry(), b = new T3.InterleavedBuffer(all, 6); g.setAttribute('position', new T3.InterleavedBufferAttribute(b, 3, 0)); g.setAttribute('aL', new T3.InterleavedBufferAttribute(b, 3, 3)); this.nLamp = all.length / 6;
    this.lampM = new T3.Points(g, wmat(POINTV + `in vec3 aL;void main(){vec3 p=position;float on=smoothstep(aL.x*.85,aL.x*.85+.12,uLamp);vec3 c=aL.y<=1.?mix(LED,SOD,aL.y):aL.y<2.5?vec3(1.,.05,.02):aL.y<3.5?vec3(.05,1.,.25):aL.y<4.5?vec3(1.,.93,.8):vec3(.1,.25,1.);
        float d=distance(p,uCam);float tw=1.-.35*smoothstep(4000.,26000.,d)*sin(uTime*(5.+aL.x*9.)+aL.x*311.);emit(p,c*aL.z*on*tw*13.,.38);}`, POINTF, { transparent: true, depthWrite: false, blending: T3.CustomBlending, blendSrc: T3.OneFactor, blendDst: T3.OneFactor }));
    this.lampM.frustumCulled = false; this.lampM.renderOrder = 5; World.add(this.lampM);
  },
  traffic(q) {
    const W = 1024, Ht = Math.ceil(this.nPath / W), a = new Float32Array(W * Ht * 4); a.set(this.paths); this.paths = null; const t = new T3.DataTexture(a, W, Ht, T3.RGBAFormat, T3.FloatType); t.needsUpdate = true;
    const g = new T3.BufferGeometry(), b = new T3.InterleavedBuffer(this.cars, 6); g.setAttribute('position', new T3.InterleavedBufferAttribute(b, 3, 0)); g.setAttribute('aK', new T3.InterleavedBufferAttribute(b, 3, 3));
    const vs = POINTV + /* glsl */`in vec3 aK;uniform highp sampler2D tP;vec3 P(float i){int k=int(i+.5);return texelFetch(tP,ivec2(k%1024,k/1024),0).xyz;}
      void main(){float N=position.y;float s=fract(position.z+uTime*aK.x/(N*25.));float x=s*N;float i=min(floor(x),N-1.);vec3 a=P(position.x+i),b=P(position.x+i+1.);vec3 p=mix(a,b,x-i);vec3 d=normalize(b-a+1e-4)*sign(aK.x);p+=vec3(-d.z,0.,d.x)*aK.y;
       vec3 v=normalize(uCam-p);float f=dot(v,d);float dist=distance(p,uCam);
       vec3 head=vec3(1.,.90,.74)*(pow(sat(f),2.5)*34.+3.*sat(f+.3)),tail=vec3(1.,.035,.012)*(pow(sat(-f),.8)*7.+.4);
       vec3 night=(head+tail)*uLamp;vec3 body=aK.z<.45?vec3(.5):aK.z<.7?vec3(.05):aK.z<.85?vec3(.3,.03,.02):vec3(.04,.09,.25);
       vec3 day=body*(uKeyE*keyTr(p.y)*max(uKeyDir.y,0.)/PI*cloudShadow(p)+amb(vec3(0,1,0)))*(1.-uLamp)*step(dist,2600.);
       emit(p,night+day*0.,.36);if(uLamp<.02||dist<500.){vP=1.;float sz=max(3.6*uRes.y*uPl/dist,0.);gl_PointSize=clamp(sz,1.,40.);vC=(uLamp<.02?day:night*.16+day)*min(1.,sz);if(dist>2600.&&uLamp<.02)gl_Position=vec4(2,2,2,1);}}`;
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
    const o = N * N * 2, X = b.subarray(o, o + n), Z = b.subarray(o + n, o + 2 * n), W = b.subarray(o + 2 * n, o + 3 * n), D = b.subarray(o + 3 * n, o + 4 * n), A = b.subarray(o + 4 * n, o + 5 * n), H = b.subarray(o + 5 * n, o + 6 * n);
    const cs = 80000 / N, C = this.cells = Array.from({ length: 1024 }, () => []), r = rng(3); let i = 0; this.n = n;
    for (let c = 0; c < N * N; c++) {
      const gx = c % N, gz = (c / N) | 0, L = C[(gz >> 3) * 32 + (gx >> 3)]; for (let k = 0; k < cnt[c]; k++, i++) {
        const x = (gx + (X[i] + .5) / 256) * cs - HALF, z = (gz + (Z[i] + .5) / 256) * cs - HALF, w = (W[i] / 16) ** 2, d = (D[i] / 16) ** 2, h = H[i] * .75, ind = A[i] >> 7, a = (A[i] & 127) / 128 * Math.PI; const e = Math.min(w, 40) * .35, y = Math.min(Terrain.h(x - e, z - e), Terrain.h(x + e, z + e), Terrain.h(x - e, z + e), Terrain.h(x + e, z - e)) - .5; const s = r() * .998; if (x > -5480 && x < -3800 && Math.abs(z + 3692) < 85) continue;
        L.push(x, y, z, a, w, d, h, s + (ind ? 2 : h > 24 || (s > .72 && h > 10) ? 1 : 0)); // tür: 0 kiremit çatı, 1 düz çatı, 2 sanayi
      }
    }
    await step('256 bin bina yerleştiriliyor');
  },
  build() {
    const P = [], U = [], I = []; const quad = (a, b, c, d, u) => { const k = P.length / 3; P.push(...a, ...b, ...c, ...d); for (let i = 0; i < 4; i++) U.push(u); I.push(k, k + 1, k + 2, k, k + 2, k + 3); };
    // y: 0 taban, 1 saçak, 2 mahya; yüz kodu: 0..3 duvar, 4..7 çatı
    const c = [[-.5, 0, .5], [.5, 0, .5], [.5, 0, -.5], [-.5, 0, -.5]], up = v => [v[0], 1, v[2]]; for (let i = 0; i < 4; i++) { const a = c[i], b = c[(i + 1) % 4]; quad(a, b, up(b), up(a), i); }
    const e = c.map(up), r0 = [-1, 2, 0], r1 = [1, 2, 0]; quad(e[0], e[1], r1, r0, 4); quad(e[1], e[2], r1, r1, 5); quad(e[2], e[3], r0, r1, 6); quad(e[3], e[0], r0, r0, 7);
    const pos = new T3.Float32BufferAttribute(P, 3), face = new T3.Float32BufferAttribute(U, 1);
    this.mat = wmat(LIT + /* glsl */`in float aF;in vec4 iA,iB;out vec3 vW,vN;out vec4 vU;flat out vec4 vB;flat out float vF;flat out vec2 vG;
      void main(){float c=cos(iA.w),s=sin(iA.w);float ty=floor(iB.w);float w=iB.x,d=iB.y,h=iB.z;float rh=ty<.5?min(d*.24,5.):0.;vec3 q;float base=-9.;
       if(position.y<.5)q=vec3(position.x*w,base,position.z*d);else if(position.y<1.5)q=vec3(position.x*w,h,position.z*d);else q=vec3(position.x*(w*.5-d*.45),h+rh,0.);
       int f=int(aF+.5);vec3 n;if(f==0)n=vec3(0,0,1);else if(f==1)n=vec3(1,0,0);else if(f==2)n=vec3(0,0,-1);else if(f==3)n=vec3(-1,0,0);else{n=f==4?vec3(0,d*.5,rh):f==6?vec3(0,d*.5,-rh):f==5?vec3(rh,d*.45,0):vec3(-rh,d*.45,0);n=normalize(n);}
       float u=(f==0||f==2||f==4||f==6)?q.x*(f==0||f==4?1.:-1.)+w*.5:q.z*(f==1||f==5?-1.:1.)+d*.5;
       vU=vec4(u,q.y,(f==0||f==2||f==4||f==6)?w:d,h);mat2 r=mat2(c,s,-s,c);q.xz=r*q.xz;n.xz=r*n.xz;vN=n;vB=vec4(iB.xyz,fract(iB.w));vF=ty+(f>3?10.:0.);vW=q+iA.xyz;vG=uDepthOnly>.5?vec2(0):distance(iA.xyz,uCam)>2500.?textureLod(tRd,vec3(iA.xz/80000.+.5,2.),0.).gb:roads(iA.xz).gb;gl_Position=projectionMatrix*viewMatrix*vec4(curve(vW),1.);}`,
      LIT + /* glsl */`in vec3 vW,vN;in vec4 vU;flat in vec4 vB;flat in float vF;flat in vec2 vG;out vec4 o;
      void main(){if(uDepthOnly>.5){o=vec4(1);return;}
       float s=vB.w,ty=mod(vF,10.);vec3 n=normalize(vN),a,em=vec3(0);float dist=distance(vW,uCam),spec=0.,ao=1.;vec3 lc=mix(LED,SOD,vG.y/max(vG.x,.02));
       if(vF>9.){ // çatı
        if(ty<.5){a=mix(vec3(.235,.075,.042),vec3(.33,.135,.075),h11(s*77.));a=mix(a,vec3(.16,.10,.08),step(.86,h11(s*31.)));float w=vU.y;float f=exp(-dist/260.);a*=1.-f*.35*smoothstep(.2,.9,abs(fract(vU.x*2.2)*2.-1.));a*=.8+.4*texture(tN2,vW.xz/21.).r;}
        else{a=ty>1.5?mix(vec3(.36,.37,.38),vec3(.50,.51,.52),h11(s*9.)):vec3(.20,.195,.19);if(ty>1.5&&h11(s*5.)>.8)a=vec3(.12,.20,.32);a*=.7+.6*texture(tN2,vW.xz/33.).r;vec2 e=min(vU.xy*0.+vec2(vU.x,vU.z-vU.x),20.);float pk=ty>1.5?0.:step(.92,h21(floor(vW.xz/3.)+s))*exp(-dist/900.);a=mix(a,vec3(.03,.05,.09),pk);}
        float line=snowLine();a=mix(a,vec3(.78,.81,.86),smoothstep(line-100.,line+250.,vW.y)*(.80+.2*h11(s*13.)));
        em=a*lc*vG.x*uLamp*.16;
       }else{
        float v=vU.y,u=vU.x,W=vU.z,H=vU.w;float k=h11(s*53.);
        a=k<.24?vec3(.56,.50,.39):k<.42?vec3(.62,.59,.53):k<.55?vec3(.55,.38,.27):k<.68?vec3(.58,.46,.25):k<.80?vec3(.42,.42,.42):k<.9?vec3(.36,.42,.40):vec3(.47,.27,.21);if(ty>1.5)a=mix(vec3(.45,.46,.47),vec3(.28,.34,.42),step(.7,k));a*=.82;
        if(ty<1.5){float bw=W/max(floor(W/3.1),1.),fh=H/max(floor(H/3.05),1.);vec2 g=vec2(u/bw,v/fh),id=floor(g),f=fract(g);vec2 aa=fwidth(g)*.75+1e-4;float far=smoothstep(.35,1.1,max(aa.x,aa.y));
         float wx=smoothstep(.20-aa.x,.20+aa.x,f.x)*(1.-smoothstep(.80-aa.x,.80+aa.x,f.x)),wy=smoothstep(.30-aa.y,.30+aa.y,f.y)*(1.-smoothstep(.82-aa.y,.82+aa.y,f.y));float win=wx*wy*step(0.,v);
         float bal=step(.62,h21(vec2(id.x,s*91.)))*(1.-far);win=mix(win,step(.0,v)*smoothstep(.06,.1,f.x)*(1.-smoothstep(.9,.94,f.x))*smoothstep(.32,.36,f.y)*(1.-smoothstep(.93,.96,f.y)),bal);
         float rl=(1.-smoothstep(.0,.05+aa.y,abs(f.y-.02)))*(1.-far)*.25;a*=1.-rl;a*=.86+.22*texture(tN2,vec2(u*.03+s*7.,v*.03)).r;
         float wa=mix(win,.33,far);a=mix(a,vec3(.022,.028,.034),wa);spec=wa*1.0;
         if(uLit>.003&&v>0.){float r=h31(vec3(id,s*517.+vF*3.+floor(n.x*2.)));float on=step(r,uLit*(.55+.9*h11(s*19.)));float t=h31(vec3(id.yx,s*217.));vec3 c=t<.62?vec3(1.,.52,.20):t<.86?vec3(1.,.72,.42):t<.96?vec3(.72,.88,1.):vec3(.35,.5,1.)*(.7+.3*sin(uTime*7.+t*900.));
          float b=(.35+1.1*h21(id+s*3.));vec3 near=c*on*b*win*(.55+.45*f.y);vec3 mean=vec3(1.,.72,.44)*uLit*.13;em+=mix(near*.62,mean*(.25+1.5*h11(s*23.)),far)*.62;
          if(id.y<.5&&vG.x>.22&&h11(s*131.)>.35){float sg=h11(floor(u/6.)+s*77.);vec3 q=sg<.5?vec3(1.,.85,.62):sg<.68?vec3(1.,.12,.06):sg<.82?vec3(.1,.5,1.):vec3(.15,1.,.45);em+=q*smoothstep(.55,.6,f.y+far)*sat(uLit*3.)*(sg<.5?.8:1.1)*.8;}}
        }else{float rb=abs(fract(u*.8)*2.-1.);a*=1.-.18*rb*exp(-dist/300.);float g=step(.78,h11(floor(u/7.)+s*7.))*step(2.,v)*step(v,4.5);em+=vec3(1.,.8,.5)*g*uLamp*.4;}
        em+=a*lc*vG.x*uLamp*.17*exp(-max(v,0.)/7.);ao=mix(.45,1.,smoothstep(0.,12.,v));}
       o=vec4(shade(a,n,vW,ao,spec)+em,1.);}`, { side: T3.FrontSide });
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
  init(q) { this.on = q >= 2; const s = q >= 3 ? 4096 : 2048; this.rt = new T3.WebGLRenderTarget(this.on ? s : 4, this.on ? s : 4, { depthTexture: new T3.DepthTexture(this.on ? s : 4, this.on ? s : 4, T3.UnsignedIntType) }); this.dummy = new T3.DataTexture(new Uint8Array([255, 255, 255, 255]), 1, 1); this.dummy.needsUpdate = true; G.tSh.value = this.dummy; this.cam = new T3.OrthographicCamera(-1500, 1500, 1500, -1500, 10, 9000); this.cam.layers.set(1); },
  update(cam, fwd) {
    const on = this.on && G.uKeySun.value > .5 && G.uKeyDir.value.y > .035 && cam.y - Terrain.h(cam.x, cam.z) < 3500; G.uShOn.value = on ? 1 : 0; G.tSh.value = this.dummy; if (!on) return;
    const half = 1500, L = G.uKeyDir.value, c = new V3(cam.x + fwd.x * half * .75, 0, cam.z + fwd.z * half * .75), t = half * 2 / this.rt.width; c.y = Terrain.h(c.x, c.z);
    if (this.lc && this.lc.distanceTo(c) < 70 && this.ld.distanceTo(L) < .003) { G.tSh.value = this.rt.depthTexture; return; } this.lc = c.clone(); this.ld = L.clone(); // sahne durağan: harita ancak kayınca yenilenir
    const k = this.cam; k.up.set(0, 1, 0); k.position.copy(L).multiplyScalar(4500).add(c); k.lookAt(c); k.updateMatrixWorld(); const v = c.clone().applyMatrix4(k.matrixWorldInverse), ox = Math.round(v.x / t) * t - v.x, oy = Math.round(v.y / t) * t - v.y; k.position.add(new V3(ox, oy, 0).applyQuaternion(k.quaternion).negate()); k.updateMatrixWorld();
    G.uShM.value.multiplyMatrices(k.projectionMatrix, k.matrixWorldInverse); G.uDepthOnly.value = 1; R.setRenderTarget(this.rt); R.clear(); R.render(World, k); G.uDepthOnly.value = 0; G.tSh.value = this.rt.depthTexture;
  }
};

// ── ağaçlar: kamerayı izleyen sonsuz ızgara
const Trees = {
  build(q) {
    const n = [0, 76, 140, 210][q], sp = 11; this.on = n > 0; if (!n) return; const g = new T3.InstancedBufferGeometry(), P = [], I = [], S = 5, rings = [[0, .02], [.16, .30], [.42, .5], [.74, .33], [1, 0]];
    rings.forEach(([y], j) => { for (let i = 0; i < S; i++) P.push(Math.cos(i / S * 6.283 + j * .6), j, Math.sin(i / S * 6.283 + j * .6)); }); for (let j = 0; j < 4; j++) for (let i = 0; i < S; i++) { const a = j * S + i, b = j * S + (i + 1) % S; I.push(a, a + S, b, b, a + S, b + S); }
    g.setAttribute('position', new T3.Float32BufferAttribute(P, 3)); g.setIndex(I); const id = new Float32Array(n * n * 2); for (let i = 0; i < n * n; i++) { id[i * 2] = i % n - n / 2; id[i * 2 + 1] = ((i / n) | 0) - n / 2; } g.setAttribute('iG', new T3.InstancedBufferAttribute(id, 2)); g.instanceCount = n * n;
    this.mat = wmat(LIT + /* glsl */`in vec2 iG;out vec3 vW,vN,vC;out float vA;uniform vec2 uGr;uniform highp sampler2DArray tCl;
      void main(){vec2 c=floor(uCam.xz/uGr.x)+iG;vec2 h=h22(c),h2=h22(c+71.3);vec2 p=(c+h)*uGr.x;{vec2 e=p-uCam.xz;if(length(e)>uGr.x*uGr.y*.5||uDepthOnly<.5&&dot(e,uF.xz)<length(e)*.35*length(uF.xz)-30.&&uF.y>-.6){gl_Position=vec4(2,2,2,1);return;}}vec2 uv=p/80000.+.5;vec4 m=textureLod(tMk,vec3(uv,0.),0.);vec4 r=roads(p);
       float den=smoothstep(.15,.75,m.g)*.96+.045*(1.-m.g);den*=step(m.r,.3)*step(r.r,.15)*step(.5,max(abs(p.x+4638.)/760.,abs(p.y+3692.)/95.)-.5);float y=heightAt(p);den*=1.-smoothstep(1850.,2150.,y+h.x*200.);float d=length(p-uCam.xz);float fade=1.-smoothstep(uGr.x*uGr.y*.40,uGr.x*uGr.y*.5,d);
       float ex=step(h2.x,den)*fade;if(ex<.02){gl_Position=vec4(2,2,2,1);return;}
       float con=smoothstep(700.,1400.,y+(h2.y-.5)*700.);float H=mix(8.+7.*h.y,12.+12.*h.y,con)*(.5+.5*smoothstep(.1,.6,m.g))*ex;float R=mix(H*.46,H*.21,con);int j=int(position.y+.5);
       float Y[5]=float[5](0.,.16,.42,.74,1.);float B[5]=float[5](.06,.75,1.,.78,.0);float C[5]=float[5](.1,1.,.66,.33,.0);float rr=mix(B[j],C[j],con)*R*(.8+.4*h21(c+position.xz));
       vec3 q=vec3(position.x*rr,Y[j]*H,position.z*rr);vN=normalize(vec3(position.x,mix((Y[j]-.42)*2.2,.45,con),position.z));vA=mix(.35,1.,Y[j]);vW=vec3(p.x,y-.4,p.y)+q;
       vec3 b=textureLod(tCl,vec3(uv,0.),1.).rgb;b=b*b/2.6;vC=mix(b*1.25,mix(vec3(.040,.062,.018),vec3(.016,.034,.016),con),.6)*(.65+.7*h2.y);float line=snowLine();vC=mix(vC,vec3(.7,.74,.8),smoothstep(line,line+500.,y)*.65*Y[j]);
       gl_Position=projectionMatrix*viewMatrix*vec4(curve(vW),1.);}`, LIT + `in vec3 vW,vN,vC;in float vA;out vec4 o;void main(){if(uDepthOnly>.5){o=vec4(1);return;}vec3 n=normalize(vN);vec4 r=roads(vW.xz);vec3 c=shade(vC*(.75+.5*texture(tN2,vW.xz/7.+vW.y/9.).g),n,vW,vA,0.);c+=vC*mix(LED,SOD,.5)*r.g*uLamp*1.6;o=vec4(c,1.);}`, { uniforms: { uGr: { value: new V2(sp, n) }, tCl: Terrain.u.tCl }, side: T3.DoubleSide });
    this.mesh = new T3.Mesh(g, this.mat); this.mesh.frustumCulled = false; this.mesh.layers.enable(1); this.mesh.renderOrder = -4.5; World.add(this.mesh);
  },
  update(agl) { if (this.on) this.mesh.visible = agl < 1500; }
};
