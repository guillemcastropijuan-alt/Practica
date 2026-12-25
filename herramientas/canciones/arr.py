import sys,re,os,subprocess;sys.path.insert(0,'.');sys.path.insert(0,'..')
import mabc
from fractions import Fraction as F
Q=4
QUAL={'':(0,4,7),'m':(0,3,7),'7':(0,4,7,10),'m7':(0,3,7,10),'dim':(0,3,6)}
def chord(n):
    m=re.match(r'([A-G])([#b]?)(.*)',n);r=mabc.LET[m[1]]+{'#':1,'b':-1,'':0}[m[2]]
    return r%12,QUAL[m[3]]
def load():
    o=[]
    for b in open(os.path.dirname(os.path.abspath(__file__))+'/pop.abc').read().split('\n#')[1:]:
        h,_,r=b.partition('\n');h=h.split('|');T=mabc.parse(r);T.id,T.title,T.origin,T.group=h[0],h[1],h[2],h[3];T.bpm=int(h[4]);T.to=int(h[5]);T.about=h[6]
        o.append(T)
    return o
def prep(T):
    s=(T.to-T.f)*7%12                       # semitonos para ir a la tonalidad de destino
    mel=mabc.melody(T);ps=[p for _,p,_ in mel if p is not None]
    best=min((s-24,s-12,s,s+12),key=lambda k:abs((min(ps)+max(ps))/2+k-70)+max(0,58-min(ps)-k)*2+max(0,max(ps)+k-84)*2)
    T.shift=best;T.fif=T.to
    T.mel=[(t*Q,d*Q,p+best) for d,p,t in mel if p is not None]
    T.bar=F(*T.M)*Q
    b0=sum(x[0] for x in T.bars[0])*Q;T.pick=b0 if b0<T.bar else F(0)
    T.end=sum(sum(x[0] for x in b) for b in T.bars)*Q
    T.ch=[]
    for t,n in T.chords:
        r,q=chord(n);T.ch.append((t*Q,(r+best)%12,q))
    # tramos de acorde partidos por compás
    seg=[];bars=[]
    t=T.pick
    while t<T.end: bars.append((t,min(t+T.bar,T.end)));t+=T.bar
    T.barlist=([(F(0),T.pick)] if T.pick else [])+bars
    for a,b in bars:
        cs=[c for c in T.ch if a<c[0]<b];act=[c for c in T.ch if c[0]<=a]
        pts=([(a,act[-1])] if act else [])+[(c[0],c) for c in cs]
        for i,(x,c) in enumerate(pts): seg.append((x,(pts[i+1][0] if i+1<len(pts) else b),c[1],c[2],i==0))
    T.seg=seg
def low(T,a,b): return min([p for t,d,p in T.mel if t<b and t+d>a] or [72])
def put(pc,lo,hi,near):
    c=[p for p in range(lo,hi+1) if p%12==pc];return min(c,key=lambda p:abs(p-near)) if c else None
