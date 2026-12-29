import subprocess,os,time
from concurrent.futures import ThreadPoolExecutor as T
U='https://zenodo.org/api/records/11391077/files/Turkey_Ukraine_Vatican_City.rar/content'
A,B=2120047365,3605383269+51+10836837; n=24; st=(B-A+n-1)//n; t=time.time()
def f(i):
    a=A+i*st; b=min(B,a+st)-1; p=f'gb/c{i:02d}'
    for _ in range(8):
        have=os.path.getsize(p) if os.path.exists(p) else 0
        if have==b-a+1: return True
        subprocess.run(['curl','-s','-L','-m','500','-A','dataset-fetch','-r',f'{a+have}-{b}','-o',p+'.t',U])
        if os.path.exists(p+'.t'): 
            d=open(p+'.t','rb').read(); os.remove(p+'.t')
            if len(d)<=b-a+1-have and not d[:15].startswith((b'<!',b'{"')): open(p,'ab').write(d)
        time.sleep(1)
    return False
with T(5) as ex: r=list(ex.map(f,range(n)))
print(r.count(True),n,round(time.time()-t),'sn')
if all(r):
    h=subprocess.run(['curl','-s','-L','-A','dataset-fetch','-r','0-28',U],capture_output=True).stdout
    with open('gb/tr.rar','wb') as o:
        o.write(h)
        for i in range(n): o.write(open(f'gb/c{i:02d}','rb').read()); os.remove(f'gb/c{i:02d}')
    print('tamam',os.path.getsize('gb/tr.rar'))
