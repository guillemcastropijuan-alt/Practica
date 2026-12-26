import ctypes as C,numpy as np,pymupdf,glob,json,sys,time,cv2
class N(C.Structure): _fields_=[('beat',C.c_float),('dur',C.c_float),('midi',C.c_int),('hand',C.c_int),('system',C.c_int),('bar',C.c_int),('x',C.c_float),('y',C.c_float),('w',C.c_float),('h',C.c_float),('score',C.c_float)]
class Ln(C.Structure): _fields_=[(k,C.c_float) for k in 'x0 y0 x1 y1 p0 p1 space beat'.split()]+[('firstBar',C.c_int),('bars',C.c_int)]
class Br(C.Structure): _fields_=[(k,C.c_float) for k in 'beat length x0 x1'.split()]+[('line',C.c_int),('ok',C.c_int)]
class Pg(C.Structure): _fields_=[('notes',C.POINTER(N)),('nn',C.c_int),('lines',C.POINTER(Ln)),('nl',C.c_int),('bars',C.POINTER(Br)),('nb',C.c_int),('fifths',C.c_int),('num',C.c_int),('den',C.c_int),('staves',C.c_int),('pitch',C.c_float)]
class St(C.Structure): _fields_=[(k,C.c_int) for k in 'num den fifths started'.split()]
L=C.CDLL('./omr.so');L.omr_read.restype=C.POINTER(Pg);L.omr_read.argtypes=[C.c_void_p,C.c_int,C.c_int,C.c_void_p,C.POINTER(St)];L.omr_free.argtypes=[C.c_void_p]
WT=np.fromfile('omr.bin',np.uint16)
def read(g,s):
    g=np.ascontiguousarray(g,np.uint8);p=L.omr_read(g.ctypes.data,g.shape[1],g.shape[0],WT.ctypes.data,C.byref(s));q=p.contents
    n=[tuple(getattr(q.notes[i],f[0]) for f in N._fields_) for i in range(q.nn)];b=[tuple(getattr(q.bars[i],f[0]) for f in Br._fields_) for i in range(q.nb)];l=[tuple(getattr(q.lines[i],f[0]) for f in Ln._fields_) for i in range(q.nl)]
    r=(n,b,l,(q.fifths,q.num,q.den,q.staves));L.omr_free(p);return r
def img(p,W=1700):
    z=W/p.rect.width;x=p.get_pixmap(matrix=pymupdf.Matrix(z,z),colorspace='gray');return np.frombuffer(x.samples,np.uint8).reshape(x.height,x.stride)[:,:x.width],z
B='/home/claude/practica/contenido/biblioteca/'
def photo(g,seed):
    r=np.random.RandomState(seed);h,w=g.shape;q=np.float32([[0,0],[w,0],[w,h],[0,h]]);d=q+r.uniform(-.012,.012,(4,2)).astype(np.float32)*w
    g=cv2.warpPerspective(g,cv2.getPerspectiveTransform(q,d),(w,h),borderValue=255).astype(np.float32);sh=cv2.resize(r.uniform(.55,1,(3,3)).astype(np.float32),(w,h),interpolation=cv2.INTER_CUBIC);g=(40+g*.8)*sh+r.normal(0,5,g.shape);return cv2.GaussianBlur(np.clip(g,0,255),(0,0),.9).astype(np.uint8)
def evalp(i,ph=False,verbose=False):
    T=json.load(open(B+i+'.score.json'));d=pymupdf.open(B+(T.get('pdf') or i)+'.pdf');th={}
    for a in T['notes']:
        v=T['visits'][a[4]];ln=T['lines'][v[1]];th.setdefault((ln[0],a[5],a[6]),(a[0]/1000,a[2],a[3],a[4],v[1]))
    s=St();tot=hit=mid=hand=0;extra=0;oo=on=0;bars=okb=0;t=0;dbg=[]
    for k in range(len(d)):
        tr=[(key[1]/10,key[2]/10)+v for key,v in th.items() if key[0]==k]
        g,z=img(d[k]);
        if ph: g=photo(g,k)
        t0=time.time();n,b,l,inf=read(g,s);t+=time.time()-t0
        if not tr: continue
        ys=[q[1] for q in tr];bars+=len(b);okb+=sum(q[5] for q in b);used=set();m=[]
        for q in tr:
            sp=T['sp'];best=None
            for j,a in enumerate(n):
                if j in used: continue
                dx=abs((a[6]+a[8]/2)/z-q[0]-.6*sp);dy=abs((a[7]+a[9]/2)/z-q[1])
                if dx<(1.2 if ph else .8)*sp and dy<(.9 if ph else .35)*sp:
                    c=dx+2*dy
                    if best is None or c<best[0]: best=(c,j)
            tot+=1
            if best: used.add(best[1]);a=n[best[1]];hit+=1;mid+=a[2]==q[3];hand+=a[3]==q[4];m.append((q[2],a[0],q[5],a[5],q[6],a[2],q[3]))
        extra+=len(n)-len(used)
        # pasos entre notas seguidas del mismo trozo
        by={}
        for q in m: by.setdefault(q[2],[]).append(q)
        for v in by.values():
            v.sort()
            for a,b_ in zip(v,v[1:]): on+=1;e=abs((b_[0]-a[0])-(b_[1]-a[1]))<.07;oo+=e
    return dict(id=i,tot=tot,hit=hit,midi=mid,hand=hand,extra=extra,on=on,oo=oo,bars=bars,okb=okb,t=round(t,1),inf=inf)
if __name__=='__main__':
    ph='foto' in sys.argv;ids=[a for a in sys.argv[1:] if a!='foto'] or [f.split('/')[-1][:-11] for f in sorted(glob.glob(B+'*.score.json')) if not f.endswith(('-1-1.score.json','-1-2.score.json','luna-1.score.json'))]
    S={}
    for i in ids:
        r=evalp(i,ph);print(f"{i:28s} cabezas {r['hit']/max(1,r['tot']):.3f} tono {r['midi']/max(1,r['hit']):.3f} mano {r['hand']/max(1,r['hit']):.3f} sobra {r['extra']/max(1,r['tot']):.3f} ritmo {r['oo']/max(1,r['on']):.3f} compases {r['okb']}/{r['bars']} {r['t']}s {r['inf']}",flush=True)
        for k,v in r.items():
            if isinstance(v,(int,float)): S[k]=S.get(k,0)+v
    print('TOTAL',{k:round(S[a]/S[b],4) for k,a,b in [('cab','hit','tot'),('tono','midi','hit'),('sobra','extra','tot'),('ritmo','oo','on'),('comp','okb','bars')]},S['t'])
