import sys,os,re,pickle,fitz
sys.path[:0]=['/tmp/score','/tmp/fing']
import align
def job(l):
    p=l.split('|');i=p[0];w='w/'+i
    if not os.path.exists(w+'/out.pdf'): return i+' SIN PDF'
    try:
        mid=w+('/unf.midi' if os.path.exists(w+'/unf.midi') else '/out.midi');pdf=w+'/out.pdf'
        r=align.run(mid,pdf);pickle.dump((os.path.basename(pdf),)+r,open(f'{w}/al.pkl','wb'));P,cols,S,q,L,O,path,res,jumps=r
        ok=sum(x is not None for x in res);cov=len(set(path))/len(cols)
        return f"{i:28s} {ok}/{len(L)} = {100*ok/len(L):.1f}%  partitura {100*cov:.0f}%  saltos {len(jumps)} {jumps[:4]}  pistas {len(set(x[3] for x in L))} págs {len(P)}"
    except Exception as e: return f'{i} ERROR {e!r}'
if __name__=='__main__':
    from multiprocessing import Pool
    L=[l.strip() for l in open(os.environ.get('CAT','cat.txt'))];only=set(sys.argv[1:])
    if only: L=[l for l in L if l.split('|')[0] in only]
    with Pool(2) as p:
        for l in p.imap_unordered(job,L,chunksize=1): print(l,flush=True)
