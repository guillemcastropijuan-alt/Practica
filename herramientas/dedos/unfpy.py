import mido,sys
from fractions import Fraction as F
def spans(ev):
    V={};RS=[]
    for l in open(ev):
        p=l.rstrip('\n').split('\t')
        if p[0]=='V': V.setdefault(int(p[2]),{})[F(p[1].split(':')[0])]=p[3] if 0 else p[3]
        if p[0]=='RS': RS.append(F(p[1].split(':')[0]))
    st=V.get(-1,{});en=V.get(1,{});RS=sorted(set(RS));o=[]
    pos=sorted(st)
    for b in pos:
        if '1' in st[b]:
            c=min([x for x in st if x>b and '2' in st[x]],default=None)
            if c is None: continue
            a=max([x for x in RS if x<=b],default=F(0));o.append((a,b,c))
    return o
def go(i):
    w='w/'+i;m=mido.MidiFile(w+'/out.midi');q=m.ticks_per_beat;seg=[];cur=F(0)
    for a,b,c in spans(w+'/out.ev'): seg+=[(cur,c),(a,b)];cur=c
    end=max(sum(x.time for x in t) for t in m.tracks);seg.append((cur,None))
    T=lambda x:end+1 if x is None else int(x*4*q)
    out=mido.MidiFile(type=1,ticks_per_beat=q)
    for t in m.tracks:
        n=[];on={};ab=0;meta=[]
        for x in t:
            ab+=x.time
            if x.type=='note_on' and x.velocity: on[(x.channel,x.note)]=(ab,x.velocity)
            elif x.type in('note_on','note_off'):
                k=(x.channel,x.note)
                if k in on: s,v=on.pop(k);n.append((s,ab,x.channel,x.note,v))
            else: meta.append((ab,x))
        E=[];off=0
        for z,(a,b) in enumerate(seg):
            A,B=T(a),T(b)
            for s,e,c,p,v in n:
                if A<=s<B: E+=[(s-A+off,1,mido.Message('note_on',channel=c,note=p,velocity=v)),(min(e,B)-A+off,0,mido.Message('note_off',channel=c,note=p,velocity=0))]
            if z==0: E+=[(s,-1,x) for s,x in meta if s<B and x.type!='end_of_track']
            off+=B-A
        E.sort(key=lambda e:e[:2]);tr=mido.MidiTrack();last=0
        for s,_,x in E: tr.append(x.copy(time=s-last));last=s
        out.tracks.append(tr)
    out.save(w+'/unf.midi');return seg
for i in sys.argv[1:]: print(i,[(str(a),str(b)) for a,b in go(i)])
