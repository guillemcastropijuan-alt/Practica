"""Prueba todas las candidatas de la colección: qué son y si están bien escritas"""
import pd,mx,sys,json,re,zipfile,collections
from idx import K,C,cl
from multiprocessing import Pool
def info(i):
    try:
        x=pd.pdmx(i);r=mx.clean(x);ti=[re.sub(r'\s+',' ',t.strip()) for t in re.findall(r'<(?:work-title|movement-title|work-number|movement-number)>([^<]*)<',x)]
        cr=[re.sub(r'\s+',' ',t.strip()) for t in re.findall(r'<credit-words[^>]*>([^<]*)<',x)][:6];rg=re.findall(r'<rights[^>]*>([^<]*)<',x);ar=re.findall(r'<creator type="(?!composer)(\w+)">([^<]*)<',x)
        ms,tp=mx.parse(r);o=mx.order(ms);N,P,V,T=mx.flat(ms,o);ks=re.search(r'<fifths>(-?\d+)',x)
        N.sort(key=lambda n:(n[0],-n[2]));top=[];lt=None
        for n in N:
            if n[3]==1 and n[0]!=lt: top.append(n[2]);lt=n[0]
            if len(top)>=14: break
        # choques: segundas menores que suenan a la vez
        by=collections.defaultdict(list)
        for n in N: by[n[0]].append(n[2])
        cl_=sum(any(abs(a-b)==1 for a in v for b in v) for v in by.values())/max(1,len(by))
        nm='C C# D Eb E F F# G Ab A Bb B'.split()
        return dict(i=i,t=K[i]['title'],by=K[i]['by'],r=K[i]['ratings'],s=K[i]['rating'],up=K[i]['uploader'],ti=ti,cr=cr,rg=rg,ar=ar,n=len(N),c=len(ms),v=len(o),raro=sum(m.len!=m.full for m in ms[1:-1]),tp=tp,ks=int(ks[1]) if ks else 0,ts=ms[len(ms)//2].ts,f=sum(n[4]>0 for n in N),p=len(P),ch=round(cl_,3),top=' '.join(nm[m%12] for m in top),T=float(T),dens=round(len(N)/float(T),2) if T else 0)
    except Exception as e: return dict(i=i,t=K[i]['title'],by=K[i]['by'],err=repr(e)[:90])
if __name__=='__main__':
    extra=[i for i,d in enumerate(K) if not cl(d) and (d['by'] in('Traditional','Stephen Foster','Gustav Mahler','Luigi Denza','Henryk Wieniawski','Henri Bertini','Jean-Baptiste Lully','Marc-Antoine Charpentier','Franz Behr','William Boyce','Franz Xaver Gruber','James Lord Pierpont','Samuel A. Ward'))]
    I=[i for i,_ in C]+extra
    with Pool(2) as p: R=list(p.imap_unordered(info,I,chunksize=8))
    json.dump(R,open('scan.json','w'));print(len(R),sum('err' in r for r in R),collections.Counter(r['err'][:50] for r in R if 'err' in r).most_common(8))
