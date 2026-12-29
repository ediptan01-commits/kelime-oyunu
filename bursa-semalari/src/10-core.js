// ───────────────────────── Çekirdek: veri açma, ortak GLSL, atmosfer ─────────────────────────
const T3 = THREE, V2 = T3.Vector2, V3 = T3.Vector3, V4 = T3.Vector4;
const $ = s => document.querySelector(s);
const clamp = (x, a, b) => Math.min(b, Math.max(a, x)), lerp = (a, b, t) => a + (b - a) * t;
const sstep = (a, b, x) => { x = clamp((x - a) / (b - a), 0, 1); return x * x * (3 - 2 * x); };
const HALF = 40000, HOUT = 160000;            // iç/dış harita yarı genişliği (m); merkez 40.20K 29.06D
function rng(seed) { let s = seed >>> 0; return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }

const Data = {
  b64(id) { const el = document.getElementById('d-' + id), t = el.textContent.trim(); el.remove(); return t; },
  bytes(id) { const s = atob(this.b64(id)), n = s.length, a = new Uint8Array(n); for (let i = 0; i < n; i++) a[i] = s.charCodeAt(i); return a; },
  async inflate(id) { return new Uint8Array(await new Response(new Blob([this.bytes(id)]).stream().pipeThrough(new DecompressionStream('deflate-raw'))).arrayBuffer()); },
  async image(id) { const im = new Image(); im.src = 'data:image/webp;base64,' + this.b64(id); await im.decode(); return im; },
  // kestirim artıklarından yükseklik haritası
  height(raw, n, step) {
    const N = n * n, esc = new Uint16Array(raw.slice(N).buffer), q = new Int32Array(N), h = new Float32Array(N); let e = 0;
    for (let y = 0, i = 0; y < n; y++) for (let x = 0; x < n; x++, i++) {
      let z = raw[i]; if (z === 255) z = esc[e++];
      const r = z & 1 ? -(z + 1) >> 1 : z >> 1;
      q[i] = r + (x && y ? q[i - 1] + q[i - n] - q[i - n - 1] : x ? q[i - 1] : y ? q[i - n] : 0); h[i] = q[i] * step;
    }
    return h;
  }
};

// Bütün malzemelerin paylaştığı uniform nesneleri
const G = {
  uTime: { value: 0 }, uCam: { value: new V3() }, uFrame: { value: 0 }, uRes: { value: new V2(1, 1) },
  uF: { value: new V3() }, uR: { value: new V3() }, uU: { value: new V3() }, uNF: { value: new V2(1, 4e5) },
  uSunDir: { value: new V3(0, 1, 0) }, uMoonDir: { value: new V3(0, 1, 0) }, uSunE: { value: new V3(10, 10, 10) }, uMoonE: { value: new V3() },
  uKeyDir: { value: new V3(0, 1, 0) }, uKeyE: { value: new V3() }, uKeySun: { value: 1 }, uHaze: { value: 1.6 }, uNightSky: { value: new V3() },
  tT: { value: null }, tMS: { value: null }, tSky: { value: null }, tAmb: { value: null }, tAP: { value: null },
  tHI: { value: null }, tHO: { value: null }, tNr: { value: null }, tMk: { value: null }, tPh: { value: null }, tN2: { value: null },
  tTS: { value: null }, tSh: { value: null }, uShM: { value: new T3.Matrix4() }, uShOn: { value: 0 },
  tRd: { value: null }, uR0: { value: new V3() }, uR1: { value: new V3() }, uR2: { value: new V3() }, uHead: { value: new V4() }, uHeadD: { value: new V3(0, 0, -1) }, uCarS: { value: new V4() },
  uLamp: { value: 0 }, uLit: { value: 0 }, uSnow: { value: 0.55 }, uWet: { value: 0 }, uFlash: { value: new V4(0, 2000, 0, 0) }, uOver: { value: 0 },
  tN3: { value: null }, tD3: { value: null }, tWea: { value: null }, uCloud: { value: new V4(1300, 3300, .5, 1) }, uWind: { value: new V2() }, uCType: { value: 0 }, uMist: { value: 0 },
  uPlane: { value: new V4() }, uAirD: { value: 0 }
};