def arrange(T,lev):
    """→ derecha, izquierda: [(t,dur,[midi])], pedal [(a,b)]"""
    beat=F(3,2) if T.M in((6,8),(9,8),(12,8)) else F(1,2) if T.M==(3,8) else F(1)
    R=[(t,d,[p]) for t,d,p in T.mel];L=[];P=[];near=48
    last=T.seg[-1]
    for a,b,r,q,first in T.seg:
        top=low(T,a,b)-2;du=b-a;final=(a,b)==(last[0],last[1])
        if lev==1:
            hi=min(57,top);x=put(r,41,max(52,hi),near);near=(x+48)/2
            L.append((a,du,[x]));continue
        if lev==2:
            x=put(r,40,51,46)
            up=[r+q[1],r+q[-1 if len(q)>3 else 2]]          # tercera y quinta (o séptima)
            lim=min(62,top);tr=[]
            for pc in up:
                y=put(pc%12,x+2,min(x+14,lim),x+8)
                if y: tr.append(y)
            tr=sorted(set(tr)) or [put((r+q[2])%12,x+1,x+12,x+7)]
            if final:
                L.append((a,du,sorted({x,x+7}) if q[2]==7 else [x]));P.append((a,b));continue
            n=du/beat
            if n.denominator!=1 or n==1: 
                L.append((a,du,sorted({x}|set(tr)) if max(tr)-x<=12 else tr))
            else:
                n=int(n)
                for k in range(n):
                    if k==0: L.append((a,beat,[x]))
                    elif k==2 and n==4: 
                        y=x-5 if x-5>=36 else x+7
                        L.append((a+2*beat,beat,[y]))
                    else: L.append((a+k*beat,beat,tr))
            continue
        # nivel 3: arpegio con pedal
        x=put(r,36,47,41);fi=x+q[2];ei=x+12;te=x+12+q[1]
        if te>top: te=ei
        if ei>top: ei=fi;te=fi
        P.append((a,b))
        if final:
            L.append((a,du,[x,x+q[2],x+12] if x+12<=top else [x,x+q[2]]));continue
        st=F(1,2)
        n=du/st
        if T.M==(3,8) or n<2 or n.denominator!=1:
            L.append((a,du,[x,x+q[2]] if x+12>top else [x,x+12]));continue
        n=int(n);pat={2:[x,fi],3:[x,fi,te],4:[x,fi,ei,fi],5:[x,fi,ei,te,ei],6:[x,fi,ei,te,ei,fi],8:[x,fi,ei,te,ei,fi,ei,fi]}.get(n) or ([x,fi,ei,te]*4)[:n]
        for k,y in enumerate(pat): L.append((a+k*st,st,[y]))
    if lev==3:
        N=[]
        for t,d,pp in R:
            p=pp[0];sg=[s for s in T.seg if s[0]<=t<s[1]]
            strong=(t-T.pick)%beat==0 and d>=beat if beat==1 else (t-T.pick)%beat==0 and d>=1
            if sg and strong:
                _,_,r,q,_=sg[0];pcs={(r+k)%12 for k in q[:4]}
                c=[y for y in range(p-9,p-2) if y%12 in pcs]
                lhtop=max([z for a,dd,ys in L if a<t+d and a+dd>t for z in ys] or [0])
                c=[y for y in c if y>lhtop+1]
                if c and p%12 in pcs:
                    y=max(c) if d<2 else max(c,key=lambda y:(3<=p-y<=9,-(abs(p-y-8.5) if d>=2 else 0)))
                    pp=[y,p]
                    if d>=2:
                        m=[z for z in c if z not in pp and z>y+1]
                        if m and p-y<=9: pp=[y,m[0],p] if p-m[0]>2 else pp
                elif c and p-max(c) in(3,4,8,9): pp=[max(c),p]
            N.append((t,d,pp))
        R=N
    return R,L,P
# ---- grabado
NM='c d e f g a b'.split()
def spell(p,f,ch=None):
    """nombre de LilyPond según el acorde y la armadura"""
    pc=p%12;best=None;want=None
    if ch and (pc-ch[0])%12 in ch[1]:
        r=min((x for x in range(-6,12) if x*7%12==ch[0]),key=lambda x:abs(x-f-1.5))
        want=r+{0:0,4:4,3:-3,7:1,10:-2,6:-6}[(pc-ch[0])%12]
    for n,l in enumerate('CDEFGAB'):
        for al in(-1,0,1):
            if (mabc.LET[l]+al)%12==pc:
                q='FCGDAEB'.index(l)-1+7*al       # posición en el círculo de quintas (do=0)
                d=abs(q-(f+2.4)) if want is None else abs(q-want);best=min(best,(d,n,al)) if best else (d,n,al)
    _,n,al=best;o=(p-al)//12-4
    return NM[n]+{1:'is',-1:'es',0:''}[al]+("'"*o if o>0 else ','*-o)
