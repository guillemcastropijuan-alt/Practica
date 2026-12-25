"""MusicXML de piano → notas, compases, repeticiones, dedos y pedal"""
import re
from fractions import Fraction as F
from xml.etree import ElementTree as ET
ST={'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}
EDI=re.compile(r"\b(add|remove|correct|page|fix|tidy|tidier|simplify|change|copy|move|merge|incorrect|ignore|spurious|precautionary|natural|hairpins?|stems?|tied|become|from bar|duration|slur|two bar|of rest|lower|voice|musescore|clef|share|HERE|public domain|updated|darling|appreciate|dad|all my love|uploaded?|movement|measures?|this|these|them|without|probably|See note|original|source|play repeat)\b|^P\d+$|<|>|note:|^(dot|break|rest|o|O|T|p|a T|all|tto|J|K|N|zmu|I8)$|\)0C0|^[\W\d_]*$|^[A-G][♯♭]? (Major|Minor)$|^\d+\. ?[A-Z]|9\.0The|^\(\.\.\.|^M\.M\.|^[A-G♭♯#b]{1,4}$|Big News|Children quarr|Byllo|Hut on|With the dead",re.I)
def basura(w):
    w=re.sub(r'\s+',' ',w or '').strip()
    return len(w)>58 or bool(EDI.search(w)) or bool(re.search('[\ue000-\uf8ff]',w))
def clean(t):
    t=re.sub(r'<!DOCTYPE[^>]*>','',t);n=[0]
    def f(m): n[0]+=1;return f'<note id="z{n[0]}"'+re.sub(r' id="[^"]*"','',m[1])+m[2]
    t=re.sub(r'<note((?: [^>]*?)?)(/?>)',f,t)
    r=ET.fromstring(t)
    for d in r.iter('direction'):
        for q in list(d):
            if q.tag=='direction-type' and (q.find('metronome') is not None): d.remove(q)
    for m in r.iter('measure'):
        for d in list(m):
            if d.tag=='direction' and d.find('direction-type') is None:
                s=d.find('sound')
                if s is not None: m.insert(list(m).index(d),s)
                m.remove(d)
            elif d.tag=='harmony': m.remove(d)
    for q in r.iter('score-part'):
        for z in('part-name','part-abbreviation','part-name-display','part-abbreviation-display'):
            for e in q.findall(z): e.text='' if len(e)==0 else e.text
    for q in list(r.findall('credit')): r.remove(q)
    ult=None
    for d in r.iter('direction'):
        for q in list(d.findall('direction-type')):
            W=list(q.iter('words'))+list(q.iter('rehearsal'))
            for w in W:
                x=(w.text or '').strip()
                if basura(x) or (x==ult and w.get('font-weight')=='bold'): q.remove(w) if w in list(q) else None
                elif w.get('font-weight')=='bold': ult=x
            if W and len(q)==0: d.remove(q)
    for n in r.iter('note'):
        for l in list(n.findall('lyric')): n.remove(l)
        q=n.find('rest')
        if q is not None:
            for z in list(q): q.remove(z)
    return r
class M: pass
def parse(r):
    P=r.findall('part');assert len(P)==1,'partes'
    ms=[];div=1;ts=(4,4);tempo=None;ends=set()
    for me in P[0].findall('measure'):
        m=M();m.no=me.get('number');m.notes=[];m.ped=[];m.start=m.back=False;m.times=2;m.end=set(ends);m.jump={};m.endstart=False;m.tempo=[]
        t=mx=F(0);last=F(0);gr=[];ends_=False
        for e in me:
            if e.tag=='attributes':
                d=e.findtext('divisions');div=int(float(d)) if d else div
                q=e.find('time')
                if q is not None and q.findtext('beats'): ts=(sum(int(x) for x in q.findtext('beats').split('+')),int(q.findtext('beat-type')))
            elif e.tag=='backup': t-=F(e.findtext('duration'))/div
            elif e.tag=='forward': t+=F(e.findtext('duration'))/div;mx=max(mx,t)
            elif e.tag=='note':
                g=e.find('grace') is not None;d=F(e.findtext('duration') or 0)/div;ch=e.find('chord') is not None
                on=last if ch else t
                if e.find('pitch') is not None and e.get('print-object')!='no' and e.find('cue') is None:
                    p=e.find('pitch');mi=12*(int(p.findtext('octave'))+1)+ST[p.findtext('step')]+round(float(p.findtext('alter') or 0))
                    fg=[z.text for z in e.iter('fingering') if z.text];fg=[int(z.strip()[0]) for z in fg if z.strip()[:1] in '12345' and z.strip()]
                    ti={z.get('type') for z in e.findall('tie')}
                    m.notes.append(dict(t=on,d=d,m=mi,s=int(e.findtext('staff') or 1),id=e.get('id'),f=fg[0] if fg else 0,g=g,ch=ch,ts='start' in ti,te='stop' in ti,v=e.findtext('voice') or '1',arp=any(True for _ in e.iter('arpeggiate'))))
                if not ch and not g: last=t;t+=d;mx=max(mx,t)
                if g and not ch: last=t
            elif e.tag in('direction','sound'):
                off=F(e.findtext('offset') or 0)/div if e.tag=='direction' else 0
                for q in e.iter('pedal'): m.ped.append((t+off,q.get('type')))
                for q in ([e] if e.tag=='sound' else e.iter('sound')):
                    if q.get('tempo'): m.tempo.append((t,float(q.get('tempo'))));tempo=tempo or float(q.get('tempo'))
                    for z in('dacapo','dalsegno','tocoda','coda','segno','fine'):
                        if q.get(z): m.jump[z]=q.get(z)
                for w in e.iter('words'):
                    x=(w.text or '').strip().lower()
                    if re.match(r'd\.? ?c\.?|da capo',x): m.jump.setdefault('dacapo','yes')
                    if x=='fine': m.jump.setdefault('fine','yes')
            elif e.tag=='barline':
                q=e.find('ending')
                if q is not None:
                    n={int(x) for x in re.findall(r'\d+',q.get('number') or '')}
                    if q.get('type')=='start': ends|=n;m.end|=n;m.endstart=True
                    else: ends_=True
                q=e.find('repeat')
                if q is not None:
                    if q.get('direction')=='forward': m.start=True
                    else: m.back=True;m.times=int(q.get('times') or 2)
        if ends_: ends=set()
        m.ts=ts;m.full=F(ts[0]*4,ts[1]);m.len=mx;ms.append(m)
    for i,m in enumerate(ms): m.i=i
    return ms,tempo
def order(ms):
    o=[];i=0;st=0;ps=1;done=set();jumped=False;guard=0
    segno=next((k for k,m in enumerate(ms) if 'segno' in m.jump),0);coda=next((k for k,m in enumerate(ms) if 'coda' in m.jump),None)
    while i<len(ms) and guard<6000:
        guard+=1;m=ms[i]
        if m.start and not jumped and st!=i: st=i;ps=1
        if m.end and not jumped and ps not in m.end:
            i+=1;continue
        if m.end and jumped and max((max(x.end) for x in ms[i:i+9] if x.end),default=1)>max(m.end):
            i+=1;continue
        o.append(i)
        if jumped and 'fine' in m.jump: break
        if jumped and 'tocoda' in m.jump and coda is not None: i=coda;jumped='c';continue
        if m.back and not jumped and (i,ps) not in done:
            tot=max(m.times,2)
            if ps<tot or (m.end and ps in m.end and any(ps+1 in x.end for x in ms[i+1:i+12])):
                done.add((i,ps));ps+=1;i=st;continue
        if m.back: st=i+1;ps=1
        elif m.end and i+1<len(ms) and not ms[i+1].end: st=i+1 if not jumped else st;ps=1
        if not jumped and ('dacapo' in m.jump or 'dalsegno' in m.jump):
            jumped=True;i=0 if 'dacapo' in m.jump else segno;continue
        i+=1
    return o
def flat(ms,o):
    """→ notas [t,d,m,staff,dedo,id,k], pedal, inicio de cada compás visitado"""
    T=F(0);N=[];pd=[];V=[];open_={}
    for k,i in enumerate(o):
        m=ms[i];V.append((T,i));L=m.len
        if k and i!=o[k-1]+1: open_={}
        # adornos: justo antes de su nota
        gr={}
        for n in m.notes:
            if n['g']: gr.setdefault((n['t'],n['s'],n['v']),[]).append(n)
        for (t,s,v),g in gr.items():
            q=[];
            for n in g:
                if n['ch'] and q: q[-1].append(n)
                else: q.append([n])
            st=min(F(1,8),F(1,2)/len(q))
            for j,c in enumerate(q):
                for n in c: N.append([T+t-st*(len(q)-j),st,n['m'],n['s'],n['f'],n['id'],k])
        nw={}
        for n in m.notes:
            if n['g']: continue
            key=(n['m'],n['s'])
            if n['te'] and key in open_ and abs(open_[key][0]+open_[key][1]-(T+n['t']))<F(1,50):
                x=open_[key];x[1]+=n['d']
                if n['ts']: nw[key]=x
                else: open_.pop(key)
                if n['ts']: open_[key]=x
                continue
            x=[T+n['t'],n['d'],n['m'],n['s'],n['f'],n['id'],k];N.append(x)
            if n['ts']: open_[key]=x
        for t,k_ in m.ped: pd.append((T+t,k_))
        T+=L
    if N and min(n[0] for n in N)<0:
        z=-min(n[0] for n in N)
        for n in N:
            if n[0]<0: n[0]=F(0);n[1]=max(n[1],F(1,16))
    P=[];dn=None
    for t,k_ in sorted(pd,key=lambda x:(x[0],x[1]!='stop')):
        if k_ in('start','resume'):
            if dn is not None and t>dn: P.append((dn,t))
            dn=t
        elif k_=='change':
            if dn is not None and t>dn: P.append((dn,t))
            dn=t
        elif k_ in('stop','discontinue') and dn is not None:
            if t>dn: P.append((dn,t))
            dn=None
    if dn is not None and T>dn: P.append((dn,T))
    return N,[(float(a),float(b)) for a,b in P],V,T
