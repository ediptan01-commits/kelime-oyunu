# Arazi kullanımı (yeşil, sert zemin, saha) sınıra uzaklık olarak + gerçek ağaç noktaları
import numpy as np,shapely,math,pyarrow.parquet as pq,zlib,io
from PIL import Image,ImageDraw
from scipy.ndimage import distance_transform_edt as edt
K=lambda g:shapely.transform(shapely.from_wkb(g),lambda a:(a-[29.06,40.20])*[111320*math.cos(math.radians(40.2)),-111035.])
lu=pq.read_table('d/lu.parquet').to_pandas(); pk=pq.read_table('d/park.parquet').to_pandas(); la=pq.read_table('d/land.parquet').to_pandas()
CX,CZ,H=-2000,0,12000; n=4096; sc=n/(2*H)
SETS=[(lu,'park grass garden cemetery grave_yard playground flowerbed meadow recreation_ground village_green'),(lu,'pedestrian plaza school university hospital'),(lu,'pitch track')]
ch=[]
for k,(t,cl) in enumerate(SETS):
    im=Image.new('L',(n,n),0); D=ImageDraw.Draw(im); S=[(t,cl)]+([(pk,'parking')] if k==1 else [])
    for tt,cc in S:
        g=K(tt.geometry[tt['class'].isin(cc.split())])
        for p in shapely.get_parts(g):
            if p.geom_type!='Polygon': continue
            D.polygon([((a-CX+H)*sc,(b-CZ+H)*sc) for a,b in shapely.get_coordinates(p.exterior)],fill=255)
            for r in p.interiors: D.polygon([((a-CX+H)*sc,(b-CZ+H)*sc) for a,b in shapely.get_coordinates(r)],fill=0)
    m=np.asarray(im)>127; print(cl[:20],m.mean()); sd=(edt(m)-edt(~m))/sc; ch.append(np.clip(127.5+sd/40*127.5,0,255).astype('u1').reshape(n//2,2,n//2,2).mean((1,3)).astype('u1'))
b=io.BytesIO(); Image.fromarray(np.stack(ch,-1)).save(b,'WEBP',quality=82,method=6); open('p/kullanim.webp','wb').write(b.getvalue()); print(len(b.getvalue())//1024,'KB')
g=K(la.geometry); T=[]
for q,c in zip(g,la['class']):
    if c=='tree' and q.geom_type=='Point': T.append((q.x,q.y))
    if c=='tree_row' and q.geom_type=='LineString': T+=[(p.x,p.y) for p in shapely.line_interpolate_point(q,np.arange(3,q.length,8))]
T=np.array(T); T=T[np.abs(T).max(1)<39900]; T=T[np.lexsort((T[:,0],T[:,1]//200))]; v=np.round(T*4).astype('<i4'); d=np.diff(np.vstack([[0,0],v]),axis=0).astype('<i4'); c=zlib.compressobj(9,zlib.DEFLATED,-15); z=c.compress(d.T.tobytes())+c.flush(); open('p/agac.bin','wb').write(z); print('agac',len(T),len(z)//1024,'KB')

# mahalle adları: 100 m hücrelerde sıra no
D_=pq.read_table('d/diva.parquet').to_pandas(); D_=D_[D_.subtype=='neighborhood']; P_=pq.read_table('d/div.parquet').to_pandas(); P_=P_[P_.subtype.isin(['neighborhood','locality'])]
import re
nm=lambda v:re.sub(r'(?i)\s+mahall?[ea]s[iı]$','',(v or {}).get('primary') or '').strip(); names=['']; n=640; im=Image.new('I',(n,n),0); D=ImageDraw.Draw(im)
g=K(D_.geometry); o=np.argsort(-shapely.area(g))
for i in o:
    q=nm(D_.names.iloc[i])
    if not q: continue
    names.append(q)
    for p in shapely.get_parts(g[i]): D.polygon([((a+32000)/100,(b+32000)/100) for a,b in shapely.get_coordinates(p.exterior)],fill=len(names)-1)
a=np.array(im).astype('<u2'); xy=shapely.get_coordinates(K(P_.geometry)); u=(np.arange(n)+.5)*100-32000; X,Z=np.meshgrid(u,u); best=np.full((n,n),2500.)
for (x,z),v in zip(xy,P_.names):
    q=nm(v); dd=np.hypot(X-x,Z-z); m=(dd<best)&(np.array(im)==0)
    if q and m.any(): names.append(q); a[m]=len(names)-1; best[m]=dd[m]
c=zlib.compressobj(9,zlib.DEFLATED,-15); z=c.compress(a.tobytes()+'\n'.join(names).encode())+c.flush(); open('p/mahalle.bin','wb').write(z); print('mahalle',len(names),len(z)//1024,'KB', names[a[int((-5965+32000)//100),int((-5206+32000)//100)]])
