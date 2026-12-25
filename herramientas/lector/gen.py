"""Partituras de piano inventadas (MEI) con todo etiquetado"""
import random,math
PN='cdefgab'
KEYS={0:[], }
def keyacc(k):
    o='fcgdaeb'
    return ({p:'s' for p in o[:k]} if k>0 else {p:'f' for p in o[::-1][:-k]} if k<0 else {})
DUR={4:'1',2:'2',1:'4',.5:'8',.25:'16',.125:'32',.0625:'64'}
class G:
    def __init__(s,r): s.r=r;s.n=0;s.meta={}
    def id(s,p):
        s.n+=1;return f'{p}{s.n}'
def fill(r,beats,style):
    """lista de duraciones (valor, puntillos, tresillo) que suman beats"""
    out=[];t=0
    pool={'slow':[4,3,2,2,1,1,1.5,1],'mid':[2,1,1,1,1.5,.5,.5,.75,3],'fast':[1,.5,.5,.5,.25,.25,.75,1.5],'vfast':[.25,.25,.25,.125,.5,.375,.5,.0625],'trip':['T',1,.5,'T','T',2,'S']}[style]
    while t<beats-1e-6:
        left=beats-t;d=r.choice(pool)
        if d in('T','S'):
            if left<1 or abs(t-round(t))>1e-6: d=min(left,.5) if left<1 else (1-(t%1))
            else:
                if d=='T':
                    b=r.random()
                    if b<.75: out.append(('tup',3,2,[.5,.5,.5]))
                    elif b<.9: out.append(('tup',3,2,[1,.5]))
                    else: out.append(('tup',3,2,[.5,1]))
                else: out.append(('tup',6,4,[.25]*6))
                t+=1;continue
        fr=t%1
        if fr>1e-6 and d>1-fr+1e-6 and r.random()<.85: d=1-fr
        if d<=.25 and fr<1e-6 and left>=1 and r.random()<.8:   # relleno de un tiempo
            q=r.choice([[.25]*4,[.25,.25,.5],[.5,.25,.25],[.125]*8,[.75,.25],[.25]*4]);out+=[('n',x) for x in q];t+=1;continue
        d=min(d,left);
        # solo valores escribibles
        for v in (4,3,2,1.5,1,.75,.5,.375,.25,.1875,.125,.0625):
            if v<=d+1e-9: d=v;break
        out.append(('n',d));t+=d
    return out
def split(d):
    for v in DUR:
        if abs(d-v)<1e-9: return v,0
        if abs(d-v*1.5)<1e-9: return v,1
        if abs(d-v*1.75)<1e-9: return v,2
    raise ValueError(d)
