# rasters
import numpy as np, zlib, io, sys
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
def sv(n,b): open('p/'+n,'wb').write(b); print(n,len(b)//1024,'KB')
def defl(b): c=zlib.compressobj(9,zlib.DEFLATED,-15); return c.compress(b)+c.flush()
def ds(a,f): return a.reshape(a.shape[0]//f,f,a.shape[1]//f,f).mean((1,3))
wc=np.load('d/i_wcin.npy')[0]
water=(wc==80).astype('f4'); tree=(wc==10).astype('f4'); built=(wc==50).astype('f4')
def packh(h,step,name):
    q=np.round(h/step).astype('i4'); p=np.zeros_like(q); 
    p[1:,1:]=q[1:,:-1]+q[:-1,1:]-q[:-1,:-1]; p[0,1:]=q[0,:-1]; p[1:,0]=q[:-1,0]
    r=q-p; z=np.where(r>=0,2*r,-2*r-1).astype('u2'); print(z.max(),(z>254).sum())
    lo=np.minimum(z,255).astype('u1'); esc=z[z>=255].astype('<u2').tobytes()
    sv(name,defl(lo.tobytes()+esc))
H=np.maximum(ds(np.load('d/h_in.npy'),2),0); b2=ds(built,2); w2=ds(water,2)
Hs=gaussian_filter(H,1.6); k=np.clip(gaussian_filter(b2,2)*1.6,0,1); H=H*(1-k)+Hs*k
flat=np.hypot(*np.gradient(Hs))/39.06; k=np.clip(1-flat/.08,0,1); H=H*(1-k)+Hs*k
# runway flatten (x -5318..-3958, z~-3690)
n=2048; c=(np.arange(n)+.5)*80000/n-40000; X,Z=np.meshgrid(c,c)
dx=np.maximum(np.abs(X+4638)-760,0); dz=np.maximum(np.abs(Z+3640)-150,0); d=np.hypot(dx,dz); 
rh=H[(np.abs(X+4638)<700)&(np.abs(Z+3690)<60)].mean(); k=np.clip(1-(d-40)/250,0,1); k=k*k*(3-2*k); H=H*(1-k)+rh*k; print('runway h',rh)
i=np.unravel_index(H.argmax(),H.shape); print('max',H.max(),c[i[1]],c[i[0]])
np.save('d/H2.npy',H.astype('f4')); packh(H,1.0,'hin.bin')
Ho=np.maximum(ds(np.load('d/h_out.npy'),2),0); packh(Ho,2.0,'hout.bin')
# colour: S2 surface reflectance -> sqrt encoded
def col(k,size,q,name,gain=2.6):
    a=np.load(f'd/i_{k}.npy')[:3].astype('f4')/10000
    if k=='in': 
        w=water>.5
        for i in range(3): a[i][w]=[.03,.055,.06][i]
    if k=='out':
        z=a.sum(0)==0
        for i in range(3): a[i][z]=[.03,.055,.06][i]
    x=np.sqrt(np.clip(a*gain,0,1)).transpose(1,2,0); im=Image.fromarray((x*255).astype('u1'))
    if im.size[0]!=size: im=im.resize((size,size),Image.LANCZOS)
    b=io.BytesIO(); im.save(b,'WEBP',quality=q,method=6); sv(name,b.getvalue())
from concurrent.futures import ThreadPoolExecutor as T
with T(4) as ex:
    f=[ex.submit(col,'in',2048,72,'cin.webp'),ex.submit(col,'city',2400,76,'ccity.webp'),ex.submit(col,'out',1024,70,'cout.webp')]
    [x.result() for x in f]
m=np.stack([ds(water,2),gaussian_filter(ds(tree,2),.5),gaussian_filter(b2,.7)],-1); b=io.BytesIO(); Image.fromarray((m*255).astype('u1')).save(b,'WEBP',quality=60,method=6); sv('mask.webp',b.getvalue())
wo=np.load('d/i_wcout.npy')[0]; ho=Ho
mo=np.stack([ds(((wo==80)|(wo==0)).astype('f4'),2),ds((wo==10).astype('f4'),2),ds((wo==50).astype('f4'),2)],-1); b=io.BytesIO(); Image.fromarray((mo*255).astype('u1')).save(b,'WEBP',quality=60,method=6); sv('masko.webp',b.getvalue())
