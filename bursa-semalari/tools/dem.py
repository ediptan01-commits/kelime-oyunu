import math,io,numpy as np,urllib.request
from PIL import Image
from concurrent.futures import ThreadPoolExecutor as T
from scipy.ndimage import map_coordinates
LAT0,LON0=40.20,29.06; KX=111320*math.cos(math.radians(LAT0)); KY=111035.
def go(h,n,z,name):
    N=2**z*256
    c=-h+(np.arange(n)+.5)*2*h/n
    lon=LON0+c/KX; lat=LAT0-c/KY
    px=(lon+180)/360*N; r=np.radians(lat); py=(1-np.log(np.tan(r)+1/np.cos(r))/math.pi)/2*N
    x0,x1,y0,y1=int(px.min()//256),int(px.max()//256),int(py.min()//256),int(py.max()//256)
    M=np.zeros(((y1-y0+1)*256,(x1-x0+1)*256),'f4')
    def f(q):
        x,y=q; d=urllib.request.urlopen(f'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png',timeout=60).read()
        a=np.asarray(Image.open(io.BytesIO(d)).convert('RGB')).astype('f4'); M[(y-y0)*256:(y-y0+1)*256,(x-x0)*256:(x-x0+1)*256]=a[...,0]*256+a[...,1]+a[...,2]/256-32768
    with T(24) as ex: list(ex.map(f,[(x,y) for x in range(x0,x1+1) for y in range(y0,y1+1)]))
    Y,X=np.meshgrid(py-y0*256-.5,px-x0*256-.5,indexing='ij')
    H=map_coordinates(M,[Y,X],order=1,mode='nearest').astype('f4'); np.save('d/'+name,H); print(name,M.shape,H.min(),H.max())
go(40000,4096,12,'h_in.npy'); go(160000,1024,9,'h_out.npy')
