import read,sys,glob,collections,math,json,bisect
sys.path.insert(0,'/tmp/fing')
def staves(q):
    out=[]
    for n,x,y,s in q['G']:
        if n not in('clefs.G','clefs.F'): continue
        # espacio entre líneas real: el de un pentagrama detectado cerca, o el tamaño de letra/4
        near=[t for t in q['staves'] if abs(t['top']+2*t['sp']-y)<4*t['sp']]
        sp=near[0]['sp'] if near else s/4
        top=y-3*sp if n=='clefs.G' else y-sp
        out.append(dict(top=top,sp=sp,x=x,clef=n[-1]))
    out.sort(key=lambda t:(t['top'],t['x']));res=[]
    for t in out:
        if res and abs(res[-1]['top']-t['top'])<2:   # cambio de clave escrito a tamaño normal
            continue
        res.append(t)
    return res
def score(path):
    """columnas en orden de lectura: página, sistema, x, notas [(mano 0/1, paso diatónico natural midi, x, y, sp, w)]"""
    P=read.read(path);cols=[];systems=[];warn=[]
    for q in P:
        st=staves(q)
        if len(st)%2: warn.append(f"pág {q['n']+1}: {len(st)} pentagramas")
        lx=min([t['x0'] for t in q['staves']] or [0]);rx=max([t['x1'] for t in q['staves']] or [q['w']])
        for k in range(0,len(st)-1,2):
            pair=st[k:k+2];sp=pair[0]['sp'];y0,y1=pair[0]['top'],pair[1]['top']+4*sp
            up=(st[k-1]['top']+4*sp+y0)/2 if k else -99;dn=(st[k+2]['top']+y1)/2 if k+2<len(st) else 9999
            near=[t for t in q['staves'] if abs(t['top']-y0)<2 or abs(t['top']-pair[1]['top'])<2]
            sx0=min([t['x0'] for t in near] or [lx]);sx1=max([t['x1'] for t in near] or [rx])
            up=max(up,y0-10*sp);dn=min(dn,y1+9*sp)
            S=dict(page=q['n'],top=y0,bot=y1,sp=sp,x0=sx0,x1=sx1,bars=[],up=up,dn=dn);si=len(systems);systems.append(S)
            tol=.35*sp
            def spans(t): return [x for x,a,b,w in q['V'] if abs(a-t['top'])<tol and abs(b-t['top']-4*sp)<tol]
            full=[x for x,a,b,w in q['V'] if a<=y0+tol and b>=y1-tol]
            A,B=spans(pair[0]),spans(pair[1]);gap=[x for x,a,b,w in q['V'] if a<=pair[0]['top']+4*sp+tol and b>=pair[1]['top']-tol]
            S['bars']=[round(x,2) for x in full]+[round(x,2) for x in A if any(abs(x-z)<.6 for z in B) and any(abs(x-z)<.6 for z in gap+full)]
            z=sorted(S['bars']);S['bars']=[v for k_,v in enumerate(z) if k_==0 or v-z[k_-1]>.8*sp]
            clefs=[[(-1,t['clef'])] for t in pair];N=[]
            mid=(pair[0]['top']+4*sp+pair[1]['top'])/2
            g=[z for z in q['G'] if up<=z[2]<dn]
            for n,x,y,s in g:
                if n.startswith('clefs.') and n[6] in 'GF':
                    ref=y-3*sp if n[6]=='G' else y-sp
                    j=0 if abs(ref-pair[0]['top'])<abs(ref-pair[1]['top']) else 1
                    clefs[j].append((x,n[6]))
            for c in clefs: c.sort()
            S['first']=min([z[1] for z in g if z[0].startswith('noteheads')] or [sx0+30])
            for n,x,y,s in g:
                if not n.startswith('noteheads'): continue
                w={'2':1.31,'1':1.38,'0':1.96}.get(n[-1],1.9)*s/4
                c=[]
                for j,t in enumerate(pair):
                    cl=[k_ for x_,k_ in clefs[j] if x_<=x+.1][-1]
                    pos=round((t['top']+4*sp-y)/(sp/2))       # 0 = línea de abajo
                    off=abs((t['top']+4*sp-y)/(sp/2)-pos)
                    base=(30 if cl=='G' else 18)+pos          # mi4 -> diatónica 30 (do0=0 => do4=28); sol2 -> 18
                    c.append((abs(y-(t['top']+2*sp)),j,base,off))
                d,j,base,off=min(c)
                N.append(dict(x=x,y=y,w=w,h=s/4,staff=j,dia=base,alt=[(z[1],z[2]) for z in sorted(c)[1:]],s=s))
            N.sort(key=lambda n:n['x'])
            cur=[]
            for n in N:
                if cur and n['x']-cur[0]['x']>.62*cur[0]['w']:
                    # segundas: cabeza desplazada pegada a la anterior
                    adj=any(abs(n['x']-m['x']-m['w'])<.35*m['w'] and abs(n['dia']-m['dia'])==1 and n['staff']==m['staff'] and n['s']==m['s'] for m in cur) and n['x']-cur[0]['x']<1.25*cur[0]['w']
                    if not adj: cols.append(dict(sys=si,notes=cur));cur=[]
                cur.append(n)
            if cur: cols.append(dict(sys=si,notes=cur))
    # segundas (cabezas a los dos lados de la plica): son un solo acorde
    out=[]
    for c in cols:
        if out and out[-1]['sys']==c['sys']:
            p=out[-1]
            if any(a['staff']==b['staff'] and abs(a['dia']-b['dia'])==1 and a['s']==b['s'] and .6*a['w']<b['x']-a['x']<1.2*a['w'] for a in p['notes'] for b in c['notes']) and max(b['x'] for b in c['notes'])-min(a['x'] for a in p['notes'])<1.35*c['notes'][0]['w']:
                p['notes']+=c['notes'];continue
        out.append(c)
    cols=out
    for c in cols:
        c['x']=min(n['x'] for n in c['notes']);b=systems[c['sys']]['bars'];c['bar']=bisect.bisect(b,c['x']+1)
    for i,c in enumerate(cols): c['start']=i==0 or cols[i-1]['sys']!=c['sys'] or cols[i-1]['bar']!=c['bar']
    return P,cols,systems,warn
