import subprocess,os,shutil,re,sys,glob
from multiprocessing import Pool
LB='/usr/local/lib/python3.13/site-packages/lilypond-binaries/bin/';M='/tmp/mutopia/ftp/'
def job(l):
    p=l.split('|');i=p[0];src=M+p[1];w=f'w/{i}';shutil.rmtree(w,ignore_errors=True)
    top=os.path.dirname(src)
    shutil.copytree(top,w);main=os.path.basename(src)
    for f in glob.glob(w+'/**/*.*ly',recursive=True)+glob.glob(w+'/**/*.ly',recursive=True):
        t=open(f,'rb').read()
        try: t=t.decode('utf8')
        except: t=t.decode('latin1')
        open(f,'w').write(t)
        subprocess.run([LB+'convert-ly','-e',os.path.basename(f)],cwd=os.path.dirname(f),capture_output=True)
        t=open(f).read()
        t=re.sub(r'tagline *= *[^\n]*','',t) if 0 else t
        # sin \midi: que lo haya
        open(f,'w').write(t)
    f=w+'/'+main;t=open(f).read()
    inc=open('log.ily').read()
    if '\\midi' not in t and '\\layout' in t: t=re.sub(r'\\layout\s*\{',r'\\midi { } \\layout {',t)
    t=re.sub(r'#\(set-default-paper-size[^\n]*','',t)
    t=re.sub(r'\\version *"2\.2[67][^"]*"','\\\\version "2.25.12"',t)
    t=re.sub(r'[-^_]\\deprecateddim','',t)
    t=t.replace('\\bigger','\\larger').replace('\\applyMusic #unfold-repeats','\\unfoldRepeats')
    t=t.replace(' 4 0 0)',' 4)').replace('\\sustainDown','\\sustainOn').replace('\\sustainUp','\\sustainOff')
    t=re.sub(r'(\\new PianoStaff <<\s*)\\key g \\major\s*\\time 3/4',r'\1',t).replace('\\new Staff {\n      \\key g \\major\n      \\override Fingering','\\new Staff {\n      \\key g \\major \\time 3/4\n      \\override Fingering') if i=='mozart-k545-2' else t
    # el registro va detrás de la versión y de los includes de idioma
    m=re.search(r'\\version[^\n]*\n',t);k=m.end() if m else 0
    t=t[:k]+'\\include "log.ily"\n#(set-default-paper-size "a4")\n'+t[k:]
    open(f,'w').write(t);open(w+'/log.ily','w').write(inc)
    for z in glob.glob(w+'/*.ev'): os.remove(z)
    try: r=subprocess.run([LB+'lilypond','-dno-print-pages' if 0 else '-dpoint-and-click','-o','out',main],cwd=w,capture_output=True,text=True,timeout=420)
    except subprocess.TimeoutExpired: return f'{i}: TIEMPO'
    err=[x for x in r.stderr.split('\n') if 'error' in x.lower()]
    out=sorted(os.path.basename(x) for x in glob.glob(w+'/out*'))
    return f"{i}: rc{r.returncode} {out} errs{len(err)} {err[:2]}"
if __name__=='__main__':
    L=[l.rstrip('\n') for l in open(os.environ.get('CAT','cat.txt'))];only=set(sys.argv[1:])
    if only: L=[l for l in L if l.split('|')[0] in only]
    os.makedirs('w',exist_ok=True)
    with Pool(2) as p:
        for r in p.imap_unordered(job,L): print(r,flush=True)
