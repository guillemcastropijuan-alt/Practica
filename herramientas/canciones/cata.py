import re,json,os,sys;sys.path.insert(0,'pop')
import arr,lacri
SK={'chopin-preludio-13','bizet-carmen','rachmaninov-preludio-3-2'};out=[]
LEV=dict(b=1,e=2,i=3,a=4);MIN={1:10,2:15,3:20,4:25}
for l in open('cat.txt'):
    p=l.rstrip('\n').split('|')
    if p[0] in SK: continue
    t=open('/tmp/mutopia/ftp/'+p[1],errors='replace').read()
    if 'footer' not in t:
        import glob
        t='\n'.join(open(f,errors='replace').read() for f in glob.glob('/tmp/mutopia/ftp/'+os.path.dirname(p[1])+'/*') if os.path.isfile(f) and f.endswith(('ly','ily')))
    g=lambda k:(re.search(r'(?m)^\s*'+k+r'\s*=\s*(?:\\markup\s*\{?\s*)?"([^"]*)"',t) or [None,''])[1]
    lic=g('license') or g('copyright');ft=g('footer');mt=g('maintainer')
    L='Dominio público' if re.search('CC0|Public Domain|PD',lic,re.I) else 'CC BY-SA '+(re.search(r'\d\.\d',lic) or ['4.0'])[0] if re.search('SA|ShareAlike',lic,re.I) else 'CC BY '+(re.search(r'\d\.\d',lic) or ['4.0'])[0] if re.search('BY|Attribution',lic,re.I) else '¿? '+lic
    d=dict(id=p[0],title=p[2],composer=p[3],level=LEV[p[4]],start=int(p[5]),target=int(p[6]),minutes=MIN[LEV[p[4]]],about=p[7],focus=p[10].split(','),tips=[p[8],p[9]],license=L,source=ft,editor=mt)
    if p[0]=='strauss-danubio': pass
    if p[0]=='schumann-ruprecht': pass
    out.append(d)
    if '¿?' in L or not ft: print(p[0],L,ft,mt)
SKP={('jingle',1),('nochedepaz',1),('jubilate',1),('gruta',3)}
for T in arr.load()+[lacri.make()]:
    q=T.bpm*(1 if T.M[1]==4 or T.M==(3,8) else 1.5);v=T.M[0]%3==0 and T.M[1]==4
    six=T.M==(6,8)
    for lev in(1,2,3):
        if (T.id,lev) in SKP: continue
        tips={1:["Primero canta la melodía; después tócala sola con la derecha.","La izquierda toca una nota por acorde: mantenla pulsada hasta que llegue la siguiente."],
              2:["La izquierda hace vals: el bajo con peso y los dos acordes casi sin ruido." if v else "La izquierda alterna bajo y acorde: el bajo con peso, el acorde muy ligero.","Ensaya la izquierda sola hasta que no tengas que mirarla."],
              3:["La melodía es siempre la nota de arriba: apóyala con los dedos 4 y 5 y deja flojas las de dentro.","La izquierda dibuja olas: gira la muñeca hacia el pulgar, no estires la mano.","Un pedal por acorde: suéltalo al tocar el bajo nuevo y vuelve a pisar enseguida."]}[lev]
        foc={1:['Melodía','Lectura'],2:['Mano izquierda','Ritmo'],3:['Pedal','Arpegios']}[lev]
        d=dict(id=f'pop-{T.id}-{lev}',title=T.title,composer=T.origin,level=lev,start=max(40,round(q*.6)),target=round(q),minutes=[10,10,15,20][lev],about=T.about,focus=foc,tips=tips,license='Melodía de dominio público, arreglo propio',source='',editor='',family=T.id)
        if T.group!='normal': d['festival']=T.group
        out.append(d)
for i in ('schumann-ruprecht',): next(d for d in out if d['id']==i)['festival']='navidad'
for d in out:
    assert os.path.exists(f"/home/claude/practica/Practica/Biblioteca/{d['id']}.score.json"),d['id']
    if not d['editor']: d.pop('editor')
    if not d['source']: d.pop('source')
json.dump(out,open('/home/claude/practica/Practica/Biblioteca/catalogo.json','w'),ensure_ascii=False,indent=0)
import collections
print(len(out),collections.Counter(d['level'] for d in out),collections.Counter(d['license'] for d in out),collections.Counter(d.get('festival') for d in out))
