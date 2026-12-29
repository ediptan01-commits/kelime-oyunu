# Poly Haven PBR malzemeleri (ph/<ad>_{d,h,n,r,a}.jpg, 1k; bkz. doku_indir.py) → renk, yükseklik, normal, pürüzlülük, girinti gölgesi paftaları (4x3)
import numpy as np,os,sys
from PIL import Image
from concurrent.futures import ThreadPoolExecutor as T
N=1024;M=['asphalt_04','concrete_pavers','leafy_grass','forest_ground_04','forest_leaves_03','painted_plaster_wall','clay_roof_tiles_02','bark_brown_02','rock_face_03','brick_wall_006','concrete_wall_008','corrugated_iron_02']
# (düşük frekansı ne kadar düzleştir, kontrast, doygunluk)
P=[(.88,1.3,.3),(.7,1.15,.8),(.85,1.1,.75),(.85,1.1,.8),(.8,.9,.9),(.55,1.15,.6),(.6,1.0,.75),(.7,1.0,.25),(.5,1.1,.7),(.7,1.0,.7),(.6,1.1,.4),(.6,1.0,.6)]
def blur(a,s): # sarmalı bulanıklık
    f=np.fft.fftfreq(N);g=np.exp(-2*(np.pi*s)**2*(f[:,None]**2+f[None]**2));return np.real(np.fft.ifft2(np.fft.fft2(a,axes=(0,1))*(g[...,None] if a.ndim==3 else g),axes=(0,1)))
im=lambda m,k,mode,n=N:np.asarray(Image.open(f'ph/{m}_{k}.jpg').convert(mode).resize((n,n),3),float)
A=np.zeros((3*N,4*N,3),np.uint8);H=np.zeros((3*N,4*N),np.uint8);X=H.copy();Y=H.copy();R=np.zeros((3*N,2*N),np.uint8)
def one(i):
    m=M[i];lo,ct,sa=P[i];y,x=divmod(i,4);S=np.s_[y*N:y*N+N,x*N:x*N+N]
    a=(im(m,'d','RGB')/255)**2.2
    L=a.mean(2,keepdims=True);b=np.maximum(blur(L[...,0],90),1e-3)[...,None];a=a/(b/b.mean())**lo
    L=a.mean(2,keepdims=True);r=a/a.mean((0,1));rl=r.mean(2,keepdims=True);r=rl+(r-rl)*sa;r=np.maximum(r,1e-3)**ct;r/=r.mean((0,1))
    A[S]=np.clip(np.sqrt(np.clip(r,0,4))*.5*255+.5,0,255)
    h=im(m,'h','L');h=h-blur(h,120)*.8;q0,q1=np.percentile(h,[.5,99.5]);H[S]=np.clip((h-q0)/(q1-q0)*255,0,255)
    n=im(m,'n','RGB')/127.5-1;nx,ny=n[...,0],-n[...,1] # v aşağı doğru artar
    nx=nx-nx.mean();ny=ny-ny.mean();X[S]=np.clip(nx*127.5+127.5,0,255);Y[S]=np.clip(ny*127.5+127.5,0,255)
    g=lambda ax:np.roll(h,-2,ax)-np.roll(h,2,ax);cc=lambda p,q:np.corrcoef(p.ravel(),q.ravel())[0,1]
    ro=im(m,'r','L',512);ao=im(m,'a','L',512);sx,sy=x*512,y*512;R[sy:sy+512,sx:sx+512]=ro;R[sy+1536:sy+2048,sx:sx+512]=ao
    return m,'normal/yukseklik uyumu %.2f %.2f'%(cc(nx,-g(1)),cc(ny,-g(0))),'guc %.2f %.2f'%(nx.std(),ny.std()),'puruz %.2f±%.2f'%(ro.mean()/255,ro.std()/255),'ao %.2f'%(ao.mean()/255)
with T(4) as ex:
    for q in ex.map(one,range(12)): print(*q)
D=sys.argv[1] if len(sys.argv)>1 else '../data/'
J=[(A,'foto',64),(H,'fotoh',48),(X,'fotonx',46),(Y,'fotony',46),(R,'fotor',55)]
with T(4) as ex: list(ex.map(lambda j:Image.fromarray(j[0]).save(D+j[1]+'.webp',quality=j[2],method=4),J))
print([(f,os.path.getsize(D+f+'.webp')//1024) for _,f,_ in J])
