import sys,os,re,json,pickle,shutil,glob,warnings,subprocess;warnings.filterwarnings('ignore')
sys.path[:0]=['/tmp/score','/tmp/fing','pop','/home/claude/practica/herramientas']
import align,export,join,ped,ft,mido,pymupdf
B='/home/claude/practica/contenido/biblioteca/'
NOPED=re.compile(r'^(bach|handel|rameau|czerny|clementi|kuhlau|burgmuller|mozart|joplin|schubert-momento|schumann-(marcha|cazador|jinete|gallina|ruprecht|importante|campesino|pequena|cancion|melodia|popular|siciliana|segadores)|chaikovski-(soldados|rusa|francesa)|beethoven-(49|sonata|minueto|79|luna-2)|grieg-(montana|gnomos))')
def par():
    p=json.load(open('par1f.json'));import ctypes
    SP=(ctypes.c_double*60).in_dll(ft.L,'SP');H=(ctypes.c_double*5).in_dll(ft.L,'home')
    for i in range(29): ft.PR[i]=p[i]
    for i in range(60): SP[i]=p[29+i]
    for i in range(5): H[i]=p[89+i]
def order(L): return sorted(range(len(L)),key=lambda i:(L[i][0],L[i][1],L[i][3]))
def hands(N):
    """N=[[t,d,m,h,f]]: pasa a la otra mano lo que una sola no alcanza"""
    by={}
    for i,n in enumerate(N): by.setdefault((round(n[0],3),n[3]),[]).append(i)
    moved=0;hard=0
    for (t,h),ix in list(by.items()):
        ms=sorted(N[i][2] for i in ix)
        if len(ms)<2: continue
        lim=16
        while ms[-1]-ms[0]>lim or len(ms)>5:
            o=1-h;ot=[N[i][2] for i in by.get((t,o),[])]+[n[2] for n in N if n[3]==o and n[0]<t-.01 and n[0]+n[1]>t+.05][:0]
            # la derecha cede las graves; la izquierda, las agudas
            c=min(ix,key=lambda i:N[i][2]) if h==0 else max(ix,key=lambda i:N[i][2])
            z=ot+[N[c][2]]
            if max(z)-min(z)<=lim and len(z)<=5 and N[c][4]==0:
                N[c][3]=o;ix.remove(c);by.setdefault((t,o),[]).append(c);moved+=1;ms=sorted(N[i][2] for i in ix)
                if len(ms)<2: break
            else: hard+=1;break
    return moved,hard
def fingers(N):
    for h in(0,1):
        ix=[i for i in range(len(N)) if N[i][3]==h]
        if not ix: continue
        # acordes con dedos impresos incoherentes: fuera
        lock=[N[i][4] for i in ix]
        g={}
        for k,i in enumerate(ix): g.setdefault(round(N[i][0],3),[]).append(k)
        for ks in g.values():
            f=[(N[ix[k]][2],lock[k]) for k in ks if lock[k]];f.sort(reverse=h==1);v=[x for _,x in f]
            if any(b<=a for a,b in zip(v,v[1:])):
                for k in ks: lock[k]=0
        r=ft.run([N[i] for i in ix],1-2*h,lock)
        for k,i in enumerate(ix): N[i][5]=int(r[k]);N[i][4]=lock[k]
def write(id,out,al,N,pedal,bar,pick,pdfname=None):
    """al = tupla de align; N en el orden de L"""
    D,tot=export.export(id,out['pdf'],al)
    L=al[4];q=al[3]
    # la exportación omite notas sin cabeza: rehago mano mirando la tecla
    H={}
    for n in N: H.setdefault((round(n[0]*1000),n[2]),[]).append(n[3])
    for t in D['notes']:
        v=H.get((t[0],t[2]));t[3]=v[0] if v and len(set(v))==1 else (t[3] if t[3] in(0,1) else 0) if not v else v[0]
    o=order(L)
    D['dedos']=''.join(str(N[i][5]) for i in o);D['manos']=''.join('di'[N[i][3]] for i in o)
    D['compas']=bar;D['anacrusa']=pick
    if pedal: D['pedal']=[[round(a*1000),round(b*1000)] for a,b in pedal]
    if pdfname: D['pdf']=pdfname
    json.dump(D,open(B+id+'.score.json','w'),separators=(',',':'))
    FIN[id]=[(n[0],n[2],n[3],n[5]) for n in N]
    pickle.dump(FIN[id],open('/home/claude/bib/w/fin-'+id+'.pkl','wb'))
    return len(D['notes']),tot
