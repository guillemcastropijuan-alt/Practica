import re,json,os,sys;sys.path.insert(0,'pop')
import arr,lacri
SK={'chopin-preludio-13','bizet-carmen','rachmaninov-preludio-3-2'};out=[]
LEV=dict(b=1,e=2,i=3,a=4);MIN={1:10,2:15,3:20,4:25}
for l in list(open('cat0.txt'))+list(open('cat2.txt')):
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
from idx import K
import shutil
vistos={d['id'] for d in out}
for l in open('pdsel.txt'):
    p=l.rstrip('\n').split('|');k=K[int(p[1].split(':')[0])];o=p[11] if len(p)>11 else ''
    assert p[0] not in vistos,p[0]
    vistos.add(p[0])
    for e in('pdf','mid','score.json'): shutil.copy('/tmp/pd/all/'+p[0]+'.'+e,'/home/claude/practica/contenido/biblioteca/')
    d=dict(id=p[0],title=p[2],composer=p[3],level=LEV[p[4]],start=int(p[5]),target=int(p[6]),minutes=MIN[LEV[p[4]]],about=p[7],focus=p[10].split(','),tips=[p[8],p[9]],license='Dominio público',source='musescore.com/'+k['url'].split('musescore.com/')[-1],editor=k['uploader'] if k['uploader'] not in('','Unregistered') else '')
    if 'navidad' in o: d['festival']='navidad'
    out.append(d)
for e in('pdf','mid','score.json'): shutil.copy('/tmp/pd/all/bach-jesus.'+e,'/home/claude/practica/contenido/biblioteca/')
out.append(dict(id='bach-jesus',title='Jesús, alegría de los hombres',composer='J. S. Bach',level=2,start=66,target=100,minutes=15,about='Una melodía que no se acaba nunca: la más querida de sus cantatas.',focus=['Melodía','Ritmo'],tips=['Tres notas por pulso, todas iguales y ligadas.','La izquierda es un paso tranquilo: no la dejes correr.'],license='Música de dominio público, arreglo propio',source='',editor=''))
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
AL={'bach':'Johann Sebastian Bach','chopin':'Frédéric Chopin','mozart':'Wolfgang Amadeus Mozart','beethoven':'Ludwig van Beethoven','chaikovski':'Piotr Ilich Chaikovski','handel':'Georg Friedrich Händel','rimsky':'Nikolái Rimski-Kórsakov','telemann':'Georg Philipp Telemann','duvernoy':'Jean-Baptiste Duvernoy','hummel':'Johann Nepomuk Hummel','colizzi':'Johann Andreas Colizzi','vanhal':'Jan Křtitel Vaňhal','charpentier':'Marc-Antoine Charpentier','froberger':'Johann Jakob Froberger','weber':'Carl Maria von Weber','lumbye':'Hans Christian Lumbye','alkan':'Charles-Valentin Alkan','cpe':'Carl Philipp Emanuel Bach','scriabin':'Aleksandr Skriabin','schubert':'Franz Schubert','wagner':'Richard Wagner','glinka':'Mijaíl Glinka','rachmaninov':'Serguéi Rajmáninov'}
def artista(d):
    c=d['composer'];k=d['id'].split('-')[0]
    if c=='J. C. Bach': return 'Johann Christian Bach'
    if c in('Anónimo','Popular') or re.match('Popular|Espiritual|Lyra|Traditional',c): return 'Popular'
    if k in AL: return AL[k]
    c=re.sub(r',? (hacia )?(1[5-9]\d\d).*$','',c.split(';')[0]);return {'Alexandr Scriabin':'Aleksandr Skriabin','Leopold Mozart':'Leopold Mozart'}.get(c,c)
for d in out: d['artist']=artista(d)
for d in out:
    assert os.path.exists(f"/home/claude/practica/contenido/biblioteca/{d['id']}.score.json"),d['id']
    if not d['editor']: d.pop('editor')
    if not d['source']: d.pop('source')
json.dump(out,open('/home/claude/practica/contenido/biblioteca/catalogo.json','w'),ensure_ascii=False,indent=0)
import collections
A=collections.Counter(d['artist'] for d in out);print(len(A),A)
print(len(out),collections.Counter(d['level'] for d in out),collections.Counter(d['license'] for d in out),collections.Counter(d.get('festival') for d in out))
