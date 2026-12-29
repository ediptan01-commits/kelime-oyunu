import rasterio,numpy as np,math,time
from rasterio.windows import from_bounds
t=time.time(); u='/vsicurl/https://jrc-ghsl.s3.amazonaws.com/ghs-built-h-anbh/r2023a/4326/3asec/2018/GHS_BUILT_H_ANBH_E2018_GLOBE_R2023A_4326_3ss_V1_0.tif'
kx=111320*math.cos(math.radians(40.2)); W=40000
with rasterio.Env(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',GDAL_HTTP_TIMEOUT=40):
    with rasterio.open(u) as s:
        b=(29.06-W/kx,40.2-W/111035,29.06+W/kx,40.2+W/111035); w=from_bounds(*b,s.transform).round_offsets().round_lengths(); a=s.read(1,window=w).astype(float); T=s.window_transform(w); print(s.dtypes,s.nodata,s.scales,s.tags(),a.shape,round(time.time()-t))
np.savez('d/ghs.npz',a=a,T=np.array(T)[:6])
P=[np.load(f'p/bq{i}.npz') for i in range(4)];x,z,ww,d,h,bi,ind=[np.concatenate([p[k] for p in P]) for k in('x','z','w','d','h','i','ind')]
lon=29.06+x/kx; lat=40.2-z/111035; c=((lon-T.c)/T.a).astype(int).clip(0,a.shape[1]-1); r=((lat-T.f)/T.e).astype(int).clip(0,a.shape[0]-1); g=a[r,c]
print('hucre degeri',np.percentile(a[a>0],[5,50,95,99.9]))
for n,(X,Z,R) in dict(gunestepe=(-5050,-6100,900),carsi=(300,1700,600),nilufer=(-9500,300,1500),merkez=(0,1000,4000)).items():
    m=(abs(x-X)<R)&(abs(z-Z)<R)&(ind==0); print(n,m.sum(),'benim kat',np.percentile(h[m]/3.1,[10,50,90]).round(1),'uydu m',np.percentile(g[m],[10,50,90]).round(1),'korelasyon %.2f'%np.corrcoef(h[m],g[m])[0,1])
import pyarrow.parquet as pq
q=pq.read_table('d/bld.parquet',columns=['height','num_floors']).to_pandas(); H=q.height.fillna(q.num_floors*3.1).values[bi]; m=np.isfinite(H)&(H>2.5)&(H<90)
print('gercek bilinen',m.sum(),'gercek med',np.median(H[m]),'uydu med',np.median(g[m]),'kor %.2f'%np.corrcoef(H[m],g[m])[0,1],'oran',np.percentile(H[m]/np.maximum(g[m],1),[25,50,75]).round(2))
