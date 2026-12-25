import re,glob,subprocess,os,shutil
LP='/usr/local/lib/python3.13/site-packages/lilypond-binaries/bin/lilypond'
from multiprocessing import Pool
def job(l):
    p=l.split('|');i=p[0];w='w/'+i;m=os.path.basename(p[1]);fs=[f for f in glob.glob(w+'/**/*.*ly',recursive=True)+glob.glob(w+'/**/*.ly',recursive=True) if 'log.ily' not in f]
    T={f:open(f).read() for f in fs};a='\n'.join(T.values())
    if '\\alternative' not in a or re.search(r'unfoldRepeats|\\unfold|repeat *"?unfold"? *2 *\\',a) and 'unfoldRepeats' in a: return None
    d='u/'+i;shutil.rmtree(d,ignore_errors=True);shutil.copytree(w,d)
    for f in fs:
        t=T[f];t=re.sub(r'\\repeat *"?volta"?',r'\\repeat unfold',t).replace('\\include "log.ily"\n','' if 0 else '\\include "log.ily"\n');open('u/'+f[2:],'w').write(t)
    for z in glob.glob(d+'/out*'): os.remove(z)
    r=subprocess.run([LP,'-dno-point-and-click','-o','out',m],cwd=d,capture_output=True,text=True)
    if os.path.exists(d+'/out.midi'): shutil.copy(d+'/out.midi',w+'/unf.midi')
    return i,r.returncode
if __name__=='__main__':
    with Pool(2) as p:
        for r in p.imap_unordered(job,[l.strip() for l in open(os.environ.get('CAT','cat.txt'))]):
            if r: print(r,flush=True)
