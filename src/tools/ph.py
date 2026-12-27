import json,sys,os,urllib.request as U,concurrent.futures as F
H={'User-Agent':'meridian-flats-build'}
def J(a):
    p=f'/opt/ph/f_{a}.json'
    if not os.path.exists(p): open(p,'wb').write(U.urlopen(U.Request('https://api.polyhaven.com/files/'+a,headers=H),timeout=60).read())
    return json.load(open(p))
def dl(u,p):
    if os.path.exists(p): return
    os.makedirs(os.path.dirname(p),exist_ok=True); open(p+'.t','wb').write(U.urlopen(U.Request(u,headers=H),timeout=300).read()); os.rename(p+'.t',p)
def model(a,res='1k'):
    g=J(a)['gltf']; r=res if res in g else sorted(g)[0]; g=g[r]['gltf']; d=f'/opt/ph/m/{a}/'; dl(g['url'],d+a+'.gltf'); [dl(v['url'],d+k) for k,v in g['include'].items()]
def tex(a,res='2k'):
    j=J(a)
    for k,n in (('Diffuse','d'),('nor_gl','n'),('Rough','r'),('Displacement','h'),('AO','a')):
        if k in j and res in j[k] and 'jpg' in j[k][res]: dl(j[k][res]['jpg']['url'],f'/opt/ph/t/{a}_{n}.jpg')
def hdri(a,res='4k'): dl(J(a)['hdri'][res]['hdr']['url'],f'/opt/ph/h/{a}.hdr')
if __name__=='__main__':
    f={'m':model,'t':tex,'h':hdri}[sys.argv[1]]
    with F.ThreadPoolExecutor(6) as e:
        for a,x in zip(sys.argv[2:],[e.submit(f,a) for a in sys.argv[2:]]):
            try: x.result()
            except Exception as q: print(a,'FAILED',q)
