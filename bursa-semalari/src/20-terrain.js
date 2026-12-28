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
  async load(step) {
    const ft = (a, n) => { const t = new T3.DataTexture(a, n, n, T3.RedFormat, T3.FloatType); t.needsUpdate = true; return t; };
    this.HI = Data.height(await Data.inflate('hin'), 2048, 1); this.HO = Data.height(await Data.inflate('hout'), 512, 2); await step('Uludağ yükseltiliyor');
    // düz alanlarda 1 m basamakları yumuşat
    { const h = this.HI, n = 2048, s = h.slice(); for (let y = 1; y < n - 1; y++) for (let x = 1, k = y * n + 1; x < n - 1; x++, k++) { const m = (s[k - 1] + s[k + 1] + s[k - n] + s[k + n] + s[k - n - 1] + s[k - n + 1] + s[k + n - 1] + s[k + n + 1]) / 8, d = Math.abs(s[k - 1] - s[k + 1]) + Math.abs(s[k - n] - s[k + n]); if (d < 9) h[k] = lerp((s[k] + 2 * m) / 3, s[k], d / 9); } }
    G.tHI.value = ft(this.HI, 2048); G.tHO.value = ft(this.HO, 512); G.tNr.value = this.stack(this.normals(this.HI, 2048, 80000 / 2048), this.normals(this.HO, 512, 625)); await step('Ova ve kıyılar çiziliyor');
    const [ci, cc, co, mi, mo] = await Promise.all(['cin', 'ccity', 'cout', 'mask', 'masko'].map(k => Data.image(k))); this.img = ci;
    const cv = document.createElement('canvas'); cv.width = cv.height = 1024; const c = cv.getContext('2d', { willReadFrequently: true }); c.drawImage(mi, 0, 0, 1024, 1024); this.M = c.getImageData(0, 0, 1024, 1024).data;
    c.drawImage(mo, 0, 0, 1024, 1024); this.MO = c.getImageData(0, 0, 1024, 1024).data;
    G.tMk.value = this.stack(mi, mo); this.u = { tCl: { value: this.stack(ci, co) }, tCC: { value: this.tex(cc) } }; await step('Uydu görüntüsü seriliyor');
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
    for (let L = 0; L < 9; L++) {
      for (let j = -N; j <= N; j++) for (let i = -N; i <= N; i++) P.push(i, L, j);
      const w = 2 * N + 1; for (let j = -N; j < N; j++) for (let i = -N; i < N; i++) {
        if (L && i >= -31 && i < 32 && j >= -31 && j < 32) continue; const a = v + (j + N) * w + i + N; I.push(a, a + w, a + 1, a + 1, a + w, a + w + 1);
      } v += w * w;
    }
    const g = new T3.BufferGeometry(); g.setAttribute('position', new T3.BufferAttribute(new Float32Array(P), 3)); g.setIndex(I);
    this.mat = wmat(/* glsl */`out vec3 vW;void main(){float c=18.*exp2(position.y);vec2 g=position.xz,org=floor(uCam.xz/(2.*c))*2.*c,p=org+g*c;vec2 d=abs(p-uCam.xz)/(c*64.);
       float m=smoothstep(.68,.93,max(d.x,d.y));p-=mod(g,2.)*c*m;vW=vec3(p.x,heightAt(p),p.y);gl_Position=projectionMatrix*viewMatrix*vec4(curve(vW),1.);}`,
      /* glsl */`in vec3 vW;out vec4 o;uniform highp sampler2DArray tCl;uniform sampler2D tCC;
      // uzakta seçilmeyen katmanlar okunmaz; dallar ağırlığın sıfıra indiği yerde kesilir, türev hatası görünmez
      #define TG(s,q,k) texture(s,(q)/(k))
      #define TL(s,q,l,k) texture(s,vec3((q)/(k)+.5,l))
      vec4 roadsG(vec2 p){vec2 a=(p-uR1.xy)/uR1.z,b=(p-uR0.xy)/uR0.z;float ka=smoothstep(.85,.98,max(abs(a.x),abs(a.y))),kb=smoothstep(.85,.98,max(abs(b.x),abs(b.y)));
       vec4 r=vec4(0);if(kb>0.){if(ka>0.)r=TL(tRd,p,2.,80000.);if(ka<1.)r=mix(texture(tRd,vec3(a*.5+.5,1.)),r,ka);}if(kb<1.)r=mix(texture(tRd,vec3(b*.5+.5,0.)),r,kb);return r;}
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
        vec4 rd=ko<1.?roadsG(p):vec4(0);
        float lum=dot(a,vec3(.3,.6,.1));a=max(mix(vec3(lum),a,1.35),vec3(.004));
        float nf=exp(-dist/2600.),mf=exp(-dist/16000.);bool B1=dist<9000.,B2=dist<42000.;vec4 d1=vec4(.5),d2=vec4(.5),d3=TG(tN2,p,4100.);if(B1)d1=TG(tN2,p,46.);if(B2)d2=TG(tN2,p,390.);
        float tree=smoothstep(.25,.8,m.g);
        a*=mix(1.,.62+.76*d1.r,nf*.9)*mix(1.,.7+.6*d2.r,mf*.8);
        // orman örtüsü
        float crown=.45;if(tree>.01&&dist<24000.)crown=TG(tN2,p,170.).g;a*=mix(1.,.45+.85*crown,tree*exp(-dist/7000.));a=mix(a,a*vec3(.80,.95,.72),tree*.5);
        vec2 bump=vec2(0);if(B1)bump+=vec2(TG(tN2,p+vec2(.184,0),46.).r-d1.r,TG(tN2,p+vec2(0,.184),46.).r-d1.r)*nf*2.4;if(B2&&dist<30000.)bump+=vec2(TG(tN2,p+vec2(1.56,0),390.).r-d2.r,TG(tN2,p+vec2(0,1.56),390.).r-d2.r)*mf*(1.2+4.*(1.-n.y));
        n=normalize(n-vec3(bump.x,0.,bump.y)*2.2);
        // kaya ve kar
        float sl=1.-n.y;a=mix(a,vec3(.16,.15,.14)*(.6+.8*d2.a),smoothstep(.22,.42,sl)*smoothstep(900.,1700.,vW.y)*(1.-tree*.7));
        float line=snowLine();float sn=smoothstep(line-180.,line+420.,vW.y+(d3.r-.5)*900.+(d2.r-.5)*340.-n.z*260.-sl*900.);sn*=1.-tree*(.55+.3*crown);
        a=mix(a,vec3(.80,.83,.88)*(.92+.16*d1.r),sn);
        // yollar
        float rs=rd.r*(1.-wm)*(1.-sn*.4);a=mix(a,vec3(.052,.052,.056)*(.8+.4*d1.b),rs*.8);a=mix(a,vec3(.55),rd.a*rs);
        a*=mix(1.,.6,uWet*(1.-sn));
        float nl=max(dot(n,uKeyDir),0.);if(nl>0.&&dist<6000.)sh*=nearShadow(vW,vec3(0,1,0));
        // uçağın gölgesi
        {vec3 q=vW-uPlane.xyz;float k=dot(q,uKeyDir);q-=uKeyDir*k;sh*=1.-.75*sat(1.-length(q)/uPlane.w)*step(k,0.);}
        vec3 kl=uKeyE*keyTr(vW.y);
        vec3 c=a/PI*kl*nl*sh+a*amb(n)*mix(.45,1.,ao);
        c+=sn*(1.-ao*.6)*.02*amb(vec3(0,1,0));
        c+=a*flashL(vW)*(.3+.7*max(dot(n,normalize(uFlash.xyz-vW)),0.));
        if(uLamp>.01){vec3 lc=mix(LED,SOD,rd.b/max(rd.g,.02));c+=(min(a,vec3(.30))*.8+.03)*lc*rd.g*uLamp*mix(1.1,.72,smoothstep(3000.,14000.,dist));
          // uzaktaki dış iller
          float of=smoothstep(36000.,40000.,ed)*m.b;if(of>0.)c+=SOD*of*uLamp*(.05+.5*smoothstep(.62,.8,TG(tN2,p,900.).g));}
        // ıslak zeminde parlama
        if(uWet>.02){float f=pow(1.-max(-V.y,0.),4.);c+=sky(normalize(vec3(V.x,abs(V.y)+.02,V.z)))*f*uWet*.35*rs;}
        if(wm>0.){vec3 deep;vec3 raw=TL(tCl,p,0.,80000.).rgb;raw=raw*raw/2.6;deep=mix(raw*vec3(.55,.85,.95),vec3(.006,.026,.038),ko);c=mix(c,water(vW,V,dist,deep,sh),wm);}
        o=vec4(max(c,0.),1.);}`, { uniforms: this.u });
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
