"""Más partituras inventadas, dibujadas con LilyPond (la letra musical de Mutopia y de muchos PDF de internet)"""
import random,re,subprocess,os,sys,pickle,cv2,numpy as np,tempfile,shutil
import pymupdf
from multiprocessing import Pool
from gen import fill,split
from data import IX
sys.path.insert(0,'/home/claude/practica/herramientas');from read import read
LY='/usr/local/lib/python3.13/site-packages/lilypond-binaries/bin/lilypond'
ACN={'accidentals.sharp':('sharp',.55),'accidentals.flat':('flat',.4),'accidentals.natural':('nat',.35),'accidentals.doublesharp':('ds',.5),'accidentals.flatflat':('df',.7)}
KM={0:'c',1:'g',2:'d',3:'a',4:'e',5:'b',6:'fis',-1:'f',-2:'bes',-3:'es',-4:'as',-5:'des',-6:'ges'};SC='fcgdaeb'
def make(seed):
    r=random.Random(seed);info={};key=r.choice(list(KM));ts=r.choice([(4,4),(4,4),(3,4),(3,4),(2,4),(6,8),(3,8),(2,2),(9,8),(12,8)]);beats=ts[0]*4/ts[1];nm=r.randint(6,20)
    ka={p:'is' for p in SC[:max(0,key)]}|{p:'es' for p in SC[::-1][:max(0,-key)]}
    num=ts==(4,4) and r.random()<.5;out=['\\version "2.24.0"','\\paper { tagline = ##f indent = %d }'%r.choice([0,10]),'#(set-global-staff-size %d)'%r.choice([16,18,20,20,22]),'\\new PianoStaff <<']
    fing=r.random()<.35;poly=r.choice([0,0,.4]);art=r.choice([0,.1,.3]);pacc=r.choice([.02,.08,.2])
    for sf in(0,1):
        st=r.choice(['slow','mid','fast','trip','vfast'] if sf==0 else ['slow','mid','mid','fast','trip']);clef='treble' if (sf==0)^(r.random()<.12) else 'bass';pos=0;pch=r.choice([.05,.3,.7])
        L=['\\new Staff {'+('\\numericTimeSignature ' if num else '')];
        def tok(s,inf):
            info[(len(out)+len(L),len(L[-1]))]=inf;L[-1]+=s+' '
        L[-1]+=' ';tok(f'\\clef {clef}',dict(k='clef',c=clef));tok(f'\\key {KM[key]} \\major',dict(k='key'));tok(f'\\time {ts[0]}/{ts[1]}',dict(k='time',ts=ts,num=num))
        for m in range(nm):
            two=r.random()<poly;L.append('<< ' if two else '')
            for v in range(2 if two else 1):
                if two: L[-1]+='{ ' if v==0 else ' \\\\ { '
                mid={'treble':34,'bass':22}[clef]+(3 if two and v==0 else -4 if two else 0);prev=None
                for e in fill(r,beats,st if v==0 else 'slow'):
                    grp=[e[1]] if e[0]=='n' else e[3];scale=1
                    if e[0]!='n': L[-1]+=f'\\tuplet {e[1]}/{e[2]} {{ '
                    for d in grp:
                        b,dots=split(d);du={4:'1',2:'2',1:'4',.5:'8',.25:'16',.125:'32',.0625:'64'}[b]+'.'*dots;lev={.5:1,.25:2,.125:3,.0625:4}.get(b,0);kind='whole' if b==4 else 'half' if b==2 else 'black'
                        if r.random()<.09: tok('r'+du,dict(k='rest',b=b,dots=dots));prev=None;continue
                        pos=max(-9,min(9,pos+r.choice([-3,-2,-1,-1,0,1,1,2,3,5,-5])));ps=[mid+pos]
                        if r.random()<pch:
                            for _ in range(r.randint(1,3)):
                                q=ps[-1]-r.choice([2,2,3,1,4]);ps[0]-q<=8 and ps.append(q)
                        def nm_(q):
                            o,p=divmod(q,7);p='cdefgab'[p];a=ka.get(p,'')
                            if r.random()<pacc: a=r.choice(['is','es',''])
                            return p+a+("'"*(o-3) if o>=3 else ','*(3-o))
                        fg=lambda:'-%d'%r.randint(1,5) if fing and r.random()<.6 else ''
                        tail=''
                        inf=dict(k='note',kind=kind,lev=lev,dots=dots,ts=0,te=0)
                        if prev and r.random()<.07 and prev[2]==1:   # unión
                            info[prev[0]]['ts']=1;L[-1]=L[-1].rstrip()+'~ ';inf['te']=1;ps=ps[:1];name=prev[1]
                        else: name=nm_(ps[0])
                        if r.random()<art: tail+=r.choice(['-.','->','--','-^'])
                        if r.random()<.02: tail+=r.choice(['\\f','\\p','\\mf','\\trill','\\fermata'])
                        at=(len(out)+len(L),len(L[-1]))
                        if len(ps)==1: tok(name+du+fg()+tail,inf)
                        else:
                            L[-1]+='<'
                            for q in sorted(ps): tok(nm_(q)+fg(),dict(inf))
                            L[-1]+='>'+du+tail+' '
                        prev=(at,name,len(ps))
                    if e[0]!='n': L[-1]+='} '
                if two: L[-1]+='}'
            if two: L[-1]+=' >>'
            L[-1]+=' |'
            if r.random()<.05 and m<nm-1: clef='bass' if clef=='treble' else 'treble';L[-1]+=' ';tok(f'\\clef {clef}',dict(k='clef',c=clef,ch=1))
        L.append('}');out+=L
    out+=['>>'];return '\n'.join(out),info
