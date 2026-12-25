import re
from fractions import Fraction as F
LET={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11};ORD='CDEFGAB'
MODE={'':0,'maj':0,'ion':0,'mix':-1,'dor':-2,'m':-3,'min':-3,'aeo':-3,'phr':-4,'loc':-5,'lyd':1}
FIF={'C':0,'G':1,'D':2,'A':3,'E':4,'B':5,'F#':6,'C#':7,'F':-1,'Bb':-2,'Eb':-3,'Ab':-4,'Db':-5,'Gb':-6,'Cb':-7}
def fifths(k):
    k=k.strip();m=re.match(r'([A-G][#b]?)\s*([a-zA-Z]*)',k)
    if not m: return 0
    q=m[2].lower()[:3];q='m' if m[2]=='m' else q
    return FIF.get(m[1],0)+MODE.get(q,0)
def ks(f):
    d={}
    for i in range(abs(f)): d['FCGDAEB'[i] if f>0 else 'BEADGCF'[i]]=1 if f>0 else -1
    return d
class Tune: pass
def parse(txt):
    """→ Tune: bars=[[(dur,midi|None,tie)]], chords=[(t,name)], M,(fifths)"""
    T=Tune();T.M=(4,4);T.f=0;T.key='C';L=None;body='';T.title=''
    inb=0
    for l in txt.split('\n'):
        l=re.sub(r'%.*','',l)
        m=re.match(r'^([A-Za-z]):\s*(.*)',l)
        if m and m[1]!='|' and not(inb and m[1] not in 'KMLwWPNVQRTIr'):
            if m[1]=='T' and not T.title: T.title=m[2]
            if inb and m[1] in 'KML': body+=f'[{m[1]}:{m[2]}]';continue
            if m[1]=='M': 
                z=m[2].strip();T.M=(4,4) if z.startswith('C') and '|' not in z else (2,2) if z.startswith('C|') else tuple(map(int,re.match(r'(\d+)/(\d+)',z).groups())) if re.match(r'(\d+)/(\d+)',z) else (4,4)
            if m[1]=='L': 
                z=re.match(r'(\d+)/(\d+)',m[2]);L=F(int(z[1]),int(z[2])) if z else None
            if m[1]=='K': T.key=m[2];T.f=fifths(m[2]);inb=1
            continue
        if inb: body+=l.rstrip('\\')+' '
    if L is None: L=F(1,8) if F(*T.M)>=F(3,4) else F(1,16)
    sig=ks(T.f);acc={};bars=[[]];chords=[];t=F(0);tup=0;tr=F(1);broken=None;i=0;prev=None
    b=body;tok=re.compile(r'"([^"]*)"|\{[^}]*\}|![^!]*!|\+[a-z]+\+|\[([KMLVPQ]):([^\]]*)\]|(\(\d)(?::\d*)*|(:?\|[\]\|:]*:?\s*\d?|::|\[\d[,\d]*|\[\|)|(\[)|(\])|([\^_=]*)([A-Ga-g])([,\']*)(\d*)(/*)(\d*)|([zxZ])(\d*)(/*)(\d*)|(>+|<+)|(-)|(.)',re.S)
    inch=0;ch=[];T.marks=[]
    def add(d,p):
        nonlocal t,tup,broken,prev
        if tup>0: d=d*tr;tup-=1
        if broken: d=d*broken;broken=None
        bars[-1].append([d,p,False,t]);t+=d
    def dur(n,s,m):
        d=F(int(n)) if n else F(1)
        if m: d=d/int(m)
        elif s: d=d/2**len(s)
        return d*L
    for m in tok.finditer(b):
        g=m.groups()
        if g[0] is not None: 
            if re.match(r'[A-G]',g[0]): chords.append((t,g[0]))
        elif g[1]:
            if g[1]=='K': sig=ks(fifths(g[2]));acc={}
            if g[1]=='L':
                z=re.match(r'(\d+)/(\d+)',g[2]);L=F(int(z[1]),int(z[2]))
        elif g[3]: n=int(g[3][1]);tup=n;tr={2:F(3,2),3:F(2,3),4:F(3,4),6:F(1,3)}.get(n,F(1))
        elif g[4]:
            acc={}
            if bars[-1]: bars.append([])
            T.marks.append((t,g[4].strip()))
        elif g[5]: inch=1;ch=[]
        elif g[6]:
            if inch and ch: add(max(c[0] for c in ch) if 0 else ch[0][0],max(c[1] for c in ch))
            inch=0
        elif g[8]:
            a,l,o=g[7],g[8],g[9];up=l.upper()
            if a: acc[up]=a.count('^')-a.count('_')
            al=acc.get(up,sig.get(up,0));p=60+LET[up]+al+(12 if l.islower() else 0)+12*o.count("'")-12*o.count(',')
            d=dur(*g[10:13])
            if inch: ch.append((d,p))
            else: add(d,p)
        elif g[13]: add(dur(*g[14:17]),None)
        elif g[17]:
            k=len(g[17]);x=F(1,2**k)
            if bars[-1]:
                e=bars[-1][-1];up=g[17][0]=='>';old=e[0];e[0]=old*(2-x) if up else old*x;t+=e[0]-old;broken=x if up else 2-x
        elif g[18]:
            if bars[-1]: bars[-1][-1][2]=True
    if not bars[-1]: bars.pop()
    T.bars=bars;T.chords=chords;return T
def melody(T):
    o=[]
    tie=False
    for b in T.bars:
        for d,p,ti,t in b:
            if tie and o and o[-1][1]==p: o[-1][0]+=d
            else: o.append([d,p,t])
            tie=ti
    return o
