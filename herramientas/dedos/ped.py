import numpy as np,bisect
def auto(notes,bar,pick,end,beat=1.0,maxlen=None):
    """pedal por armonía: programación dinámica sobre los pulsos. notes=[(t,d,m,h,..)]"""
    grid=[];t=0.0
    if pick: grid.append(0.0);t=pick
    n=0
    while t<end-1e-6:
        k=0
        while k*beat<bar-1e-6 and t+k*beat<end-1e-6: grid.append(t+k*beat);k+=1
        t+=bar
    grid.append(end);G=sorted(set(round(g,4) for g in grid));N=len(G)-1
    ns=sorted((x[0],x[2],x[3],x[1]) for x in notes);st=[x[0] for x in ns]
    def seg(i,j):
        a,b=G[i],G[j];x=[ns[k] for k in range(bisect.bisect_left(st,a-1e-3),bisect.bisect_left(st,b-1e-3))]
        if not x: return 0.6,False
        if a>=0 and min(z[0] for z in x)>a+beat*.99: return 1.5,True
        lowm=min(z[1] for z in x);c=0;S=set()
        first=[z for z in x if z[0]<=a+beat*.51];b0=min(z[1] for z in first) if first else lowm
        for t,m,h,d in x: S.add(m)
        S=sorted(S)
        for u in range(len(S)):
            for v in range(u+1,len(S)):
                k=(S[v]-S[u]);r=S[u]
                w=1.6 if r<48 else 1.2 if r<57 else .8 if r<69 else .35
                if k==1: c+=1.7*w
                elif k==2: c+=.75*w
                elif k%12 in(1,11) : c+=.5*w
                elif k%12==2 or k%12==10: c+=.12*w
        if b0>lowm+0: c+=1.1 if b0-lowm>2 else 1.6       # el bajo llega tarde: mejor cambiar con él
        return c,True
    M=int(round((maxlen or bar)/beat));B=[0.]+[1e9]*N;K=[0]*(N+1)
    for j in range(1,N+1):
        for i in range(max(0,j-M),j):
            if G[j]-G[i]>(maxlen or bar)+1e-6: continue
            # no cruzar la barra salvo desde ella
            c,_=seg(i,j);on=abs(((G[i]-pick)/bar)-round((G[i]-pick)/bar))<1e-4
            v=B[i]+c+1.9+(0 if on else .5)
            if v<B[j]: B[j]=v;K[j]=i
    out=[];j=N
    while j>0: out.append((G[K[j]],G[j]));j=K[j]
    out.reverse()
    return [(a,b) for a,b in out if seg(G.index(a),G.index(b))[1]]
