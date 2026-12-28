"""Windows. House and coop: every pane gets its own frame of reference, so shaders/window.gdshader can draw a room behind it. Store: real openings, since there is a real shop inside. Run once on models that still have plain ones."""
import sys, os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from build import *
def rooms(name,kind): # uv2 = place in the window (0-1), colour = width / 4 m, height / 4 m, window number, room kind
    ps=read(name); p=next(q for q in ps if q['mat']=='window'); P=p['pos']; I=p['idx'].reshape(-1,3); V,inv=np.unique(P.round(3),axis=0,return_inverse=True); inv=inv.ravel(); g=np.arange(len(V))
    for _ in range(12):
        for t in inv[I]: g[t]=g[t].min()
    g=g[inv]; uv2=np.zeros((len(P),2)); col=np.zeros((len(P),4)); G=np.random.default_rng(11)
    for k in np.unique(g):
        s=g==k; lo,hi=P[s].min(0),P[s].max(0); N=np.where(s)[0]; seed=G.uniform(.02,.98)
        for i in N:
            a=int(np.argmax(abs(p['nor'][i]))); e=2 if a==0 else 0; sg=np.sign(p['nor'][i][a]); w=hi[e]-lo[e]; u=(P[i][e]-lo[e])/max(w,1e-6); right=(-1 if sg>0 else 1) if a==0 else (1 if sg>0 else -1) # u runs to the right as you look at the glass
            uv2[i]=(u if right>0 else 1-u,(P[i][1]-lo[1])/(hi[1]-lo[1])) if a!=1 else (0,0); col[i]=(w/4,(hi[1]-lo[1])/4,seed,kind/4)
    p['uv2']=uv2; p['col']=col; print(name,len(np.unique(g)),'windows'); glb.write(name,ps)
def store():
    ps=read('store'); sd=next(q for q in ps if q['mat']=='siding'); T=sd['pos'][sd['idx'].reshape(-1,3)]; front=(abs(T[:,:,2]-6)<.13).all(1)&(abs(T[:,:,0])>1.99).all(1)&(T[:,:,1]<4.21).all(1); t=sd['col'][np.unique(sd['idx'].reshape(-1,3)[front])][:,:3].mean(0); print('store wall colour',t.round(3),front.sum()); sd['idx']=sd['idx'].reshape(-1,3)[~front].ravel(); ps=[q for q in ps if q['mat']!='window']
    for a,b in ((-8,-2),(2,8)):
        c=(a+b)/2; H=(c-1.7,c+1.7,.95,2.85); [wall('z',6+.1*s,s,a,b,0,4.2,[H],'siding',t) for s in (1,-1)]; window('z',6.1,1,H,(4,2),TRIM=(.42,.40,.34)); box((a if a>-8 else -2,2.1,6),(.004,2.1,.1),t,'siding')
        [box((c,y,5.93),(1.7,.012,.09),PINE,grain=0) for y in (.96,)]; [box((c-1.4+i*.34,.975+h,5.93),(.075,h,.055),k,'cloth') for i,(h,k) in enumerate(zip((.13,.10,.16,.09,.14,.11,.15,.10,.13),((.40,.05,.03),(.46,.40,.24),(.08,.18,.22),(.50,.34,.08),(.10,.20,.08),(.44,.42,.36),(.36,.06,.04),(.07,.12,.24),(.48,.32,.10))))]
    new=parts(); glb.shade(new,rays=64,reach=1.1,floor=False); have={q['mat']:q for q in ps}
    for n in new:
        o=have.get(n['mat'])
        if o is None: ps.append(n); continue
        for k in('pos','nor','uv','col'): n[k]=np.r_[o[k],n[k]]
        o['idx']=np.r_[o['idx'],n['idx']+len(o['pos'])]; [o.__setitem__(k,n[k]) for k in('pos','nor','uv','col')]
    glb.write('store',ps)
rooms('house',0); rooms('coop',2); store()
