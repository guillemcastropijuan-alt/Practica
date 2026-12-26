"""Pieza en MusicXML → pdf + mid + score.json de la app"""
import sys,os,re,json,itertools,zipfile,warnings;warnings.filterwarnings('ignore')
import mx,svgpdf,verovio,mido
from pack import hands,fingers,spread,ped,par
from xml.etree import ElementTree as ET
OUT='/home/claude/practica/contenido/biblioteca/'
verovio.enableLog(verovio.LOG_OFF)
_p=[0]
def lines(geo):
    out=[]
    for g in geo:
        for s in g['systems']:
            if not s['staves'] or not s['notes']: continue
            ys=[y for _,y,_,_ in s['staves'].values()];top=min(y[0] for y in ys);bot=max(y[4] for y in ys);sp=(ys[0][4]-ys[0][0])/4
            X0=min(z[2] for z in s['staves'].values());X1=max(z[3] for z in s['staves'].values())
            first=min(n[0] for n in s['notes'].values());room=60*sp
            ends={}
            for m,y,a,b in s['staves'].values(): ends[m]=max(ends.get(m,0),b)
            cuts=[];xs=sorted({round(n[0],1) for n in s['notes'].values()});a=X0
            for m in s['meas']:
                if m not in ends: continue
                e=ends[m]
                if e-a>1.45*room:
                    k=round((e-a)/room)
                    for j in range(1,k):
                        mid=a+(e-a)*j/k;z=[(q-p,(p+1.18*sp+q)/2) for p,q in zip(xs,xs[1:]) if abs((p+q)/2-mid)<.16*(e-a)/k*2 and p>a]
                        if z: cuts.append(max(z)[1])
                cuts.append(e);a=e
            cuts=sorted(set(cuts));cuts[-1]=X1
            pb=[b for b in s['box'] if b[4] in('clef','keySig') and b[0]<first and b[2]<X0+26*sp];pre=max((b[2] for b in pb),default=X0+3*sp)+.6*sp
            ch=[b[0] for b in s['box'] if b[4] in('clef','keySig') and b[0]>first]
            pw=pre-X0;W=X1-X0;k=min(len(cuts),max(1,round(W/room+.12)))
            best=None
            for c in itertools.combinations(range(len(cuts)-1),k-1):
                e=[cuts[i] for i in c]+[cuts[-1]];a=X0;w=0
                for j,x in enumerate(e): w=max(w,x-a+(pw if j else 0));a=x
                if best is None or w<best[0]: best=(w,e)
            a=X0-2.2*sp
            for j,x in enumerate(best[1]):
                x0=a if j==0 else a-.1*sp;x1=x+(.3*sp if j<len(best[1])-1 else 1.2*sp);y0,y1=top-1.2*sp,bot+1.2*sp
                for b in s['box']:
                    if b[2]<x0 or b[0]>x1 or b[4]=='staffline': continue
                    if b[4]=='slur' and (min(b[2],x1)-max(b[0],x0))<.3*(b[2]-b[0]): continue
                    y0=min(y0,b[1]-.45*sp);y1=max(y1,b[3]+.5*sp)
                y0=max(y0,top-15*sp);y1=min(y1,bot+15*sp)
                p=[X0-2.2*sp,pre] if j and not any(c<x0 for c in ch) else None
                out.append(dict(page=g['page'],x0=x0,x1=x1,y0=y0,y1=y1,pre=p,sys=id(s),notes={i for i,n in s['notes'].items() if x0-.2*sp<=n[0]+n[2]/2<x1}));a=x
    return out,sp
def engrave(r,title,scale=30):
    v=verovio.toolkit();op=dict(pageWidth=2100,pageHeight=2970,scale=scale,header='none',footer='none',adjustPageHeight=False,breaks='auto',svgViewBox=True,pageMarginTop=230,pageMarginLeft=110,pageMarginRight=90,pageMarginBottom=90,spacingSystem=9,spacingStaff=9,condense='none',mnumInterval=0,lyricSize=3.0,justifyVertically=False)
    v.setOptions(op)
    if not v.loadData(ET.tostring(r,encoding='unicode')): raise Exception('verovio no carga')
    D=svgpdf.Doc();n=v.getPageCount()
    for p in range(1,n+1): D.page(v.renderToSVG(p),p-1,title if p==1 else None)
    return D
