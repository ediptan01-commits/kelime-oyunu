# 3D-GloBFP (CC BY 4.0) Türkiye dosyasından Bursa'yı süz: gbx/Turkey.{shp,shx,dbf,prj} → d/globfp.npz
import numpy as np,shapely,struct,math,time,re
t=time.time(); print(open('gbx/Turkey.prj').read()[:200])
sx=np.frombuffer(open('gbx/Turkey.shx','rb').read()[100:],'>i4').reshape(-1,2).astype(np.int64)*2; S=np.memmap('gbx/Turkey.shp','u1','r'); n=len(sx)
D=np.memmap('gbx/Turkey.dbf','u1','r'); nr,hl,rl=struct.unpack('<IHH',bytes(D[4:12])); F=[];p=32;o=1
while D[p]!=13:
    f=bytes(D[p:p+32]); F.append((f[:11].split(b'\0')[0].decode(),chr(f[11]),o,f[16])); o+=f[16]; p+=32
print(n,nr,F); LO,LA=29.06,40.20; kx=111320*math.cos(math.radians(LA)); w=40200
bb=np.empty((n,2)); 
for a in range(0,n,2000000): # kutunun sol alt köşesi
    q=sx[a:a+2000000,0]+12; bb[a:a+2000000]=np.lib.stride_tricks.sliding_window_view(S,16)[q].copy().view('<f8')
geo=abs(np.median(bb[:,0]))<180; print('cografi',geo,bb[:2],round(time.time()-t))
assert geo; m=(abs((bb[:,0]-LO)*kx)<w)&(abs((bb[:,1]-LA)*111035)<w); I=np.where(m)[0]; print('bursa',len(I))
G=[]
for i in I:
    q=int(sx[i,0])+8; b=bytes(S[q:q+int(sx[i,1])]); ty,=struct.unpack('<i',b[:4])
    if ty==0: G.append(None); continue
    k,m_=struct.unpack('<ii',b[36:44]); pt=np.frombuffer(b[44:44+4*k],'<i4'); xy=np.frombuffer(b[44+4*k:44+4*k+16*m_],'<f8').reshape(-1,2); e=np.r_[pt,m_]; G.append(shapely.polygons(xy[e[0]:e[1]]) if e[1]-e[0]>3 else None)
G=np.array(G,object); ok=np.array([g is not None for g in G]); G=G[ok]; I=I[ok]
R=np.stack([np.array(D[hl+rl*int(i):hl+rl*int(i)+rl]) for i in I]); fh=[f for f in F if re.search('(?i)height|^h',f[0])][0]; h=np.char.strip(np.ascontiguousarray(R[:,fh[2]:fh[2]+fh[3]]).view(f'S{fh[3]}')[:,0]).astype(float)
print('yukseklik',fh,np.percentile(h,[1,10,50,90,99,100]),round(time.time()-t)); np.savez('d/globfp.npz',g=shapely.to_wkb(G),h=h)
