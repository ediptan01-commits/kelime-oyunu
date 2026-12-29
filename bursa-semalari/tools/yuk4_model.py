# yükseklik tahmini: 3D-GloBFP + GHSL + taban alanı → bilinen binalarda mekânsal çapraz sınama
import numpy as np,shapely,math,pyarrow.parquet as pq,time
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from sklearn.ensemble import HistGradientBoostingRegressor as M
from sklearn.model_selection import GroupKFold
t=time.time(); KX=111320*math.cos(math.radians(40.2)); K=lambda g:shapely.transform(g,lambda a:(a-[29.06,40.20])*[KX,-111035.])
b=pq.read_table('d/bld.parquet',columns=['geometry','height','num_floors','class']).to_pandas(); g=shapely.make_valid(K(shapely.from_wkb(b.geometry))); H=np.load('d/yuk.npz')['H']
e=np.load('d/eksik.npz',allow_pickle=True); q=shapely.from_wkb(e['g']); G=np.r_[g,q]; H=np.r_[H,e['h']]; A=shapely.area(G); P=shapely.length(G); c=shapely.get_coordinates(shapely.centroid(G)); n0=len(g)
D=np.histogram2d(c[:,1],c[:,0],bins=400,range=[[-40000,40000]]*2,weights=np.minimum(A,900))[0]; D=gaussian_filter(D,1.6)/40000; f=np.clip(((c+40000)/200).astype(int),0,399); den=D[f[:,1],f[:,0]]
z=np.load('d/ghs.npz'); a=z['a'];T=z['T']; r=((40.2-c[:,1]/111035-T[5])/T[4]-.5); k=((29.06+c[:,0]/KX-T[2])/T[0]-.5)
from scipy.ndimage import map_coordinates; gh=map_coordinates(a,[r,k],order=1,mode='nearest')
fin=np.where(np.isfinite(H))[0]; tr=cKDTree(c[fin]); d,i=tr.query(c,k=9); nb=np.median(H[fin][i],1); p90=np.percentile(H[fin][i],80,axis=1)
X=np.stack([H,nb,p90,gh,np.log(A+1),P/np.sqrt(A+1),den],1)
y=np.r_[b.height.fillna(b.num_floors*3.1).values.astype(float),np.full(len(q),np.nan)]; m=np.isfinite(y)&(y>2.5)&(y<70)&(A>40); I=np.where(m)[0]; Y=np.log(y[I]); grp=(c[I]//1500)@np.array([1,1000])
def rep(n,p): er=abs(p-y[I]); print('%-22s ort hata %.1f m, ortanca %.1f m, kor %.2f, 1 kat icinde %%%d, 2 kat %%%d'%(n,er.mean(),np.median(er),np.corrcoef(p,y[I])[0,1],100*(er<3.2).mean(),100*(er<6.3).mean()))
print(len(I),'bilinen bina,',len(set(grp)),'bolge')
if __name__=='__main__':
    for nm,cols in dict(hepsi=range(7),globfp_ghs=[0,1,3],alan_yogunluk=[4,5,6]).items():
        cols=list(cols); p=np.zeros(len(I))
        for tr_,te in GroupKFold(8).split(I,groups=grp): mo=M(max_iter=120,learning_rate=.05,min_samples_leaf=25,l2_regularization=5,max_leaf_nodes=12).fit(X[I][tr_][:,cols],Y[tr_]); p[te]=np.exp(mo.predict(X[I][te][:,cols]))
        rep(nm,p)
    # oyundaki eski tahmin
    P4=[np.load(f'p/bq{i}.npz') for i in range(4)]
    rng=np.random.default_rng(7); u=rng.random(n0); aa=A[:n0]; de=den[:n0]
    fl=np.where(aa<60,1+u*1.2,np.where(aa<110,1.4+u*1.8+de*7,np.where(aa<200,1.9+u*2+de*10,2.4+u*2.4+de*12))); rep('oyundaki eski',(np.clip(np.round(fl),1,14)*3.1)[I])
    h1=np.where(np.isfinite(H[I]),H[I],nb[I]); rep('globfp ham',h1); rep('globfp x.77',h1*.77)
    print(round(time.time()-t),'sn')
