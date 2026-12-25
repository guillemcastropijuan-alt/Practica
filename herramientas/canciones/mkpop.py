import sys,os,subprocess,json,warnings;warnings.filterwarnings('ignore')
from pack import *
sys.path.insert(0,'pop')
import arr,align,mido,lacri
os.chdir('/home/claude/bib')
LP='/usr/local/lib/python3.13/site-packages/lilypond-binaries/bin/lilypond'
SK={('jingle',1),('nochedepaz',1),('jubilate',1),('gruta',3)}
def midi(T,R,L,f,bpm):
    m=mido.MidiFile(type=1,ticks_per_beat=480);c=mido.MidiTrack();m.tracks.append(c)
    c.append(mido.MetaMessage('time_signature',numerator=T.M[0],denominator=T.M[1],time=0));c.append(mido.MetaMessage('set_tempo',tempo=int(6e7/bpm),time=0))
    for ev,v in((R,88),(L,70)):
        E=[]
        for t,d,ps in ev:
            for p in ps: E+=[(int(t*480),1,p),(int((t+d)*480)-(1 if 1 else 0),0,p)]
        E.sort();tr=mido.MidiTrack();m.tracks.append(tr);last=0
        for t,on,p in E: tr.append(mido.Message('note_on' if on else 'note_off',note=p,velocity=v if on else 0,time=t-last));last=t
    m.save(f)
def one(a):
    T,lev=a;par();id=f'pop-{T.id}-{lev}'
    try:
        C=getattr(T,'custom',None)
        if C: arr.spell=lacri.spell;R,L,P=C(T,lev)
        else: arr.prep(T);R,L,P=arr.arrange(T,lev)
        FG=[]
        for ev,d in((R,1),(L,-1)):
            ev.sort();ns=[(float(t),float(du),p) for t,du,ps in ev for p in sorted(ps)]
            r=ft.run(ns,d);k=0;D={}
            for j,(t,du,ps) in enumerate(ev): D[j]=[int(x) for x in r[k:k+len(ps)]];k+=len(ps)
            FG.append(D)
        for ev in(R,L):
            for j,(t,du,ps) in enumerate(ev): ev[j]=(t,du,sorted(ps))
        os.makedirs('pp',exist_ok=True);open(f'pp/{id}.ly','w').write(arr.ly(T,lev,R,L,P,FG[0] if lev==1 else None,FG[1] if lev==1 else None))
        r=subprocess.run([LP,'-s','-dno-point-and-click','-o',f'pp/{id}',f'pp/{id}.ly'],capture_output=True,text=True)
        if not os.path.exists(f'pp/{id}.pdf'): return id+' SIN PDF '+r.stderr[:300]
        bpm=T.bpm*(1 if T.M[1]==4 or T.M==(3,8) else 1.5);midi(T,R,L,f'pp/{id}.mid',bpm)
        al=align.run(f'pp/{id}.mid',f'pp/{id}.pdf');Ls=al[4]
        N=[[t/480,d/480,m,0 if k==1 else 1,0,0] for t,m,d,k in Ls]
        fingers(N)
        # dedos impresos = dedos de la app
        ped_=[(float(a),float(b)) for a,b in P] if C and lev>1 else [(float(a),float(b)) for a,b in P] if lev==3 else ([(float(a),float(b)) for a,b in P] if lev==2 and T.M in((3,4),(6,8)) and T.group!='x' and T.bpm<=100 else [])
        strip(f'pp/{id}.pdf',B+id+'.pdf');shutil.copy(f'pp/{id}.mid',B+id+'.mid')
        n,t=write(id,dict(pdf=B+id+'.pdf'),al,N,ped_,float(T.bar),float(T.pick))
        import collections
        pf=[x for j in sorted(FG[0]) for x in FG[0][j]];ap=[x[5] for x in sorted([x for x in N if x[3]==0],key=lambda x:(x[0],x[2]))]
        dif=sum(a!=b for a,b in zip(pf,ap)) if len(pf)==len(ap) else -1
        hd=max([max(y)-min(y) for _,_,y in L]+[0])
        return f"{id:22s} {n}/{t} pág {align.fitz_pages(B+id+'.pdf') if 0 else len(al[0])} dedos≠{dif} saltos {len(al[8-0]) if len(al)>8 else 0} mano izq {hd} pedal {len(ped_)} {r.stderr[:120]}"
    except Exception as e:
        import traceback;return id+' ERROR '+traceback.format_exc()[-500:]
if __name__=='__main__':
    from multiprocessing import Pool
    Ts=arr.load()+[lacri.make()];J=[(T,l) for T in Ts for l in(1,2,3) if (T.id,l) not in SK]
    only=set(sys.argv[1:]);J=[j for j in J if not only or j[0].id in only]
    with Pool(2) as p:
        for r in p.imap(one,J): print(r,flush=True)
