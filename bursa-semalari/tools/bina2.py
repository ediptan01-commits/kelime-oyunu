import sys
import pyarrow.parquet as pq, shapely, math, numpy as np, zlib, json, struct
LAT0,LON0=40.20,29.06; KX=111320*math.cos(math.radians(LAT0)); KY=111035.
def sv(n,b): open('p/'+n,'wb').write(b); print(n,len(b)//1024,'KB')
def defl(b): c=zlib.compressobj(9,zlib.DEFLATED,-15); return c.compress(b)+c.flush()
P=lambda g:shapely.transform(shapely.from_wkb(g),lambda a:(a-[LON0,LAT0])*[KX,-KY])
# 2. adım: kat sayısı tahmini, yola taşan parçaları kırp (python bina2.py parça toplam)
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
fl=np.where(a<60,1+u*1.2,np.where(a<110,1.4+u*1.8+den*7,np.where(a<200,1.9+u*2+den*10,2.4+u*2.4+den*12))); fl=np.where((a>170)&(a<900)&(den>.12)&(u>.93),fl+4,fl)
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

import pickle
RL=pickle.load(open('p/roads.pkl','rb')); HWR=[7.0,6.2,5.2,4.4,3.8,3.1,2.3]
seg=[];sk=[]
for k,p in RL:
    if k==6: continue
    q=p*.5
    for u,v in zip(q,q[1:]): seg.append((u,v)); sk.append(HWR[k]+(1.9 if k<6 else .4))
S=shapely.linestrings(np.array(seg)); BU=shapely.buffer(S,np.array(sk),quad_segs=2); tree=shapely.STRtree(BU)
def rects(x,z,w,d,an):
    c,s_=np.cos(an),np.sin(an); u=np.stack([c,s_],-1)*w[...,None]/2; v=np.stack([-s_,c],-1)*d[...,None]/2; o=np.stack([x,z],-1); return shapely.polygons(np.stack([o-u-v,o+u-v,o+u+v,o-u+v],1))
def clear(ids,x,z,w,d,an):
    P=rects(x[ids],z[ids],w[ids],d[ids],an[ids]); a_,b_=tree.query(P,predicate='intersects'); from collections import defaultdict; H=defaultdict(list)
    for q,t in zip(a_,b_): H[q].append(t)
    drop=mv=0; bad=[]
    for q,t in H.items():
        i_=ids[q]; U=shapely.union_all(BU[t]); D=shapely.difference(P[q],U); 
        if D.geom_type!='Polygon' and not D.is_empty: D=max(D.geoms,key=lambda e:e.area)
        A0=P[q].area
        if D.is_empty or D.area<30 or D.area<.12*A0: bad.append(i_); drop+=1; continue
        an0=an[i_]; c,s_=math.cos(an0),math.sin(an0); co=shapely.get_coordinates(D); lu=co[:,0]*c+co[:,1]*s_; lv=-co[:,0]*s_+co[:,1]*c
        bu=[lu.min(),lu.max()]; bv=[lv.min(),lv.max()]; ok_=False
        ctr=shapely.point_on_surface(D); cu=ctr.x*c+ctr.y*s_; cv=-ctr.x*s_+ctr.y*c
        for it in range(26):
            mu,mvv=(bu[0]+bu[1])/2,(bv[0]+bv[1])/2; ww,dd=bu[1]-bu[0],bv[1]-bv[0]
            if ww<4 or dd<4: break
            R_=rects(np.array([mu*c-mvv*s_]),np.array([mu*s_+mvv*c]),np.array([ww]),np.array([dd]),np.array([an0]))[0]; ov=shapely.intersection(R_,U)
            if ov.area<.6: ok_=True; break
            # en çok örtüşen kenarı içeri çek
            best=None
            for e in range(4):
                b2=[bu[:],bv[:]]; A_=b2[e//2]; st=max(.5,(A_[1]-A_[0])*.08); 
                if e%2: A_[1]-=st
                else: A_[0]+=st
                ww2,dd2=b2[0][1]-b2[0][0],b2[1][1]-b2[1][0]; m1,m2=(b2[0][0]+b2[0][1])/2,(b2[1][0]+b2[1][1])/2
                R2=rects(np.array([m1*c-m2*s_]),np.array([m1*s_+m2*c]),np.array([ww2]),np.array([dd2]),np.array([an0]))[0]; o2=shapely.intersection(R2,U).area; sc=(ov.area-o2)/max(R_.area-R2.area,.01)
                if best is None or sc>best[0]: best=(sc,b2)
            bu,bv=best[1]
        if not ok_: bad.append(i_); drop+=1; continue
        x[i_]=mu*c-mvv*s_; z[i_]=mu*s_+mvv*c; w[i_]=ww; d[i_]=dd; mv+=1
    print('degisen',mv,'silinen',drop); return np.array(bad,int)
x=x.copy();z=z.copy();w2=np.array(w2);d2=np.array(d2)
import time;t0=time.time()

R=np.concatenate([np.load(f'p/r{i}.npy') for i in range(4)]); bi=R[:,0].astype(int); R=R[ok[bi]&~mos[bi]]; bi=R[:,0].astype(int)
part,np_=int(sys.argv[1]),int(sys.argv[2]); x,z,w2,d2,ang=[R[:,k].copy() for k in range(1,6)]
ids=np.arange(len(R))[part::np_]; bad=clear(ids,x,z,w2,d2,ang); g_=np.setdiff1d(ids,bad)
np.savez(f'p/bq{part}.npz',i=bi[g_],x=x[g_],z=z[g_],w=w2[g_],d=d2[g_],a=ang[g_],h=h[bi[g_]],ind=ind[bi[g_]],ap=np.isin(cls,['apartments'])[bi[g_]]); print(part,len(g_),round(time.time()-t0))
if part==0:
    k=(np.hypot(b_x:=x[g_],z[g_]-1800)<3000); print('merkez kat ort',(h[bi[g_]][k]/3.1).mean(),np.percentile(h[bi[g_]][k]/3.1,[10,50,90]))
