import gen,verovio,re,cairosvg,sys,random,pickle,cv2,numpy as np,os,io
import xml.etree.ElementTree as ET
from multiprocessing import Pool
CL=['black','half','whole','grace','sharp','flat','nat','ds','df','rW','rH','r4','r8','r16','r32','cG','cF','bar','rptS','rptE','C','cut','d1','d2','d3','d4','d5','d6','d8','d9','t3','t6']
IX={c:i for i,c in enumerate(CL)}
S='{http://www.w3.org/2000/svg}';XL='{http://www.w3.org/1999/xlink}href'
ACC={'E262':'sharp','E260':'flat','E261':'nat','E263':'ds','E264':'df'}
RS={'E4E3':'rW','E4E4':'rH','E4E5':'r4','E4E6':'r8','E4E7':'r16','E4E8':'r32'}
RW={'rW':.55,'rH':.55,'r4':.54,'r8':.5,'r16':.6,'r32':.7}
U=180.
def use(e):
    t=e.find('.//'+S+'use') if e.tag!=S+'use' else e
    if t is None: return None
    m=re.match(r'translate\(([-\d.]+),? ([-\d.]+)\)',t.get('transform'));return t.get(XL)[1:5],float(m[1]),float(m[2])
def cls(e): return (e.get('class') or '').split(' ')[0]
def page(tk,p,m,scale):
    s=tk.renderToSVG(p);r=ET.fromstring(s);W=float(r.get('width')[:-2]);inner=r.find(S+'svg');vb=[float(x) for x in inner.get('viewBox').split()]
    k=W/vb[2]*scale;pm=[g for g in inner.iter(S+'g') if 'page-margin' in (g.get('class')or'')][0];t=re.findall(r'[-\d.]+',pm.get('transform'));ox,oy=float(t[0]),float(t[1])
    img=cv2.imdecode(np.frombuffer(cairosvg.svg2png(bytestring=s.encode(),background_color='white',scale=scale),np.uint8),0)
    out=[]
    for st in inner.iter(S+'g'):
        if cls(st)!='system': continue
        staffs={}
        for me in st.iter(S+'g'):
            if cls(me)!='measure': continue
            tie=[]
            ss=[c for c in me if cls(c)=='staff']
            for n,sf in enumerate(ss):
                ln=[[float(z) for z in re.findall(r'[-\d.]+',q.get('d'))] for q in sf if q.tag==S+'path'][:5]
                d=staffs.setdefault(n,dict(y=[l[1] for l in ln],x0=ln[0][0],x1=0,L=[]));d['x1']=max(d['x1'],max(l[2] for l in ln));L=d['L']
                add=lambda c,x,y,a=(0,0,0,0,0):L.append((IX[c],x,y)+tuple(a))
                for e in sf.iter(S+'g'):
                    c=cls(e)
                    if c=='note':
                        h=[q for q in e if cls(q)=='notehead'];u=use(h[0]) if h else None
                        if not u: continue
                        inf=m.get(e.get('id'),{})
                        if inf.get('k')=='grace': add('grace',u[1]+.4*U,u[2]);continue
                        kind={'E0A4':'black','E0A3':'half','E0A2':'whole'}.get(u[0])
                        if not kind: continue
                        v=inf['v'];lev={.5:1,.25:2,.125:3,.0625:4}.get(v,0)
                        d.setdefault('nid',{})[e.get('id')]=len(L)
                        stem=None
                        par=e
                        q=[z for z in e if cls(z)=='stem']
                        if q: stem=q[0]
                        else: stem=d.get('chordstem',{}).get(e.get('id'))
                        sd=0
                        if stem is not None:
                            pp=stem.find(S+'path')
                            if pp is not None:
                                z=[float(z) for z in re.findall(r'[-\d.]+',pp.get('d'))];my=(z[1]+z[3])/2;ref=stem.get('_y');ref=float(ref) if ref else u[2];sd=1 if my<ref else 2
                        add(kind,u[1]+(.84 if kind=='whole' else .59)*U,u[2],(lev,sd,inf['dots'],inf.get('ts',0),inf.get('te',0)))
                        for q in e.iter(S+'g'):
                            if cls(q)=='accid':
                                a=use(q)
                                if a and a[0] in ACC: add(ACC[a[0]],a[1]+(.5 if a[0]!='E264' else .8)*U,a[2])
                    elif c=='chord':
                        q=[z for z in e if cls(z)=='stem']
                        if q:
                            ns=[z for z in e.iter(S+'g') if cls(z)=='note'];ys=[use([h for h in z if cls(h)=='notehead'][0])[2] for z in ns]
                            q[0].set('_y',str((min(ys)+max(ys))/2))
                            for z in ns: d.setdefault('chordstem',{})[z.get('id')]=q[0]
                    elif c in('rest','mRest'):
                        u=use(e)
                        if u and u[0] in RS:
                            k_=RS[u[0]];inf=m.get(e.get('id'),{});add(k_,u[1]+RW[k_]*U,u[2],(0,0,inf.get('dots',0),0,0))
                    elif c=='clef':
                        u=use(e)
                        if u and u[0] in('E050','E062','E07A','E07B'): 
                            G_=u[0] in('E050','E07A');add('cG' if G_ else 'cF',u[1]+(1.3 if u[0] in('E050','E062') else .9)*U,u[2])
                    elif c=='keyAccid':
                        a=use(e)
                        if a and a[0] in ACC: add(ACC[a[0]],a[1]+.5*U,a[2])
                    elif c=='meterSig':
                        for q in e.iter(S+'use'):
                            a=use(q)
                            if a[0]=='E08A': add('C',a[1]+.85*U,a[2])
                            elif a[0]=='E08B': add('cut',a[1]+.85*U,a[2])
                            elif re.match('E08[0-9]',a[0]):
                                if 'd'+a[0][3] in IX: add('d'+a[0][3],a[1]+(.75 if a[0][3]!='1' else .5)*U,a[2])
                    elif c=='tuplet':
                        for q in e.iter(S+'g'):
                            if cls(q)=='tupletNum':
                                a=use(q)
                                if a and a[0] in('E883','E886'): add('t'+a[0][3],a[1]+.6*U,a[2])
            for b in me.iter(S+'g'):
                if cls(b)!='barLine': continue
                xs=[]
                for q in b.iter(S+'path'):
                    z=[float(z) for z in re.findall(r'[-\d.]+',q.get('d'))]
                    if len(z)>=4: xs.append(z[0])
                dots=[float(q.get('cx')) for q in b.iter(S+'ellipse')]
                if not xs: continue
                x=sum(set(xs))/len(set(xs));kk='bar'
                if dots: kk='rptE' if min(dots)<min(xs) else 'rptS'
                for n in staffs: staffs[n]['L'].append((IX[kk],x,(staffs[n]['y'][0]+staffs[n]['y'][4])/2,0,0,0,0,0))
        for n,d in staffs.items():
            cy=(d['y'][0]+d['y'][4])/2;sp=(d['y'][4]-d['y'][0])/4
            px=lambda x:(x+ox)*k; py=lambda y:(y+oy)*k
            f=sp*k/10.  # px de página por px de tira
            x0=px(d['x0'])-3*10*f;w=int((px(d['x1'])-px(d['x0']))/f+45);H=208
            M=np.float32([[1/f,0,-x0/f],[0,1/f,-(py(cy)/f)+104]])
            im=cv2.warpAffine(img,M,(w,H),flags=cv2.INTER_AREA if f>1 else cv2.INTER_LINEAR,borderValue=255)
            lab=np.array([(l[0],(px(l[1])-x0)/f,(py(l[2])-py(cy))/f+104)+l[3:] for l in d['L']],np.float32).reshape(-1,8)
            out.append((im,lab))
    return out
