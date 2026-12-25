"""Lacrimosa (Mozart/Süssmayr): reducción propia para piano desde las cuatro voces y los violines."""
import re,sys;sys.path.insert(0,'pop')
from fractions import Fraction as F
import arr,mabc
G='/home/claude/gredin/sheetmusic/Mozart, Wolfgang Amadeus/Requiem (KV 626)/Lacrimosa.ly'
V='/home/claude/cellist/lilypond-sheet-music/Vl, Vl, Vlc, Kl/Mozart, Wolfgang Amadeus/Lacrimosa/'
IT=dict(do=0,re=1,mi=2,fa=3,sol=4,la=5,si=6);SC=[0,2,4,5,7,9,11]
def rel(txt,ref,it):
    """→ [(t,dur,midi)] en negras"""
    st,o=ref;t=F(0);out=[];d=F(3,2);tie=False
    txt=re.sub(r'%.*','',txt)
    rx=r'\\[a-zA-Z]+|(R)1\.(?:\*(\d+))?|'+(r'\b(do|re|mi|fa|sol|la|si|r)(d|b)?(?![a-z])' if it else r'(?<![a-z\\])([a-hr])(is|es|s)?(?![a-z])')+r"([',]*)[?!]?(\d+)?(\.*)|(~)"
    txt=txt.replace('<a d>','d')
    for m in re.finditer(rx,txt):
        g=m.groups()
        if m[0][0]=='\\': continue
        if g[0]: t+=6*int(g[1] or 1);continue
        if g[7]: tie=True;continue
        n,a,oc,du,dots=g[2],g[3],g[4],g[5],g[6]
        if du: d=F(4,int(du));d=d*F(3,2) if dots else d
        if n!='r':
            if it: s=IT[n];al={'d':1,'b':-1,None:0}[a]
            else:
                if n=='b' and a is None: s,al=6,-1
                elif n=='h': s,al=6,0
                else: s='cdefga'.index(n);al={'is':1,'es':-1,'s':-1,None:0}[a]
            k=o*7+st;c=o*7+s;c=min((c-7,c,c+7),key=lambda x:abs(x-k));c+=7*(oc.count("'")-oc.count(','));st=c%7;o=c//7
            p=SC[st]+al+12*(o+1)
            if tie and out and out[-1][2]==p and out[-1][0]+out[-1][1]==t: out[-1]=(out[-1][0],out[-1][1]+d,p)
            else: out.append((t,d,p))
        tie=False;t+=d
    return out,t
s=open(G).read();ch=[]
for k,r in zip('ABCD',((0,5),(5,4),(0,4),(0,4))):
    b=re.search(r'notes'+k+r' = \{(.*?)\\bar',s,re.S)[1];n,t=rel(b,r,1);assert t==28*6,(k,t);ch.append([(a+12-(12 if a>=18*6 else 0),d,p) for a,d,p in n])
def vf(n,r):
    b=open(V+f'v{n}.ily').read().split('{',1)[1].split('\\bar')[0];x,t=rel(b,r,0);assert t==168,(n,t);return x
v2=vf(2,(0,4));v2=[(t,d,69 if t==2 else p) for t,d,p in v2]   # errata: la, como en la otra voz
vt=vf(3,(0,3));vb=vf(5,(0,3))
S,A,T_,B=ch
def at(v,t): return next((p for a,d,p in v if a<=t<a+d),None)
def on(v,t): return next(((a,d,p) for a,d,p in v if a==t),None)
def fit(p,lo,hi):
    while p<lo: p+=12
    while p>hi: p-=12
    return p