const COMMON = /* glsl */`
#ifdef FRAG
#define FC gl_FragCoord
#else
#define FC vec4(0.)
#define DXY(n) 0.
#endif
#define PI 3.14159265359
#ifndef DXY
#define DXY(n) (dot(dFdx(n),dFdx(n))+dot(dFdy(n),dFdy(n)))
#endif
#define sat(x) clamp(x,0.,1.)
uniform float uTime,uOver,uHaze,uKeySun,uShOn,uLamp,uLit,uSnow,uWet,uCType,uMist,uFrame;
uniform vec3 uCam,uF,uR,uU,uSunDir,uMoonDir,uSunE,uMoonE,uKeyDir,uKeyE,uNightSky,uR0,uR1,uR2,uHeadD;
uniform vec2 uRes,uNF,uWind; uniform vec4 uCloud,uFlash,uPlane,uHead,uCarS; uniform mat4 uShM;
uniform sampler2D tT,tMS,tSky,tAmb,tAP,tN2,tTS,tSh,tWea; uniform highp sampler2DArray tMk,tNr,tRd; uniform mediump sampler2DArray tPh;
uniform highp sampler2D tHI,tHO; uniform highp sampler3D tN3,tD3;
const float Rg=6360.,Rt=6460.;
float remap(float x,float a,float b,float c,float d){return c+(x-a)/(b-a)*(d-c);}
float h11(float p){p=fract(p*.1031);p*=p+33.33;p*=p+p;return fract(p);}
float h21(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec2 h22(vec2 p){vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));q+=dot(q,q.yzx+33.33);return fract((q.xx+q.yz)*q.zy);}
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float ign(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
vec3 curve(vec3 p){vec2 d=p.xz-uCam.xz;p.y-=dot(d,d)/12742000.;return p;}
// ── atmosfer (km)
vec2 tUV(float r,float mu){float H=sqrt(Rt*Rt-Rg*Rg),rho=sqrt(max(r*r-Rg*Rg,0.));float q=r*r*(mu*mu-1.)+Rt*Rt;
 float d=max(0.,-r*mu+sqrt(max(q,0.)));float a=Rt-r,b=rho+H;return vec2((d-a)/(b-a),rho/H);}
vec3 trLUT(float r,float mu){float m=-sqrt(max(0.,1.-Rg*Rg/(r*r)));return textureLod(tT,tUV(r,mu),0.).rgb*smoothstep(-.006,.006,mu-m);}
vec3 keyTr(float alt){return uKeySun>.5?trLUT(Rg+max(alt,1.)*.001,uKeyDir.y):vec3(1);}
void medium(float h,out vec3 sR,out float sM,out vec3 ext){sR=vec3(5.802,13.558,33.1)*1e-3*exp(-h/8.);sM=3.996e-3*uHaze*exp(-h/1.2);
 ext=sR+sM*1.11+vec3(.650,1.881,.085)*1e-3*max(0.,1.-abs(h-25.)/15.);}
float sph(vec3 o,vec3 d,float R){float b=dot(o,d),c=dot(o,o)-R*R,q=b*b-c;if(q<0.)return -1.;q=sqrt(q);return -b-q>0.?-b-q:(-b+q>0.?-b+q:-1.);}
float hg(float c,float g){float k=1.+g*g-2.*g*c;return (1.-g*g)/(4.*PI*k*sqrt(k));}
vec3 msLUT(float r,float mu){return textureLod(tMS,vec2(mu*.5+.5,(r-Rg)/(Rt-Rg)),0.).rgb;}
vec3 scatter(vec3 o,vec3 d,float tm,int N,out vec3 T){
 vec3 L=vec3(0);T=vec3(1);float cs=dot(d,uSunDir),cm=dot(d,uMoonDir);
 float pRs=3./(16.*PI)*(1.+cs*cs),pRm=3./(16.*PI)*(1.+cm*cm),pMs=mix(hg(cs,.8),hg(cs,.35),.35),pMm=hg(cm,.7);float t=0.;
 for(int i=0;i<N;i++){float a=(float(i)+1.)/float(N);float t1=tm*a*a,dt=t1-t,tt=t+dt*.5;t=t1;vec3 p=o+d*tt;float r=length(p);vec3 up=p/r;
  vec3 sR,e;float sM;medium(max(r-Rg,0.),sR,sM,e);vec3 Ts=exp(-e*dt);
  float ms=dot(up,uSunDir),mm=dot(up,uMoonDir);
  vec3 S=uSunE*(trLUT(r,ms)*(sR*pRs+sM*pMs)+msLUT(r,ms)*(sR+sM));
  S+=uMoonE*(trLUT(r,mm)*(sR*pRm+sM*pMm)+msLUT(r,mm)*(sR+sM));
  L+=T*S*(1.-Ts)/max(e,vec3(1e-7));T*=Ts;}
 return L;}
vec3 camK(){return vec3(0,Rg+max(uCam.y,5.)*.001,0);}
vec2 skyUV(vec3 d){float r=Rg+max(uCam.y,5.)*.001;float be=acos(sqrt(r*r-Rg*Rg)/r),zh=PI-be,vz=acos(clamp(d.y,-1.,1.));float v;
 if(vz<zh)v=.5*(1.-sqrt(max(0.,1.-vz/zh)));else v=.5+.5*sqrt(sat((vz-zh)/be));
 return vec2(atan(d.z,d.x)/(2.*PI),clamp(v,.004,.996));}
vec3 sky(vec3 d){return textureLod(tSky,skyUV(d),0.).rgb+uNightSky*(1.+2.5*exp(-max(d.y,0.)*5.));}
// ortam ışığı: 0 yukarı, 1 ufuk, 2 güneş tarafı ufuk, 3 zemin
vec3 amb0(vec3 n){vec3 u=texelFetch(tAmb,ivec2(0),0).rgb,h=texelFetch(tAmb,ivec2(1,0),0).rgb,s=texelFetch(tAmb,ivec2(2,0),0).rgb;
 vec2 k=normalize(uKeyDir.xz+1e-5);float f=.5+.5*dot(n.xz,k);vec3 a=mix(mix(h,s,f)*.5,u,n.y*.5+.5);a=mix(a,dot(a,vec3(.3,.5,.2))*vec3(.93,.97,1.06),uOver*.82);return a+uNightSky*1.3;}
vec3 amb(vec3 n){return amb0(n)*1.35+uKeyE*uKeySun*max(uKeyDir.y,0.)*vec3(.021,.019,.016)*(1.15-.55*n.y)*(1.-.6*uOver);}
float snowLine(){return mix(2900.,900.,uSnow)-1700.*smoothstep(.80,.94,uSnow);}
vec4 aerial(vec2 uv,float dist){float w=sqrt(sat(dist/90000.))*32.-.5;float a=clamp(floor(w),0.,31.),b=min(a+1.,31.),f=sat(w-a);
 vec2 q=vec2(clamp(uv.x,.5/32.,31.5/32.),uv.y);vec4 A=textureLod(tAP,vec2((a+q.x)/32.,q.y),0.),B=textureLod(tAP,vec2((b+q.x)/32.,q.y),0.);
 vec4 r=mix(A,B,f);r.rgb=mix(r.rgb,(dot(r.rgb,vec3(.3,.55,.15))*vec3(.80,.90,1.08)+.0*r.rgb)*.42,uOver);if(w<0.)r=mix(vec4(0,0,0,1),r,sat((w+.5)*2.));return r;}
vec3 rayDir(vec2 uv){vec2 n=uv*2.-1.;return normalize(uF+uR*n.x+uU*n.y);}
// ── arazi
float bil(highp sampler2D t,vec2 u){vec2 i=floor(u),f=u-i;ivec2 m=textureSize(t,0)-1,a=clamp(ivec2(i),ivec2(0),m),b=min(a+1,m);
 return mix(mix(texelFetch(t,a,0).r,texelFetch(t,ivec2(b.x,a.y),0).r,f.x),mix(texelFetch(t,ivec2(a.x,b.y),0).r,texelFetch(t,b,0).r,f.x),f.y);}
float heightAt(vec2 p){float e=max(abs(p.x),abs(p.y));float a=0.,b=0.,k=smoothstep(37000.,39900.,e);
 if(k<1.)a=bil(tHI,(p/80000.+.5)*2048.-.5);if(k>0.)b=bil(tHO,(p/320000.+.5)*512.-.5);return mix(a,b,k);}
// yol pencereleri: 0 ve 1 yakın (R: kenara işaretli uzaklık), 2 ve 3 uzak (R: asfalt oranı); G ışık, B sıcaklık, A çizgi
// fotoğraf dokuları (Poly Haven, CC0): RGB ortalamaya oran, A yükseklik. 0 asfalt 1 kilit taşı 2 çim 3 toprak 4 yaprak 5 sıva 6 kiremit 7 kabuk 8 kaya 9 tuğla 10 beton 11 oluklu sac; +12: normal xy, pürüzlülük, girinti gölgesi
vec4 ph(vec2 q,float l){vec4 t=texture(tPh,vec3(q,l));t.rgb*=t.rgb*4.;return t;}
vec4 pm(vec2 q,float l){vec4 t=texture(tPh,vec3(q,l+12.));t.xy=t.xy*2.-1.004;return t;}
float rdD(float r){float w=(r-.5)*1.684211;return 1.5*w/max(1.-abs(w),.02);}float rdC(float r,float f){return smoothstep(-f,f,rdD(r));}
vec4 roads(vec2 p){vec4 r=texture(tRd,vec3(p/80000.+.5,3.));vec2 a=(p-uR2.xy)/uR2.z;r=mix(texture(tRd,vec3(a*.5+.5,2.)),r,smoothstep(.85,.98,max(abs(a.x),abs(a.y))));
 a=(p-uR1.xy)/uR1.z;vec4 q=texture(tRd,vec3(a*.5+.5,1.));q.r=rdC(q.r,.6);r=mix(q,r,smoothstep(.85,.98,max(abs(a.x),abs(a.y))));
 a=(p-uR0.xy)/uR0.z;q=texture(tRd,vec3(a*.5+.5,0.));q.r=rdC(q.r,.1);return mix(q,r,smoothstep(.85,.98,max(abs(a.x),abs(a.y))));}
// oyuncunun farları
vec3 headL(vec3 P,vec3 n){if(uHead.w<.01)return vec3(0);vec3 d=P-uHead.xyz;float l=length(d);if(l>150.)return vec3(0);d/=max(l,.01);vec3 r=normalize(cross(uHeadD,vec3(0,1,0)));float f=dot(d,uHeadD);if(f<.2)return vec3(0);
 float x=dot(d,r)/f,y=(d.y-uHeadD.y)/f;float b=exp(-x*x*7.)*smoothstep(.035+.05*sat(x),-.03,y)*exp(-y*y*9.)+.05*exp(-(x*x+y*y)*5.);return vec3(1.,.91,.74)*uHead.w*b*(.25+.75*max(dot(n,-d),0.))*42./(14.+l*l*.16)*smoothstep(150.,60.,l);}
float cityGlow(vec2 p,float l){vec2 u=p/80000.+.5;float e=max(abs(p.x),abs(p.y));float g=textureLod(tRd,vec3(u,3.),l).g*(1.-smoothstep(37000.,40000.,e));
 return g+textureLod(tMk,vec3(p/320000.+.5,1.),max(l-2.,0.)).b*.30*smoothstep(36000.,40000.,e);}
// ── PBR: Cook-Torrance, GGX dağılımı, Smith görünürlüğü, Schlick Fresnel; V kameraya, L ışığa
vec3 ggx(vec3 n,vec3 V,vec3 L,float a2,vec3 F0){vec3 h=normalize(V+L);float nh=sat(dot(n,h)),nv=abs(dot(n,V))+1e-3,nl=sat(dot(n,L)),lh=sat(dot(L,h)),d=nh*nh*(a2-1.)+1.,f=1.-lh;f*=f*f*f*f;
 return (F0+(1.-F0)*f)*(a2/(PI*d*d))*(.5/max(nl*sqrt(nv*nv*(1.-a2)+a2)+nv*sqrt(nl*nl*(1.-a2)+a2),1e-4));}
// ortam yansımasının ön toplanmış BRDF payı (Karis yaklaşımı)
vec3 envF(vec3 F0,float ro,float nv){vec4 r=ro*vec4(-1.,-.0275,-.572,.022)+vec4(1.,.0425,1.04,-.04);float a=min(r.x*r.x,exp2(-9.28*nv))*r.x+r.y;return F0*(-1.04*a+r.z)+(1.04*a+r.w);}
// pürüzlülüğe göre bulanıklaşan çevre: parlakta gökyüzü, matta ortam ışığı; hz: ufku kapatan şehir
vec3 envL(vec3 r,float ro,float hz){vec3 b=amb(r);if(ro>.62)return b;vec3 g=amb(vec3(r.x,-.6,r.z))*.8,s=sky(normalize(vec3(r.x,abs(r.y)+.012,r.z)));s=mix(g,s,smoothstep(-.03,.03+.30*hz,r.y));return mix(s,b,smoothstep(.12,.62,ro));}
// normaldeki piksel altı kıpırtıyı pürüzlülüğe katar: titreyen parlama olmaz
float ro2(float ro,vec3 n){float a=max(ro*ro,.0016);return min(1.,a*a+min(.5*DXY(n),.16));}
float spO(float nv,float ao,float ro){return sat(pow(nv+ao,exp2(-16.*ro-1.))-1.+ao);}
const vec3 SOD=vec3(1.,.50,.16),LED=vec3(1.,.80,.56);
// ── bulut
float cAlt(vec3 p){vec2 d=p.xz-uCam.xz;return p.y+dot(d,d)/12742000.;}
float cloudCheap(vec3 p,float h){if(h<=0.||h>=1.)return 0.;vec2 w=textureLod(tWea,(p.xz+uWind)/41000.,0.).rg;
 float cov=sat(uCloud.z*mix(.62,1.1,uCType)+.10+(w.r-.5)*mix(.95,.35,uCType));
 float top=mix(.35+.65*w.g,1.,uCType*.6);float gr=smoothstep(0.,.07,h)*(1.-smoothstep(top*.55,top,h));gr=mix(gr,smoothstep(0.,.15,h)*(1.-smoothstep(.55+.4*w.g,1.,h)),uCType);
 vec4 n=textureLod(tN3,(p+vec3(uWind.x,0.,uWind.y)*1.15)/vec3(5200.,4000.,5200.),0.);float f=n.g*.625+n.b*.25+n.a*.125;
 float b=sat(remap(n.r,f-1.,1.,0.,1.));return sat(remap(b*gr,1.-cov,1.,0.,1.))*cov;}
float cloudShadow(vec3 p){float H=uCloud.y-uCloud.x;float ly=max(uKeyDir.y,.10);float s=0.;
 for(int i=0;i<2;i++){float h=.22+.3*float(i);float y=uCloud.x+H*h;if(y<p.y)continue;vec3 q=p+uKeyDir*((y-p.y)/ly);s+=cloudCheap(q,h);}
 return mix(1.,exp(-s*3.4*uCloud.w),.80);}
float nearShadow(vec3 p,vec3 n){if(uShOn<.5)return 1.;vec4 q=uShM*vec4(p+n*.55,1.);vec3 s=q.xyz*.5+.5;float e=max(abs(q.x),abs(q.y));if(e>.98||s.z>1.)return 1.;
 vec2 S=vec2(textureSize(tSh,0)),t=s.xy*S-.5,i=floor(t),f=t-i;float z=s.z-.00034,a=0.;for(int y=-1;y<=2;y++)for(int x=-1;x<=2;x++){vec2 o=vec2(x,y),w=1.-abs(o-f)*.5;a+=step(z,texelFetch(tSh,ivec2(i+o),0).r)*max(w.x,0.)*max(w.y,0.);}return mix(a*.25,1.,smoothstep(.86,.98,e));}
float terrShadow(vec3 p){float e=max(abs(p.x),abs(p.z));return mix(textureLod(tTS,p.xz/80000.+.5,0.).r,1.,smoothstep(37000.,40000.,e));}
vec3 flashL(vec3 p){vec3 d=uFlash.xyz-p;return vec3(.65,.75,1.)*uFlash.w*exp(-length(d)/5200.);}
`;

