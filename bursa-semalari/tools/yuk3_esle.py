# yükseklikleri Overture binalarına aktar, eksik binaları bul
import numpy as np,shapely,math,pyarrow.parquet as pq,time
t=time.time(); K=lambda g:shapely.transform(g,lambda a:(a-[29.06,40.20])*[111320*math.cos(math.radians(40.2)),-111035.])
z=np.load('d/globfp.npz',allow_pickle=True); q=shapely.make_valid(K(shapely.from_wkb(z['g']))); h=z['h']
b=pq.read_table('d/bld.parquet',columns=['geometry','height','num_floors','class']).to_pandas(); g=shapely.make_valid(K(shapely.from_wkb(b.geometry))); A=shapely.area(g); B=shapely.area(q)
T=shapely.STRtree(q); i,j=T.query(g,predicate='intersects'); ov=shapely.area(shapely.intersection(g[i],q[j])); W=np.bincount(i,ov,len(g)); H=np.bincount(i,ov*h[j],len(g))/np.maximum(W,1e-6); H[W<.25*A]=np.nan
print('eslesen %.3f'%np.isfinite(H).mean(),'medyan',np.nanmedian(H)); known=b.height.fillna(b.num_floors*3.1).values
m=np.isfinite(H)&np.isfinite(known)&(known>2.5)&(known<90); e=H[m]-known[m]; print('bilinenlerle',m.sum(),'kor %.2f'%np.corrcoef(H[m],known[m])[0,1],'ortanca hata %.1f'%np.median(e),'ort mutlak %.1f'%abs(e).mean(),'gercek/tahmin',np.percentile(known[m]/H[m],[25,50,75]).round(2))
for lo,hi in((2,7),(7,13),(13,19),(19,30),(30,90)):
    k=m&(known>=lo)&(known<hi); print(lo,hi,k.sum(),'tahmin medyan %.1f gercek medyan %.1f'%(np.median(H[k]),np.median(known[k])) if k.any() else '')
cov=np.bincount(j,ov,len(q)); mis=(cov<.1*B)&(B>30)&(B<20000); c=shapely.get_coordinates(shapely.centroid(q)); print('bende olmayan bina',mis.sum(),'toplam',len(q))
xy=shapely.get_coordinates(shapely.centroid(g))
for n,(X,Z,R) in dict(gunestepe=(-5050,-6100,900),carsi=(300,1700,600),nilufer=(-9500,300,1500),yildirim=(4500,1500,1500)).items():
    k=(abs(xy-[X,Z]).max(1)<R)&np.isfinite(H)&(A>60); print(n,k.sum(),'metre',np.percentile(H[k],[10,50,90,98]).round(1),'eksik bina',(mis&(abs(c-[X,Z]).max(1)<R)).sum())
np.savez('d/yuk.npz',H=H); np.savez('d/eksik.npz',g=shapely.to_wkb(q[mis]),h=h[mis]); print(round(time.time()-t),'sn')
