import re,subprocess,sys
from fractions import Fraction as Fr
src=open('/home/claude/practica/Practica/Models/Songs.swift').read()
C,F,G="do3+sol3","fa2+do3","sol2+re3"
META={'estrellita':('4/4',0),'oda':('4/4',0),'frere':('4/4',0),'cumple':('3/4',1),'jingle':('4/4',0),'nochedepaz':('3/4',0)}
N={'do':'c','re':'d','mi':'e','fa':'f','sol':'g','la':'a','si':'b'}
def left(expr):
    expr=expr.strip()
    m=re.match(r'Array\(repeating: lh\((\w), (\d+)\), count: (\d+)\)',expr)
    if m: L=[(m[1],float(m[2]))]*int(m[3])
    else: L=[(a,float(b)) for a,b in re.findall(r'lh\((\w), ([\d.]+)\)',expr)]
    pre=re.search(r'"(-:1 )"',expr)
    return ('-:1 ' if pre else '')+' '.join(f"{dict(C=C,F=F,G=G)[a]}:{b}:5+1" for a,b in L)
def dur(b):
    b=Fr(b).limit_denominator(16);o=[]
    for v,s in((Fr(6),'1.'),(Fr(4),'1'),(Fr(3),'2.'),(Fr(2),'2'),(Fr(3,2),'4.'),(Fr(1),'4'),(Fr(3,4),'8.'),(Fr(1,2),'8'),(Fr(1,4),'16')):
        if b==v: return s
    raise Exception(b)
def ly(text,up):
    o=[]
    for t in text.split():
        p=t.split(':');d=dur(float(p[1]))
        if p[0]=='-': o.append('r'+d);continue
        fs=p[2].split('+');ns=[]
        for n,f in zip(p[0].split('+'),fs):
            m=re.match(r'(sol|do|re|mi|fa|la|si)(#|b)?(\d)',n);k=int(m[3])-3
            ns.append(N[m[1]]+{'#':'is','b':'es',None:''}[m[2]]+("'"*k if k>0 else ","*-k)+'-'+f)
        o.append(('<'+' '.join(ns)+'>' if len(ns)>1 else '<'+ns[0]+'>')+d)
    return ' '.join(o)
clips={}
for blk in src.split('Song(id: "')[1:]:
    i=blk[:blk.index('"')];r=re.search(r'right: "([^"]+)"',blk)[1];l=re.search(r'left: (.*?),\s*\n\s*tips:',blk,re.S)[1]
    clips[i]=(re.search(r'title: "([^"]+)"',blk)[1],re.search(r'origin: "([^"]+)"',blk)[1],r,left(l))
def main():
    for i,(title,org,r,l) in clips.items():
        ts,pk=META[i];pick=f'\\partial 4' if pk else ''
        open(f'songs/{i}.ly','w').write(f'''\\version "2.24.0"
\\pointAndClickOff
#(set-global-staff-size 20)
\\header {{ title = "{title}" composer = "{org}" tagline = ##f }}
\\paper {{ #(set-paper-size "a4") indent = 0 ragged-last-bottom = ##t system-system-spacing.basic-distance = #17 }}
\\score {{ \\new PianoStaff <<
 \\new Staff {{ \\clef treble \\time {ts} {pick} \\set fingeringOrientations = #'(up) \\override Fingering.font-size = #-4 {ly(r,1)} \\bar "|." }}
 \\new Staff {{ \\clef bass \\time {ts} {pick} \\set fingeringOrientations = #'(down) \\override Fingering.font-size = #-4 {ly(l,0)} \\bar "|." }}
>> \\layout {{ \\context {{ \\Score \\override SpacingSpanner.base-shortest-duration = #(ly:make-moment 1/8) }} }} }}
''')
        p=subprocess.run(['/usr/local/lib/python3.13/site-packages/lilypond-binaries/bin/lilypond','-s','-o',f'songs/{i}',f'songs/{i}.ly'],capture_output=True,text=True);print(i,p.returncode,p.stderr[:300])
if __name__=='__main__': main()