def job(a):
    seed0,n=a;verovio.enableLog(verovio.LOG_OFF);tk=verovio.toolkit();res=[];r=random.Random(seed0*77)
    for s in range(seed0,seed0+n):
        try:
            x,m=gen.mei(s)
            tk.setOptions(dict(font=r.choice(['Leland','Leland','Bravura','Gootville','Gootville','Leipzig','Petaluma'] if r.random()<.9 else ['Bravura']),pageWidth=r.choice([1500,1800,2100,2600]),pageHeight=2970,scale=50,footer='none',header='none',
              spacingStaff=r.randint(6,14),spacingSystem=r.randint(4,14),spacingLinear=r.choice([.2,.25,.3]),spacingNonLinear=r.choice([.5,.55,.6,.65]),staffLineWidth=r.choice([.1,.15,.18,.2]),stemWidth=r.choice([.15,.2,.22]),
              ledgerLineThickness=r.choice([.2,.25,.3]),slurCurveFactor=r.choice([.5,1,2]),measureMinWidth=r.randint(5,20)))
            if not tk.loadData(x): continue
            for p in range(1,min(3,tk.getPageCount())+1): res+=page(tk,p,m,r.uniform(1.1,1.5))
        except Exception as e:
            print('x',s,repr(e)[:80])
    out=f'ds/{seed0}.pkl';pickle.dump([(cv2.imencode('.png',i)[1],l) for i,l in res],open(out,'wb'));return len(res)
if __name__=='__main__':
    os.makedirs('ds',exist_ok=True);a,b=int(sys.argv[1]),int(sys.argv[2])
    with Pool(2) as p: print(sum(p.imap_unordered(job,[(i,25) for i in range(a,b,25)])))