const FSV = 'out vec2 vUv;void main(){vUv=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}';
const fsGeo = new T3.BufferGeometry(); fsGeo.setAttribute('position', new T3.Float32BufferAttribute([-1, -1, 0, 3, -1, 0, -1, 3, 0], 3));
const fsCam = new T3.OrthographicCamera(-1, 1, 1, -1, 0, 1);
let R;                                         // renderer
class Pass {
  constructor(frag, u = {}, o = {}) {
    this.u = u;
    this.mat = new T3.ShaderMaterial({ glslVersion: T3.GLSL3, vertexShader: o.vert || FSV, fragmentShader: (o.raw ? '' : '#define FRAG\n' + COMMON) + frag, uniforms: { ...G, ...u }, depthTest: false, depthWrite: false, blending: o.blending ?? T3.NoBlending, ...(o.mat || {}) });
    this.mesh = new T3.Mesh(fsGeo, this.mat); this.mesh.frustumCulled = false; this.scene = new T3.Scene(); this.scene.add(this.mesh); Pass.all.push(this);
  }
  draw(rt = null, layer = 0) { R.setRenderTarget(rt, layer); R.render(this.scene, fsCam); }
}
Pass.all = [];
const mkRT = (w, h, o = {}) => new T3.WebGLRenderTarget(w, h, { type: T3.HalfFloatType, format: T3.RGBAFormat, minFilter: T3.LinearFilter, magFilter: T3.LinearFilter, depthBuffer: false, generateMipmaps: false, ...o });
const wmat = (vs, fs, o = {}) => new T3.ShaderMaterial({ glslVersion: T3.GLSL3, vertexShader: COMMON + vs, fragmentShader: '#define FRAG\n' + COMMON + fs, ...o, uniforms: { ...G, ...(o.uniforms || {}) } });

