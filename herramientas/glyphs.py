import pymupdf as fitz,io,collections
from fontTools.cffLib import CFFFontSet
from fontTools import t1Lib
def names(doc):
    """fuente -> {gid: nombre}"""
    out={}
    for pg in doc:
        for f in pg.get_fonts(full=True):
            x=f[0];n=f[3].split('+')[-1]
            if x in out: continue
            _,ext,_,buf=doc.extract_font(x)
            if not any(k in n for k in('mmentaler','feta','Aybabtu')): continue
            try:
                if ext in('cff','otf'):
                    s=CFFFontSet();s.decompile(io.BytesIO(buf),None);out[x]=(n,s[0].getGlyphOrder())
                else: out[x]=(n,ext,len(buf))
            except Exception as e: out[x]=(n,ext,repr(e)[:80])
    return out
if __name__=='__main__':
    import glob
    for p in sorted(glob.glob('/home/claude/practica/contenido/biblioteca/*.pdf')):
        d=fitz.open(p);print(p.split('/')[-1],{k:(v[0],v[1][:6] if isinstance(v[1],list) else v[1:]) for k,v in names(d).items()})