DU=[(F(6),'1.'),(F(4),'1'),(F(3),'2.'),(F(2),'2'),(F(3,2),'4.'),(F(1),'4'),(F(3,4),'8.'),(F(1,2),'8'),(F(3,8),'16.'),(F(1,4),'16'),(F(1,8),'32')]
def split(d):
    o=[]
    while d>0:
        for v,s in DU:
            if v<=d: o.append((v,s));d-=v;break
        else: raise Exception(f'duración {d}')
    return o
def voice(T,ev,fing=None,pedal=None):
    out=[];i=0;ev=sorted(ev);k=0
    cur=[(t,t+d,ps,j) for j,(t,d,ps) in enumerate(ev)]
    ped={};off={}
    for a,b in pedal or []: ped[a]=1;off[b]=1
    for a,b in T.barlist:
        t=a;s=[]
        while t<b:
            e=next((c for c in cur if c[0]<=t<c[1]),None)
            if e is None:
                nx=min([c[0] for c in cur if c[0]>t]+[b]);z=min(nx,b)-t
                for v,n in split(z): s.append('r'+n)
                t=min(nx,b);continue
            z=min(e[1],b)-t;first=e[0]==t
            for j,(v,n) in enumerate(split(z)):
                cc=[c for c in T.seg if c[0]<=t<c[1]];ps=[spell(p,T.fif,(cc[0][2],cc[0][3]) if cc else None) for p in e[2]]
                fg=fing.get(e[3]) if fing and first and j==0 else None
                body='<'+' '.join(x+(f'-{fg[u]}' if fg else '') for u,x in enumerate(ps))+'>'+n
                mark=''
                if pedal and first and j==0 and t in ped: mark=('\\sustainOff' if t in off else '')+'\\sustainOn'
                tie='~' if t+v<e[1] else ''
                s.append(body+tie+mark);t+=v
        out.append(' '.join(s)+' |')
    return '\n'.join(out)
KEY={-6:'ges',-5:'des',-4:'aes',-3:'ees',-2:'bes',-1:'f',0:'c',1:'g',2:'d',3:'a',4:'e'}
LV={1:'Fácil',2:'Medio',3:'Difícil'}
def ly(T,lev,R,L,P,fr=None,fl=None):
    pk=f'\\partial {split(T.pick)[0][1]}' if T.pick and len(split(T.pick))==1 else (f'\\partial 32*{int(T.pick*8)}' if T.pick else '')
    hd=f"\\key {KEY[T.fif]} \\major \\time {T.M[0]}/{T.M[1]} {pk}"
    q=lambda s:s.replace('"','\\"')
    return f'''\\version "2.25.12"
#(set-global-staff-size 20)
\\header {{ title = "{q(T.title)}" composer = "{q(T.origin)}" arranger = "Arreglo de Práctica · nivel {LV[lev].lower()}" tagline = ##f }}
\\paper {{ #(set-paper-size "a4") indent = 0 ragged-last-bottom = ##t system-system-spacing.basic-distance = #17 }}
\\score {{ \\new PianoStaff <<
 \\new Staff {{ \\clef treble {hd} \\set fingeringOrientations = #'(up) \\override Fingering.font-size = #-4
{voice(T,R,fr)} \\bar "|." }}
 \\new Staff {{ \\clef bass {hd} \\set fingeringOrientations = #'(down) \\override Fingering.font-size = #-4
{voice(T,L,fl,P if lev==3 else None)} \\bar "|." }}
>> \\layout {{ \\context {{ \\Score \\override SpacingSpanner.base-shortest-duration = #(ly:make-moment 1/8) }} }} }}
'''
if __name__=='__main__':
    os.makedirs('out',exist_ok=True)
    for T in load():
        try:
            prep(T)
            for lev in(1,2,3): R,L,P=arrange(T,lev);ly(T,lev,R,L,P)
            print(T.id,'tono',T.fif,'desplaza',T.shift,'rango',min(p for _,_,p in T.mel),max(p for _,_,p in T.mel),'compases',len(T.barlist))
        except Exception as e: print(T.id,'ERROR',repr(e))
