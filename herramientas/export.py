import sys,glob,os,re,json,pickle,shutil,bisect
sys.path[:0]=['/tmp/score','/tmp/fing']
import align,pymupdf as fitz
from songs import clips,META
B='/home/claude/practica/contenido/biblioteca/'
def prefix(q,S):
    """zona de clave + armadura al principio del sistema"""
    g=[z for z in q['G'] if S['up']<=z[2]<S['dn'] and z[1]<S['first']]
    sp=S['sp'];cl=[z for z in g if z[0] in('clefs.G','clefs.F')]
    if not cl: return None
    end=max(z[1] for z in cl)+2.75*sp
    mid=(S['top']+S['bot'])/2;runs=[]
    for up in(True,False):
        a=sorted(z[1] for z in g if z[0].startswith('accidentals') and (z[2]<mid)==up);c0=end;n=[]
        for x in a:
            if x-c0<(1.6*sp if n else 2.2*sp): n.append(x);c0=x
            else: break
        runs.append(n)
    k=min(len(r) for r in runs)
    if k: end=max(r[k-1] for r in runs)+1.15*sp
    return end
def lines(P,cols,S,pdf):
    d=fitz.open(pdf);out=[]
    for si,s in enumerate(S):
        q=P[s['page']];sp=s['sp'];bars=[b for b in s['bars'] if b>s['first']];my=[c for c in cols if c['sys']==si]
        if not my: continue
        pre=prefix(q,s);
        if not bars or bars[-1]<max(c['x'] for c in my): bars.append(s['x1'])
        room=300*sp/5
        cuts=[b for b in bars]
        if len(cuts)==1 and s['x1']-s['x0']>1.3*room:   # sin barras de compás: se corta en el hueco mayor hacia la mitad
            xs=[c['x'] for c in my];m=(xs[0]+xs[-1])/2;z=[(b-a,(a+b)/2+sp*.6) for a,b in zip(xs,xs[1:]) if abs((a+b)/2-m)<.18*(xs[-1]-xs[0])]
            if z: cuts=[max(z)[1]]+cuts
        W=cuts[-1]-s['x0'];pw=(pre-s['x0']) if pre else 0
        k=max(1,round(W/room+.12));best=None
        k=min(k,len(cuts))
        def split(k):       # reparto que hace la línea más ancha lo más estrecha posible
            import itertools
            best=None
            for c in itertools.combinations(range(len(cuts)-1),k-1):
                e=[cuts[i] for i in c]+[cuts[-1]];a=s['x0'];w=0
                for j,x in enumerate(e): w=max(w,x-a+(pw if j else 0));a=x
                if best is None or w<best[0]: best=(w,e)
            return best[1]
        e=split(k);a=s['x0']-2.2*sp
        ch=[x for x in q['G'] if x[0].startswith('clefs') and 'change' in x[0] and s['up']<=x[2]<s['dn']]
        page=d[s['page']]
        words=[fitz.Rect(b['bbox']) for b in page.get_text('dict')['blocks'] if b['type']==0 for l in [0]] 
        spans=[fitz.Rect(sp_['bbox']) for b in page.get_text('dict')['blocks'] if b['type']==0 for l in b['lines'] for sp_ in l['spans'] if sp_['text'].strip() and not any(z in sp_['font'] for z in('mmentaler','feta','Aybabtu'))]
        for j,x in enumerate(e):
            x0=a if j==0 else a-.15*sp;x1=x+(.35*sp if j<len(e)-1 else 1.2*sp)
            DG=('zero','one','two','three','four','five','six','seven','eight','nine','hyphen');ys=[((y-.85*sz,y+.1*sz) if n.replace('fattened.','').startswith(DG) else (y-.9*sz/4,y+.9*sz/4)) for n,xx,y,sz in q['G'] if x0-1<=xx<=x1 and s['up']<=y<s['dn'] and not n.startswith(('brace','pedal'))]
            ys+=[(s['bot'],y+.1*sz) for n,xx,y,sz in q['G'] if x0-1<=xx<=x1 and s['bot']<y<s['dn'] and n.startswith('pedal')]
            ys+=[(a_,b_) for xx,a_,b_,w_ in q['V'] if x0<=xx<=x1 and a_>=s['up']-2 and b_<=s['dn']+2]
            y0=min([s['top']-1.2*sp]+[t[0]-.5*sp for t in ys]);y1=max([s['bot']+1.2*sp]+[t[1]+.6*sp for t in ys])
            for r in spans:
                if r.x1<x0 or r.x0>x1: continue
                if r.y1<s['top']+sp and r.x1>s['x1']-4*sp and r.width>12*sp:   # autor, arriba a la derecha
                    y0=max(y0,r.y1+.3);continue
                if r.y0<y0<r.y1 and y0-r.y0<3*sp: y0=r.y0-1
                if r.y0<y1<r.y1 and r.y1-y1<3*sp: y1=r.y1+1
            y0=max(y0,s['up']-6*sp);y1=min(y1,s['dn']+2*sp)
            p=[s['x0']-2.2*sp,pre] if j and pre and not any(c[1]<x0 for c in ch) else None
            out.append(dict(sys=si,page=s['page'],x0=x0,x1=x1,y0=y0,y1=y1,pre=p));a=x
    return out
