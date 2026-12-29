from yuk4_model import *
import pandas as pd
mo=[M(max_iter=120,learning_rate=.05,min_samples_leaf=25,l2_regularization=5,max_leaf_nodes=12,random_state=s,early_stopping=False).fit(X[I],Y) for s in range(1)]
p=np.exp(np.mean([m_.predict(X) for m_ in mo],0))
B=pq.read_table('d/bld.parquet').to_pandas(); 
import pickle
RL=pickle.load(open('p/roads.pkl','rb')); HW=[7.0,6.2,5.2,4.4,3.8,3.1,2.3]; L=[(k,v) for k,v in RL if k<6 and len(v)>1]
R=shapely.buffer(np.array([shapely.linestrings(v*.5) for k,v in L]),np.array([HW[k] for k,v in L]),quad_segs=2); T=shapely.STRtree(R); i,j=T.query(q,predicate='intersects'); ov=np.bincount(i,shapely.area(shapely.intersection(q[i],R[j])),len(q))/shapely.area(q)
ok=ov<.45; back=shapely.transform(q[ok],lambda v:v/[KX,-111035.]+[29.06,40.20])
N=pd.DataFrame(dict(geometry=shapely.to_wkb(back))); 
for col in B.columns:
    if col not in N: N[col]=None
O=pd.concat([B,N[B.columns]],ignore_index=True); O['ht']=np.r_[p[:n0],p[n0:][ok]]; O['height']=O.height.astype(float); O['num_floors']=O.num_floors.astype(float)
O[['geometry','names','class','height','num_floors','ht']+[c_ for c_ in B.columns if c_ not in('geometry','names','class','height','num_floors','bbox','sources')]].to_parquet('d/bldx.parquet'); print('toplam',len(O),'eklenen',ok.sum(),'yolda kalan',(~ok).sum(),list(B.columns))
kn=np.isfinite(y)
for n,(a_,b_,R_) in dict(gunestepe=(-5050,-6100,900),carsi=(300,1700,600),nilufer=(-9500,300,1500),yildirim=(4500,1500,1500),merkez=(0,1000,4000)).items():
    k=(abs(c-[a_,b_]).max(1)<R_)&(A>60)&(A<1400); print(n,k.sum(),'yeni kat',(np.percentile(p[k],[5,25,50,75,95])/3.1).round(1),'bilinen',(kn&k).sum(),np.round(np.median(y[kn&k])/3.1,1) if (kn&k).any() else '')
print(round(time.time()-t),'sn')
