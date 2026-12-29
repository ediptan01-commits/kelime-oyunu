# 3. adım: işletmeleri yola bakan cephelere yerleştir, binaları ve tabelaları paketle
import numpy as np, shapely, math, re, zlib, pickle, pyarrow.parquet as pq
from collections import defaultdict
defl=lambda b:(lambda c:c.compress(b)+c.flush())(zlib.compressobj(9,zlib.DEFLATED,-15))
P=[np.load(f'p/bq{i}.npz') for i in range(4)]; bi,x,z,w,d,a,h,ind=[np.concatenate([p[k] for p in P]) for k in ('i','x','z','w','d','a','h','ind')]
c,s=np.cos(a),np.sin(a)
def poly(e=0):
    u=np.stack([c,s],-1)*(w/2+e)[:,None]; v=np.stack([-s,c],-1)*(d/2+e)[:,None]; o=np.stack([x,z],-1); return shapely.polygons(np.stack([o-u-v,o+u-v,o+u+v,o-u+v],1))
B=poly(); T=shapely.STRtree(B)
RL=pickle.load(open('p/roads.pkl','rb')); HW=[7.0,6.2,5.2,4.4,3.8,3.1,2.3]
RG=shapely.linestrings(np.array([(u,v) for k,p in RL for q in [p*.5] for u,v in zip(q,q[1:])])); RK=np.array([k for k,p in RL for _ in range(len(p)-1)]); RT=shapely.STRtree(RG)
# --- işletme seçimi: kişi adına açılmış muayenehane ve bürolar alınmaz
G=dict(yemek='restaurant casual_eatery fast_food_restaurant food_and_drink food_court food_truck_stand bar lounge brewery',kafe='cafe coffee_shop non_alcoholic_beverage_venue smoothie_juice_bar',
 giyim='fashion_and_apparel_store flowers_and_gifts_store sporting_goods_store toys_and_games_store personal_care_and_beauty_store arts_crafts_and_hobby_store shopping specialty_store second_hand_store books_music_and_video_store',
 market='food_and_beverage_store convenience_store superstore farmers_market warehouse_club_store department_store',eczane='pharmacy_and_drug_store',banka='bank_or_credit_union',
 esya='hardware_home_and_garden_store electronics_store office_supply_store animal_and_pet_store printing_service musical_instrument_and_pro_audio_store technical_service',
 oto='automotive_service auto_dealer vehicle_parts_store vehicle_dealer vehicle_service gas_station fueling_station',
 guzellik='personal_or_beauty_service gym fitness_studio laundry_service vision_or_eye_care_clinic animal_or_pet_service',otel='hotel bed_and_breakfast',
 kamu='elementary_school middle_school high_school preschool hospital police_station government_office library museum post_office courthouse fire_station college_university community_center movie_theater theatre_venue cultural_center',
 is_='travel_service real_estate_service event_or_party_service specialty_school financial_service')
C={v:i for i,(k,l) in enumerate(G.items()) for v in l.split()}; N=list(G)
t=pq.read_table('d/pl2.parquet').to_pandas(); t=t[(t.confidence>.55)&t.basic_category.isin(C)&(t.operating_status!='permanently_closed')]
import unicodedata
up=lambda s:s.replace('i','İ').replace('ı','I').upper(); kucuk=lambda s:s.replace('İ','i').replace('I','ı').lower()
def word(w): # AŞUroĞLu, SİTesİ gibi bozuk yazımları düzelt; kısaltmalara ve marka yazımına dokunma
    L=[c for c in w if c.isalpha()]
    if len(L)<4 or w==up(w) or w==kucuk(w): return w
    u=sum(c==up(c) and c!=kucuk(c) for c in w[1:]); return w[0]+kucuk(w[1:]) if u>=2 else w
AD=set('ahmet mehmet mustafa ali hüseyin hasan ibrahim ismail osman yusuf murat ömer ramazan halil süleyman abdullah mahmut recep salih fatih kadir emre hakan adem kemal yaşar bekir musa metin orhan serkan burak furkan yılmaz selim cem can onur uğur volkan tolga erkan gökhan sinan ayşe fatma emine hatice zeynep elif meryem şerife zehra sultan hanife merve havva zeliha esra fadime özlem hacer yasemin hülya cemile sevim gülsüm leyla dilek büşra aysel songül kübra ebru tuğba rabia derya nazife nurcan seda burcu gamze pınar sevgi neslihan nuray gülay tuğçe aleyna'.split())
ISYERI=re.compile(r'(?i)oto|emlak|yap|kuaf|güzel|market|cafe|kafe|döner|kebap|elektr|ticaret|usta|salon|moda|butik|berber|gıda|studio|stüdyo|tekstil|lokanta|optik|kuyum|çeyiz|ev|petrol|mobilya|sigorta|konf|pilates|gym|spor|hair|beauty|saat|ipek|şeker|kundura|terzi|fırın|büfe|okul|cami|kitap|şarküteri|pide|köfte')
def adres(n): # işletme değil, adres kaydı ya da çıplak kişi adı
    k=kucuk(n); q=k.split()
    if re.search(r'\b(cad|cd|sok|sk|mah|mh|bulv|blv)\b\.?|mahalles[iı]|caddes[iı]|soka[ğg][ıi]|\bmahalle\b',k): return True
    if k in('turizm','bursa','osmangazi','nilüfer','yıldırım','market','cafe','kafe','restaurant','restoran','emlak','eczane','lokanta','otel','okul','simge','dükkan','mağaza','merkez','şube'): return True
    return len(q) in(2,3) and q[0] in AD and not ISYERI.search(k)