def score(seed):
    r=random.Random(seed);g=G(r);m=g.meta
    key=r.choice([0,0,0,1,1,-1,-1,2,-2,3,-3,4,-4,5,-5,6,-6]);
    ts=r.choice([(4,4)]*5+[(3,4)]*4+[(2,4)]*2+[(6,8)]*2+[(3,8),(2,2),(9,8),(12,8),(6,4),(5,4),(4,4)])
    sym=''
    if ts==(4,4) and r.random()<.35: sym=' meter.sym="common"'
    if ts==(2,2) and r.random()<.7: sym=' meter.sym="cut"'
    beats=ts[0]*4/ts[1];nm=r.randint(6,22)
    rstyle=r.choice(['slow','mid','mid','fast','fast','vfast','trip']);lstyle=r.choice(['slow','slow','mid','mid','fast','trip'])
    pch=r.random()*.5 if r.random()<.6 else 0;pch2=r.random()*.8;pacc=r.choice([.02,.06,.15,.3]);prest=r.choice([0,.05,.1,.2]);poly=r.choice([0,0,.3,.6]);extra=r.random()<.65;fing=r.random()<.3;art=r.choice([0,0,.1,.3])
    clef={1:'G',2:'F'}
    if r.random()<.08: clef[1]='F'
    if r.random()<.08: clef[2]='G'
    m['_clef']=(clef[1],clef[2])
    pos={1:0,2:0}
    ka=keyacc(key);body=[];last={}
    rng=r.choice([4,6,8,10])
    for mi in range(nm):
        st=[];ctl=[]
        for sf in(1,2):
            lay=[];two=r.random()<poly
            cur=dict(ka)
            cl=clef[sf];mid={'G':4*7+6,'F':3*7+1}[cl]
            for li in range(2 if two else 1):
                stl=(rstyle if sf==1 else lstyle) if li==0 else r.choice(['slow','mid'])
                if r.random()<.15: stl=r.choice(['slow','mid','fast'])
                ev=fill(r,beats,stl)
                if li==0 and r.random()<.04 and not two:
                    i=g.id('m');m[i]=dict(k='mrest');lay.append(f'<layer n="1"><mRest xml:id="{i}"/></layer>');continue
                sd=(' stem.dir="up"' if li==0 else ' stem.dir="down"') if two else ''
                t=0;x=[];beam=[]
                def flush():
                    nonlocal beam
                    if not beam: return
                    k=sum(1 for b in beam if b[1])
                    if k>=2 and beam[0][1] and beam[-1][1]: x.append('<beam>'+''.join(b[0] for b in beam)+'</beam>')
                    else: x.extend(b[0] for b in beam)
                    beam=[]
                def note(d,tup=1):
                    v,dots=split(d);dd=f' dur="{DUR[v]}"'+(f' dots="{dots}"' if dots else '')
                    if r.random()<prest:
                        i=g.id('r');m[i]=dict(k='rest',v=v,dots=dots);return f'<rest xml:id="{i}"{dd}/>',False,None
                    pos[sf]=max(-rng-4,min(rng+4,pos[sf]+r.choice([-4,-2,-1,-1,0,1,1,2,3,-3,5,-7,7])))
                    p=mid+pos[sf]+(3 if li==0 and two else -5 if two else 0)
                    ps=[p]
                    if r.random()<(pch if sf==1 else pch2):
                        for _ in range(r.randint(1,3)): 
                            q=ps[-1]-r.choice([2,2,3,4,1,5]); 
                            if ps[0]-q<=9: ps.append(q)
                    ids=[];ns=''
                    for q in sorted(ps):
                        i=g.id('n');o,pn=divmod(q,7);pn=PN[pn];a=''
                        if r.random()<pacc:
                            z=r.choice(['s','f','n','s','f','n','ss' if r.random()<.2 else 'n','ff' if r.random()<.15 else 'f']);a=f' accid="{ {"ss":"x"}.get(z,z)}"'
                        m[i]=dict(k='note',v=v,dots=dots,st=sf);ids.append(i)
                        f=f'<fing/>' if 0 else ''
                        ns+=f'<note xml:id="{i}" pname="{pn}" oct="{o}"{a}'+(f'{dd}{sd}' if len(ps)==1 else '')+'/>'
                    for i in ids:
                        if fing and r.random()<.6: ctl.append(f'<fing startid="#{i}" place="{"above" if sf==1 else "below"}">{r.randint(1,5)}</fing>')
                    gr=''
                    if r.random()<.015:
                        gi=g.id('g');m[gi]=dict(k='grace');gr=f'<note xml:id="{gi}" grace="{r.choice(["acc","unacc"])}" dur="8" pname="{r.choice(PN)}" oct="{mid//7}"/>'
                    ar=''.join(f'<artic artic="{r.choice(["stacc","stacc","acc","ten","marc"])}"/>' for _ in [0] if r.random()<art)
                    if len(ps)==1: s=gr+(ns if not ar else ns[:-2]+f'>{ar}</note>')
                    else:
                        c=g.id('c');s=gr+f'<chord xml:id="{c}"{dd}{sd}>{ns}{ar}</chord>'
                    # ligaduras de unión con la anterior
                    return s,v<1,ids
                prev=None
                for e in ev:
                    if e[0]=='n':
                        if abs(t-round(t))<1e-6 and (beats*2%3 or ts[1]!=8 or t%1.5<1e-6) or e[1]>=1: flush()
                        s,b,ids=note(e[1]);
                        if b or (beam and s.startswith('<rest') and e[1]<1): beam.append((s,b))
                        else: flush();x.append(s)
                        t+=e[1]
                    else:
                        flush();q=[note(d) for d in e[3]];bm=all(z[1] for z in q);i=g.id('t');m[i]=dict(k='tup',num=e[1])
                        x.append(f'<tuplet xml:id="{i}" num="{e[1]}" numbase="{e[2]}" num.place="{r.choice(["above","below"])}"'+(' bracket.visible="false"' if bm and r.random()<.7 else '')+(' num.visible="false"' if r.random()<.15 else '')+'>'+('<beam>' if bm else '')+''.join(z[0] for z in q)+('</beam>' if bm else '')+'</tuplet>');ids=q[-1][2];t+=1
                    if prev and ids:
                        if r.random()<.05:
                            a=prev[0];b=ids[0]
                            # mismo tono para que sea ligadura de unión
                            import re
                            ctl.append(('tie',a,b))
                        elif extra and r.random()<.07: ctl.append(f'<slur startid="#{prev[0]}" endid="#{ids[0]}"/>')
                    if ids: 
                        last.setdefault((sf,li),[]).append(ids[0]);prev=ids
                flush();lay.append(f'<layer n="{li+1}">'+''.join(x)+'</layer>')
            if r.random()<.03 and mi<nm-1:
                c=r.choice('GF');clef[sf]=c;i=g.id('k');m[i]=dict(k='clef',c=c);lay[0]=lay[0].replace('</layer>',f'<clef xml:id="{i}" shape="{c}" line="{2 if c=="G" else 4}"/></layer>')
            st.append(f'<staff n="{sf}">'+''.join(lay)+'</staff>')
        S=''.join(st);c2=[]
        for c in ctl:
            if isinstance(c,tuple):
                import re
                a=re.search(rf'<note xml:id="{c[1]}" pname="(\w)" oct="(\d+)"',S);b=re.search(rf'<note xml:id="{c[2]}" pname="(\w)" oct="(\d+)"( accid="\w+")?',S)
                chord=re.search(rf'<chord[^>]*>(?:(?!</chord>).)*xml:id="{c[2]}"',S)
                if chord: continue
                S=S.replace(b[0],f'<note xml:id="{c[2]}" pname="{a[1]}" oct="{a[2]}"');m[c[1]]['ts']=1;m[c[2]]['te']=1;c2.append(f'<tie startid="#{c[1]}" endid="#{c[2]}"/>')
            else: c2.append(c)
        if extra:
            nb=int(ts[0]);
            if r.random()<.25: c2.append(f'<dynam staff="{r.choice([1,2])}" tstamp="{r.randint(1,nb)}" place="{r.choice(["below","above"])}">{r.choice(["p","mf","f","pp","ff","cresc.","dim.","sf"])}</dynam>')
            if r.random()<.12: c2.append(f'<hairpin staff="1" tstamp="1" tstamp2="0m+{nb}" form="{r.choice(["cres","dim"])}" place="below"/>')
            if r.random()<.08: c2.append(f'<pedal staff="2" tstamp="1" dir="down"/><pedal staff="2" tstamp="{nb}" dir="up"/>')
            if r.random()<.06:
                ids=[i for i in last.get((1,0),[])[-3:]]
                if ids and ids[0] in S: c2.append(f'<{r.choice(["trill","mordent","turn","fermata"])} startid="#{ids[0]}"/>')
            pool=last.get((r.choice([1,2]),0),[])[-9:];pool=[i for i in pool if f'"{i}"' in S]
            if len(pool)>2 and r.random()<.35: c2.append(f'<slur startid="#{pool[0]}" endid="#{pool[-1]}"/>')
            if mi==0 or r.random()<.02: c2.append(f'<tempo staff="1" tstamp="1">{r.choice(["Allegro","Andante","Moderato","Lento","Vivace","Tempo I"])} {r.choice(["","","= "+str(r.randint(50,180))])}</tempo>')
        rt='';x=r.random()
        if mi==nm-1: rt=' right="end"'
        elif x<.03: rt=' right="rptend"'
        elif x<.05: rt=' right="dbl"'
        lf=' left="rptstart"' if r.random()<.02 and mi else ''
        body.append(f'<measure n="{mi+1}"{lf}{rt}>'+S+''.join(c2)+'</measure>')
        if r.random()<.02 and mi<nm-1:
            key=r.choice(range(-5,6));ka=keyacc(key);body.append(f'<scoreDef key.sig="{abs(key)}{"s" if key>0 else "f"}"/>' if key else '<scoreDef key.sig="0"/>')
    ks=f'{abs(key)}'+('s' if key>0 else 'f') if key else '0'
    c1={'G':(2),'F':4}
    # claves iniciales: las del primer compás
    i1=m.setdefault('_c',None)
    return body,ts,sym,m,r
