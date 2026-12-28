import numpy as np, zlib, math
defl=lambda b:(lambda c:c.compress(b)+c.flush())(zlib.compressobj(9,zlib.DEFLATED,-15))
P=[np.load(f'p/bp{i}.npz') for i in range(4)]; x,z,w,d,a,h,ind=[np.concatenate([p[k] for p in P]) for k in ('x','z','w','d','a','h','ind')]
N=256;cs=80000/N;gx=(x+40000)/cs;gz=(z+40000)/cs;cell=gz.astype(int)*N+gx.astype(int);o=np.lexsort((gx%1,cell));x,z,w,d,a,h,ind,gx,gz,cell=[v[o] for v in (x,z,w,d,a,h,ind,gx,gz,cell)]
cnt=np.bincount(cell,minlength=N*N).astype('<u2');sz=lambda v:np.clip(np.floor(np.sqrt(np.maximum(v,1))*16),0,255).astype('u1')
fx=(gx%1*1024).astype(int);fz=(gz%1*1024).astype(int);a=a%math.pi
cols=[(fx>>2).astype('u1'),(fz>>2).astype('u1'),sz(w),sz(d),(np.round(a/math.pi*128).astype(int)%128).astype('u1')|(ind.astype('u1')<<7),np.clip(np.round(h/.75),1,255).astype('u1'),((fx&3)|(fz&3)<<2).astype('u1')]
b=defl(cnt.tobytes()+b''.join(c.tobytes() for c in cols));open('p/bld3.bin','wb').write(b)
m=np.load('p/mos.npz');mb=defl(np.stack([m['x'],m['z'],m['s'],m['a']],1).astype('<f4').tobytes());open('p/mosque3.bin','wb').write(mb);print(len(x),len(b)//1024,len(mb)//1024)