def strips(seed):
    r=random.Random(seed*3+1);src,info=make(seed);t=tempfile.mkdtemp();res=[]
    try:
        open(t+'/s.ly','w').write(src);subprocess.run([LY,'-s','-o',t+'/s',t+'/s.ly'],timeout=60,capture_output=True)
        P=read(t+'/s.pdf');doc=pymupdf.open(t+'/s.pdf')
        for q in P[:3]:
            pg=doc[q['n']];lk=[]
            for l in pg.get_links():
                m=re.search(r':(\d+):(\d+):\d+$',l.get('uri',''))
                if m: lk.append((l['from'],info.get((int(m[1]),int(m[2])))))
            z=r.uniform(10.5,14.5)/q['staves'][0]['sp'];x=pg.get_pixmap(matrix=pymupdf.Matrix(z,z),colorspace='gray');img=np.frombuffer(x.samples,np.uint8).reshape(x.height,x.stride)[:,:x.width]
            S=q['staves'];cy=[s['top']+2*s['sp'] for s in S]
            for n,s in enumerate(S):
                sp=s['sp'];L=[];own=lambda y:min(range(len(S)),key=lambda k:abs(cy[k]-y))==n
                add=lambda c,x,y,a=(0,0,0,0,0):L.append((IX[c],x,y)+tuple(a))
                for b,inf in lk:
                    if not inf: continue
                    X,Y=(b.x0+b.x1)/2,(b.y0+b.y1)/2
                    # la nota es del pentagrama de su línea de código: el de arriba o el de abajo del sistema
                    if inf['k']=='note':
                        if inf.get('sf',None) is None and not own(Y): continue
                        if b.width>2.2*sp or b.height>1.4*sp: continue
                        sd=0
                        if inf['kind']!='whole':
                            up=[v for v in q['V'] if abs(v[0]-b.x1)<.25*sp and v[1]<Y-1*sp and abs(v[2]-Y)<8*sp and v[2]>Y-.6*sp];dn=[v for v in q['V'] if abs(v[0]-b.x0)<.25*sp and v[2]>Y+1*sp and v[1]<Y+.6*sp]
                            sd=1 if up and not dn else 2 if dn and not up else 0
                            if not sd: sd=1 if up and max(v[2] for v in up)-Y<Y-min(v[1] for v in up) else 2 if dn else 1
                        add(inf['kind'],X,Y,(inf['lev'],sd,inf['dots'],inf['ts'],inf['te']))
                    elif inf['k']=='rest' and own(Y):
                        k={4:'rW',2:'rH',1:'r4',.5:'r8',.25:'r16',.125:'r32'}.get(inf['b'])
                        if k: add(k,X,b.y0 if k=='rW' else b.y1 if k=='rH' else Y,(0,0,inf['dots'],0,0))
                    elif inf['k']=='time' and own(Y):
                        if inf['ts']==(4,4) and not inf['num']: add('C',X,cy[n])
                        elif inf['ts']==(2,2) and not inf['num']: add('cut',X,cy[n])
                        else:
                            for v,yy in((inf['ts'][0],-1),(inf['ts'][1],1)):
                                g=str(v)
                                for i,c in enumerate(g): ('d'+c in IX) and add('d'+c,X+(i-(len(g)-1)/2)*1.5*sp,cy[n]+yy*sp)
                for g,x_,y_,sz in q['G']:
                    if x_<s['x0']-sp or not own(y_): continue
                    g=g.replace('.arrowup','')
                    if g in ACN: c,o=ACN[g];add(c,x_+o*sp,y_)
                    elif g.startswith('clefs.G'): add('cG',x_+(1.3 if 'change' not in g else 1)*sp,y_)
                    elif g.startswith('clefs.F'): add('cF',x_+(1.3 if 'change' not in g else 1)*sp,y_)
                    elif 0 and g=='three': pass
                xs=[]
                for v in q['V']:
                    if v[0]<s['x0']+3*sp: continue
                    u,d_=(n,n+1) if n%2==0 else (n-1,n)
                    if d_>=len(S): continue
                    if (abs(v[1]-s['top'])<.25*sp and abs(v[2]-s['top']-4*sp)<.25*sp) or (abs(v[1]-S[u]['top'])<.25*sp and abs(v[2]-S[d_]['top']-4*sp)<.25*sp): xs.append(v[0])
                xs.sort();h=[]
                for v in xs:
                    if h and v-h[-1][-1]<1.2*sp: h[-1].append(v)
                    else: h.append([v])
                for v in h: add('bar',sum(v)/len(v),cy[n])
                f=sp*z/10;x0=s['x0']*z-30*f;w=int((s['x1']-s['x0'])*z/f+45)
                im=cv2.warpAffine(img,np.float32([[1/f,0,-x0/f],[0,1/f,-cy[n]*z/f+104]]),(w,208),flags=cv2.INTER_LINEAR,borderValue=255)
                res.append((im,np.array([(l[0],(l[1]*z-x0)/f,(l[2]-cy[n])*z/f+104)+l[3:] for l in L],np.float32).reshape(-1,8)))
    except Exception as e: print('x',seed,repr(e)[:90])
    shutil.rmtree(t,ignore_errors=True);return res
def job(s0):
    o=[]
    for s in range(s0,s0+20): o+=strips(s)
    pickle.dump([(cv2.imencode('.png',i)[1],l) for i,l in o],open(f'ds/ly{s0}.pkl','wb'));return len(o)
if __name__=='__main__':
    a,b=int(sys.argv[1]),int(sys.argv[2])
    with Pool(int(sys.argv[3])) as p: print(sum(p.imap_unordered(job,range(a,b,20))))