def clean(n):
    n=''.join(c for c in unicodedata.normalize('NFC',n) if not unicodedata.combining(c)); n=' '.join(word(w) for w in n.split())
    n=re.sub(r'[\U00010000-\U0010ffff\u2600-\u27bf®™©]','',n); n=re.split(r'\s[|/•–—-]\s|[|,(]',n)[0]; n=re.sub(r'\+?\d[\d\s]{7,}','',n); n=re.sub(r'(?i)\b(bursa\s+)?(osmangazi|yıldırım|nilüfer)\s*(şube(si)?)?$','',n.strip()); n=re.sub(r'\s+',' ',n).strip(' .-"\'')
    if n.isupper() is False and n.islower(): n=' '.join(q[:1].replace('i','İ').upper()+q[1:] for q in n.split())
    while len(n)>26 and ' ' in n: n=n.rsplit(' ',1)[0]
    n=re.sub(r'(?i)\s(ve|&|and|of|the|san|tic|ltd|şti|a\.ş|unlu|ve unlu)\.?$','',n); return n.strip(' .-&')
t['n']=[clean(v['primary']) for v in t.names]
APRE=re.compile(r'(?i)\bapt?\b|apartman|sitesi|\bsite\b|\bblok\b|konutlar|rezidans|\bevleri\b')
t=t[t.n.map(lambda n:3<=len(n)<=26 and not adres(n) and not APRE.search(n) and not re.search(r'(?i)www|\.com|@|http|\batm\b|\bdr\.|\bprof\b|avukat|psikolog|diyetisyen|escort|bahis|casino|masaj',n) and bool(re.fullmatch(r"[A-Za-zÇĞİÖŞÜçğıöşüâîûÂÎÛéèäßÀ-ÿ0-9 .&'’\-+!]+",n)))]
xy=shapely.get_coordinates(shapely.from_wkb(t.geometry)); X=(xy[:,0]-29.06)*111320*math.cos(math.radians(40.2)); Z=-(xy[:,1]-40.2)*111035
cat=t.basic_category.map(C).values; conf=t.confidence.values; nm=t.n.values
o=np.argsort(-conf); X,Z,cat,conf,nm=X[o],Z[o],cat[o],conf[o],nm[o]
low=lambda n:n.replace('İ','i').replace('I','ı').lower().replace(' ','')
seen=defaultdict(list); keep=np.ones(len(X),bool)
for i in range(len(X)):
    k=low(nm[i])[:12]
    if any(math.hypot(X[i]-p,Z[i]-q)<90 for p,q in seen[k]): keep[i]=False
    else: seen[k].append((X[i],Z[i]))
X,Z,cat,conf,nm=[v[keep] for v in (X,Z,cat,conf,nm)]; print('aday',len(X))
pt=shapely.points(X,Z); q=T.query_nearest(pt,max_distance=22,all_matches=False); I,J=q
# cephe: orta noktası yola en yakın, önü boş kenar
S=[]
mid=lambda j,e,off:(x[j]+[c[j],-s[j],-c[j],s[j]][e]*((w[j] if e%2==0 else d[j])/2+off), z[j]+[s[j],c[j],-s[j],-c[j]][e]*((w[j] if e%2==0 else d[j])/2+off))
uj=np.unique(J); face={}
for e in range(4):
    mx,mz=np.array([mid(j,e,1.2) for j in uj]).T; m=shapely.points(mx,mz); r=RT.query_nearest(m,all_matches=False,return_distance=True); D=np.full(len(uj),99.); K=np.full(len(uj),6); D[r[0][0]]=r[1]; K[r[0][0]]=RK[r[0][1]]
    bl=np.zeros(len(uj),bool); bl[np.unique(T.query(m,predicate='intersects')[0])]=True
    for j,dd,k,b_ in zip(uj,D-np.array(HW)[K],K,bl): face.setdefault(j,[]).append((dd+(40 if b_ else 0)+(3 if k==6 else 0),e))
