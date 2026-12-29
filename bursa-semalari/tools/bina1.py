# 1. adım: gerçek bina hatlarını dikdörtgen parçalara ayır (L, U, avlulu biçimler korunur)
import sys, numpy as np, shapely, math, pyarrow.parquet as pq
part,N=int(sys.argv[1]),int(sys.argv[2])
LAT0,LON0=40.20,29.06; KX=111320*math.cos(math.radians(LAT0)); KY=111035.
b=pq.read_table('d/bldx.parquet',columns=['geometry']).to_pandas(); g=shapely.transform(shapely.from_wkb(b.geometry),lambda a:(a-[LON0,LAT0])*[KX,-KY]); A=shapely.area(g)
r=shapely.oriented_envelope(g); co=shapely.get_coordinates(shapely.get_exterior_ring(r)); n=shapely.get_num_coordinates(shapely.get_exterior_ring(r)); off=np.r_[0,np.cumsum(n)]
p0,p1,p2=co[off[:-1]],co[off[:-1]+1],co[off[:-1]+2]; cx=(p0+p2)/2; e1=p1-p0; e2=p2-p1; w=np.hypot(*e1.T); d=np.hypot(*e2.T); an=np.arctan2(e1[:,1],e1[:,0]); f=A/np.maximum(w*d,1e-6)
def big(M): # en büyük dolu dikdörtgen
    H=np.zeros(M.shape[1]+1,int); best=(0,)
    for y in range(M.shape[0]):
        H[:-1]=(H[:-1]+1)*M[y]; st=[]
        for x,h in enumerate(H.tolist()):
            s=x
            while st and st[-1][1]>=h:
                s,hh=st.pop(); a=hh*(x-s)
                if a>best[0]: best=(a,s,x,y-hh+1,y+1)
            if h: st.append((s,h))
            else: st=[]
    return best
O=[]
for i in np.arange(len(g))[part::N]:
    if A[i]<=28: continue
    c,s=math.cos(an[i]),math.sin(an[i])
    if f[i]>=.9 or A[i]<60: k=1 if f[i]>=.9 else math.sqrt(max(f[i],.35)); O.append((i,cx[i,0],cx[i,1],w[i]*k,d[i]*k,an[i])); continue
    ce=max(1.,max(w[i],d[i])/36); nx,ny=max(3,round(w[i]/ce)),max(3,round(d[i]/ce)); sx,sy=w[i]/nx,d[i]/ny
    u,v=np.meshgrid((np.arange(nx)+.5)*sx-w[i]/2,(np.arange(ny)+.5)*sy-d[i]/2); M=shapely.contains_xy(g[i],cx[i,0]+u*c-v*s,cx[i,1]+u*s+v*c); tot=max(M.sum(),1); k=0
    while k<6 and M.sum()>.07*tot:
        q=big(M)
        if q[0]<3: break
        _,x0,x1,y0,y1=q; M[y0:y1,x0:x1]=False; W,D=(x1-x0)*sx,(y1-y0)*sy
        if min(W,D)<2.4 or W*D<14: 
            if k: break
        mu,mv=(x0+x1)/2*sx-w[i]/2,(y0+y1)/2*sy-d[i]/2; O.append((i,cx[i,0]+mu*c-mv*s,cx[i,1]+mu*s+mv*c,W,D,an[i])); k+=1
O=np.array(O); 
np.save(f'p/r{part}.npy',O); print(part,len(O),len(np.unique(O[:,0])),'alan orani %.3f'%((O[:,3]*O[:,4]).sum()/A[A>28][part%1::1].sum()*N))