NAT=[0,2,4,5,7,9,11]
def fits(n,m,strict=False):
    for dia in [n['dia']]+[a[1] for a in n['alt']][:0]:
        base=dia//7*12+12+NAT[dia%7]
        if abs(m-base)<=1: return 1.
        if abs(m-base)==2: return .5
        if min(abs(m-base-12),abs(m-base+12))<=1: return .45
    return 0
def match(col,ms):
    used=set();sc=0;pairs=[]
    for m,idx in sorted(ms):
        best=(0,None)
        for k,n in enumerate(col['notes']):
            if k in used: continue
            f=fits(n,m)
            if f>best[0]: best=(f,k)
        if best[1] is not None: used.add(best[1]);sc+=best[0];pairs.append((idx,best[1],best[0]))
    return sc,pairs
import numpy as np
def align(cols,onsets):
    n=len(cols);jump=np.array([c['start'] for c in cols]);cc={}
    def row(ms):
        key=tuple(sorted(m for m,_ in ms))
        if key not in cc:
            r=np.empty(n)
            for c in range(n):
                sc=match(cols[c],[(m,0) for m in key])[0]
                r[c]=(len(key)-sc)*2.2+.35*max(0,len(cols[c]['notes'])-sc) if sc>0 else 4.5
            cc[key]=r
        return cc[key]
    prev=row(onsets[0][1])+400.;prev[:3]-=[400,398,396];back=np.zeros((len(onsets),n),np.int32);idx=np.arange(n)
    for o in range(1,len(onsets)):
        best=prev+1.3;b=idx.copy()
        for k,pen in((1,0),(2,.7),(3,1.3),(4,2.),(5,2.6),(6,3.2)):
            t=np.full(n,1e9);t[k:]=prev[:-k]+pen;m=t<best;best[m]=t[m];b[m]=idx[m]-k
        j=int(prev.argmin());p=prev[j]+np.where(jump,7,30)+np.where(idx>j+60,80,np.where(idx>j,3,0));m=p<best;best[m]=p[m];b[m]=j
        back[o]=b;prev=best+row(onsets[o][1])
    c=int(prev.argmin());tot=float(prev[c]);path=[c]
    for o in range(len(onsets)-1,0,-1): c=int(back[o][c]);path.append(c)
    return path[::-1],tot
def onsets(mid):
    import mido
    m=mido.MidiFile(mid);q=m.ticks_per_beat;L=[]
    for k,tr in enumerate(m.tracks):
        t=0;on={}
        for x in tr:
            t+=x.time
            if x.type=='note_on' and x.velocity: on[(x.channel,x.note)]=t
            elif x.type in('note_on','note_off') and (x.channel,x.note) in on: s_=on.pop((x.channel,x.note));L.append((s_,x.note,t-s_,k))
    L.sort();O=[]
    for i,(t,m_,l,k) in enumerate(L):
        if O and t-O[-1][0]<=q*.03: O[-1][1].append((m_,i))
        else: O.append((t,[(m_,i)]))
    return q,L,O
def run(mid,pdf):
    P,cols,S,w=score(pdf);q,L,O=onsets(mid);path,tot=align(cols,O);res=[None]*len(L);bad=0;jumps=[]
    for o,(t,ms) in enumerate(O):
        c=path[o]
        for i,k,f in match(cols[c],ms)[1]: res[i]=(c,k)
        if o and not 0<=path[o]-path[o-1]<=6: jumps.append((round(t/q,2),path[o-1],path[o]))
    for o,(t,ms) in enumerate(O):
        for m,i in ms:
            if res[i]: continue
            best=None
            for dc in(0,-1,1,-2,2,-3,3):
                c=path[o]+dc
                if not 0<=c<len(cols) or cols[c]['sys']!=cols[path[o]]['sys']: continue
                taken={r[1] for (mm,ii) in ms if (r:=res[ii]) and r[0]==c}
                for k,n in enumerate(cols[c]['notes']):
                    if k not in taken and fits(n,m)==1.: best=(c,k);break
                if best: break
            if best is None:                      # unísono: dos voces comparten cabeza
                for k,n in enumerate(cols[path[o]]['notes']):
                    if fits(n,m)==1.: best=(path[o],k)
            res[i]=best
    return P,cols,S,q,L,O,path,res,jumps