FIN={}
def strip(src,dst):
    d=pymupdf.open(src)
    for p in d:
        for a in p.get_links(): p.delete_link(a)
    d.save(dst,garbage=4,deflate=True,clean=True)
def meter(mid):
    m=mido.MidiFile(mid);ts=next((x for t in m.tracks for x in t if x.type=='time_signature'),None)
    return (ts.numerator*4/ts.denominator,1.5 if ts.denominator==8 and ts.numerator%3==0 else .5 if ts.denominator==8 and ts.numerator==3 else 1.0) if ts else (4.0,1.0)
def pickup(i,bar):
    from fractions import Fraction as F
    b=[]
    for l in open(f'w/{i}/out.ev'):
        p=l.split('\t')
        if p[0]=='B': b.append(F(p[1].split(':')[0]))
    b=sorted(x for x in set(b) if x>0);f=float(b[0])*4 if b else 0
    return f if f<bar-1e-6 else 0.0
def guides():
    """dedos de las clases guiadas de la app, revisadas a mano: {pieza:{mano:[(beat,midi,dedo)]}}"""
    import fing
    s=open('/home/claude/practica/Practica/Models/PieceGuides.swift').read();D={}
    for blk in re.split(r'\n        make\(',s)[1:]:
        i=re.match(r'"([^"]+)"',blk)[1];m=re.search(r'right: "([^"]+)",\s*left: "([^"]+)"',blk,re.S)
        if m: D[i]={0:[(x[0],x[2],x[3]) for x in fing.parse(m[1])],1:[(x[0],x[2],x[3]) for x in fing.parse(m[2])]}
    return D
MOTIF={'beethoven-para-elisa':[(0,[76,75,76,75,76,71,74,72,69],[5,4,5,4,5,2,4,3,1])]}
def lockmore(id,N,G):
    for h,L in G.get(id,{}).items():
        P=[]
        for b,m,f in L:
            z=[n for n in N if n[3]==h and n[2]==m and abs(n[0]-b)<.02];P.append(z[0] if z else None)
        bad={k for k,(b,m,f) in enumerate(L) if P[k] and P[k][4] and P[k][4]!=f}
        for k,(b,m,f) in enumerate(L):
            # cerca de un desacuerdo con el editor no vale el dedo de la clase
            if P[k] and not P[k][4] and not any(abs(k-j)<=3 for j in bad): P[k][4]=f
    for h,ms,fs in MOTIF.get(id,[]):
        ix=sorted((i for i in range(len(N)) if N[i][3]==h),key=lambda i:(N[i][0],N[i][2]));p=[N[i][2] for i in ix]
        for k in range(len(p)-len(ms)+1):
            if p[k:k+len(ms)]==ms:
                for u,f in enumerate(fs): N[ix[k+u]][4]=f
def spread(N):
    """un pasaje que se repite igual lleva los mismos dedos"""
    import collections;tot=0
    for h in(0,1):
        on={}
        for i,n in enumerate(N):
            if n[3]==h: on.setdefault(round(n[0],2),[]).append(i)
        T=sorted(on);sg=[tuple(sorted(N[i][2] for i in on[t])) for t in T];seen=collections.defaultdict(list)
        for k in range(len(T)):
            w=tuple(sg[max(0,k-2):k+3]) if 2<=k<len(T)-2 else None
            if w:
                for i in on[T[k]]: seen[w,N[i][2]].append(i)
        for ix in seen.values():
            f=collections.Counter(N[i][4] for i in ix if N[i][4])
            if f and len(ix)>1:
                b=f.most_common(1)[0][0]
                for i in ix:
                    if not N[i][4]: N[i][4]=b;tot+=1
    return tot
def satie(N):
    """Gymnopédies: el acorde del segundo tiempo es de la izquierda; la derecha solo canta"""
    k=0
    for n in N:
        if n[3]==0 and n[1]>=1.8 and abs(n[0]%3-1)<.02:
            g=[x for x in N if abs(x[0]-n[0])<.02 and x[1]>=1.8]
            if len(g)>=3 and n[2]<=max(x[2] for x in g) and (n[2]<max(x[2] for x in g) or max(x[2] for x in g)<=67): n[3]=1;k+=1
    return k
