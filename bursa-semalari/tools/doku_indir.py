import json,urllib.request as u,sys
from concurrent.futures import ThreadPoolExecutor as T
M='asphalt_04 concrete_pavers leafy_grass forest_ground_04 forest_leaves_03 painted_plaster_wall clay_roof_tiles_02 bark_brown_02 rock_face_03 brick_wall_006 concrete_wall_008 corrugated_iron_02'.split()
g=lambda x:u.urlopen(u.Request(x,headers={'User-Agent':'texture-fetch'}),timeout=40).read()
def f(m):
    try:
        j=json.loads(g(f'https://api.polyhaven.com/files/{m}')); o=[]
        for k,s in (('nor_gl','n'),('Rough','r'),('AO','a'),('Metal','m'))+((('Diffuse','d'),('Displacement','h')) if M.index(m)>8 else ()):
            if k in j:
                e=j[k]['1k'].get('jpg') or j[k]['1k'].get('png'); open(f'ph/{m}_{s}.jpg','wb').write(g(e['url'])); o.append(s)
        return m,o
    except Exception as e: return m,'HATA '+str(e)[:80]
for r in T(6).map(f,M): print(r)
