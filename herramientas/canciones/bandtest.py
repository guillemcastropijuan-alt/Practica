import sys;sys.path.insert(0,'pop')
import arr,banda,mabc
ok=tot=0;bad=[]
if len(sys.argv)>1: banda.MEM,banda.CB,banda.CI=map(float,sys.argv[1:4])
SK={('jingle',1),('nochedepaz',1),('jubilate',1),('gruta',3)}
for T in arr.load():
    arr.prep(T)
    for lev in(1,2,3):
        R,L,P=arr.arrange(T,lev);N=[(float(t),float(d),p) for t,d,ps in R+L for p in ps]
        beat=1.5 if T.M[1]==8 and T.M[0]%3==0 and T.M[0]>3 else 1.0 if T.M[1]!=8 else float(T.bar)
        c=banda.chords(N,float(T.bar),float(T.pick),beat,float(T.end));g=w=0
        for a,b,r,q,f in T.seg:
            for u0,u1,cr,ck,cb in c:
                o=min(float(b),u1)-max(float(a),u0)
                if o>0:
                    w+=o
                    if cr==r and (q[1]==banda.KIND[ck][1]): g+=o
        ok+=g;tot+=w
        if g/w<.8: bad.append((T.id,lev,round(g/w,2)))
print(sys.argv[1:],round(ok/tot,3),len(bad),bad[:8])
