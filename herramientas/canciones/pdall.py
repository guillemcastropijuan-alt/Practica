import sys,os,re,json,traceback
sys.path.insert(0,'/home/claude/bib')
import pd
from idx import K
from multiprocessing import Pool
OUT='/tmp/pd/all/'
def job(l):
    p=l.split('|');i,k=(p[1].split(':')+[None])[:2];i=int(i);b=tuple(map(int,k.split('-'))) if k else None;o=p[11] if len(p)>11 else ''
    try: s=pd.build(p[0],pd.pdmx(i),(p[2],p[3],''),int(p[6]),noped='noped' in o,out=OUT,bars=b)
    except Exception as e: return dict(id=p[0],err=repr(e)[:150]+traceback.format_exc()[-200:])
    s['src']=p[1];s['bpm']=int(p[6]);return s
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True);L=open('pdsel.txt').read().strip().split('\n');only=set(sys.argv[1:])
    if only: L=[l for l in L if l.split('|')[0] in only]
    S={} if not only else json.load(open('pdall.json'))
    with Pool(2) as P:
        for s in P.imap_unordered(job,L): S[s['id']]=s
    json.dump(S,open('pdall.json','w'),ensure_ascii=False)
    for s in S.values():
        if 'err' in s: print('ERR',s['id'],s['err'])
    G=[s for s in S.values() if 'err' not in s];print(len(G),'kb',sum(s['kb'] for s in G))
