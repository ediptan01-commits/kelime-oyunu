# Poly Haven dokularını (ph/<ad>_d.jpg renk, ph/<ad>_h.jpg yükseklik, 1k) tek paftada toplar
import numpy as np
from PIL import Image,ImageFilter
N=1024;M=['asphalt_04','concrete_pavers','leafy_grass','forest_ground_04','forest_leaves_03','painted_plaster_wall','clay_roof_tiles_02','bark_brown_02','rock_face_03']
# (düşük frekansı ne kadar düzleştir, kontrast, doygunluk)
P=[(.88,1.3,.3),(.7,1.15,.8),(.85,1.1,.75),(.85,1.1,.8),(.8,.9,.9),(.55,1.15,.6),(.6,1.0,.75),(.7,1.0,.25),(.5,1.1,.7)]
def blur(a,s): # sarmalı bulanıklık
    f=np.fft.fftfreq(N);g=np.exp(-2*(np.pi*s)**2*(f[:,None]**2+f[None]**2));return np.real(np.fft.ifft2(np.fft.fft2(a,axes=(0,1))*(g[...,None] if a.ndim==3 else g),axes=(0,1)))
A=np.zeros((3*N,3*N,3),np.uint8);H=np.zeros((3*N,3*N),np.uint8)
for i,(m,(lo,ct,sa)) in enumerate(zip(M,P)):
    a=np.asarray(Image.open(f'ph/{m}_d.jpg').convert('RGB').resize((N,N),3),float)/255;a=a**2.2
    L=a.mean(2,keepdims=True);b=np.maximum(blur(L[...,0],90),1e-3)[...,None];a=a/(b/b.mean())**lo
    L=a.mean(2,keepdims=True);mc=a.mean((0,1));r=a/mc;rl=r.mean(2,keepdims=True);r=rl+(r-rl)*sa;r=np.maximum(r,1e-3)**ct;r/=r.mean((0,1))
    t=np.sqrt(np.clip(r,0,4))*.5;y,x=divmod(i,3);A[y*N:y*N+N,x*N:x*N+N]=np.clip(t*255+.5,0,255)
    h=np.asarray(Image.open(f'ph/{m}_h.jpg').convert('L').resize((N,N),3),float);h=h-blur(h,120)*.8;q0,q1=np.percentile(h,[.5,99.5]);H[y*N:y*N+N,x*N:x*N+N]=np.clip((h-q0)/(q1-q0)*255,0,255)
D='../data/'
Image.fromarray(A).save(D+'foto.webp',quality=66,method=6);Image.fromarray(H).save(D+'fotoh.webp',quality=52,method=6)
import os;print([os.path.getsize(D+f)//1024 for f in('foto.webp','fotoh.webp')])