row=defaultdict(list)
for i,j in zip(I,J):
    F=sorted(face[j]); 
    if F[0][0]>16: continue
    # köşe dükkân: iki cephe de yola bakıyorsa noktaya yakın olanı seç
    c2=[f for f in F if f[0]<F[0][0]+4 and f[0]<16]; e=min(c2,key=lambda f:math.hypot(X[i]-mid(j,f[1],0)[0],Z[i]-mid(j,f[1],0)[1]))[1]; row[(j,e)].append(i)
UP={N.index('is_'),N.index('guzellik'),N.index('kamu')}; out=[]; shop=np.zeros(len(x),bool)
for (j,e),L in row.items():
    W=(d if e%2==0 else w)[j]; nx,nz=[c[j],-s[j],-c[j],s[j]][e],[s[j],c[j],-s[j],-c[j]][e]; tx,tz=-nz,nx; mx,mz=mid(j,e,0)
    if W<2.6: continue
    cap=max(1,int(W/3.3)); L=sorted(L,key=lambda i:(cat[i] in UP,-conf[i])); fl=h[j]/3.05; g0=[i for i in L][:cap]; g1=[i for i in L if i not in g0][:cap] if fl>=2 else []
    for rowi,G_ in ((0,g0),(1,g1)):
        if not G_: continue
        G_.sort(key=lambda i:(X[i]-mx)*tx+(Z[i]-mz)*tz); n=len(G_); sl=W/n; 
        for k,i in enumerate(G_):
            u=-W/2+(k+.5)*sl; 
            if n==1 and W>9: u=max(-W/2+3.5,min(W/2-3.5,(X[i]-mx)*tx+(Z[i]-mz)*tz))
            ln=len(nm[i]); ww=min(sl*.94 if rowi==0 else sl*.8,max(2.2,min(6.4,1.3+ln*.27))) if rowi else min(sl*.95,max(3.,min(7.5,2.+ln*.32)))
            out.append((mx+tx*u,mz+tz*u,math.atan2(nx,-nz)%(2*math.pi),ww,cat[i]|(rowi<<5),nm[i]))
    if any(cat[i] not in UP or True for i in g0): shop[j]=True
print('tabela',len(out),'dukkanli bina',shop.sum())
# gerçek apartman, site, okul ve kurum adları (bina kaydından ve yer kaydından)
b=pq.read_table('d/bldx.parquet',columns=['names','class','geometry']).to_pandas(); bn=np.array([(v or {}).get('primary') or '' for v in b.names]); AP=r'(?i)\\bapt?\\b|apart|sitesi|\\bsite\\b|blok|konut|rezidans|evleri|plaza'.replace('\\\\','\\')
t2=pq.read_table('d/pl2.parquet').to_pandas(); t2['n']=[v['primary'] for v in t2.names]; t2=t2[t2.n.str.contains(AP)&t2.basic_category.isin(['condominium','real_estate_service','housing_or_property_service','lodging','apartment'])&~t2.n.str.contains('(?i)şantiye|emlak|inşaat|satış|yönetim|armutlu')]
ctr=shapely.get_coordinates(shapely.centroid(shapely.from_wkb(b.geometry[bn!='']))); c2_=shapely.get_coordinates(shapely.from_wkb(t2.geometry)); AL=[]
for (lo,la),n_,cl in list(zip(ctr,bn[bn!=''],b['class'][bn!='']))+[(p,n_,'apartments') for p,n_ in zip(c2_,t2.n)]:
    q=clean(n_); ap=bool(re.search(AP,n_)) or cl in('apartments','residential','dormitory')
    if not 3<=len(q)<=26 or cl in('mosque',) or adres(q) or re.fullmatch(r'(?i)[a-z]?\d* ?blok|satılık.*|kiralık.*',q): continue
    AL.append(((lo-29.06)*111320*math.cos(math.radians(40.2)),-(la-40.2)*111035,12 if ap else N.index('kamu'),q))
