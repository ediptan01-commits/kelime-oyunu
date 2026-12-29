// ───────────────────────── Hacimsel bulutlar, gökyüzü, birleştirme, son işlem ─────────────────────────
const CLOUDF = /* glsl */`
float cloudFull(vec3 p,float h){float b=cloudCheap(p,h);if(b<=0.)return 0.;vec3 q=(p+vec3(uWind.x,0.,uWind.y)*1.35)/vec3(900.,760.,900.);q.y-=uTime*.004;vec3 n=textureLod(tD3,q,0.).rgb;
 float f=n.r*.6+n.g*.28+n.b*.12;float m=mix(f,1.-f,sat(h*7.));return sat(remap(b,m*.55*(1.-b*.45),1.,0.,1.));}
float lin(float d){return uNF.x*uNF.y/(uNF.y-d*(uNF.y-uNF.x));}
float mistAt(vec3 p,float gnd){float a=p.y-gnd;return uMist*exp(-max(a,0.)/90.)*(.35+1.1*texture(tN2,(p.xz+uWind*.5)/9000.).r);}`;
const Clouds = {
  init(q) {
    this.q = q; const S = window.__fast ? 80 : 128, D = 32;
    const N3 = `uniform float uZ;in vec2 vUv;out vec4 o;
     vec3 h33(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.xxy+p.yxx)*p.zyx);}
     float wo(vec3 p,float n){p*=n;vec3 i=floor(p),f=fract(p);float d=1.;for(int x=-1;x<2;x++)for(int y=-1;y<2;y++)for(int z=-1;z<2;z++){vec3 g=vec3(x,y,z),q=g+h33(mod(i+g,n)+n)-f;d=min(d,dot(q,q));}return 1.-sqrt(d);}
     float gr(vec3 p,float n){p*=n;vec3 i=floor(p),f=fract(p),u=f*f*f*(f*(f*6.-15.)+10.);
      #define Q(a) dot(h33(mod(i+a,n)+n*1.7)*2.-1.,f-a)
      return mix(mix(mix(Q(vec3(0)),Q(vec3(1,0,0)),u.x),mix(Q(vec3(0,1,0)),Q(vec3(1,1,0)),u.x),u.y),mix(mix(Q(vec3(0,0,1)),Q(vec3(1,0,1)),u.x),mix(Q(vec3(0,1,1)),Q(vec3(1)),u.x),u.y),u.z);}
     float wf(vec3 p,float n){return sat(wo(p,n)*.625+wo(p,n*2.)*.25+wo(p,n*4.)*.125);}`;
    const uZ = { value: 0 }, o3 = { type: T3.UnsignedByteType, format: T3.RGBAFormat, minFilter: T3.LinearFilter, magFilter: T3.LinearFilter, depthBuffer: false }; const mk = s => { const t = new T3.WebGL3DRenderTarget(s, s, s, o3); t.texture.wrapS = t.texture.wrapT = t.texture.wrapR = T3.RepeatWrapping; return t; };
    this.n3 = mk(S); this.d3 = mk(D);
    const a = new Pass(N3 + `void main(){vec3 p=vec3(vUv,uZ);float pf=0.,am=1.,f=4.;for(int i=0;i<5;i++){pf+=am*gr(p,f);f*=2.;am*=.5;}pf=sat(pf*.62+.5);pf=mix(1.,pf,.5);pf=abs(pf*2.-1.);float w=wf(p,4.);o=vec4(sat(remap(pf,0.,1.,w,1.)),w,wf(p,8.),wf(p,14.));}`, { uZ });
    const b = new Pass(N3 + `void main(){vec3 p=vec3(vUv,uZ);o=vec4(wf(p,3.),wf(p,5.),wf(p,8.),1.);}`, { uZ });
    for (let i = 0; i < S; i++) { uZ.value = (i + .5) / S; a.draw(this.n3, i); } for (let i = 0; i < D; i++) { uZ.value = (i + .5) / D; b.draw(this.d3, i); }
    G.tN3.value = this.n3.texture; G.tD3.value = this.d3.texture;
    this.wea = new T3.WebGLRenderTarget(512, 512, { wrapS: T3.RepeatWrapping, wrapT: T3.RepeatWrapping, minFilter: T3.LinearFilter, depthBuffer: false });
    new Pass(`in vec2 vUv;out vec4 o;void main(){float a=textureLod(tN2,vUv,0.).r,b=textureLod(tN2,vUv*2.+.3,0.).a,c=textureLod(tN2,vUv*3.+.7,0.).r;float w=smoothstep(.28,.72,a*.6+b*.4);o=vec4(w,smoothstep(.3,.7,c)*.7+.3*w,0.,1.);}`).draw(this.wea); G.tWea.value = this.wea.texture;
    this.u = { tDepth: { value: null }, uSteps: { value: [26, 36, 48, 88][q] }, uJit: { value: 0 } };
    this.march = new Pass(CLOUDF + /* glsl */`in vec2 vUv;layout(location=0) out vec4 oC;layout(location=1) out vec4 oD;uniform sampler2D tDepth;uniform int uSteps;uniform float uJit;
     const float SG=.034;
     vec2 seg(float y,float a,float b){ // yükseklik kabuğu kesişimi: a*t²+b*t+(y-H)=0
      float cb=y-uCloud.x,ct=y-uCloud.y,db=b*b-4.*a*cb,dt=b*b-4.*a*ct;float sb=sqrt(max(db,0.)),st=sqrt(max(dt,0.));
      if(cb<0.){return vec2(2.*cb/(-b-sb),2.*ct/(-b-st));}
      if(ct>0.){if(b>=0.||dt<0.)return vec2(1.,0.);float t0=2.*ct/(-b+st);return vec2(t0,db>0.?2.*cb/(-b+sb):2.*ct/(-b-st));}
      return vec2(0.,(b<0.&&db>0.)?2.*cb/(-b+sb):2.*ct/(-b-st));}
     float tau(vec3 p){float s=0.,t=0.,d=45.;float H=uCloud.y-uCloud.x;for(int i=0;i<5;i++){t+=d;vec3 q=p+uKeyDir*(t-d*.5);s+=cloudCheap(q,(cAlt(q)-uCloud.x)/H)*d;d*=1.95;}return s*SG*uCloud.w;}
     void main(){vec2 n=vUv*2.-1.;vec3 v=uF+uR*n.x+uU*n.y;float vl=length(v);vec3 rd=v/vl;float dz=texture(tDepth,vUv).r;float sd=dz>=1.?1e6:lin(dz)*vl;
      float jit=fract(ign(gl_FragCoord.xy)+uJit*.61803399);float T=1.;vec3 L=vec3(0);float dw=0.,ds=0.;
      float a=dot(rd.xz,rd.xz)/12742000.;vec2 sg=seg(uCam.y,a+1e-12,rd.y);sg.y=min(min(sg.y,sd),sg.x+70000.);sg.x=max(sg.x,0.);
      float cs=dot(rd,uKeyDir);float p0=mix(hg(cs,.80),hg(cs,-.15),.45),p1=mix(hg(cs,.45),hg(cs,-.1),.45),p2=hg(cs,.15);
      vec3 aU=amb(vec3(0,1,0)),aD=amb(vec3(0,-1,0))*.55;float H=uCloud.y-uCloud.x;
      if(sg.y>sg.x&&sg.x<90000.){float len=sg.y-sg.x,k=log(1.+len/2600.),ek=exp(k)-1.;float tp=0.;int N=uSteps;
       for(int i=0;i<N;i++){float x=(float(i)+jit)/float(N);float t=sg.x+len*(exp(k*x)-1.)/ek;float dt=len*k*exp(k*x)/ek/float(N);vec3 p=uCam+rd*t;float al=p.y+a*t*t;float h=(al-uCloud.x)/H;
        float d=t<26000.?cloudFull(p,h):cloudCheap(p,h)*.75;if(d<=.002)continue;float sig=d*SG*uCloud.w;float ta=tau(p);vec3 K=uKeyE*keyTr(al);
        float pw=mix(1.,1.-exp(-d*9.),.55*sat(.6-cs*.6));vec3 S=K*(p0*exp(-ta)+.55*p1*exp(-ta*.32)+.34*p2*exp(-ta*.09))*3.0*pw;
        S+=(aU*(.25+.75*h)+aD*(1.-h)*.6)*mix(1.,.5,d);
        float g=cityGlow(p.xz,4.6)*uLamp;S+=mix(LED,SOD,.95)*g*.085*exp(-max(al-300.,0.)/1500.)*exp(-h*(3.2+uCType*1.5));
        S+=flashL(p)*.9;
        float Ts=exp(-sig*dt);L+=T*S*(1.-Ts);float w=T*(1.-Ts);dw+=w;ds+=w*t;T*=Ts;if(T<.012){T=0.;break;}}
       L*=1.;}
      float cd=dw>.001?ds/dw:min(sd,40000.);
      vec4 ap=aerial(vUv,cd);L=L*ap.a+ap.rgb*(1.-T);
      // sirüs
      if(sd>9e5&&rd.y>.015&&T>.01){float t=(9200.-uCam.y)/(rd.y+.035);vec2 p=(uCam.xz+rd.xz*t+uWind*2.)/1000.;float c=texture(tN2,p*vec2(.010,.031)+.1*texture(tN2,p*.013).ra).r*.65+texture(tN2,p*vec2(.041,.11)).a*.35;c=smoothstep(.50,.78,c+.06*uCloud.z)*.5*smoothstep(.015,.16,rd.y);
       vec3 K=uKeyE*(uKeySun>.5?trLUT(Rg+9.2,uKeyDir.y):vec3(1))*(p1*1.6+.05)+aU*.9;L+=T*c*K;T*=1.-c*.8;}
      // alçak pus + şehir ışığı saçılması
      {float mt=min(sd,42000.);vec3 M=vec3(0);float mT=1.;for(int i=0;i<7;i++){float x=(float(i)+jit)/7.;float t=mt*x*x,dt=mt*2.*x/7.;vec3 p=uCam+rd*t;float al=p.y+a*t*t;if(al>2600.)continue;
        float hz=exp(-max(al,0.)/520.);float g=uLamp>.01?cityGlow(p.xz,3.4)*uLamp:0.;vec3 S=mix(LED,SOD,.66)*g*hz*(.7e-5+.45e-5*uHaze+uMist*2.5e-5);float e=0.;
        if(uMist>.01&&al<900.){float m=mistAt(p,heightAt(p.xz))*.0011;e=m;S+=m*(uKeyE*keyTr(al)*(p1*2.2+.03)+aU*.9);}
        float Ts=exp(-e*dt);M+=mT*S*dt*(e>0.?(1.-Ts)/max(e*dt,1e-6):1.);mT*=Ts;}
       L+=T*M;T*=mT;}
      oC=vec4(L,T);oD=vec4(min(cd,6e4),min(sd,6e4),0.,1.);}`, this.u);
    this.res = new Pass(/* glsl */`in vec2 vUv;layout(location=0) out vec4 oC;layout(location=1) out vec4 oD;uniform sampler2D tC,tD,tHC;uniform mat4 uPVP;uniform float uReset;
     void main(){vec2 px=1./vec2(textureSize(tC,0));vec4 c=texture(tC,vUv);vec4 d=texture(tD,vUv);vec2 n=vUv*2.-1.;vec3 rd=normalize(uF+uR*n.x+uU*n.y);vec3 P=uCam+rd*d.x;vec4 q=uPVP*vec4(P,1.);vec2 u=q.xy/q.w*.5+.5;
      vec4 m=vec4(0),s=vec4(0);for(int y=-1;y<2;y++)for(int x=-1;x<2;x++){vec4 k=texture(tC,vUv+vec2(x,y)*px);m+=k;s+=k*k;}m/=9.;s=sqrt(max(s/9.-m*m,0.));
      float ok=step(0.,q.w)*step(0.,u.x)*step(u.x,1.)*step(0.,u.y)*step(u.y,1.)*(1.-uReset);vec4 h=texture(tHC,u);vec4 e=s*1.35+.001*abs(m)+1e-5;h=clamp(h,m-e,m+e);
      oC=mix(c,h,.90*ok);oD=d;}`, { tC: { value: null }, tD: { value: null }, tHC: { value: null }, uPVP: { value: new T3.Matrix4() }, uReset: { value: 1 } });
    this.probe = new Pass(CLOUDF + `out vec4 o;void main(){float h=(uCam.y-uCloud.x)/(uCloud.y-uCloud.x);float s=0.;for(int i=0;i<4;i++){vec3 p=uCam+uF*float(i)*22.;s+=cloudFull(p,h);}s*=.25;o=vec4(s,mistAt(uCam,heightAt(uCam.xz)),cloudCheap(uCam+vec3(0,(uCloud.x+uCloud.y)*.5-uCam.y,0),.4),1.);}`);
    this.pr = new T3.WebGLRenderTarget(1, 1, { depthBuffer: false }); this.pb = new Uint8Array(4); this.local = 0;
  },
  size(w, h) { const m = () => mkRT(w, h, { count: 2 }); [this.A, this.H0, this.H1].forEach(r => r && r.dispose()); this.A = m(); this.H0 = m(); this.H1 = m(); this.reset = 1; },
  pvp: new T3.Matrix4(), busy: false,
  render(depth, vp) {
    this.u.tDepth.value = depth; this.u.uJit.value = G.uFrame.value % 64; this.march.draw(this.A);
    const r = this.res.u; r.tC.value = this.A.textures[0]; r.tD.value = this.A.textures[1]; r.tHC.value = this.H0.textures[0]; r.uPVP.value.copy(this.pvp); r.uReset.value = this.reset; this.res.draw(this.H1);[this.H0, this.H1] = [this.H1, this.H0]; this.pvp.copy(vp); this.reset = 0;
    if (!this.busy && G.uFrame.value % 6 === 0) { this.probe.draw(this.pr); this.busy = true; R.readRenderTargetPixelsAsync(this.pr, 0, 0, 1, 1, this.pb).then(() => { this.local = this.pb[0] / 255; this.busy = false; }, () => { this.busy = false; }); }
  }
};

