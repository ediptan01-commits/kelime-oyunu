// ───────────────────────── Arazi: gerçek yükseklik + Sentinel-2 rengi ─────────────────────────
const Terrain = {
  bil(h, n, half, x, z) {
    const u = clamp((x / (2 * half) + .5) * n - .5, 0, n - 1.001), v = clamp((z / (2 * half) + .5) * n - .5, 0, n - 1.001), i = u | 0, j = v | 0, f = u - i, g = v - j, k = j * n + i;
    return (h[k] * (1 - f) + h[k + 1] * f) * (1 - g) + (h[k + n] * (1 - f) + h[k + n + 1] * f) * g;
  },
  h(x, z) {
    const e = Math.max(Math.abs(x), Math.abs(z)), k = sstep(37000, 39900, e);
    return (k < 1 ? this.bil(this.HI, 2048, HALF, x, z) * (1 - k) : 0) + (k > 0 ? this.bil(this.HO, 512, HOUT, x, z) * k : 0);
  },
  mask(x, z) { // [su, ağaç, yapı] 0..1
    const n = 1024, i = clamp(((x / 80000 + .5) * n) | 0, 0, n - 1), j = clamp(((z / 80000 + .5) * n) | 0, 0, n - 1), k = (j * n + i) * 4; return [this.M[k] / 255, this.M[k + 1] / 255, this.M[k + 2] / 255];
  },
  normals(h, n, cell) { // normal (karekök kodlu) + çukur gölgesi
    const a = new Uint8Array(n * n * 4), e = v => (Math.sign(v) * Math.sqrt(Math.min(1, Math.abs(v))) * .5 + .5) * 255, R4 = 5;
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
      const k = y * n + x, l = h[k - (x > 0)], r = h[k + (x < n - 1)], u = h[y ? k - n : k], d = h[y < n - 1 ? k + n : k];
      let nx = (l - r) / (2 * cell), nz = (u - d) / (2 * cell); const q = 1 / Math.hypot(nx, 1, nz);
      let ao = 0; if (x >= R4 && y >= R4 && x < n - R4 && y < n - R4) ao = (h[k - R4] + h[k + R4] + h[k - R4 * n] + h[k + R4 * n]) / 4 - h[k];
      a[k * 4] = e(nx * q); a[k * 4 + 1] = e(nz * q); a[k * 4 + 2] = clamp(1 - ao / (R4 * cell) * 2.2, .25, 1) * 255; a[k * 4 + 3] = 255;
    }
    const c = document.createElement('canvas'); c.width = c.height = n; c.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(a.buffer), n, n), 0, 0); return c;
  },
  tex(img) { const t = new T3.Texture(img); t.flipY = false; t.colorSpace = T3.NoColorSpace; t.minFilter = T3.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = Main.an; t.needsUpdate = true; return t; },
  // iç ve dış haritayı tek doku dizisinde topla: ekran kartlarının çoğunda aşama başına sınır 16 doku
  stack(...im) {
    const n = 2048, a = new Uint8Array(n * n * 4 * im.length), cv = document.createElement('canvas'); cv.width = cv.height = n; const c = cv.getContext('2d', { willReadFrequently: true }); c.imageSmoothingQuality = 'high';
    im.forEach((m, i) => { c.drawImage(m, 0, 0, n, n); a.set(c.getImageData(0, 0, n, n).data, i * n * n * 4); });
    const t = new T3.DataArrayTexture(a, n, n, im.length); t.format = T3.RGBAFormat; t.minFilter = T3.LinearMipmapLinearFilter; t.magFilter = T3.LinearFilter; t.generateMipmaps = true; t.anisotropy = Main.an; t.onUpdate = () => { t.image.data = null; t.onUpdate = null; }; t.needsUpdate = true; return t;
  },
  // 3×3 fotoğraf paftası → 9 katmanlı dizi (RGB renk oranı, A yükseklik)
  photo(im, hi, nx, ny, ra) {
    const n = Main.q > 1 ? 1024 : 512, a = new Uint8Array(n * n * 96), cv = document.createElement('canvas'); cv.width = cv.height = n; const c = cv.getContext('2d', { willReadFrequently: true }), s = im.width / 4; c.imageSmoothingQuality = 'high';
    const get = (m, x, y, w) => { c.drawImage(m, x, y, w, w, 0, 0, n, n); return c.getImageData(0, 0, n, n).data; }, put = (d, o) => { for (let k = 0; k < d.length; k += 4) a[o + k] = d[k]; }, r = ra.width / 4;
    for (let i = 0; i < 12; i++) { const o = i * n * n * 4, p = o + n * n * 48, x = i % 4, y = i >> 2; a.set(get(im, x * s, y * s, s), o); put(get(hi, x * s, y * s, s), o + 3); put(get(nx, x * s, y * s, s), p); put(get(ny, x * s, y * s, s), p + 1); put(get(ra, x * r, y * r, r), p + 2); put(get(ra, x * r, (y + 3) * r, r), p + 3); }
    const t = new T3.DataArrayTexture(a, n, n, 24); t.format = T3.RGBAFormat; t.wrapS = t.wrapT = T3.RepeatWrapping; t.minFilter = T3.LinearMipmapLinearFilter; t.magFilter = T3.LinearFilter; t.generateMipmaps = true; t.anisotropy = Main.an; t.onUpdate = () => { t.image.data = null; t.onUpdate = null; }; t.needsUpdate = true; return t;
  },
  // çizilen üçgenin tam yüksekliği: tekerlek zemine otursun
  g(x, z) { const u = x / 5, v = z / 5, i = Math.floor(u), j = Math.floor(v), f = u - i, g = v - j, X = i * 5, Z = j * 5, b = this.h(X + 5, Z), c = this.h(X, Z + 5); if (f + g < 1) { const a = this.h(X, Z); return a + (b - a) * f + (c - a) * g; } const d = this.h(X + 5, Z + 5); return d + (c - d) * (1 - f) + (b - d) * (1 - g); },
  // yolların altını düzle: yamaçta yan yatmasın
  carve(R0) {
    const H = this.HI, n = 2048, S = new Float32Array(n * n), W = new Float32Array(n * n), src = H.slice(), hh = (x, z) => this.bil(src, n, HALF, x, z), X = R0.VX, Z = R0.VZ;
    for (let l = 0; l < R0.nL; l++) {
      const k = R0.lk[l]; if (k > 5) continue; const a = R0.ls[l], b = R0.ls[l + 1], P = []; for (let i = a; i < b - 1; i++) { const d = Math.hypot(X[i + 1] - X[i], Z[i + 1] - Z[i]), m = Math.max(1, Math.ceil(d / 14)); for (let q = 0; q < m; q++) { const t = q / m, x = lerp(X[i], X[i + 1], t), z = lerp(Z[i], Z[i + 1], t); P.push(x, z, hh(x, z)); } } P.push(X[b - 1], Z[b - 1], hh(X[b - 1], Z[b - 1]));
      const N = P.length / 3, cw = [6, 5, 4, 3, 2, 1][k]; for (let i = 0; i < N; i++) { let s = 0, w = 0; for (let q = -4; q <= 4; q++) { const j = i + q; if (j < 0 || j >= N) continue; const c = 5 - Math.abs(q); s += P[j * 3 + 2] * c; w += c; } const h = Math.max(s / w, .9), u = (P[i * 3] / 80000 + .5) * n - .5, v = (P[i * 3 + 1] / 80000 + .5) * n - .5, U = Math.floor(u), V = Math.floor(v); for (let y = 0; y < 2; y++) for (let x = 0; x < 2; x++) { const q = (V + y) * n + U + x; if (q < 0 || q >= n * n) continue; const d2 = (u - U - x) ** 2 + (v - V - y) ** 2, c = cw / (d2 + .02); S[q] += h * c; W[q] += c; } }
    }
    for (let i = 0; i < n * n; i++) if (W[i]) H[i] = S[i] / W[i];
    G.tNr.value = this.stack(this.normals(H, 2048, 80000 / 2048), this.normals(this.HO, 512, 625));
  },
  async load(step) {
    const ft = (a, n) => { const t = new T3.DataTexture(a, n, n, T3.RedFormat, T3.FloatType); t.needsUpdate = true; return t; };
    this.HI = Data.height(await Data.inflate('hin'), 2048, 1); this.HO = Data.height(await Data.inflate('hout'), 512, 2); await step('Uludağ yükseltiliyor');
    // düz alanlarda 1 m basamakları yumuşat
    { const h = this.HI, n = 2048, s = h.slice(); for (let y = 1; y < n - 1; y++) for (let x = 1, k = y * n + 1; x < n - 1; x++, k++) { const m = (s[k - 1] + s[k + 1] + s[k - n] + s[k + n] + s[k - n - 1] + s[k - n + 1] + s[k + n - 1] + s[k + n + 1]) / 8, d = Math.abs(s[k - 1] - s[k + 1]) + Math.abs(s[k - n] - s[k + n]); if (d < 9) h[k] = lerp((s[k] + 2 * m) / 3, s[k], d / 9); } }
    G.tHI.value = ft(this.HI, 2048); G.tHO.value = ft(this.HO, 512); await step('Ova ve kıyılar çiziliyor');
    const [ci, cc, co, mi, mo] = await Promise.all(['cin', 'ccity', 'cout', 'mask', 'masko'].map(k => Data.image(k))); this.img = ci;
    const cv = document.createElement('canvas'); cv.width = cv.height = 1024; const c = cv.getContext('2d', { willReadFrequently: true }); c.drawImage(mi, 0, 0, 1024, 1024); this.M = c.getImageData(0, 0, 1024, 1024).data;
    c.drawImage(mo, 0, 0, 1024, 1024); this.MO = c.getImageData(0, 0, 1024, 1024).data;
    G.tMk.value = this.stack(mi, mo, await Data.image('kul')); this.u = { tCl: { value: this.stack(ci, co) }, tCC: { value: this.tex(cc) } }; G.tPh.value = this.photo(...await Promise.all([...['foto', 'fotoh', 'fotonx', 'fotony', 'fotor'].map(k => Data.image(k))])); await step('Uydu görüntüsü seriliyor');
  },
  noise() { // döşenebilir 2B gürültü: R fbm, G hücre, B ince, A fbm2
    this.n2 = new T3.WebGLRenderTarget(512, 512, { wrapS: T3.RepeatWrapping, wrapT: T3.RepeatWrapping, generateMipmaps: true, minFilter: T3.LinearMipmapLinearFilter, depthBuffer: false, anisotropy: 8 });
    new Pass(`in vec2 vUv;out vec4 o;
     float vn(vec2 p,float n){vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);
      #define H(a) h21(mod(i+a,n)+n*3.1)
      return mix(mix(H(vec2(0)),H(vec2(1,0)),f.x),mix(H(vec2(0,1)),H(vec2(1)),f.x),f.y);}
     float wo(vec2 p,float n){vec2 i=floor(p),f=fract(p);float d=9.;for(int y=-1;y<2;y++)for(int x=-1;x<2;x++){vec2 g=vec2(x,y),q=g+h22(mod(i+g,n)+n)-f;d=min(d,dot(q,q));}return sqrt(d);}
     float fb(vec2 p,float n){float a=.5,s=0.;for(int i=0;i<6;i++){s+=a*vn(p*n,n);n*=2.;a*=.5;}return s;}
     void main(){o=vec4(fb(vUv,6.),1.-wo(vUv*24.,24.),fb(vUv+.37,48.),fb(vUv+.61,4.));}`).draw(this.n2); G.tN2.value = this.n2.texture;
  },
  build() {
    this.noise();
    // iç içe halkalar: tek çizim çağrısı, kesintisiz ayrıntı
    const N = 64, P = [], I = []; let v = 0;
    for (let L = 0; L < 11; L++) {
      for (let j = -N; j <= N; j++) for (let i = -N; i <= N; i++) P.push(i, L, j);
      const w = 2 * N + 1; for (let j = -N; j < N; j++) for (let i = -N; i < N; i++) {
        if (L && i >= -31 && i < 32 && j >= -31 && j < 32) continue; const a = v + (j + N) * w + i + N; I.push(a, a + w, a + 1, a + 1, a + w, a + w + 1);
      } v += w * w;
    }
    const g = new T3.BufferGeometry(); g.setAttribute('position', new T3.BufferAttribute(new Float32Array(P), 3)); g.setIndex(I);
    this.mat = wmat(/* glsl */`out vec3 vW;void main(){float c=5.*exp2(position.y);vec2 g=position.xz,org=floor(uCam.xz/(2.*c))*2.*c,p=org+g*c;vec2 d=abs(p-uCam.xz)/(c*64.);
       float m=smoothstep(.68,.93,max(d.x,d.y));p-=mod(g,2.)*c*m;vW=vec3(p.x,heightAt(p),p.y);gl_Position=projectionMatrix*viewMatrix*vec4(curve(vW),1.);}`,
      /* glsl */`in vec3 vW;out vec4 o;uniform highp sampler2DArray tCl;uniform sampler2D tCC;
      // uzakta seçilmeyen katmanlar okunmaz; dallar ağırlığın sıfıra indiği yerde kesilir, türev hatası görünmez
      #define TG(s,q,k) texture(s,(q)/(k))
      #define TL(s,q,l,k) texture(s,vec3((q)/(k)+.5,l))
      float sd;vec2 lq;
      vec4 roadsG(vec2 p,float px){vec2 a=(p-uR2.xy)/uR2.z,b=(p-uR1.xy)/uR1.z,c=(p-uR0.xy)/uR0.z;float ka=smoothstep(.85,.98,max(abs(a.x),abs(a.y))),kb=smoothstep(.85,.98,max(abs(b.x),abs(b.y))),kc=smoothstep(.85,.98,max(abs(c.x),abs(c.y)));sd=-8.;
       vec4 r=vec4(0),q;if(kb>0.){if(ka>0.)r=TL(tRd,p,3.,80000.);if(ka<1.)r=mix(texture(tRd,vec3(a*.5+.5,2.)),r,ka);}
       if(kb<1.&&kc>0.){q=texture(tRd,vec3(b*.5+.5,1.));sd=mix(rdD(q.r),-8.,kb);q.r=rdC(q.r,max(.35,px));r=mix(q,r,kb);}
       if(kc<1.){q=texture(tRd,vec3(c*.5+.5,0.));sd=mix(rdD(q.r),sd,kc);q.r=rdC(q.r,max(.05,px*.7));r=mix(q,r,kc);}return r;}
      vec3 nrm(vec4 t){vec2 e=t.xy*2.-1.;e=sign(e)*e*e;return vec3(e.x,sqrt(max(0.,1.-dot(e,e))),e.y);}
      vec3 water(vec3 P,vec3 V,float dist,vec3 deep,float sh){
        vec2 p=P.xz;float t=uTime;vec2 g=vec2(0);float a=1.;
        for(int i=0;i<4;i++){float s=float(i);float L=5.*pow(2.9,s);vec2 dr=vec2(cos(s*1.9+.6),sin(s*1.9+.6));vec2 q=p/L+dr*t*(1.1/sqrt(L));float e=.012;float f=sat(1.-dist/(L*520.))*(1.-.12*s);
          float h=texture(tN2,q*.23).r;g+=vec2(texture(tN2,q*.23+vec2(e,0)).r-h,texture(tN2,q*.23+vec2(0,e)).r-h)*4.6*f;}
        vec3 n=normalize(vec3(-g.x*.20,1.,-g.y*.20));float nv=max(dot(n,-V),.02);vec3 r=reflect(V,n);r.y=abs(r.y)+.01;r=normalize(r);
        float F=.02+.98*pow(1.-nv,5.);F=mix(F,F*.62,smoothstep(500.,20000.,dist));
        vec3 c=deep*(amb(vec3(0,1,0))*1.2+uKeyE*keyTr(1.)*sh*max(uKeyDir.y,0.)*.25);
        c=mix(c,sky(r),F);
        vec3 hv=normalize(uKeyDir-V);float ro=mix(.05,.20,smoothstep(300.,16000.,dist));float nh=max(dot(n,hv),0.),a2=ro*ro;a2*=a2;float dn=nh*nh*(a2-1.)+1.;float D=a2/(PI*dn*dn);
        c+=min(uKeyE*keyTr(1.)*sh*D*(.02+.98*pow(1.-max(dot(hv,uKeyDir),0.),5.))*.25/max(nv,.12),vec3(60.));
        if(uLamp>.01){vec3 L=vec3(0);vec2 dd=normalize(r.xz);float w=.6+.4*sin(texture(tN2,p/60.+t*.02).r*30.);for(int i=0;i<9;i++){float s=float(i);float k=70.*pow(1.62,s);vec2 q=p+dd*k*(.8+.5*h21(floor(p/6.)+s));float g=cityGlow(q,s*.42);L+=mix(LED,SOD,.55)*g*exp(-k/2300.)*.62;}c+=L*(.04+F)*w*uLamp;}
        return c;}
      void main(){vec2 p=vW.xz;vec3 E=curve(vW)-uCam;float dist=length(E);vec3 V=E/dist;float ed=max(abs(p.x),abs(p.y)),ko=smoothstep(38600.,39900.,ed);
        vec2 ui=p/80000.+.5,uo=p/320000.+.5;float kc=1.-smoothstep(11200.,11950.,ed);
        vec3 a=vec3(0);vec4 m=vec4(0),nt=vec4(.5,.5,1.,1.);if(ko<1.){if(kc<1.)a=TL(tCl,p,0.,80000.).rgb;if(kc>0.)a=mix(a,texture(tCC,p/24000.+.5).rgb,kc);m=TL(tMk,p,0.,80000.);nt=TL(tNr,p,0.,80000.);}
        if(ko>0.){a=mix(a,TL(tCl,p,1.,320000.).rgb,ko);m=mix(m,TL(tMk,p,1.,320000.),ko);nt=mix(nt,TL(tNr,p,1.,320000.),ko);}a=a*a/2.6;
        vec3 n=nrm(nt);float ao=nt.b;
        float cs=cloudShadow(vW),ts=terrShadow(vW),sh=cs*ts;
        float wm=smoothstep(.42,.58,m.r);
        float px=max(length(dFdx(p)),length(dFdy(p)))*.6;vec4 rd=ko<1.?roadsG(p,px):vec4(0);wm*=1.-rd.r;
        float lum=dot(a,vec3(.3,.6,.1));a=max(mix(vec3(lum),a,1.35),vec3(.004));
        float nf=exp(-dist/2600.),mf=exp(-dist/16000.);bool B1=dist<9000.,B2=dist<42000.;vec4 d1=vec4(.5),d2=vec4(.5),d3=TG(tN2,p,4100.);if(B1)d1=TG(tN2,p,46.);if(B2)d2=TG(tN2,p,390.);
        float tree=smoothstep(.25,.8,m.g),ro=.92,mao=1.;
        a*=mix(1.,.62+.76*d1.r,nf*.9)*mix(1.,.7+.6*d2.r,mf*.8);
        // orman örtüsü
        float crown=.45;if(tree>.01&&dist<24000.)crown=TG(tN2,p,170.).g;a*=mix(1.,.45+.85*crown,tree*exp(-dist/7000.));a=mix(a,a*vec3(.80,.95,.72),tree*.5);
        vec2 bump=vec2(0);if(B1)bump+=vec2(TG(tN2,p+vec2(.184,0),46.).r-d1.r,TG(tN2,p+vec2(0,.184),46.).r-d1.r)*nf*2.4;if(B2&&dist<30000.)bump+=vec2(TG(tN2,p+vec2(1.56,0),390.).r-d2.r,TG(tN2,p+vec2(0,1.56),390.).r-d2.r)*mf*(1.2+4.*(1.-n.y));
        n=normalize(n-vec3(bump.x,0.,bump.y)*2.2);
        // kaya ve kar
        float sl=1.-n.y;float rkm=smoothstep(.22,.42,sl);a=mix(a,vec3(.18,.165,.15)*(.6+.8*d2.a)*(B1&&rkm>0.?ph(p/13.,8.).rgb:vec3(1)),rkm*smoothstep(900.,1700.,vW.y)*(1.-tree*.7));
        float line=snowLine();float sn=smoothstep(line-180.,line+420.,vW.y+(d3.r-.5)*900.+(d2.r-.5)*340.-n.z*260.-sl*900.);sn*=1.-tree*(.55+.3*crown)*(1.-smoothstep(.8,.94,uSnow)*(1.-.7*smoothstep(200.,1500.,dist)));
        a=mix(a,vec3(.80,.83,.88)*(.92+.16*d1.r),sn);
        // yer seviyesinde ince doku
        float rs=rd.r*(1.-sn*.4),nr=1.-smoothstep(60.,240.,dist),urb=smoothstep(.10,.34,m.b),puddle=0.,rk=0.;
        vec4 e1=vec4(.5),e2=vec4(.5);if(nr>0.){e1=TG(tN2,p,2.3);e2=TG(tN2,p,11.);
          vec2 lc=(p-vec2(-2000.,0.))/24000.;vec3 U=vec3(0);if(max(abs(lc.x),abs(lc.y))<.5)U=smoothstep(.485,.515,texture(tMk,vec3(lc+.5,2.)).rgb);float gP=U.r*(1.-U.b),pP=U.g*(1.-U.r)*(1.-U.b),sP=U.b; // gerçek park, sert zemin, saha
          float veg=smoothstep(-.10,.10,(a.g-a.r)/(a.g+a.r+.001)),yd=urb*(1.-veg*.65)*(1.-gP)*(1.-sP);
          float gm=smoothstep(.40,.64,e2.a+.25*(1.-urb)*m.g)*(.85-.35*urb),lf=tree*(1.-urb)*.85;gm=mix(gm*(1.-.6*yd),1.,gP*.92);vec4 g3=ph(p/3.3,3.),g2=ph(p/2.4,2.);gm=smoothstep(.0,.35,gm*1.35-(1.-gm)*g3.a*.6);
          vec3 gr=mix(mix(a,mix(vec3(.15,.132,.108),vec3(.215,.192,.158),e2.r),.35+.35*urb)*g3.rgb,vec3(.112,.128,.046)*(.72+.5*e1.b)*g2.rgb,gm);float gl=gm>.5?2.:3.;if(lf>.02){vec4 g4=ph(p/1.9,4.);lf=smoothstep(.15,.75,lf+(g4.a-.5)*.35);gr=mix(gr,vec3(.105,.078,.046)*g4.rgb,lf);if(lf>.5)gl=4.;}gr*=.78+.44*e2.g;
          {float hw=max(pP,smoothstep(.38,.56,TG(tN2,p,37.).r*.6+e2.r*.4)*yd*.95);if(hw>.01){float kd=smoothstep(.47,.53,TG(tN2,p,260.).g);vec3 hs=mix(vec3(.235,.225,.21)*ph(p/3.6,5.).rgb*ph(p/3.4,0.).rgb,vec3(.25,.235,.215)*ph(p/1.75,1.).rgb,kd)*(.8+.4*e2.g);gr=mix(gr,hs,hw);if(hw>.5)gl=kd>.5?1.:0.;}}
          if(sP>.01)gr=mix(gr,vec3(.065,.135,.045)*mix(vec3(1),g2.rgb,.4),sP);
          a=mix(a,mix(gr,a,sn),nr*(1.-sn*.8));if(dist<55.){float k=gl>3.5?1.9:gl>2.5?3.3:gl>1.5?2.4:gl>.5?1.75:3.4;vec4 pb=pm(p/k,gl);float kk=(1.-rs)*(1.-sn)*smoothstep(55.,25.,dist)*step(.0,-sd-2.*urb);n=normalize(n+vec3(pb.x,0.,pb.y)*1.25*kk);ro=mix(ro,pb.z,kk);mao=mix(1.,pb.w,kk);}}
        // kaldırım, bordür, banket
        if(sd>-4.5){float wk=urb*(1.-smoothstep(1.95-px,2.05+px,-sd))*(1.-rs);vec2 tq=p/1.75;vec4 pt=ph(tq,1.);vec3 pv=mix(vec3(.265,.252,.232),vec3(.285,.165,.125),step(.62,h21(floor(p/90.)))*.8)*pt.rgb*(.85+.3*e2.r);ro=mix(ro,.80,wk);if(dist<45.&&wk>.3){vec4 q=pm(tq,1.);float kk=(1.-sn*.85)*smoothstep(45.,20.,dist);n=normalize(n+vec3(q.x,0.,q.y)*1.5*kk);ro=mix(ro,q.z*.88,kk);mao=mix(1.,q.w,kk);}a=mix(a,mix(pv,a,sn*.85),wk);
          float cb=urb*smoothstep(.36+px,.20,-sd)*(1.-rs);a=mix(a,vec3(.44,.43,.405)*(nr>0.?ph(p/1.3,5.).rgb*ph(p/3.4,0.).rgb:vec3(1)),cb*(1.-sn*.8));a*=1.-.45*urb*smoothstep(.10+px,.0,abs(sd+.0))*(1.-smoothstep(.1,.5,px));
          float bk=(1.-urb)*smoothstep(1.7,.2,-sd)*(1.-rs);a=mix(a,vec3(.20,.18,.15)*(.55+.9*e1.b),bk*.8*(1.-sn));}
        // asfalt
        if(rs>0.){vec3 as=vec3(.112,.109,.106);if(nr>0.){vec4 gn=ph(p/3.4,0.);ro=mix(ro,.80,rs);if(dist<38.){vec4 q=pm(p/3.4,0.);float kk=rs*smoothstep(38.,15.,dist);n=normalize(n+vec3(q.x,0.,q.y)*1.5*kk*(1.-uWet*.8)*(1.-sn*.85));ro=mix(ro,q.z*.86,kk);mao=mix(mao,q.w,kk);}float pt=smoothstep(.60,.63,TG(tN2,p,31.).r)*smoothstep(.4,.7,h21(floor(p/17.)));float ck=smoothstep(.011,.0,abs(TG(tN2,p,7.7).r-.5))*smoothstep(.52,.74,e2.a);
            as*=mix(vec3(1),gn.rgb*(.82+.36*e2.r)*(1.-.32*pt)*(1.-.42*ck),nr);as*=1.+.35*smoothstep(1.4,.2,sd)*nr;ro-=.10*pt*rs;puddle=smoothstep(.56,.66,e2.a+.12*smoothstep(1.5,.0,sd))*nr;}
          else as*=.8+.4*d1.b;a=mix(a,mix(as,a,sn*.5),rs*.96);float me=clamp(px*1.7,.03,.3),mk=mix(rd.a*.75,smoothstep(.5-me,.5+me,rd.a),1.-smoothstep(35.,85.,dist))*(.62+.5*smoothstep(.25,.5,TG(tN2,p,1.3).b));{float mw=sat(mk)*rs*(1.-sn*.7);a=mix(a,vec3(.60)*(.80+.3*e1.r),mw);ro=mix(ro,.52,mw);}}
        a*=mix(1.,mix(.6,.42,rs),uWet*(1.-sn));ro=mix(ro,mix(ro*.62,mix(.38,.08,puddle),rs),uWet*(1.-sn));ro=mix(ro,.60,sn);
        float nl=max(dot(n,uKeyDir),0.);if(nl>0.&&dist<900.)sh*=nearShadow(vW,vec3(0,1,0));
        // arabanın gölgesi ve altındaki karanlık
        float ca=1.;if(dist<60.){vec2 cd=vec2(sin(uCarS.w),-cos(uCarS.w)),cr=vec2(-cd.y,cd.x);vec3 q=vW+uKeyDir*((uCarS.y+.62-vW.y)/max(uKeyDir.y,.12))-uCarS.xyz;vec2 l=abs(vec2(dot(q.xz,cr),dot(q.xz,cd)))-vec2(.62,1.85);float k=length(max(l,0.))+min(max(l.x,l.y),0.);sh*=1.-.92*smoothstep(.30,-.02,k);
          q=vW-uCarS.xyz;l=abs(vec2(dot(q.xz,cr),dot(q.xz,cd)))-vec2(.66,1.9);k=length(max(l,0.));ca=1.-.86*exp(-k*4.2)*smoothstep(1.2,.0,uCarS.y-vW.y);}
        vec3 kl=uKeyE*keyTr(vW.y);
        vec3 hd=headL(vW,vec3(0,1,0)),F0=vec3(.04);float nv=abs(dot(n,V))+1e-3,a2=ro2(ro,n);
        vec3 c=a/PI*kl*nl*sh+a*amb(n)*mix(.45,1.,ao)*ca*mao;c+=a*hd;
        if(nl*sh>0.)c+=min(kl*nl*sh*ggx(n,-V,uKeyDir,a2,F0),vec3(40.))*mix(.25,.70,nr);if(hd.r>.001){float hw=uWet*rs;c+=min(hd*PI*ggx(normalize(mix(vec3(0,1,0),n,smoothstep(45.,12.,dist))),-V,normalize(uHead.xyz-vW),max(a2,mix(.35,.04,hw)),F0),hd*mix(.06,.5,hw));}
        if(dist<1500.){vec3 er=reflect(V,n);er.y=abs(er.y);c+=envL(er,ro,.4*urb)*envF(F0,ro,nv)*spO(nv,mao*mix(.6,1.,ao),ro)*ca*(1.-uWet*rs*.8)*mix(.25,1.,nr)*smoothstep(1500.,500.,dist);}
        c+=sn*(1.-ao*.6)*.02*amb(vec3(0,1,0));
        c+=a*flashL(vW)*(.3+.7*max(dot(n,normalize(uFlash.xyz-vW)),0.));
        if(uLamp>.01){vec3 lc=mix(LED,SOD,rd.b/max(rd.g,.02));c+=(min(a,vec3(.30))*.8+.012)*(1.-.45*uWet*rs)*lc*rd.g*uLamp*ca*mix(1.1,.72,smoothstep(3000.,14000.,dist));
          // uzaktaki dış iller
          float of=smoothstep(36000.,40000.,ed)*m.b;if(of>0.)c+=SOD*of*uLamp*(.05+.5*smoothstep(.62,.8,TG(tN2,p,900.).g));}
        // ıslak zeminde parlama
        if(uWet>.02&&rs>0.){float f=.02+.98*pow(1.-max(-V.y,0.),5.);vec3 rv=normalize(vec3(V.x+(d1.b-.5)*.06*(1.-puddle),abs(V.y)+.02,V.z));rk=sat(f*uWet*rs*mix(.32,.95,puddle));c=mix(c,sky(rv),rk);if(uLamp>.01){vec3 L=vec3(0);vec2 dd=normalize(rv.xz);for(int i=1;i<5;i++){vec2 q=p+dd*9.*pow(1.9,float(i))*(.8+.4*e1.b);vec4 g=roads(q);L+=mix(LED,SOD,g.b/max(g.g,.02))*g.g*exp(-float(i)*.35);}c+=L*uLamp*uWet*rs*(.035+f)*.20;}}
        if(wm>0.){vec3 deep;vec3 raw=TL(tCl,p,0.,80000.).rgb;raw=raw*raw/2.6;deep=mix(raw*vec3(.55,.85,.95),vec3(.006,.026,.038),ko);c=mix(c,water(vW,V,dist,deep,sh),wm);}
        o=vec4(max(c,0.),1.+rk);}`, { uniforms: this.u });
    const mesh = new T3.Mesh(g, this.mat); mesh.frustumCulled = false; mesh.renderOrder = -3; World.add(mesh);
    this.TS = new T3.WebGLRenderTarget(1024, 1024, { depthBuffer: false }); this.TB = this.TS.clone(); G.tTS.value = this.TS.texture;
    this.pTS = new Pass(`in vec2 vUv;out vec4 o;void main(){vec2 p=(vUv-.5)*80000.;float h=heightAt(p)+4.,t=60.,s=1.;vec3 l=uKeyDir;for(int i=0;i<56;i++){vec2 q=p+l.xz*t;if(max(abs(q.x),abs(q.y))>79000.)break;
      float y=h+l.y*t+t*t*(1.-l.y*l.y)/12742000.;if(y>2700.)break;float g=max(abs(q.x),abs(q.y))<40000.?texelFetch(tHI,ivec2((q/80000.+.5)*2048.),0).r:heightAt(q);s=min(s,(y-g)/t*55.+.5);if(s<0.)break;t*=1.115;}o=vec4(smoothstep(0.,1.,s));}`);
  },
  _d: new V3(), _t: -1,
  row: -1,
  update(now) { // gölge haritası 32 kareye bölünerek arka planda yenilenir, bitince takas edilir
    const d = this._d.distanceTo(G.uKeyDir.value); if (d > .03) { this._d.copy(G.uKeyDir.value); this.row = -1; this.TS.scissorTest = false; this.pTS.draw(this.TS); return; }
    if (this.row < 0) { if (d < .004) return; this.row = 0; this._d.copy(G.uKeyDir.value); }
    const B = this.TB, live = G.uKeyDir.value; B.scissorTest = true; B.scissor.set(0, this.row * 32, 1024, 32); G.uKeyDir.value = this._d; this.pTS.draw(B); G.uKeyDir.value = live;
    if (++this.row === 32) { this.TB = this.TS; this.TS = B; G.tTS.value = B.texture; this.row = -1; }
  }
};
