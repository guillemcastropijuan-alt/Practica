"""«Jesús, alegría de los hombres»: arreglo propio del tema (cantata BWV 147), en sol, 9/8"""
import pd
M="r G4 A4 B4 D5 C5 C5 E5 D5|D5 G5 F#5 G5 D5 B4 G4 A4 B4|C5 D5 E5 D5 C5 B4 A4 B4 G4|F#4 G4 A4 D4 F#4 A4 C5 B4 A4|B4 G4 A4 B4 D5 C5 C5 E5 D5|D5 G5 F#5 G5 D5 B4 G4 A4 B4|E4 D5 C5 B4 A4 G4 D4 G4 F#4".split('|')
B="G2 G2 C3|B2 E3 G2|C3 G2 A2|D3 C3 D2|G2 G2 C3|B2 E3 G2|C3 D3 D2".split('|')
U="D3 D3 G3|G3 G3 D3|G3 D3 E3|A3 A3 A2|D3 D3 G3|G3 G3 D3|G3 G3 A2".split('|')
F={0:'1 2 3 5 4 4 5 4'}
def nt(p,d,ty,dot,staff,v,ch=0,fig='',tie=''):
    if p=='r': return f'<note><rest/><duration>{d}</duration><voice>{v}</voice><type>{ty}</type>{"<dot/>"*dot}<staff>{staff}</staff></note>'
    s=p[0];a='<alter>1</alter>' if '#' in p else '';return f'<note>{"<chord/>" if ch else ""}<pitch><step>{s}</step>{a}<octave>{p[-1]}</octave></pitch><duration>{d}</duration><voice>{v}</voice><type>{ty}</type>{"<dot/>"*dot}<staff>{staff}</staff>{fig}</note>'
def bar(n,k,rh,lh,dyn=''):
    o=f'<measure number="{n}">'
    if n==1: o+='<attributes><divisions>2</divisions><key><fifths>1</fifths></key><time><beats>9</beats><beat-type>8</beat-type></time><staves>2</staves><clef number="1"><sign>G</sign><line>2</line></clef><clef number="2"><sign>F</sign><line>4</line></clef></attributes>'
    if dyn: o+=f'<direction placement="below"><direction-type><dynamics><{dyn}/></dynamics></direction-type><staff>1</staff></direction>'
    for i,p in enumerate(rh):
        x=nt(p,1,'eighth',0,1,1)
        if p!='r': x=x.replace('<staff>1</staff>','<staff>1</staff>'+('<beam number="1">'+('begin' if i%3==0 or (n==1 and i==1) or (n==8 and i==1) else 'end' if i%3==2 else 'continue')+'</beam>'))
        o+=x
    o+='<backup><duration>9</duration></backup>'
    for q in lh:
        for j,p in enumerate(q): o+=nt(p,3,'quarter',1,2,2,j)
    return o+'</measure>'
o='';n=0
for v in(0,1):
    for k in range(7):
        n+=1;rh=M[k].split();lh=[[b]+([u] if v else []) for b,u in zip(B[k].split(),U[k].split())]
        o+=bar(n,k,rh,lh,('p' if v==0 else 'mf') if k==0 else 'f' if v and k==4 else '')
    if v==0:   # enlace con la vuelta
        pass
n+=1
o+=f'<measure number="{n}"><direction placement="below"><direction-type><dynamics><p/></dynamics></direction-type><staff>1</staff></direction>'+''.join(nt(p,9,'half',1,1,1,j).replace('<duration>9','<duration>9') for j,p in enumerate([]))
o+=nt('B3',6,'half',1,1,1)+nt('D4',6,'half',1,1,1,1)+nt('G4',6,'half',1,1,1,1)+nt('r',3,'quarter',1,1,1)+'<backup><duration>9</duration></backup>'+nt('G2',6,'half',1,2,2)+nt('D3',6,'half',1,2,2,1)+nt('r',3,'quarter',1,2,2)+'<barline location="right"><bar-style>light-heavy</bar-style></barline></measure>'
X='<?xml version="1.0"?><score-partwise version="3.1"><part-list><score-part id="P1"><part-name></part-name></score-part></part-list><part id="P1">'+o+'</part></score-partwise>'
if __name__=='__main__': print(pd.build('bach-jesus',X,('Jesús, alegría de los hombres','J. S. Bach',''),100,out='/tmp/pd/all/'))
