"""SVG de Verovio → PDF pequeño (glifos como objetos reutilizables) + geometría de cada nota, compás y sistema"""
import unicodedata,re,pikepdf,pymupdf,math
from xml.etree import ElementTree as ET
SV='{http://www.w3.org/2000/svg}';XL='{http://www.w3.org/1999/xlink}href'
NUM=re.compile(r'[MmLlHhVvCcSsQqTtAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?')
FN={0:'tiro',1:'tiit',2:'tibo',3:'tibi'};FF={k:pymupdf.Font(v) for k,v in FN.items()}
def path(d):
    """→ operadores PDF y caja"""
    t=NUM.findall(d);i=0;o=[];xs=[];ys=[];x=y=sx=sy=0;c=None;px=py=None;last=''
    def n():
        nonlocal i;i+=1;return float(t[i-1])
    def P(a,b): xs.append(a);ys.append(b)
    while i<len(t):
        if t[i].isalpha() and t[i]!='e': c=t[i];i+=1
        r=c.islower();C=c.upper()
        if C=='Z': o.append('h');x,y=sx,sy;last=C;continue
        if C=='M':
            a,b=n(),n();x,y=(x+a,y+b) if r else (a,b);sx,sy=x,y;o.append(f'{x:.0f} {y:.0f} m');P(x,y);c='l' if r else 'L'
        elif C=='L': a,b=n(),n();x,y=(x+a,y+b) if r else (a,b);o.append(f'{x:.0f} {y:.0f} l');P(x,y)
        elif C=='H': a=n();x=x+a if r else a;o.append(f'{x:.0f} {y:.0f} l');P(x,y)
        elif C=='V': a=n();y=y+a if r else a;o.append(f'{x:.0f} {y:.0f} l');P(x,y)
        elif C in 'CS':
            if C=='S': a,b=(2*x-px,2*y-py) if last in 'CS' else (x,y)
            else: a,b=n(),n();a,b=(x+a,y+b) if r else (a,b)
            e,f=n(),n();g,h=n(),n()
            if r: e+=x;f+=y;g+=x;h+=y
            o.append(f'{a:.0f} {b:.0f} {e:.0f} {f:.0f} {g:.0f} {h:.0f} c');P(a,b);P(e,f);P(g,h);px,py=e,f;x,y=g,h
        elif C in 'QT':
            if C=='T': a,b=(2*x-px,2*y-py) if last in 'QT' else (x,y)
            else: a,b=n(),n();a,b=(x+a,y+b) if r else (a,b)
            g,h=n(),n()
            if r: g+=x;h+=y
            o.append(f'{x+2/3*(a-x):.0f} {y+2/3*(b-y):.0f} {g+2/3*(a-g):.0f} {h+2/3*(b-h):.0f} {g:.0f} {h:.0f} c');P(a,b);P(g,h);px,py=a,b;x,y=g,h
        else: raise Exception('path '+c)
        last=C
    return ' '.join(o),(min(xs or[0]),min(ys or[0]),max(xs or[0]),max(ys or[0]))