def build(id,xml,title,bpm,noped=False,save=True,cut=None,out=OUT,bars=None,edit=None):
    if not _p[0]: par();_p[0]=1
    r=mx.clean(xml)
    if bars:           # solo unos compases: [desde, hasta) contando desde 0
        P=r.find('part');M=P.findall('measure');att=[a for m in M[:bars[0]+1] for a in m.findall('attributes')]
        keep=M[bars[0]:bars[1]]
        if bars[0]:
            base=ET.Element('attributes');seen={}
            for a in att:
                for c in a: seen[(c.tag,c.get('number'))]=c
            for tag in('divisions','key','time','staves','clef'):
                for (t_,n_),c in sorted(seen.items(),key=lambda x:str(x[0])):
                    if t_==tag: base.append(c)
            for a in keep[0].findall('attributes'): keep[0].remove(a)
            keep[0].insert(0,base)
        for m in M:
            if m not in keep: P.remove(m)
        z0=0 if keep[0].get('implicit')=='yes' else 1
        for j,m in enumerate(keep): m.set('number',str(j+z0))
    if edit: edit(r)
    ms,tp=mx.parse(r);o=mx.order(ms);R,PD,V,T=mx.flat(ms,o)
    D=engrave(r,title);LN,sp=lines(D.G);where={}
    for k,l in enumerate(LN):
        for i in l['notes']: where.setdefault(i,k)
    heads={i:n for g in D.G for s in g['systems'] for i,n in s['notes'].items()}
    # quitar unísonos dentro de la misma mano y recortar repeticiones de la misma tecla
    q=480;by={}
    for n in R: by.setdefault((round(n[0]*q),n[2],n[3]),[]).append(n)
    L=[]
    for (t,m,s),v in by.items():
        b=max(v,key=lambda n:(n[5] in heads,n[1]));b[4]=max(x[4] for x in v);L.append([t,m,max(1,round(max(x[1] for x in v)*q)),min(1,s-1),b])
    last={}
    for x in sorted(L,key=lambda x:x[0]):
        k=(x[1],x[3])
        if k in last and last[k][0]+last[k][2]>x[0]: last[k][2]=max(1,x[0]-last[k][0])
        last[k]=x
    L.sort(key=lambda x:(x[0],x[1],x[3]))
    N=[[x[0]/q,x[2]/q,x[1],x[3],x[4][4],0] for x in L]
    bar=float(max((m.full for m in ms),key=lambda f:sum(z.full==f for z in ms)));f0=float(ms[0].len);pick=f0 if f0<bar-.01 and len(ms)>1 else 0.0
    ts=ms[len(ms)//2].ts;ts=next(m.ts for m in ms if float(m.full)==bar);beat=1.5 if ts[1]==8 and ts[0]%3==0 and ts[0]>3 else .5 if ts==(3,8) else 1.0
    mv,hd=hands(N);pr=sum(n[4]>0 for n in N);spread(N);fingers(N);end=float(T)
    cov=sum(b-a for a,b in PD)/end;kind='no'
    if PD and cov>.4: P=PD;kind='escrito'
    elif noped: P=PD;kind='escrito' if PD else 'no'
    else:
        P=ped.auto(N,bar,pick,end,beat if beat!=.5 else 1.5);kind='auto'
        if PD: P=[(a,b) for a,b in P if not any(a<d-.05 and b>c+.05 for c,d in PD)]+list(PD);P.sort();kind='mixto'
    P=[(max(0,a),b) for a,b in P if b-a>.2]
    # visitas y notas
    VI=[];NT=[];prev=None;lost=0;pk=-1
    for x,n in zip(L,N):
        i=x[4][5]
        if i not in where: lost+=1;continue
        l=where[i];k=x[4][6]
        jump=pk>=0 and k>pk and o[k]!=o[pk]+(k-pk) and l<=(prev or 0)
        if prev is None or l!=prev or jump:
            back=[z for z in range(max(0,len(VI)-3),len(VI)) if VI[z][1]==l and not jump and VI[z][2]>=k-2]
            if back: vi=back[-1]
            else: VI.append([x[0]/q,l,k]);vi=len(VI)-1;prev=l
        else: vi=len(VI)-1
        pk=max(pk,k);h=heads[i];NT.append([round(x[0]/q*1000),round(x[2]/q*1000),x[1],n[3],vi,round(h[0]*10),round(h[1]*10),round(h[2]*10)])
    J=dict(sp=round(sp,2),lines=[[l['page']]+[round(l[z]*10) for z in('x0','y0','x1','y1')]+([round(l['pre'][0]*10),round(l['pre'][1]*10)] if l['pre'] else []) for l in LN],visits=[[round(a*1000),b] for a,b,_ in VI],notes=NT)
    J['dedos']=''.join(str(n[5]) for n in N);J['manos']=''.join('di'[n[3]] for n in N);J['compas']=bar;J['anacrusa']=pick
    if P: J['pedal']=[[round(a*1000),round(b*1000)] for a,b in P]
    m=mido.MidiFile(type=1,ticks_per_beat=q);c=mido.MidiTrack();m.tracks.append(c);c.append(mido.MetaMessage('time_signature',numerator=ts[0],denominator=ts[1],time=0));c.append(mido.MetaMessage('set_tempo',tempo=int(6e7/bpm),time=0))
    for s,vel in((0,86),(1,72)):
        E=[]
        for t,p,d,h,_ in L:
            if h==s: E+=[(t,1,p),(t+d,0,p)]
        E.sort();tr=mido.MidiTrack();m.tracks.append(tr);z=0
        for t,on,p in E: tr.append(mido.Message('note_on' if on else 'note_off',note=p,velocity=vel if on else 0,time=t-z));z=t
    if save:
        D.save(out+id+'.pdf');json.dump(J,open(out+id+'.score.json','w'),separators=(',',':'));m.save(out+id+'.mid')
    W=[(l['x1']-l['x0']+(l['pre'][1]-l['pre'][0] if l['pre'] else 0)) for l in LN]
    st=dict(id=id,notas=len(N),perdidas=lost,compases=len(ms),visitados=len(o),raros=sum(m.len!=m.full for m in ms[1:-1]),tempo=tp,dedos=pr,pedal=kind,npedal=len(P),dificiles=hd,pasadas=mv,ancho=round(max(W)),alto=round(max(l['y1']-l['y0'] for l in LN)),pag=len(D.G),kb=(os.path.getsize(out+id+'.pdf')//1024 if save else 0),bar=bar,pick=pick)
    return st
def pdmx(i):
    from idx import K
    z=zipfile.ZipFile('/home/claude/src/pdmx-piano/'+K[i]['path']);n=[x for x in z.namelist() if x.endswith(('.xml','.musicxml')) and 'META' not in x][0];return z.read(n).decode('utf8')
def show(id,out=OUT,f='/tmp/pd/show.png'):
    import pymupdf
    J=json.load(open(out+id+'.score.json'));d=pymupdf.open(out+id+'.pdf');ims=[]
    for p in range(min(2,len(d))):
        for j,l in enumerate(J['lines']):
            if l[0]==p: d[p].draw_rect(pymupdf.Rect(*[v/10 for v in l[1:5]]),color=(1,.5,0) if j%2 else (0,.5,1),width=.7)
        for n in J['notes']:
            if J['lines'][J['visits'][n[4]][1]][0]==p: x,y,w=[v/10 for v in n[5:]];d[p].draw_oval(pymupdf.Rect(x,y-J['sp']/2,x+w,y+J['sp']/2),color=None,fill=(.43,.36,.85) if n[3]==0 else (.09,.6,.42),fill_opacity=.6)
        ims.append(d[p].get_pixmap(dpi=100))
    from PIL import Image
    I=[Image.frombytes('RGB',(q.width,q.height),q.samples) for q in ims];B=Image.new('RGB',(sum(q.width for q in I),I[0].height),'white');x=0
    for q in I: B.paste(q,(x,0));x+=q.width
    B.save(f)