have={(low(q[5])[:10],int(q[0]//150),int(q[1]//150)) for q in out}; nap=0; used=set()
I2,J2=T.query_nearest(shapely.points([q[0] for q in AL],[q[1] for q in AL]),max_distance=25,all_matches=False)
for i,j in zip(I2,J2):
    q=AL[i]
    if (j,q[2]) in used or q[2]!=12 and (low(q[3])[:10],int(q[0]//150),int(q[1]//150)) in have: continue
    used.add((j,q[2])); best=None
    for e in range(4):
        mx,mz=mid(j,e,1.2); r=RT.query_nearest(shapely.points(mx,mz),return_distance=True,all_matches=False); v=r[1][0]
        if best is None or v<best[0]: best=(v,e)
    e=best[1]; mx,mz=mid(j,e,0); nx,nz=[c[j],-s[j],-c[j],s[j]][e],[s[j],c[j],-s[j],-c[j]][e]; W=(d if e%2==0 else w)[j]
    out.append((mx,mz,math.atan2(nx,-nz)%(2*math.pi),1.5 if q[2]==12 else min(W*.9,max(3.,min(7.,2+len(q[3])*.3))),q[2]|(32 if q[2]!=12 and h[j]>5 else 0),q[3])); nap+=q[2]==12
print('gercek apartman/site adi',nap,'toplam',len(out)); N.append('apt')
# sac cepheli sanayi yapısı yalnız gerçekten sanayi olan yerde: arazi kaydı, sınıf ya da çok büyük çatı
lu=pq.read_table('d/lu.parquet').to_pandas(); lu=lu[lu['class'].isin(['industrial','quarry','brownfield','depot'])|(lu.subtype=='industrial')]; lg=shapely.transform(shapely.from_wkb(lu.geometry),lambda q:(q-[29.06,40.20])*[111320*math.cos(math.radians(40.2)),-111035.])
isI=np.zeros(len(x),bool); isI[np.unique(shapely.STRtree(lg).query(shapely.points(x,z),predicate='intersects')[0])]=True
ck=np.array([str(v) for v in b['class']])[bi]; isI|=np.isin(ck,['industrial','warehouse','factory','hangar','manufacture','greenhouse']); isI|=np.hypot(x,z-1800)>9000
n0=ind.sum(); ind=ind.astype(bool)&isI&~shop&(np.hypot(x-300,z-1700)>1800)
print('sanayi',n0,'->',ind.sum()); ind=ind.astype(int)
# --- bina paketi
M=256;cs=80000/M; hd={}
for i in range(len(x)): hd.setdefault(bi[i],i)
lead=np.array([hd[q] for q in bi]); 
gx=(x+40000)/cs;gz=(z+40000)/cs;cell=gz.astype(int)*M+gx.astype(int); o=np.lexsort((-(w*d),lead,gx[lead]%1,cell)); 
bi,x,z,w,d,a,h,ind,gx,gz,cell,shop=[v[o] for v in (bi,x,z,w,d,a,h,ind,gx,gz,cell,shop)]
same=np.r_[False,(bi[1:]==bi[:-1])&(cell[1:]==cell[:-1])]
cnt=np.bincount(cell,minlength=M*M).astype('<u2'); sz=lambda v:np.clip(np.round(np.sqrt(np.maximum(v,1))*16),0,255).astype('u1')
fx=np.clip((gx%1*1024).astype(int),0,1023);fz=np.clip((gz%1*1024).astype(int),0,1023);a=a%math.pi
cols=[(fx>>2).astype('u1'),(fz>>2).astype('u1'),sz(w),sz(d),(np.round(a/math.pi*128).astype(int)%128).astype('u1')|(ind.astype('u1')<<7),np.clip(np.round(h/.75),1,255).astype('u1'),((fx&3)|(fz&3)<<2|shop.astype(int)<<4|same.astype(int)<<5).astype('u1')]
b=defl(cnt.tobytes()+b''.join(q.tobytes() for q in cols)); open('p/bld4.bin','wb').write(b); print('bina',len(x),len(b)//1024,'KB','parca',same.sum())
# --- tabela paketi: 100 m hücre sırası, 0.25 m adım
out.sort(key=lambda q:(int((q[1]+40000)//200),int((q[0]+40000)//200),q[0])); x4=np.array([round(q[0]*4) for q in out]);z4=np.array([round(q[1]*4) for q in out])
zz=lambda v:(lambda q:np.where(q>=0,2*q,-2*q-1).astype('<u4'))(np.diff(np.r_[0,v]))
by=lambda v:b''.join(((v>>k)&255).astype('u1').tobytes() for k in (0,8,16))
raw=np.uint32(len(out)).tobytes()+by(zz(x4))+by(zz(z4))+np.array([round(q[2]/(2*math.pi)*256)%256 for q in out],'u1').tobytes()+np.array([min(255,round(q[3]*20)) for q in out],'u1').tobytes()+np.array([q[4] for q in out],'u1').tobytes()+'\n'.join(q[5] for q in out).encode()
open('p/adlar.txt','w').write('\n'.join(q[5] for q in out)); b=defl(raw); open('p/tabela.bin','wb').write(b); print('tabela paketi',len(b)//1024,'KB'); import collections; print(collections.Counter(N[q[4]&31] for q in out)); print(' | '.join(q[5] for q in out if math.hypot(q[0]-300,q[1]-1900)<220)[:1500])