def export(name,pdf,r):
    P,cols,S,q,L,O,path,res,j=r;LN=lines(P,cols,S,pdf)
    def lineof(c):
        c=cols[c];x=c['notes'][0]['x']+c['notes'][0]['w']/2
        z=[i for i,l in enumerate(LN) if l['sys']==c['sys']];
        for i in z:
            if x<LN[i]['x1']-.2*S[c['sys']]['sp']: return i
        return z[-1]
    col={i:o for o,(t,ms) in enumerate(O) for _,i in ms}
    visits=[];vis=[]
    for o,(t,ms) in enumerate(O):
        l=lineof(path[o]);back=o and path[o]<path[o-1]-6
        if not visits or visits[-1][1]!=l or back:
            if visits and len(visits)>1 and visits[-2][1]==l and path[o]>=path[o-1]-6 and path[o]<path[o-1]: vis.append(len(visits)-2);continue
            visits.append([round(t/q,3),l])
        vis.append(len(visits)-1)
    T=[]
    for i,(t,m,du,k) in enumerate(L):
        if not res[i]: continue
        c,kk=res[i];n=cols[c]['notes'][kk];ln=lineof(c);v=vis[col[i]]
        if visits[v][1]!=ln:
            w=[u for u in(v-1,v+1) if 0<=u<len(visits) and visits[u][1]==ln]
            if not w: continue
            v=w[0]
        T.append([round(t/q*1000),round(du/q*1000),m,k,v,round(n['x']*10),round(n['y']*10),round(n['w']*10)])
    return dict(sp=round(S[0]['sp'],2),lines=[[l['page']]+[round(l[z]*10) for z in('x0','y0','x1','y1')]+([round(l['pre'][0]*10),round(l['pre'][1]*10)] if l['pre'] else []) for l in LN],visits=[[round(a*1000),b] for a,b in visits],notes=T),len(L)
def songrun(i):
    r,l=clips[i][2:];nat={'do':0,'re':2,'mi':4,'fa':5,'sol':7,'la':9,'si':11};L=[]
    for h,t in((0,r),(1,l)):
        b=0
        for tok in t.split():
            p=tok.split(':');du=float(p[1])
            if p[0]!='-':
                for n in p[0].split('+'):
                    m=re.match(r'(sol|do|re|mi|fa|la|si)(#|b)?(\d)',n);L.append((round(b*480),12*(int(m[3])+1)+nat[m[1]]+{'#':1,'b':-1,None:0}[m[2]],round(du*480),h))
            b+=du
    L.sort();O=[]
    for i_,(t,m,du,h) in enumerate(L):
        if O and O[-1][0]==t: O[-1][1].append((m,i_))
        else: O.append((t,[(m,i_)]))
    pdf=f'/tmp/score/songs/{i}.pdf';P,cols,S,w=align.score(pdf);path,_=align.align(cols,O);res=[None]*len(L)
    for o,(t,ms) in enumerate(O):
        for ix,k,f in align.match(cols[path[o]],ms)[1]: res[ix]=(path[o],k)
    return pdf,(P,cols,S,480,L,O,path,res,[])
if __name__=='__main__':
    tot=0
    for f in sorted(glob.glob('/tmp/score/*.pkl')):
        n=os.path.basename(f)[:-4];r=pickle.load(open(f,'rb'));pdf=B+r[0];D,N=export(n,pdf,r[1:])
        if r[0][:-4]!=n: D['pdf']=r[0][:-4]
        # mano: la misma regla que la app
        rt=None;L=r[5]
        tr={}
        for t in L: tr.setdefault(t[3],[]).append(t[1])
        av={k:sum(v)/len(v) for k,v in tr.items()};R={k for k,v in av.items() if v>=60}
        if len(tr)>=2:
            if len(R)==len(tr): R.remove(min(av,key=av.get))
            if not R: R={max(av,key=av.get)}
        for t in D['notes']: t[3]=0 if ((t[3] in R) if len(tr)>=2 else t[2]>=60) else 1
        s=json.dumps(D,separators=(',',':'));open(B+n+'.score.json','w').write(s);tot+=len(s)
        ws=[(l[3]-l[1]+((l[6]-l[5]) if len(l)>5 else 0))/10 for l in D['lines']];hs=[(l[4]-l[2])/10 for l in D['lines']]
        print(f"{n:28s} {len(D['notes'])}/{N} líneas {len(D['lines'])} visitas {len(D['visits'])} ancho {min(ws):.0f}-{max(ws):.0f} alto {min(hs):.0f}-{max(hs):.0f}")
    for i in clips:
        pdf,r=songrun(i);D,N=export(i,pdf,r);shutil.copy(pdf,B+f'cancion-{i}.pdf');D['pdf']='cancion-'+i;open(B+f'cancion-{i}.score.json','w').write(json.dumps(D,separators=(',',':')));print('cancion',i,len(D['notes']),N,len(D['lines']),len(D['visits']))
    print('total KB',tot//1024)