def mei(seed):
    # se genera dos veces la cabecera a partir de la misma semilla
    r0=random.Random(seed)
    key=r0.choice([0,0,0,1,1,-1,-1,2,-2,3,-3,4,-4,5,-5,6,-6])
    body,ts,sym,m,r=score(seed)
    rr=random.Random(seed);  # reproducir clef inicial
    import types
    ks=f'{abs(key)}'+('s' if key>0 else 'f') if key else '0'
    c=m['_clef'] if '_clef' in m else ('G','F')
    sd=lambda n,k:f'<staffDef n="{n}" lines="5" clef.shape="{k}" clef.line="{2 if k=="G" else 4}"/>'
    return (f'<?xml version="1.0"?><mei xmlns="http://www.music-encoding.org/ns/mei" meiversion="5.0"><meiHead><fileDesc><titleStmt><title>x</title></titleStmt><pubStmt/></fileDesc></meiHead><music><body><mdiv><score><scoreDef key.sig="{ks}" meter.count="{ts[0]}" meter.unit="{ts[1]}"{sym}><staffGrp symbol="brace" bar.thru="true">{sd(1,c[0])}{sd(2,c[1])}</staffGrp></scoreDef><section>'+''.join(body)+'</section></score></mdiv></body></music></mei>'),m
