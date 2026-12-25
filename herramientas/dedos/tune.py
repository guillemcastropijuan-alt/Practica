import ft,numpy as np,ctypes,sys,time,json
seed=int(sys.argv[1]);TT=float(sys.argv[2]);rng=np.random.default_rng(seed)
L=ft.L;SP=(ctypes.c_double*60).in_dll(L,'SP');H=(ctypes.c_double*5).in_dll(L,'home')
D=ft.data();ks=sorted(D);nm=sorted({k[0] for k in ks});te=set(nm[seed%4::4]) if len(sys.argv)<4 else set()
tr={k:v for k,v in D.items() if k[0] not in te};ts={k:v for k,v in D.items() if k[0] in te}
idx=[i for i in range(29) if i not in(24,)]
def get(): return np.array(list(ft.PR)[:29]+list(SP)+list(H))
def put(x):
    for i in range(29): ft.PR[i]=x[i]
    for i in range(60): SP[i]=x[29+i]
    for i in range(5): H[i]=x[89+i]
def ok(x):
    s=x[29:89].reshape(10,6);return (np.diff(s,axis=1)>=-1e-9).all() and (x[:29]>=0).all() and (np.diff(x[89:])>.5).all()
def f(x):
    put(x);a,m,_=ft.score(tr);d=x-x0;return a+.5*m-.004*np.sum((d/sc)**2)/len(d)
x0=get();sc=np.maximum(np.abs(x0)*.5,.4);sc[29:89]=1.;sc[89:]=.5
b=x0.copy();fb=f(b);t0=time.time();sig=.4
print('ini',ft.score(tr)[:2],ft.score(ts)[:2] if ts else '',flush=True);acc=0;n=0
while time.time()-t0<TT:
    k=rng.integers(1,6);y=b.copy();j=rng.choice(94,k,replace=False);y[j]+=rng.normal(size=k)*sc[j]*sig*rng.choice([.3,1,2])
    n+=1
    if not ok(y): continue
    v=f(y)
    if v>=fb:
        if v>fb: acc+=1
        b,fb=y,v
put(b);print('fin',n,acc,ft.score(tr)[:2],ft.score(ts)[:2] if ts else '');json.dump(list(b),open(f'par{seed}{"f" if not ts else ""}.json','w'))