H=F(3,2);E_=F(1,2)
class O: pass
def make():
    T=O();T.id='lacrimosa';T.title='Lacrimosa';T.origin='Wolfgang Amadeus Mozart';T.group='normal';T.M=(12,8);T.fif=-1;T.bpm=36;T.pick=F(0);T.bar=F(6);T.end=F(168)
    T.barlist=[(F(6*i),F(6*i+6)) for i in range(28)];T.custom=build
    T.about='Del Réquiem. Mozart murió con solo los ocho primeros compases escritos, y su alumno Süssmayr la terminó.'
    # 1 = compases con bemoles (la bemol, re bemol)
    fl=[(F(6*a),F(6*b)) for a,b in((10,13),(14,16),(17,18))]
    pts=sorted({F(0),F(168)}|{x for y in fl for x in y});T.seg=[(a,b,1 if any(x<=a<y for x,y in fl) else 0,None,True) for a,b in zip(pts,pts[1:])]
    return T
N0=['c','cis','d','ees','e','f','fis','g','gis','a','bes','b']
def spell(p,f,c=None):
    n=N0[p%12];o=p//12-4
    if c and c[0]==1: n={'gis':'aes'}.get(n,n)
    return n+("'"*o if o>0 else ','*-o)
def build(T,lev):
    R=[];L=[];P=[];near=43
    for t,d,p in S: R.append((t,d,[p]))
    for i in range(112):
        t=H*i;sop=any(a<t+H and a+d>t for a,d,p in S)
        lo=at(B,t)
        if lo is None: lo=at(vb,t)
        f=[x for x in v2 if t<x[0]<t+H];f=[x[2] for x in sorted(f)]
        ten=at(T_,t) or at(vt,t);alt=at(A,t)
        if i>=108: 
            if i==108:
                L+= [(t,F(6),[38,45])] if lev==1 else [(t,F(6),[38,45,50])];P.append((t,t+6))
                if lev>1: R[-1]=(t,F(6),[66,69,74] if lev==3 else [66,74])
            continue
        if not sop:                       # hablan los violines
            q=[p for p in f]
            if i<8: q=[p+(12 if lev==3 and max(f)<=70 and 0 else 0) for p in f]
            for k,p in enumerate(q): R.append((t+E_*(k+1),E_,[fit(p,60,82)]))
            b=fit(lo,40,55);tt=fit(at(vt,t) or ten,b+1,b+12)
            L.append((t,F(1) if lev<3 else H,[b] if lev==1 else [b,tt] if tt-b>2 else [b]));P.append((t,t+H));continue
        if lev==1:
            b=fit(lo,41,53);L.append((t,H,[b]));continue
        rtop=min(p for a,d,p in S if a<t+H and a+d>t)
        x=on(B,t) or (0,0,lo);b=fit(x[2],38,52)
        P.append((t,t+H))
        if lev==2:
            c=set()
            for y in (ten,alt):
                if y is None: continue
                y=fit(y,b+3,b+14)
                if y<rtop-1 and y-b<=12: c.add(y)
            c=sorted(c)
            if len(c)==2 and c[1]-c[0]<3: c=c[:1]
            if c: L+= [(t,E_,[b]),(t+E_,F(1),c)]
            else: L.append((t,H,[b]))
            continue
        # difícil: bajo y suspiro de los violines
        g=[]
        for k,p in enumerate(f):
            y=p
            while y>min(rtop-1,b+15): y-=12
            while y<=b: y+=12
            g.append(y)
        if len(g)==2 and abs(g[0]-g[1])>9:
            z=min((g[1]-12,g[1]+12,g[1]),key=lambda q:abs(q-g[0]) if b<q<rtop else 99);g[1]=z
        L.append((t,E_,[b]));L+=[(t+E_*(k+1),E_,[y]) for k,y in enumerate(g)]
    if lev==3:                            # contralto por debajo de la soprano
        Q=[]
        for t,d,ps in R:
            a=on(A,t);p=ps[-1]
            if len(ps)==1 and a and on(S,t) and d>=F(1):
                y=a[2]
                if y>p: y-=12
                top=max([z for u,e,q in L if u<t+min(d,H) and u+e>t for z in q] or [0])
                if 3<=p-y<=9 and y>top: ps=[y,p]
            Q.append((t,d,ps))
        R=Q
    return R,L,P
