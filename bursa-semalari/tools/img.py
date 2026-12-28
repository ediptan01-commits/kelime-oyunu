import rasterio,numpy as np,time,math
from rasterio.merge import merge
from rasterio.windows import from_bounds
from rasterio.vrt import WarpedVRT
from rasterio.enums import Resampling
from concurrent.futures import ThreadPoolExecutor as T
import os
os.environ.update(GDAL_DISABLE_READDIR_ON_OPEN='EMPTY_DIR',AWS_NO_SIGN_REQUEST='YES',GDAL_HTTP_MAX_RETRY='3')
LAT0,LON0=40.20,29.06; KX=111320*math.cos(math.radians(LAT0)); KY=111035.
def bounds(cx,cz,h): return (LON0+(cx-h)/KX,LAT0+(-cz-h)/KY,LON0+(cx+h)/KX,LAT0+(-cz+h)/KY)
from rasterio.transform import from_bounds as fb
def grab(urls,b,n,bands,rs,dt):
    out=np.zeros((len(bands),n,n),dt)
    def f(u):
        try:
            with rasterio.open('/vsicurl/'+u) as s, WarpedVRT(s,crs='EPSG:4326',transform=fb(*b,n,n),width=n,height=n,resampling=rs) as v: return v.read(bands)
        except Exception as e: print(u[-60:],e); return None
    with T(8) as ex:
        for a in ex.map(f,urls):
            if a is not None: out=np.where((out==0)&(a!=0),a,out)
    return out
S='https://esa-worldcover-s2.s3.eu-central-1.amazonaws.com/rgbnir/2021/N%02d/ESA_WorldCover_10m_2021_v200_N%02dE%03d_S2RGBNIR.tif'
W='https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_N%02dE%03d_Map.tif'
import sys
t=time.time(); k=sys.argv[1]
s=lambda la,lo:[S%(a,a,o) for a in la for o in lo]; w=lambda la,lo:[W%(a,o) for a in la for o in lo]
if k=='in': a=grab(s([39,40],[28,29]),bounds(0,0,40000),4096,[1,2,3,4],Resampling.average,'uint16')
if k=='city': a=grab(s([40],[28,29]),bounds(0,0,12000),2400,[1,2,3,4],Resampling.bilinear,'uint16')
if k=='out': a=grab(s([38,39,40,41],[27,28,29,30]),bounds(0,0,160000),1024,[1,2,3,4],Resampling.average,'uint16')
if k=='wcin': a=grab(w([39],[27,30][:1])+w([39],[27]),bounds(0,0,40000),4096,[1],Resampling.nearest,'uint8')
if k=='wcout': a=grab(w([36,39],[27,30]),bounds(0,0,160000),2048,[1],Resampling.nearest,'uint8')
np.save('d/i_%s.npy'%k,a); print(k,a.shape,a.min(),a.max(),(a==0).mean(),round(time.time()-t))