const Post = {
  init() {
    const t = () => ({ value: null });
    this.uc = { tW: t(), tDepth: t(), tC: t(), tD: t(), tAir: t(), uFog: { value: 0 }, uAirFog: { value: new V3() }, uSunPx: { value: new V4() }, uAirD: G.uAirD, uCp: { value: new V4() }, uCf: { value: new V3(0, 0, -1) }, uCr: { value: new V3(1, 0, 0) }, tAO: t(), uExpC: { value: 1 } };
    // köşe karartması (R) ve kısa mesafeli temas gölgesi (G), yarı çözünürlükte; B: uzaklık
    const VP = `vec2 sn(vec2 u){vec2 s=vec2(textureSize(tDepth,0));return (floor(u*s)+.5)/s;}float lz(vec2 u){float d=textureLod(tDepth,u,0.).r;return d>=1.?6e4:uNF.x*uNF.y/(uNF.y-d*(uNF.y-uNF.x));}vec3 vp(vec2 u,float z){vec2 n=u*2.-1.;return (uF+uR*n.x+uU*n.y)*z;}vec2 pj(vec3 v){float z=dot(v,uF);return vec2(dot(v,uR)/dot(uR,uR),dot(v,uU)/dot(uU,uU))/z*.5+.5;}`;
    this.aoP = new Pass(`in vec2 vUv;out vec4 o;uniform sampler2D tDepth;${VP}
     void main(){vec2 px=1./vec2(textureSize(tDepth,0)),uv=sn(vUv+px*.25);float z=lz(uv);if(z>170.){o=vec4(1.,1.,z,1.);return;}vec3 P=vp(uv,z);
      float zl=lz(uv-vec2(px.x,0)),zr=lz(uv+vec2(px.x,0)),zd=lz(uv-vec2(0,px.y)),zu=lz(uv+vec2(0,px.y));
      vec3 dx=abs(zl-z)<abs(zr-z)?P-vp(uv-vec2(px.x,0),zl):vp(uv+vec2(px.x,0),zr)-P,dy=abs(zd-z)<abs(zu-z)?P-vp(uv-vec2(0,px.y),zd):vp(uv+vec2(0,px.y),zu)-P;vec3 n=normalize(cross(dx,dy));
      ivec2 tp=ivec2(gl_FragCoord.xy)&3;float j=float((tp.x*4+((tp.x+tp.y*3)&3)*7+tp.y*9)&15)/16.+.03,R=min(1.5,.35+z*.06),s=0.;float pr=min(R/(z*length(uU))*.5,.22);vec2 as=vec2(uRes.y/uRes.x,1.);const int N=14;
      for(int i=0;i<N;i++){float a=(float(i)+j)/float(N),th=(float(i)*2.4+j*6.2832);vec2 u=sn(uv+vec2(cos(th),sin(th))*as*pr*a);float q=lz(u);vec3 v=vp(u,q)-P;float d2=dot(v,v),vn=dot(v,n);float f=max(0.,1.-d2/(R*R));s+=f*max(0.,vn-.012-z*.0014)/sqrt(d2+.0004);}
      float ao=pow(max(0.,1.-s/float(N)*2.9),1.25);
      float cs=1.;if(uKeySun>.5&&uKeyDir.y>.02&&z<70.&&dot(n,uKeyDir)>.05){float L=.35+z*.012;vec3 S=P+n*(.012+z*.0016);for(int i=0;i<12;i++){vec3 q=S+uKeyDir*L*(float(i)+j)/12.;vec2 u=pj(q);if(u.x<0.||u.y<0.||u.x>1.||u.y>1.)break;float d=dot(q,uF)-lz(u);if(d>.01+z*.0012&&d<.25+z*.01){cs=0.;break;}}cs=mix(cs,1.,smoothstep(45.,70.,z));}
      o=vec4(mix(ao,1.,smoothstep(110.,170.,z)),cs,z,1.);}`, { tDepth: this.uc.tDepth });
    this.aoB = new Pass(`in vec2 vUv;out vec4 o;uniform sampler2D tI;void main(){ivec2 p=ivec2(gl_FragCoord.xy),m=textureSize(tI,0)-1;vec4 c=texelFetch(tI,p,0);vec2 s=vec2(0);float W=0.;for(int y=-2;y<2;y++)for(int x=-2;x<2;x++){vec4 q=texelFetch(tI,clamp(p+ivec2(x,y),ivec2(0),m),0);float w=1./(1.+60.*abs(q.b-c.b)/max(c.b,.5));s+=q.rg*w;W+=w;}o=vec4(s/W,c.b,1.);}`, { tI: t() });
    this.comp = new Pass(CLOUDF + /* glsl */`in vec2 vUv;out vec4 o;uniform sampler2D tW,tDepth,tC,tD,tAir,tAO;uniform float uFog,uAirD,uExpC;uniform vec4 uCp;uniform vec3 uCf,uCr;
     vec3 stars(vec3 d){float a=uTime*.00004+.7;d.xz=mat2(cos(a),sin(a),-sin(a),cos(a))*d.xz;d.yz=mat2(.76,.65,-.65,.76)*d.yz;vec3 s=vec3(0);for(int l=0;l<2;l++){float k=l==0?95.:210.;vec3 p=d*k,i=floor(p),f=fract(p)-.5;float h=h31(i+float(l)*17.);if(h>.9){vec3 j=vec3(h31(i+3.),h31(i+5.),h31(i+9.))-.5;float r=length(f-j*.6);float m=pow((h-.9)*10.,l==0?9.:5.)*(l==0?1.:.22);float tw=.75+.25*sin(uTime*(3.+h*9.)+h*400.);s+=mix(vec3(1.,.75,.55),vec3(.7,.82,1.),h31(i+1.))*m*tw*smoothstep(.13,.0,r);}}
      vec3 mw=normalize(vec3(.35,.25,.9));float b=dot(d,mw);float w=exp(-b*b*22.);float n=texture(tN2,vec2(atan(d.z,d.x)*.9,b*1.4)).r*.6+texture(tN2,vec2(atan(d.z,d.x)*3.,b*4.)).a*.4;float dk=smoothstep(.45,.7,texture(tN2,vec2(atan(d.z,d.x)*2.1+.4,b*3.)).r)*exp(-b*b*120.);
      s=s*1.6+vec3(.55,.6,.8)*w*pow(n,2.2)*(1.-dk*.8)*.07;return s;}
     vec3 moon(vec3 d){vec3 m=uMoonDir;float c=dot(d,m);if(c<.9995)return vec3(.6,.7,1.)*pow(max(c,0.),900.)*.012;vec3 x=normalize(cross(m,vec3(0,1,0))),y=cross(x,m);vec2 q=vec2(dot(d,x),dot(d,y))/.0125;float r=dot(q,q);if(r>1.)return vec3(.6,.7,1.)*.012;
      float z=sqrt(1.-r);float t=texture(tN2,q*.13+.31).r;float k=texture(tN2,q*.5+.2).g;float al=mix(.55,1.,smoothstep(.36,.6,t))*(.85+.25*k);vec3 n=vec3(q,z);float li=sat(dot(n,normalize(vec3(.35,.2,.92)))*1.2);return vec3(1.,.96,.88)*al*li*1.1*smoothstep(1.,.92,r);}
     void main(){vec2 n=vUv*2.-1.;vec3 v=uF+uR*n.x+uU*n.y;float vl=length(v);vec3 rd=v/vl;float dz=texture(tDepth,vUv).r;vec3 c;float sd;
      if(dz>=1.){sd=1e6;c=sky(rd);vec3 T=trLUT(Rg+max(uCam.y,5.)*.001,rd.y);float nk=sat(1.-uSunE.x*.0)*smoothstep(-.02,-.16,uSunDir.y);c+=T*(stars(rd)*nk+moon(rd)*(.12+nk));
       float sc=dot(rd,uSunDir);float e=acos(min(sc,1.));c+=uSunE*T*smoothstep(.0052,.0046,e)*380.*(1.-.55*pow(e/.0052,2.));c+=texture(tW,vUv).rgb;}
      else{sd=lin(dz)*vl;vec4 ap=aerial(vUv,sd),w=texture(tW,vUv);c=w.rgb;
       if(sd<180.){float z=lin(dz);vec2 as=vec2(textureSize(tAO,0)),aq=vUv*as-.5,ai=floor(aq),af=aq-ai;vec2 A=vec2(0);float aw=0.;for(int y=0;y<2;y++)for(int x=0;x<2;x++){vec4 k=texelFetch(tAO,clamp(ivec2(ai)+ivec2(x,y),ivec2(0),ivec2(as)-1),0);float g=((x==0?1.-af.x:af.x)*(y==0?1.-af.y:af.y)+.001)/(1.+50.*abs(k.b-z)/z);A+=k.rg*g;aw+=g;}A/=aw;float em=smoothstep(.5,2.,dot(c,vec3(.33))*uExpC);c*=mix(mix(vec3(A.x),vec3(1),(1.-A.x)*c/(c+.3)),vec3(1),em)*mix(.42,1.,A.y);
        // ıslak yolda ekran uzayı yansıması: gökyüzü yerine gerçekte görünen sahne
        float k=w.a-1.;if(uWet>.05&&k>.01&&sd<120.){vec3 P=rd*sd,r=normalize(vec3(rd.x,abs(rd.y)+.015,rd.z));r=normalize(r+(vec3(texture(tN2,(P.xz+uCam.xz)*.9).r,.5,texture(tN2,(P.zx+uCam.zx)*.9+.3).r)-.5)*.05);float s=.25,hit=0.;vec2 hu=vec2(0);float j=ign(gl_FragCoord.xy);
         for(int i=0;i<30;i++){float st=s*.24+.05;vec3 q=P+r*(s+st*j);float qz=dot(q,uF);if(qz<.2)break;vec2 u=vec2(dot(q,uR)/dot(uR,uR),dot(q,uU)/dot(uU,uU))/qz*.5+.5;if(u.x<0.||u.y<0.||u.x>1.||u.y>1.)break;float dq=lin(textureLod(tDepth,u,0.).r);if(qz>dq&&qz-dq<st*2.+.5){hit=1.;hu=u;break;}s+=st;}
         if(hit>.5){vec2 e=smoothstep(vec2(0),vec2(.08),hu)*smoothstep(vec2(1),vec2(.92),hu);vec2 bp=vec2(1.5,5.)/uRes;vec3 h=vec3(0);for(int i=-2;i<3;i++)h+=min(textureLod(tW,hu+bp*float(i)*vec2(.4,1.),0.).rgb,vec3(30.));c+=(h/5.-sky(r))*k*e.x*e.y;c=max(c,0.);}}}
       c=c*ap.a+ap.rgb;}
      vec2 sz=vec2(textureSize(tC,0)),q=vUv*sz-.5,i=floor(q),f=q-i;vec4 C=vec4(0);float W=0.;for(int y=0;y<2;y++)for(int x=0;x<2;x++){ivec2 k=clamp(ivec2(i)+ivec2(x,y),ivec2(0),ivec2(sz)-1);float w=(x==0?1.-f.x:f.x)*(y==0?1.-f.y:f.y)+.002;float d=texelFetch(tD,k,0).g,sq=min(sd,6e4);w/=1.+40.*abs(d-sq)/max(min(d,sq),1.);w+=1e-6;C+=texelFetch(tC,k,0)*w;W+=w;}C/=W;
      c=c*C.a+C.rgb;
      vec4 A=texture(tAir,vUv);if(A.a>0.){float lm=uAirD;if(uCp.w>.5){vec3 up=cross(uCr,uCf),r0=-vec3(dot(uCp.xyz,uCr),dot(uCp.xyz,up)+.72,dot(uCp.xyz,uCf)),d=vec3(dot(rd,uCr),dot(rd,up),dot(rd,uCf));d+=vec3(lessThan(abs(d),vec3(1e-5)))*1e-5;vec3 h=vec3(.96,.76,2.3),t0=(-h-r0)/d,t1=(h-r0)/d,a=min(t0,t1),b=max(t0,t1);float n=max(max(a.x,a.y),a.z),f=min(min(b.x,b.y),b.z);if(n<f&&f>0.)lm=max(n,0.)-.10;}if(lm>0.&&sd<lm)A=vec4(0);}c=c*(1.-A.a)+A.rgb;if(!(dot(c,vec3(1))<1e6))c=vec3(0);o=vec4(c,C.a);}`, this.uc);
    this.down = new Pass(`in vec2 vUv;out vec4 o;uniform sampler2D tI;uniform float uK;void main(){vec2 p=1./vec2(textureSize(tI,0));vec3 s=vec3(0);float W=0.;
      #define S(X,Y,Q) {vec3 c=min(textureLod(tI,vUv+vec2(X,Y)*p,0.).rgb,vec3(400.));float k=Q*(uK>.5?1./(1.+max(c.r,max(c.g,c.b))*.35):1.);s+=c*k;W+=k;}
      S(0,0,.125)S(-1,-1,.125)S(1,-1,.125)S(-1,1,.125)S(1,1,.125)S(-2,0,.0625)S(2,0,.0625)S(0,2,.0625)S(0,-2,.0625)S(-2,-2,.03125)S(2,-2,.03125)S(-2,2,.03125)S(2,2,.03125)o=vec4(s/W,1.);}`, { tI: t(), uK: { value: 0 } }, { raw: 1 });
    this.up = new Pass(`in vec2 vUv;out vec4 o;uniform sampler2D tI;uniform float uS;void main(){vec2 p=1.2/vec2(textureSize(tI,0));vec3 s=texture(tI,vUv).rgb*4.;s+=(texture(tI,vUv+vec2(p.x,0)).rgb+texture(tI,vUv-vec2(p.x,0)).rgb+texture(tI,vUv+vec2(0,p.y)).rgb+texture(tI,vUv-vec2(0,p.y)).rgb)*2.;s+=texture(tI,vUv+p).rgb+texture(tI,vUv-p).rgb+texture(tI,vUv+vec2(p.x,-p.y)).rgb+texture(tI,vUv+vec2(-p.x,p.y)).rgb;o=vec4(s/16.*uS,1.);}`, { tI: t(), uS: { value: 1 } }, { raw: 1, blending: T3.AdditiveBlending, mat: { transparent: true } });
    this.up.mat.blending = T3.CustomBlending; this.up.mat.blendSrc = T3.OneFactor; this.up.mat.blendDst = T3.OneFactor;
    this.rays = new Pass(`in vec2 vUv;out vec4 o;uniform sampler2D tI,tDepth;uniform vec4 uSunPx;void main(){vec2 d=(uSunPx.xy-vUv)/28.*.85;vec2 u=vUv+d*ign(gl_FragCoord.xy);vec3 s=vec3(0);float w=1.;for(int i=0;i<28;i++){vec4 c=textureLod(tI,u,0.);float k=step(1.,textureLod(tDepth,u,0.).r)*c.a;s+=min(c.rgb,vec3(14.))*k*w;w*=.955;u+=d;}o=vec4(s/28.*uSunPx.w,1.);}`, { tI: t(), tDepth: t(), uSunPx: this.uc.uSunPx });
    this.uf = { tI: t(), tB: t(), tG: t(), uExp: { value: 1 }, uBloom: { value: .06 }, uSunPx: this.uc.uSunPx, uRain: { value: new V4() }, uDrop: { value: 0 }, uFade: { value: 1 }, uG: { value: 0 }, uAsp: { value: 1 }, uBoost: { value: 0 }, uCine: { value: 0 } };
    this.fin = new Pass(/* glsl */`in vec2 vUv;out vec4 o;uniform sampler2D tI,tB,tG;uniform float uExp,uBloom,uDrop,uFade,uG,uAsp,uBoost,uCine;uniform vec4 uRain,uSunPx;
     vec3 aces(vec3 v){v=mat3(.59719,.07600,.02840,.35458,.90834,.13383,.04823,.01566,.83777)*v;v=(v*(v+.0245786)-.000090537)/(v*(.983729*v+.4329510)+.238081);return sat(mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602)*v);}
     vec3 drops(vec2 uv,float t){vec2 s=vec2(uAsp,1.);vec3 r=vec3(0);for(int l=0;l<2;l++){float k=l==0?7.:15.;vec2 p=uv*s*k;float cx=floor(p.x);p.y+=t*(l==0?.55:.16)*(.6+.8*h11(cx+3.))+h11(cx)*9.;vec2 i=floor(p),f=fract(p)-.5;vec2 h=h22(i+float(l)*31.);if(h.x<uDrop*.75){vec2 q=f-(h-.5)*.5;q.x+=sin(p.y*3.+h.y*6.)*.05;float d=length(q*vec2(1.,.7));float m=smoothstep(.17*(.4+h.y*.6),.02,d);r.xy+=q*m*1.5/k;r.z+=m;}}return r;}
     void main(){vec2 u=vUv,c=u-.5;vec3 dr=uDrop>.01?drops(u,uTime):vec3(0);u-=dr.xy*1.6;float ca=(.0011+.004*uBoost)*dot(c,c)*4.;
      vec3 x=vec3(texture(tI,u+c*ca).r,texture(tI,u).g,texture(tI,u-c*ca).b);vec3 b=texture(tB,u).rgb;x=mix(x,b,uBloom+uDrop*.08+dr.z*.12);if(uG>.5)x+=texture(tG,u).rgb;
      // mercek yansıması
      if(uSunPx.z>.01){vec2 s=uSunPx.xy-.5;vec3 g=vec3(0);for(int i=0;i<5;i++){float k=-.35-.33*float(i);vec2 q=(vUv-.5-s*k)*vec2(uAsp,1.);float R=.018+.03*h11(float(i)+2.);float r=length(q);g+=mix(vec3(.3,.8,.6),vec3(1.,.45,.25),h11(float(i)))*smoothstep(R,R*.75,r)*(.4+.6*smoothstep(R*.4,R,r));}x+=g*uSunPx.z*.012/uExp;}
      // yağmur / kar çizgileri
      if(uRain.w>.01){vec2 p=(vUv-.5-uRain.xy)*vec2(uAsp,1.);float r=length(p)+.02,a=atan(p.y,p.x);float s=0.;for(int l=0;l<3;l++){float n=70.+60.*float(l);float id=floor(a*n/6.283*2.);float h=h11(id+float(l)*91.);float z=fract(-log(r)*(.35+.2*h)*(uRain.z>.5?1.8:1.)+uTime*(uRain.z>.5?.9:2.6)*(.7+h)+h*7.);float w=abs(fract(a*n/6.283*2.)-.5);float wd=uRain.z>.5?.30:.13;s+=smoothstep(wd,0.,w)*smoothstep(uRain.z>.5?.93:.72,1.,z)*step(.45,h)*smoothstep(.03,.25,r);}x+=s*uRain.w*(amb(vec3(0,1,0))*.5+.012/uExp);}
      x*=uExp;x=max(x,0.);x=aces(x*1.05);x=pow(x,vec3(1./2.2));
      float l=dot(x,vec3(.3,.59,.11));x=mix(vec3(l),x,1.02);x=mix(x,x*x*(3.-2.*x),.12);float vg=dot(c*vec2(1.,.9),c*vec2(1.,.9));x*=1.-vg*.36;x+=(h21(gl_FragCoord.xy+fract(uTime)*61.)-.5)*.018;
      o=vec4(x*uFade,1.);}`, this.uf);
    this.fx = new Pass(`in vec2 vUv;out vec4 o;uniform sampler2D tI;float L(vec3 c){return dot(c,vec3(.299,.587,.114));}void main(){vec2 p=1./vec2(textureSize(tI,0));vec3 m=texture(tI,vUv).rgb;float M=L(m),a=L(texture(tI,vUv+vec2(-1,-1)*p).rgb),b=L(texture(tI,vUv+vec2(1,-1)*p).rgb),c=L(texture(tI,vUv+vec2(-1,1)*p).rgb),d=L(texture(tI,vUv+p).rgb);
      float mn=min(M,min(min(a,b),min(c,d))),mx=max(M,max(max(a,b),max(c,d)));if(mx-mn<max(.03,mx*.10)){o=vec4(m,1.);return;}vec2 v=vec2(-((a+b)-(c+d)),(a+c)-(b+d));float r=max((a+b+c+d)*.03125,.0078);float k=1./(min(abs(v.x),abs(v.y))+r);v=clamp(v*k,-8.,8.)*p;
      vec3 A=.5*(texture(tI,vUv+v*(1./3.-.5)).rgb+texture(tI,vUv+v*(2./3.-.5)).rgb),B=A*.5+.25*(texture(tI,vUv-v*.5).rgb+texture(tI,vUv+v*.5).rgb);float l=L(B);o=vec4(l<mn||l>mx?A:B,1.);}`, { tI: t() }, { raw: 1 });
  },
  size(w, h, W, H, q) {
    [this.AO, this.AO2, this.W, this.Air, this.HDR, this.LDR, this.G, ...(this.B || [])].forEach(r => r && r.dispose());
    const d = new T3.DepthTexture(w, h, T3.FloatType); this.W = mkRT(w, h, { depthBuffer: true, depthTexture: d, samples: [0, 0, 2, 4][q], minFilter: T3.NearestFilter, magFilter: T3.NearestFilter });
    this.Air = mkRT(w, h, { depthBuffer: true, samples: [0, 2, 4, 4][q] }); this.HDR = mkRT(w, h); { const k = q > 1 ? 1 : 2, n = { minFilter: T3.NearestFilter, magFilter: T3.NearestFilter }; this.AO = mkRT(Math.max(8, w >> k), Math.max(8, h >> k), n); this.AO2 = mkRT(Math.max(8, w >> k), Math.max(8, h >> k), n); } this.LDR = new T3.WebGLRenderTarget(W, H, { depthBuffer: false }); this.G = mkRT(w >> 2, h >> 2); this.B = []; let a = w >> 1, b = h >> 1; for (let i = 0; i < 6 && b > 4; i++) { this.B.push(mkRT(Math.max(a, 2), Math.max(b, 2))); a >>= 1; b >>= 1; }
    G.uRes.value.set(w, h); const s = [.33, .38, .42, .5][q]; Clouds.size(Math.max(8, w * s | 0), Math.max(8, h * s | 0)); this.uf.uAsp.value = w / h;
  },
  run() {
    const u = this.uc; u.tW.value = this.W.texture; u.tDepth.value = this.W.depthTexture; u.tC.value = Clouds.H0.textures[0]; u.tD.value = Clouds.H0.textures[1]; u.tAir.value = this.Air.texture; this.aoP.draw(this.AO); this.aoB.u.tI.value = this.AO.texture; this.aoB.draw(this.AO2); u.tAO.value = this.AO2.texture; u.uExpC.value = Env.exp; this.comp.draw(this.HDR);
    const g = this.uc.uSunPx.value.w > .001; this.uf.uG.value = g ? 1 : 0; if (g) { this.rays.u.tI.value = this.HDR.texture; this.rays.u.tDepth.value = this.W.depthTexture; this.rays.draw(this.G); }
    let src = this.HDR.texture; this.B.forEach((b, i) => { this.down.u.tI.value = src; this.down.u.uK.value = i ? 0 : 1; this.down.draw(b); src = b.texture; });
    for (let i = this.B.length - 1; i > 0; i--) { this.up.u.tI.value = this.B[i].texture; this.up.u.uS.value = .9; const ac = R.autoClear; R.autoClear = false; this.up.draw(this.B[i - 1]); R.autoClear = ac; }
    const f = this.uf; f.tI.value = this.HDR.texture; f.tB.value = this.B[0].texture; f.tG.value = this.G.texture; this.fin.draw(this.LDR); this.fx.u.tI.value = this.LDR.texture; this.fx.draw(null);
  }
};