class Doc:
    def __init__(s): s.pdf=pikepdf.new();s.sym={};s.G=[];s.font=None
    def glyph(s,k,el):
        if k in s.sym: return s.sym[k]
        z=next(el.iter(SV+'path'),None);ops,bb=path(z.get('d')) if z is not None else ('0 0 m n',(0,0,0,0));tr=(z.get('transform') or '') if z is not None else ''
        fl='scale(1,-1)' in tr.replace(' ','')
        if fl: bb=(bb[0],-bb[3],bb[2],-bb[1])
        x=s.pdf.make_stream((('1 0 0 -1 0 0 cm ' if fl else '')+ops+' f').encode())
        x['/Type']=pikepdf.Name.XObject;x['/Subtype']=pikepdf.Name.Form;x['/BBox']=[round(bb[0])-20,round(bb[1])-20,round(bb[2])+20,round(bb[3])+20]
        s.sym[k]=(f'/G{len(s.sym)}',s.pdf.make_indirect(x),bb);return s.sym[k]
    def page(s,svg,pageno,title=None,W=595.28,H=841.89):
        root=ET.fromstring(svg);defs={}
        for d in root.iter(SV+'defs'):
            for q in d: defs['#'+q.get('id','')]=q
        inner=next(z for z in root.iter(SV+'svg') if 'definition-scale' in (z.get('class') or ''));vb=[float(v) for v in inner.get('viewBox').split()]
        k=W/vb[2];out=[f'{k:.6f} 0 0 {-k:.6f} 0 {H} cm 1 J 1 j'];use={}
        trz={};fil=[];cur_={};gl=[];OPL=re.compile(r'-?\d+(?: -?\d+)+');geo=dict(systems=[],k=k,page=pageno);cur=dict(sys=None,meas=None,cls=[],id=[])
        def box(x0,y0,x1,y1,kind):
            if cur.get('rot'):
                a,cx,cy=cur['rot'];ca,sa=math.cos(math.radians(a)),math.sin(math.radians(a));Q=[(cx+(x-cx)*ca-(y-cy)*sa,cy+(x-cx)*sa+(y-cy)*ca) for x in(x0,x1) for y in(y0,y1)];x0,x1=min(q[0] for q in Q),max(q[0] for q in Q);y0,y1=min(q[1] for q in Q),max(q[1] for q in Q)
            S=cur['sys']
            if S is not None: S['box'].append((x0*k,y0*k,x1*k,y1*k,kind,cur['meas']))
        def walk(e,tx,ty,cls,nid,bold,ital):
            tag=e.tag.replace(SV,'');c=(e.get('class') or '').split()
            if tag in('defs','style','desc','title'): return
            m=re.search(r'translate\(\s*(-?[\d.]+)[ ,]+(-?[\d.]+)',e.get('transform') or '')
            if tag=='g' and m: tx+=float(m[1]);ty+=float(m[2])
            if tag=='g' and ('placeholder' in c or any('ilestone' in z for z in c)): return
            ro=re.search(r'rotate\(\s*(-?[\d.]+)[ ,]+(-?[\d.]+)[ ,]+(-?[\d.]+)',e.get('transform') or '') if tag=='g' else None
            if ro:
                a,cx,cy=float(ro[1]),float(ro[2])+tx,float(ro[3])+ty;ca,sa=math.cos(math.radians(a)),math.sin(math.radians(a));out.append(f'q {ca:.4f} {sa:.4f} {-sa:.4f} {ca:.4f} {cx-cx*ca+cy*sa:.1f} {cy-cx*sa-cy*ca:.1f} cm');cur['rot']=(a,cx,cy)
                for z in e: walk(z,tx,ty,cls+c,nid,bold,ital)
                cur['rot']=None;out.append('Q');return
            if tag=='g':
                psys,pm=cur['sys'],cur['meas']
                if 'system' in c: cur['sys']=dict(box=[],notes={},staves={},bars=[],meas=[],page=pageno,clef=[],key=[],nstaff=0);geo['systems'].append(cur['sys'])
                if 'measure' in c and cur['sys'] is not None: cur['meas']=e.get('id');cur['sys']['meas'].append(e.get('id'))
                if 'note' in c: nid=e.get('id')
                if 'staff' in c and cur['sys'] is not None:
                    L=[z for z in e if z.tag==SV+'path'][:5]
                    if len(L)==5:
                        q=[path(z.get('d'))[1] for z in L];cur['sys']['staves'].setdefault(e.get('id'),(cur['meas'],[(b[1]+ty)*k for b in q],(q[0][0]+tx)*k,(q[0][2]+tx)*k))
                nb=bold or any(z in c for z in('ending','fing','reh','tempo'));ni=ital or any(z in c for z in('dir','dynam','mNum'))
                if 'label' in c or 'labelAbbr' in c: return
                for z in e: walk(z,tx,ty,cls+c,nid,nb,ni)
                if 'system' in c: cur['sys']=psys
                if 'measure' in c: cur['meas']=pm
                return
            sw=float(e.get('stroke-width') or 0);st=e.get('stroke');f=e.get('fill')
            if tag=='use':
                t=e.get('transform') or '';sc=re.search(r'scale\(\s*(-?[\d.]+)[ ,]*(-?[\d.]+)?',t);x=float(e.get('x') or 0);y=float(e.get('y') or 0)
                if m: x+=float(m[1]);y+=float(m[2])
                a=float(sc[1]) if sc else 1;h=e.get(XL) or e.get('href');b=float(sc[2]) if sc and sc[2] else a
                if h not in defs: return
                nm,ob,bb=s.glyph(h.split('-')[0],defs[h]);use[nm]=ob;x+=tx;y+=ty
                (out if cur.get('rot') else gl).append(f'q {a:.3g} 0 0 {b:.3g} {x:.0f} {y:.0f} cm {nm} Do Q');B=(x+bb[0]*a,y+min(bb[1]*b,bb[3]*b),x+bb[2]*a,y+max(bb[1]*b,bb[3]*b))
                kind=next((z for z in('notehead','clef','keySig','meterSig','accid','dynam','fing') if z in cls),'g');box(*B,kind)
                if 'notehead' in cls and nid and cur['sys'] is not None: cur['sys']['notes'].setdefault(nid,(B[0]*k,y*k,(B[2]-B[0])*k,cur['meas']))
                return
            if tag in('path','polygon','polyline'):
                if tag=='path': ops,bb=path(e.get('d') or '')
                else:
                    p=[float(v) for v in re.findall(r'-?[\d.]+',e.get('points') or '')];q=list(zip(p[::2],p[1::2]))
                    if not q: return
                    ops=' '.join(f'{a:.0f} {b:.0f} {"m" if i==0 else "l"}' for i,(a,b) in enumerate(q))+(' h' if tag=='polygon' else '');bb=(min(a for a,_ in q),min(b for _,b in q),max(a for a,_ in q),max(b for _,b in q))
                if not ops: return
                op='f' if (f!='none' and (tag=='polygon' or (tag=='path' and 'c' in ops))) else 'n'
                if f=='none' or (tag!='polygon' and 'c' not in ops) or sw: op='S' if op=='n' else 'B'
                dash=e.get('stroke-dasharray');ds=''
                if dash: ds='['+re.sub(',',' ',dash)+'] 0 d '
                sp=OPL.sub(lambda m:' '.join(f'{float(v)+(tx if i%2==0 else ty):.0f}' for i,v in enumerate(m[0].split())),ops)
                if op=='S' and not dash and not cur.get('rot'):
                    g=trz.setdefault(sw or 10,{'h':{},'o':[]});q=sp.split()
                    if len(q)==6 and q[2]=='m' and q[5]=='l' and q[1]==q[4]: g['h'].setdefault(int(q[1]),[]).append((min(int(q[0]),int(q[3])),max(int(q[0]),int(q[3]))))
                    else: g['o'].append(sp)
                elif op=='f': fil.append(sp+' f')
                elif op=='B' and not dash and not cur.get('rot'): cur_.setdefault(sw or 10,[]).append(sp+' B')
                else: out.append(f'q {ds}{sw or 10:g} w {sp} {op} Q')
                kind='bar' if 'barLine' in cls else 'staffline' if cls and cls[-1]=='staff' else 'slur' if any(z in cls for z in('slur','tie')) else 'ped' if 'pedal' in cls else 'p'
                box(bb[0]+tx,bb[1]+ty,bb[2]+tx,bb[3]+ty,kind)
                if kind=='bar' and cur['sys'] is not None: cur['sys']['bars'].append(((bb[0]+tx)*k,cur['meas']))
                return
            if tag=='rect':
                x,y,w,h=[float(e.get(z) or 0) for z in('x','y','width','height')]
                if e.get('fill')=='none' or (st and f in(None,'none') and e.get('fill-opacity')=='0'): return
                marco='barLine' not in cls and 'stem' not in cls and w>60 and h>150 and any(z in cls for z in('dir','tempo','reh','dynam','ending','fing','mNum'))
                if marco: out.append(f'q 12 w {x+tx:.0f} {y+ty:.0f} {w:.0f} {h:.0f} re S Q');return
                out.append(f'{x+tx:.0f} {y+ty:.0f} {w:.0f} {h:.0f} re f');box(x+tx,y+ty,x+tx+w,y+ty+h,'bar' if 'barLine' in cls else 'r')
                if 'barLine' in cls and cur['sys'] is not None: cur['sys']['bars'].append(((x+tx)*k,cur['meas']))
                return
            if tag=='ellipse':
                cx,cy,rx,ry=[float(e.get(z) or 0) for z in('cx','cy','rx','ry')];cx+=tx;cy+=ty;z=.5523
                out.append(f'{cx-rx:.1f} {cy:.1f} m {cx-rx:.1f} {cy-ry*z:.1f} {cx-rx*z:.1f} {cy-ry:.1f} {cx:.1f} {cy-ry:.1f} c {cx+rx*z:.1f} {cy-ry:.1f} {cx+rx:.1f} {cy-ry*z:.1f} {cx+rx:.1f} {cy:.1f} c {cx+rx:.1f} {cy+ry*z:.1f} {cx+rx*z:.1f} {cy+ry:.1f} {cx:.1f} {cy+ry:.1f} c {cx-rx*z:.1f} {cy+ry:.1f} {cx-rx:.1f} {cy+ry*z:.1f} {cx-rx:.1f} {cy:.1f} c f');box(cx-rx,cy-ry,cx+rx,cy+ry,'g');return
            if tag=='text':
                R=[]
                def tx_(z,fs,fw,fi,fam):
                    fs=float(re.sub('px','',z.get('font-size') or '') or fs) or fs;fw=(z.get('font-weight')=='bold') if z.get('font-weight') else fw;fi=(z.get('font-style')=='italic') if z.get('font-style') else fi;fam=z.get('font-family') or fam
                    if z.text and z.text.strip('\n') and not re.search('Leipzig|Bravura|VerovioText',fam or ''): R.append((z.text,fs,fw,fi))
                    for q in z: tx_(q,fs,fw,fi,fam)
                tx_(e,0,bold,ital,'')
                R=[(re.sub(r'\s+',' ',a),b,c_,d_) for a,b,c_,d_ in R if b>0]
                if not R or not ''.join(a for a,*_ in R).strip(): return
                if re.fullmatch(r'[\d\s=.,~()\-–q]*',''.join(a for a,*_ in R)) and ('tempo' in cls or 'dir' in cls): return
                x=float(e.get('x') or 0)+tx;y=float(e.get('y') or 0)+ty
                el=e.find('.//'+SV+'tspan[@x]')
                w=sum(FF[(1 if d_ else 0)+(2 if c_ else 0)].text_length(a,b) for a,b,c_,d_ in R);an=e.get('text-anchor');x0=x-(w/2 if an=='middle' else w if an=='end' else 0);z=x0
                for a,b,c_,d_ in R:
                    i=(1 if d_ else 0)+(2 if c_ else 0);out.append(txt(a,z,y,b,i));z+=FF[i].text_length(a,b)
                box(x0,y-.75*R[0][1],x0+w,y+.22*R[0][1],'text')
        def txt(a,x,y,size,i):
            h=b''.join(c.encode('cp1252','ignore') or unicodedata.normalize('NFKD',c).encode('ascii','ignore') for c in a).hex();return f'BT /F{i} {size:.1f} Tf 1 0 0 -1 {x:.0f} {y:.0f} Tm <{h}> Tj ET'
        for z in inner: walk(z,0,0,[],None,False,False)
        for w,g in sorted(trz.items()):
            o=[]
            for y,v in sorted(g['h'].items()):
                v.sort();m=[list(v[0])]
                for a,b in v[1:]:
                    if a<=m[-1][1]+30: m[-1][1]=max(m[-1][1],b)
                    else: m.append([a,b])
                o+=[f'{a} {y} m {b} {y} l' for a,b in m]
            o+=g['o']
            if o: out.append(f'{w:g} w '+'\n'.join(o)+' S')
        for w,g in cur_.items(): out.append(f'{w:g} w '+'\n'.join(g))
        out+=fil;gl.sort(key=lambda z:z.split()[7]);out+=gl
        if title:
            T,A,N=title
            for a,sz,yy,i,al in((T,19,44,2,'c'),(A,10,62,0,'r'),(N,8.5,62,1,'l')):
                if not a: continue
                while FF[i].text_length(a,sz)>W-70: sz*=.94
                w=FF[i].text_length(a,sz)/k;x={'c':W/2/k-w/2,'r':(W-36)/k-w,'l':36/k}[al];out.append(txt(a,x,yy/k,sz/k,i))
        if s.font is None: s.font=pikepdf.Dictionary({f'/F{i}':s.pdf.make_indirect(pikepdf.Dictionary(Type=pikepdf.Name.Font,Subtype=pikepdf.Name.Type1,BaseFont=pikepdf.Name('/'+n),Encoding=pikepdf.Name.WinAnsiEncoding)) for i,n in enumerate(('Times-Roman','Times-Italic','Times-Bold','Times-BoldItalic'))})
        p=s.pdf.add_blank_page(page_size=(W,H));p.Contents=s.pdf.make_stream('\n'.join(out).encode());p.Resources=pikepdf.Dictionary(XObject=pikepdf.Dictionary(use),Font=s.font)
        s.G.append(geo);return geo
    def save(s,f): s.pdf.save(f,compress_streams=True,object_stream_mode=pikepdf.ObjectStreamMode.generate,recompress_flate=True)