// ── Atmosfer tabloları
const Atmos = {
  init() {
    this.T = mkRT(256, 64); this.MS = mkRT(32, 32); this.Sky = mkRT(256, 128, { wrapS: T3.RepeatWrapping }); this.Amb = mkRT(4, 1, { minFilter: T3.NearestFilter, magFilter: T3.NearestFilter }); this.AP = mkRT(1024, 32);
    this.pT = new Pass(`in vec2 vUv;out vec4 o;void main(){float H=sqrt(Rt*Rt-Rg*Rg),rho=H*vUv.y,r=sqrt(rho*rho+Rg*Rg);float a=Rt-r,b=rho+H,d=a+vUv.x*(b-a);
      float mu=d==0.?1.:clamp((H*H-rho*rho-d*d)/(2.*r*d),-1.,1.);vec3 S=vec3(0);const int N=40;for(int i=0;i<N;i++){float t=d*(float(i)+.5)/float(N);float h=sqrt(r*r+t*t+2.*r*mu*t)-Rg;vec3 sR,e;float sM;medium(max(h,0.),sR,sM,e);S+=e*d/float(N);}o=vec4(exp(-S),1.);}`);
    this.pMS = new Pass(`in vec2 vUv;out vec4 o;void main(){float mu=vUv.x*2.-1.,r=Rg+.02+vUv.y*(Rt-Rg-.04);vec3 sd=vec3(sqrt(1.-mu*mu),mu,0),L=vec3(0),F=vec3(0);vec3 p0=vec3(0,r,0);
      for(int i=0;i<48;i++){float a=(float(i)+.5)/48.,ph=float(i)*2.39996,c=1.-2.*a,s=sqrt(1.-c*c);vec3 d=vec3(s*cos(ph),c,s*sin(ph));float g=sph(p0,d,Rg),tm=g>0.?g:sph(p0,d,Rt);vec3 T=vec3(1);const int N=16;float dt=tm/float(N);
       for(int j=0;j<N;j++){vec3 p=p0+d*(float(j)+.5)*dt;float q=length(p);vec3 sR,e;float sM;medium(q-Rg,sR,sM,e);vec3 Ts=exp(-e*dt),S=sR+sM;vec3 I=T*(1.-Ts)/max(e,vec3(1e-7));L+=I*S*trLUT(q,dot(p/q,sd))/(4.*PI);F+=I*S;T*=Ts;}
       if(g>0.){vec3 p=normalize(p0+d*g);float n=max(dot(p,sd),0.);L+=T*trLUT(Rg+.01,dot(p,sd))*n*.12/PI;}}
      L/=48.;F/=48.;o=vec4(L/(1.-min(F,vec3(.95))),1.);}`);
    this.pSky = new Pass(`in vec2 vUv;out vec4 o;void main(){float az=vUv.x*2.*PI;vec3 p=camK();float r=p.y,be=acos(sqrt(r*r-Rg*Rg)/r),zh=PI-be,vz;
      if(vUv.y<.5){float c=1.-2.*vUv.y;vz=zh*(1.-c*c);}else{float c=2.*vUv.y-1.;vz=zh+be*c*c;}
      vec3 d=vec3(sin(vz)*cos(az),cos(vz),sin(vz)*sin(az)),T;float g=sph(p,d,Rg),t=g>0.?g:sph(p,d,Rt);o=vec4(scatter(p,d,t,28,T),1.);
      if(g>0.)o.rgb+=T*.05/PI*(uKeyE*keyTr(10.)*max(uKeyDir.y,0.));}`);
    this.pAmb = new Pass(`in vec2 vUv;out vec4 o;vec3 S(vec3 d){return textureLod(tSky,skyUV(d),0.).rgb;}void main(){int k=int(gl_FragCoord.x);vec3 s=vec3(0);
      if(k==0){for(int i=0;i<48;i++){float a=(float(i)+.5)/48.,ph=float(i)*2.39996,q=sqrt(a);s+=S(vec3(q*cos(ph),sqrt(1.-a),q*sin(ph)));}s/=48.;}
      else if(k<3){float az=atan(uKeyDir.z,uKeyDir.x);for(int i=0;i<24;i++){float a=k==1?float(i)/24.*2.*PI:az+(float(i)/23.-.5)*1.6;float e=.04+.35*h11(float(i)+.5);s+=S(vec3(cos(e)*cos(a),sin(e),cos(e)*sin(a)));}s/=24.;}
      else s=texelFetch(tSky,ivec2(0),0).rgb*.1;o=vec4(s,1.);}`);
    this.pAP = new Pass(`in vec2 vUv;out vec4 o;void main(){float s=floor(gl_FragCoord.x/32.);vec2 uv=vec2((mod(gl_FragCoord.x,32.))/32.,vUv.y);vec3 d=rayDir(uv);float w=(s+1.)/32.,D=w*w*90.;vec3 T;vec3 p=camK();
      float g=sph(p,d,Rg-.4);if(g>0.)D=min(D,g+20.);vec3 L=scatter(p,d,D,6+int(s*.5),T);o=vec4(L,dot(T,vec3(.3333)));}`);
    G.tT.value = this.T.texture; G.tMS.value = this.MS.texture; G.tSky.value = this.Sky.texture; G.tAmb.value = this.Amb.texture; G.tAP.value = this.AP.texture;
  },
  hz: -1,
  update() {
    if (Math.abs(this.hz - G.uHaze.value) > .03) { this.hz = G.uHaze.value; this.pT.draw(this.T); this.pMS.draw(this.MS); }
    this.pSky.draw(this.Sky); this.pAmb.draw(this.Amb); this.pAP.draw(this.AP);
  }
};
