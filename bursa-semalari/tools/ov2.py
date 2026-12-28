import pyarrow.fs as fs, pyarrow.dataset as ds, pyarrow.compute as pc, pyarrow.parquet as pq, os,sys,time
fs.S3FileSystem
o=dict(anonymous=True,region='us-west-2')
p=os.environ.get('HTTPS_PROXY')
if p: o['proxy_options']=p
try: s=fs.S3FileSystem(**o,tls_ca_file_path='/root/.ccr/ca-bundle.crt')
except TypeError: s=fs.S3FileSystem(**o)
B={'in':(28.58,39.83,29.54,40.57),'out':(27.1,38.7,31.0,41.7)}
n,theme,typ,box,cols,flt=sys.argv[1:7]; b=B[box]; t=time.time()
D=ds.dataset(f'overturemaps-us-west-2/release/2026-12-16.0/theme={theme}/type={typ}/',filesystem=s,format='parquet')
f=pc.field
if cols=='?': print(D.schema.names); sys.exit()
F=(f('bbox','xmin')<b[2])&(f('bbox','xmax')>b[0])&(f('bbox','ymin')<b[3])&(f('bbox','ymax')>b[1])
if flt: F=F&eval(flt)
T=D.to_table(columns=cols.split(','),filter=F); pq.write_table(T,f'd/{n}.parquet'); print(n,T.num_rows,round(time.time()-t),'s')
