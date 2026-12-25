import sys,os,re,pickle,json,bisect
from fractions import Fraction as F
import warnings;warnings.filterwarnings('ignore')
import fitz,mido
def evs(f):
    N={};FG=[];P=[];V=[]
    if not os.path.exists(f): return N,FG,P
    for l in open(f):
        p=l.rstrip('\n').split('\t')
        if p[0]=='N':
            m,g=p[1].split(':');o=p[5]
            N.setdefault(o,[]).append((F(m),F(g),int(p[2]),p[4],[int(x) for x in p[6].split(',') if x.isdigit()]))
        elif p[0]=='F' and p[2].isdigit(): m,g=p[1].split(':');FG.append((F(m),F(g),int(p[2]),p[3],p[4]))
        elif p[0]=='P': P.append((F(p[1].split(':')[0]),int(p[2]),p[3]))
    return N,FG,P
def load(i,mid=None):
    """[(beat,dur,midi,mano,dedo impreso,momento)], pedal [(baja,sube)]"""
    w='w/'+i;r=pickle.load(open(w+'/al.pkl','rb'));P,cols,S,q,L,O,path,res,j=r[1:]
    N,FG,PD=evs(w+'/out.ev')
    # dedos sueltos (fuera del acorde)
    by={}
    for o,v in N.items():
        f,l,c=o.split(':')
        for x in v: by.setdefault((x[0],x[1],x[3]),[]).append((f,int(l),int(c),x[2],o))
    extra={}
    G={}
    for m,g,d,s,o in FG: G.setdefault((m,g,s),[]).append((d,o))
    for k,ds in G.items():
        c=by.get(k)
        if not c: continue
        for d,o in ds:
            f,l,cc=o.split(':');l=int(l);cc=int(cc)
            z=[x for x in c if x[0]==f and (x[1],x[2])<(l,cc)]
            if not z: continue
            top=max(z,key=lambda x:(x[1],x[2]))
            # ¿acorde? varias notas pegadas antes del dedo
            grp=[x for x in z if x[1]==top[1] and top[2]-x[2]<14] if len(z)>1 else z
            extra.setdefault((k,tuple(sorted(x[4] for x in grp))),[]).append((d,grp))
    PR={}
    for (k,_),ds in extra.items():
        grp=ds[0][1];hand=None
        if len(grp)==1: PR[(grp[0][4],k[0])]=ds[0][0]
        elif len(ds)==len(grp):
            up=k[2]
            PR.setdefault('ch',[]).append((k,sorted((x[3],x[4]) for x in grp),sorted(d for d,_ in ds)))
    ch=PR.pop('ch',[])
    d=fitz.open(w+'/out.pdf');LK=[]
    for pg in d:
        t=[]
        for a in pg.get_links():
            if 'textedit' in a.get('uri',''):
                f=a['uri'].split('/')[-1].split(':');b=a['from'];t.append((b.x0,b.y0,b.x1,b.y1,f"{f[0]}:{f[1]}:{f[2]}"))
        LK.append([x for x in t if x[4] in N])
    org={}
    def link(c,k):
        if (c,k) in org: return org[c,k]
        n=cols[c]['notes'][k];pg=S[cols[c]['sys']]['page'];x=n['x']+n['w']/2;y=n['y'];best=None
        for b in LK[pg]:
            dd=abs((b[0]+b[2])/2-x)+abs((b[1]+b[3])/2-y)
            if best is None or dd<best[0]: best=(dd,b[4])
        org[c,k]=best[1] if best and best[0]<n['s']*.35 else None
        return org[c,k]
    # manos por pista
    tr={}
    for t in L: tr.setdefault(t[3],[]).append(t[1])
    av={k:sum(v)/len(v) for k,v in tr.items()};R={k for k,v in av.items() if v>=60}
    if len(tr)>=2:
        if len(R)==len(tr): R.remove(min(av,key=av.get))
        if not R: R={max(av,key=av.get)}
    out=[];off=None;TM=[]
    for n_,(t,m,du,k) in enumerate(L):
        h=0 if ((k in R) if len(tr)>=2 else m>=60) else 1;f=0;mom=None
        if res[n_]:
            o=link(*res[n_])
            if o:
                c=[x for x in N[o] if x[2]%12==(m-60)%12] or N[o]
                T=F(t,q)/4
                if off is None: x=min(c,key=lambda x:abs(T-x[0]))
                else: x=min(c,key=lambda x:abs(T-x[0]-off))
                mom=x[0]
                if x[1]==0: 
                    off=T-mom;TM.append((T,mom))
                f=(x[4] or [0])[0] or PR.get((o,mom),0)
                if not f:
                    for kk,g,ds in ch:
                        if kk[0]==mom and any(z[1]==o for z in g):
                            ix=[z[1] for z in g].index(o);f=(ds if h==0 else ds[::-1])[ix]
                if not 1<=f<=5: f=0
        out.append((t/q,du/q,m,h,f,mom))
    # pedal escrito, pasado a tiempo real
    if os.path.exists(w+'/ped.json'): ped=json.load(open(w+'/ped.json'))
    else:
        ped=[];down={}
        ev=sorted(set((m,s) for m,s,_ in PD),key=lambda e:(e[0],e[1]*1))   # -1 baja, 1 sube
        # tramos de tiempo con el mismo desfase
        seg=[]
        for T,m in TM:
            o=T-m
            if seg and abs(seg[-1][2]-o)<F(1,64): seg[-1][1]=max(seg[-1][1],m)
            else: seg.append([m,m,o])
        seg=[s for s in seg if s[1]>s[0] or len(seg)==1]
        for z,(a,b,o) in enumerate(seg):
            on=None
            for m,s in sorted(ev,key=lambda e:(e[0],-e[1])):   # primero sube, luego baja
                if m<a or m>b+F(1,1): continue
                if s==1 and on is not None: ped.append((float((on+o)*4),float((m+o)*4)));on=None
                elif s==-1:
                    if on is not None: ped.append((float((on+o)*4),float((m+o)*4)))
                    if m<=b: on=m
        ped.sort()
    return out,ped,dict(q=q)
if __name__=='__main__':
    for f in ('cat.txt','ex.txt'):
        for l in open(f):
            i=l.split('|')[0]
            if not os.path.exists(f'w/{i}/al.pkl'): continue
            try: o,p,_=load(i)
            except Exception as e: print(i,'ERR',repr(e));continue
            print(f"{i:28s} notas {len(o)} con origen {sum(x[5] is not None for x in o)} dedos {sum(x[4]>0 for x in o)} pedales {len(p)} {[(round(a,1),round(b,1)) for a,b in p[:4]]}")
