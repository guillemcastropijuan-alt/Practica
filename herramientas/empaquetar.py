"""Mete las partituras, los MIDI y los textos (carpeta contenido/) en paquetes comprimidos dentro de la app.

Hay que ejecutarlo cada vez que cambie algo en contenido/:  python3 herramientas/empaquetar.py  (necesita pikepdf)

Los PDF se guardan descomprimidos y juntos: comparten tipografías y dibujos, y así LZMA los reduce a la tercera
parte sin tocar ni un trazo. La app saca cada uno cuando se abre (Services/LibraryFiles.swift)."""
import pikepdf,glob,os,json,lzma,io,hashlib,sys
from multiprocessing import Pool
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B,I,OUT=R+'/contenido/biblioteca/',R+'/contenido/idiomas/',R+'/Practica/Paquetes/'
def xz(b): return lzma.compress(b,check=lzma.CHECK_CRC32,preset=6|lzma.PRESET_EXTREME)
def pdf(p):
    d=pikepdf.open(p);who=str(d.docinfo.get('/Producer','')) if '/Info' in d.trailer else ''
    for o in d.objects:
        if isinstance(o,(pikepdf.Dictionary,pikepdf.Stream)) and '/Metadata' in o: del o['/Metadata']
    if '/Info' in d.trailer: del d.trailer['/Info']
    s=io.BytesIO();d.save(s,stream_decode_level=pikepdf.StreamDecodeLevel.generalized,compress_streams=False,object_stream_mode=pikepdf.ObjectStreamMode.disable,deterministic_id=True)
    return who[:12],os.path.basename(p),s.getvalue()
delta=lambda x:[x[0]]+[b-a for a,b in zip(x,x[1:])]
def notas(p):
    """Por columnas y en diferencias: ocupa la mitad (ScoreFollow lo deshace)"""
    d=json.load(open(p));n=[list(c) for c in zip(*d['notes'])]
    for i in(0,4,5,6): n[i]=delta(n[i])
    d['notes']=n;d['visits']=[delta(list(c)) for c in zip(*d['visits'])]
    return os.path.basename(p),json.dumps(d,separators=(',',':')).encode()
def main():
    os.makedirs(OUT,exist_ok=True)
    for f in glob.glob(OUT+'*'): os.remove(f)
    files={}
    def packs(name,items,size):
        out=[];buf=b'';k=0
        for f,b in items:
            files[f]=[f'{name}-{k}',len(buf),len(b)];buf+=b
            if len(buf)>=size: out.append(buf);buf=b'';k+=1
        if buf: out.append(buf)
        return [(f'{name}-{i}',b) for i,b in enumerate(out)]
    with Pool() as q:
        P=sorted(q.map(pdf,glob.glob(B+'*.pdf')))
        J=packs('partituras',[(f,b) for _,f,b in P],8_000_000)
        J+=packs('notas',[notas(p) for p in sorted(glob.glob(B+'*.score.json'))],2_000_000)
        J+=packs('midi',[(os.path.basename(p),open(p,'rb').read()) for p in sorted(glob.glob(B+'*.mid'))],2_000_000)
        J+=[(os.path.basename(p)[:-5],json.dumps(json.load(open(p)),ensure_ascii=False,separators=(',',':')).encode()) for p in [B+'catalogo.json']+sorted(glob.glob(I+'*.json'))]
        v=hashlib.sha256(b''.join(b for _,b in J)).hexdigest()[:12]
        J.append(('indice',json.dumps({'version':v,'files':files},separators=(',',':')).encode()))
        for (n,_),z in zip(J,q.map(xz,[b for _,b in J],chunksize=1)): open(OUT+n+'.xz','wb').write(z)
    print(v,len(files),'archivos en',len(J),'paquetes:',sum(os.path.getsize(f) for f in glob.glob(OUT+'*'))/1e6,'MB')
if __name__=='__main__': main()
