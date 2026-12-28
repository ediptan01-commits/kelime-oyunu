import pyarrow.parquet as pq, shapely, math, numpy as np, zlib, json, struct
LAT0,LON0=40.20,29.06; KX=111320*math.cos(math.radians(LAT0)); KY=111035.
def sv(n,b): open('p/'+n,'wb').write(b); print(n,len(b)//1024,'KB')
def defl(b): c=zlib.compressobj(9,zlib.DEFLATED,-15); return c.compress(b)+c.flush()
P=lambda g:shapely.transform(shapely.from_wkb(g),lambda a:(a-[LON0,LAT0])*[KX,-KY])
# --- buildings
b=pq.read_table('d/bld.parquet').to_pandas(); g=P(b.geometry); b['nm']=b.names.map(lambda x:(x or {}).get('primary') or '')
a=shapely.area(g); r=shapely.oriented_envelope(g)
C=[]; 
co=shapely.get_coordinates(shapely.get_exterior_ring(r)); n=shapely.get_num_coordinates(shapely.get_exterior_ring(r)); off=np.r_[0,np.cumsum(n)]
p0,p1,p2=co[off[:-1]],co[off[:-1]+1],co[off[:-1]+2]; cx=(p0+p2)/2
e1=p1-p0; e2=p2-p1; w=np.hypot(*e1.T); d=np.hypot(*e2.T); ang=np.arctan2(e1[:,1],e1[:,0])
sw=w<d; w2=np.where(sw,d,w); d2=np.where(sw,w,d); ang=np.where(sw,np.arctan2(e2[:,1],e2[:,0]),ang)%math.pi
fill=np.clip(a/np.maximum(w2*d2,1),.35,1); s=np.sqrt(fill); w2=w2*s; d2=d2*s
mos=(b['class']=='mosque').values
x,z=cx.T; ok=(np.abs(x)<39990)&(np.abs(z)<39990)&(a>28)
# local density -> storeys
from scipy.ndimage import gaussian_filter
D=np.histogram2d(z,x,bins=400,range=[[-40000,40000]]*2,weights=np.minimum(a,900))[0]; D=gaussian_filter(D,1.6)/40000
iz=np.clip(((z+40000)/200).astype(int),0,399); ix=np.clip(((x+40000)/200).astype(int),0,399); den=D[iz,ix]
rng=np.random.default_rng(7); u=rng.random(len(a))
cls=b['class'].fillna('').values.astype(str)
fl=np.where(a<90,1+u*1.8,np.where(a<170,1.6+u*2+den*7,2+u*2.5+den*10)); fl=np.where((a>170)&(a<900)&(den>.12)&(u>.93),fl+4,fl)
old=(np.hypot(x-300,z-1700)<1300); fl=np.where(old,np.minimum(fl,4.4),fl)
h=np.clip(np.round(fl),1,14)*3.1
ind=(a>1400)|np.isin(cls,['industrial','warehouse','greenhouse','retail']); h=np.where(ind,8+u*5,h)
h=np.where(np.isin(cls,['apartments']),np.maximum(h,5*3.1+np.round(u*4)*3.1),h); h=np.where(np.isin(cls,['house','detached']),np.minimum(h,7),h)
h=np.where(np.isin(cls,['roof','shelter','shed']),4,h)
h=np.where(b.num_floors.notna(),b.num_floors.fillna(0)*3.1,h); h=np.where(b.height.notna(),b.height.fillna(0),h)
tall=np.where((b.height.fillna(0)>=100)&(a<1500))[0]; print('chimneys',[(round(x[i]),round(z[i]),float(h[i]),round(a[i])) for i in tall])
skip=np.zeros(len(a),bool); skip[tall]=True
sp=[(160,1785,45),(1265,2064,14),(-206,1378,8),(-4296,-1189,140)]
for q in sp: skip|=np.hypot(x-q[0],z-q[1])<q[2]
ok&=~skip
# mosques separate
M=np.where(ok&mos)[0]; mm=np.stack([x[M],z[M],np.clip(np.sqrt(a[M]),9,60),ang[M]],1).astype('<f4'); print('mosques',len(M)); sv('mosque.bin',defl(mm.tobytes()))
I=np.where(ok&~mos)[0]; print('buildings',len(I))
N=256; cs=80000/N; gx=((x[I]+40000)/cs); gz=((z[I]+40000)/cs); cell=gz.astype(int)*N+gx.astype(int)
o=np.lexsort((gx%1,cell)); I=I[o]; gx=gx[o]; gz=gz[o]; cell=cell[o]
cnt=np.bincount(cell,minlength=N*N).astype('<u2')
sz=lambda v:np.clip(np.round(np.sqrt(np.maximum(v,1))*16),0,255).astype('u1')
cols=[(gx%1*256).astype('u1'),(gz%1*256).astype('u1'),sz(w2[I]),sz(d2[I]),(ang[I]/math.pi*128).astype(int).clip(0,127).astype('u1')|(ind[I].astype('u1')<<7),np.clip(np.round(h[I]/.75),1,255).astype('u1')]
sv('bld.bin',defl(cnt.tobytes()+b''.join(c.tobytes() for c in cols)))
# --- roads
r=pq.read_table('d/roads.parquet').to_pandas(); g=P(r.geometry)
K={'motorway':0,'trunk':1,'primary':2,'secondary':3,'tertiary':4,'residential':5,'living_street':5,'unclassified':6,'service':6,'unknown':6,'pedestrian':5}
k=r['class'].map(K); keep=k.notna()&(shapely.length(g)>25); g=np.array(g)[keep.values]; k=k[keep].astype(int).values
tol=np.array([3,3,3,4,6,7,10.])[k]; g=shapely.simplify(g,tol)
g=shapely.clip_by_rect(g,-39990,-39990,39990,39990)
L=[];KK=[]
for q,c in zip(g,k):
    for l in ([q] if q.geom_type=='LineString' else getattr(q,'geoms',[])):
        if l.geom_type=='LineString' and len(l.coords)>1: L.append(np.round(shapely.get_coordinates(l)/2.5).astype(int)); KK.append(c)
key=[((l[0][1]+16000)//1000)*64+((l[0][0]+16000)//1000) for l in L]; o=sorted(range(len(L)),key=lambda i:(KK[i],key[i],L[i][0][0]))
def vi(v,out):
    v=2*v if v>=0 else -2*v-1
    while v>127: out.append(v&127|128); v>>=7
    out.append(v)
A=bytearray();B=bytearray();cntk=[0]*7; px=py=0
for i in o:
    l=L[i]; cntk[KK[i]]+=1; vi(len(l)-2,A)
    for q in l: vi(int(q[0]-px),B); vi(int(q[1]-py),B); px,py=int(q[0]),int(q[1])
print(cntk,sum(map(len,L))); sv('roads.bin',defl(struct.pack('<9I',*cntk,len(A),len(B))+bytes(A)+bytes(B)))
# --- aerialways
i=pq.read_table('d/infra.parquet').to_pandas(); g=P(i.geometry); aw=[]
for q,c,s in zip(g,i['class'],i.subtype):
    if s=='aerialway' and q.geom_type=='LineString': aw.append([c]+[round(float(v)) for v in shapely.get_coordinates(q).ravel()])
py=[[round(q.x),round(q.y)] for q,c in zip(g,i['class']) if c=='pylon']
json.dump(dict(lines=aw,pylons=py),open('p/aerial.json','w'),separators=(',',':')); print(aw[:3],len(aw))
