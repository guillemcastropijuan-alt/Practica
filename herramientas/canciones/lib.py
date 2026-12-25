import os,sys,pickle,json,shutil,re,warnings;warnings.filterwarnings('ignore')
from pack import *
SKIP={'chopin-preludio-13','bizet-carmen','rachmaninov-preludio-3-2'}
GD=None
def one(i,new):
    global GD
    par()
    if GD is None: GD=guides()
    if new:
        w='w/'+i;al=pickle.load(open(w+'/al.pkl','rb'))[1:];mid=w+('/unf.midi' if os.path.exists(w+'/unf.midi') else '/out.midi')
        o,pd,_=join.load(i);strip(w+'/out.pdf',B+i+'.pdf');shutil.copy(mid,B+i+'.mid');pdf=B+i+'.pdf';bar,beat=meter(mid);pk=pickup(i,bar);pdfname=None
    else:
        r=pickle.load(open(f'/tmp/score/{i}.pkl','rb'));al=r[1:];pdf=B+r[0];mid=B+i+'.mid';bar,beat=meter(mid)
        src=i if os.path.exists(f'w/{i}/al.pkl') else None
        if src: o,pd,_=join.load(src)
        else: o=[(t/al[3],d/al[3],m,None,0,None) for t,m,d,k in al[4]];pd=[]
        pk=PK.get(i,0.0);pdfname=r[0][:-4] if r[0][:-4]!=i else None
        if any(x[3] is None for x in o):
            tr={}
            for t in al[4]: tr.setdefault(t[3],[]).append(t[1])
            av={k:sum(v)/len(v) for k,v in tr.items()};R={k for k,v in av.items() if v>=60}
            if len(tr)>=2:
                if len(R)==len(tr): R.remove(min(av,key=av.get))
                if not R: R={max(av,key=av.get)}
            o=[(x[0],x[1],x[2],0 if ((al[4][n][3] in R) if len(tr)>=2 else x[2]>=60) else 1,0,None) for n,x in enumerate(o)]
    N=[[x[0],x[1],x[2],x[3],x[4],0] for x in o]
    ex=satie(N) if 'gymnopedie' in i else 0
    mv,hd=hands(N);lockmore(i,N,GD);sp=spread(N);fingers(N);pr=sum(1 for n in N if n[4])
    end=max(n[0]+n[1] for n in N);cov=sum(b-a for a,b in pd)/end;kind='no'
    if pd and cov>.45: P=pd;kind='escrito'
    elif not NOPED.match(i):
        P=ped.auto(N,bar,pk,end,beat);kind='auto'
        if pd:   # donde lo escribió el editor, manda el editor
            P=[(a,b) for a,b in P if not any(a<d-.05 and b>c+.05 for c,d in pd)]+list(pd);P.sort();kind='mixto'
    elif pd: P=pd;kind='escrito'
    else: P=[]
    P=[(max(0,a),b) for a,b in P if b-a>.2]
    n,t=write(i,dict(pdf=pdf),al,N,P,bar,pk,pdfname)
    return f"{i:28s} {n}/{t} compás {bar:g} anacrusa {pk:g} dedos impresos {pr} pasadas {mv} imposibles {hd} repetidos {sp} satie {ex} pedal {kind} {len(P)}"
PK={"beethoven-claro-de-luna-1":1,"beethoven-minueto-woo82":1,"beethoven-para-elisa":.5,"burgmuller-pastoral":1.5,"chopin-nocturno-9-2":.5,"chopin-preludio-4":1,"chopin-preludio-7":1,"grieg-hoja-album":.5,"mozart-marcha-turca":1,"schumann-campesino":.5,"schumann-ensueno":1,"schumann-jinete":.5}
def job(a):
    try: return one(*a)
    except Exception as e:
        import traceback;return a[0]+' ERROR '+traceback.format_exc()[-400:]
if __name__=='__main__':
    from multiprocessing import Pool
    new=[l.split('|')[0] for l in open(os.environ.get('CAT','cat.txt'))];new=[i for i in new if i not in SKIP]
    old=[os.path.basename(f)[:-4] for f in glob.glob('/tmp/score/*.pkl')];old=[i for i in old if i not in new and not i.startswith('cancion')]
    only=set(sys.argv[1:]);J=[(i,1) for i in new]+[(i,0) for i in sorted(old)]
    if only: J=[j for j in J if j[0] in only]
    with Pool(1,maxtasksperchild=6) as p:
        for r in p.imap(job,J): print(r,flush=True)
