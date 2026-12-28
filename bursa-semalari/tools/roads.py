# Sürüş için yol ağı: kavşaklar korunur, 0.5 m adım, tek yön, köprü ve sokak adı
import pyarrow.parquet as pq, shapely, math, numpy as np, zlib, struct, sys, collections
LAT0,LON0=40.20,29.06; KX=111320*math.cos(math.radians(LAT0)); KY=111035.; Q=.5
r=pq.read_table('d/roads2.parquet').to_pandas()
K={'motorway':0,'trunk':1,'primary':2,'secondary':3,'tertiary':4,'residential':5,'living_street':5,'unclassified':5,'service':6,'unknown':6,'pedestrian':6}
r['k']=r['class'].map(K); r=r[r.k.notna()]
g=shapely.transform(shapely.from_wkb(r.geometry.values),lambda a:(a-[LON0,LAT0])*[KX,-KY])
use=collections.Counter(); con=[[c['connector_id'] for c in x] for x in r.connectors]
for c in con: use.update(set(c))
def oneway(a):
    f=b=False
    for x in (a if a is not None else []):
        if x.get('access_type')!='denied': continue
        w=x.get('when') or {}
        if w.get('mode') is not None and len(w['mode']) and 'motor_vehicle' not in w['mode'] and 'vehicle' not in w['mode'] and 'car' not in w['mode']: continue
        if w.get('during') or w.get('using') is not None and len(w['using']) or w.get('vehicle') is not None and len(w['vehicle']): continue
        if x.get('between') is not None: continue
        if w.get('heading')=='backward': b=True
        if w.get('heading')=='forward': f=True
    return 1 if b and not f else 2 if f and not b else 0
def flag(a,n):
    return any(n in (x['values'] if x['values'] is not None else []) and (x['between'] is None or x['between'][1]-x['between'][0]>.5) for x in (a if a is not None else []))
tol=[.5,.5,.5,.6,.7,.8,2.2]; T=[];names={'':0};box=39900
for i,(k,q,cs,ac,rf,nm) in enumerate(zip(r.k.astype(int),g,r.connectors,r.access_restrictions,r.road_flags,r.names)):
    if q.geom_type!='LineString': continue
    a=shapely.get_coordinates(q)
    if np.abs(a).max()>box: 
        q=shapely.clip_by_rect(q,-box,-box,box,box)
        if q.geom_type!='LineString' or q.is_empty: continue
        a=shapely.get_coordinates(q)
        cut=[]
    else:
        L=q.length; cut=sorted({round(float(c['at'])*L,3) for c in cs if use[c['connector_id']]>1 and 0<c['at']<1})
    if k==6 and shapely.length(q)<25 and sum(use[c['connector_id']]>1 for c in cs)<2: continue
    if k==6 and shapely.length(q)<14: 
        if sum(use[c['connector_id']]>1 for c in cs)<2: continue
    # bağlantı noktalarına en yakın köşelerde böl, her parçayı ayrı sadeleştir
    s=np.r_[0,np.cumsum(np.hypot(*np.diff(a,axis=0).T))]; ix=sorted({0,len(a)-1,*[int(np.argmin(abs(s-c))) for c in cut]})
    P=[]
    for u,v in zip(ix,ix[1:]):
        p=shapely.get_coordinates(shapely.simplify(shapely.LineString(a[u:v+1]),tol[k])) if v>u+1 else a[u:v+1]
        P+=list(p[:-1])
    P.append(a[-1]); p=np.round(np.array(P)/Q).astype(int); p=p[np.r_[True,np.any(np.diff(p,axis=0)!=0,axis=1)]]
    if len(p)<2: continue
    o=oneway(ac)
    if o==2: p=p[::-1]
    n=(nm or {}).get('primary') or ''
    T.append((k,p,(1 if o else 0)|(2 if flag(rf,'is_bridge') else 0)|(4 if flag(rf,'is_tunnel') else 0),n))
# ana bileşene bağlı olmayan servis yollarını at
par={}
def f(x):
    while par.setdefault(x,x)!=x: par[x]=par[par[x]]; x=par[x]
    return x
for k,p,_,_ in T:
    z=f(tuple(p[0]))
    for q in p[1:]: par[f(tuple(q))]=z; z=f(z)
C=collections.Counter(); [C.update({f(tuple(p[0])):len(p)}) for _,p,_,_ in T]; print('bilesen',C.most_common(5)); main={c for c,n in C.items() if n>400}
T=[t for t in T if t[0]<5 or f(tuple(t[1][0])) in main]
for t in T: names.setdefault(t[3],len(names))
T.sort(key=lambda t:(t[0],int((t[1][0][1]+80000)//2000)*200+int((t[1][0][0]+80000)//2000),t[1][0][0]))
def vi(v,out,sg=True):
    if sg: v=2*v if v>=0 else -2*v-1
    while v>127: out.append(v&127|128); v>>=7
    out.append(v)
A=bytearray();B=bytearray();cn=[0]*7;x=y=0
for k,p,fl,n in T:
    cn[k]+=1; vi(len(p)-2,A,0); A.append(fl); vi(names[n],A,0)
    for q in p: vi(int(q[0])-x,B); vi(int(q[1])-y,B); x,y=int(q[0]),int(q[1])
N='\n'.join(names).encode(); c=zlib.compressobj(9,zlib.DEFLATED,-15); raw=struct.pack('<10I',*cn,len(A),len(B),len(N))+bytes(A)+bytes(B)+N; z=c.compress(raw)+c.flush()
open('p/roads3.bin','wb').write(z); print(cn,'kose',sum(len(t[1]) for t in T),'ad',len(names),len(z)//1024,'KB','tekyon',sum(t[2]&1 for t in T),'kopru',sum(t[2]>>1&1 for t in T),'tunel',sum(t[2]>>2&1 for t in T))

import pickle; pickle.dump([(t[0],t[1]) for t in T],open('p/roads.pkl','wb'))
