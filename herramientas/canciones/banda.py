"""Banda de acompañamiento: acordes por pulso (Viterbi) + bajo, cuerdas y batería. Mismo algoritmo que Models/Band.swift"""
import math
MEM,CB,CI=.4,.9,1.8
KIND=[(0,4,7),(0,3,7),(0,4,7,10),(0,3,6)];PEN=[0,0,.35,.5]
def chords(notes,bar,pick,beat,end):
    """notes=[(t,d,midi)] → [(t0,t1,raíz,tipo,bajo)]"""
    grid=[];t=pick-bar if pick>0 else 0.0
    while t<end-.01:
        if t+beat>.01: grid.append(max(0,t))
        t+=beat
    grid.append(end);n=len(grid)-1
    isbar=lambda x:abs(((x-pick)/bar)-round((x-pick)/bar))<.01
    barof=lambda x:pick+math.floor((x-pick)/bar+.001)*bar
    ns=sorted(notes);S=[(r,k) for r in range(12) for k in range(4)];E=[];low=[]
    for i in range(n):
        a,b=grid[i],grid[i+1];w=[0]*12;bs=None
        for t,d,m in ns:
            if t>=b-.001: break
            o=min(b,t+d)-max(a,t)
            if o<=.02:
                if m<57 and t<a and t>=barof(a)-.01: w[m%12]+=MEM    # el bajo del compás sigue contando
                continue
            v=min(o,b-a)/(b-a)
            if t<=a+.02: v+=.35
            if m<57: v*=1.3
            w[m%12]+=v
            if t<=a+beat*.26 and (bs is None or m<bs): bs=m
        low.append(bs);tot=sum(w) or 1;e=[]
        for r,k in S:
            c=[(r+x)%12 for x in KIND[k]];s=sum(w[p] for p in c)-1.0*(sum(w)-sum(w[p] for p in c))
            s+=.25*w[r]
            if w[(r+KIND[k][1])%12]==0: s-=.12*tot
            if bs is not None:
                if bs%12==r: s+=.6
                elif bs%12 not in c: s-=.4
            if k==2 and w[(r+10)%12]==0: s-=.5
            e.append(s-PEN[k])
        E.append(e)
    B=E[0][:];F=[]
    for i in range(1,n):
        j=max(range(48),key=lambda q:B[q]);cost=CB if isbar(grid[i]) else CI;nb=[];f=[]
        for q in range(48):
            if B[q]>=B[j]-cost: nb.append(B[q]+E[i][q]);f.append(q)
            else: nb.append(B[j]-cost+E[i][q]);f.append(j)
        B=nb;F.append(f)
    q=max(range(48),key=lambda q:B[q]);P=[q]
    for f in reversed(F): q=f[q];P.append(q)
    P.reverse();out=[]
    for i,q in enumerate(P):
        r,k=S[q];c=[(r+x)%12 for x in KIND[k]];b=low[i]%12 if low[i] is not None and low[i]<60 and low[i]%12 in c else r
        if out and out[-1][2:4]==(r,k) and not isbar(grid[i]): out[-1]=(out[-1][0],grid[i+1])+out[-1][2:]
        else: out.append((grid[i],grid[i+1],r,k,b))
    return out
def near(pc,lo,hi,x):
    return min((p for p in range(lo,hi+1) if p%12==pc),key=lambda p:abs(p-x))
def band(ch,bar,pick,beat,end,bpm):
    """→ [(t,dur,midi,vel,instr)]  0 bajo 1 cuerdas 2 batería"""
    o=[];pb=36;ps=[60,64,67]
    for t0,t1,r,k,b in ch:
        x=near(b,28,43,pb);pb=x;d=t1-t0
        half=3.0 if beat==1.5 and bar>=6 else 1.5 if beat==1.5 else 2.0 if bar>=4 else 1.0 if bar==2 else d
        if d>=2*half-.01:
            f=near((r+KIND[k][2])%12 if b==r else r,28,43,x-3);o+=[(t0,half*.95,x,88,0),(t0+half,(d-half)*.95,f,78,0)]
        else: o.append((t0,d*.95,x,88,0))
    i=0
    while i<len(ch):                               # cuerdas: un acorde hasta que cambie
        j=i
        while j+1<len(ch) and ch[j+1][2:4]==ch[i][2:4] and ch[j+1][1]-ch[i][0]<=bar*2+.01: j+=1
        c=[(ch[i][2]+x)%12 for x in KIND[ch[i][3]]];c=c if len(c)==3 else [c[0],c[1],c[3]]
        import itertools
        best=min((tuple(near(p,55,74,y) for p,y in zip(q,ps)) for q in itertools.permutations(c)),key=lambda v:(len(set(v))<3,sum(abs(a-b) for a,b in zip(v,ps)),max(v)-min(v)))
        ps=sorted(best)
        for p in ps: o.append((ch[i][0],(ch[j][1]-ch[i][0])*.98,p,58,1))
        i=j+1
    t=pick;n=0;fast=bpm>=(130 if beat==1 else 200)
    while t<end-.01:
        lastb=t+bar>=end-.01
        if lastb: o.append((t,.5,36,80,2));break
        beats=round(bar/beat);fill=n%8==7
        for q in range(beats):
            u=t+q*beat
            strong=(q%2==0) if beats%2==0 else q==0
            if strong: o.append((u,.3,36,92 if q==0 else 74,2))
            else: o.append((u,.3,38,60 if beats%2==0 else 40,2))
            if beat==1.5: o+=[(u+h*.5,.2,42,52 if h==0 else 34,2) for h in range(3)]
            else: o+=[(u,.2,42,52,2)]+([] if fast else [(u+.5,.2,42,34,2)])
            if fill and q==beats-1 and not fast: o.append((u+beat/2 if beat==1 else u+1,.2,38,50,2))
        t+=bar;n+=1
    return sorted(o)
