import sys,glob,os,re,pickle,time
sys.path[:0]=['/tmp/score','/tmp/fing']
import align
B='/home/claude/practica/contenido/biblioteca/'
def job(m):
    n=os.path.basename(m)[:-4];pdf=B+n+'.pdf'
    if not os.path.exists(pdf): pdf=B+re.sub(r'-\d$','',n)+'.pdf'
    r=align.run(m,pdf);pickle.dump((os.path.basename(pdf),)+r,open(f'/tmp/score/{n}.pkl','wb'));P,cols,S,q,L,O,path,res,jumps=r
    ok=sum(x is not None for x in res);cov=len(set(path))/len(cols)
    return f"{n:30s} notas {ok}/{len(L)} = {100*ok/len(L):.1f}%  partitura usada {100*cov:.0f}%  saltos {len(jumps)} {jumps[:5]}  barras {[len(x['bars'])-1 for x in S][:6]}"
if __name__=='__main__':
    from multiprocessing import Pool
    with Pool(2) as p:
        for l in p.imap(job,sorted(glob.glob(B+'*.mid')),chunksize=1): print(l,flush=True)
