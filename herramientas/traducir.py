"""Añade textos nuevos a contenido/idiomas: python3 herramientas/traducir.py claves.json tabla.txt
La tabla lleva una fila por clave: número|inglés|francés|alemán|italiano|portugués (⏎ = salto de línea)"""
import json,sys,re,os
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))+'/contenido/idiomas/textos-%s.json'
K=json.load(open(sys.argv[1]));L=('en','fr','de','it','pt');T={}
for f in open(sys.argv[2]).read().strip().split('\n'):
    p=f.split('|');assert len(p)==6,f[:60]
    T[int(p[0])]=[x.replace('⏎','\n') for x in p[1:]]
assert sorted(T)==list(range(len(K))),'faltan filas'
for i,l in enumerate(L):
    o=json.load(open(R%l))
    for n,k in enumerate(K):
        v=T[n][i];assert sorted(re.findall(r'\{\d\}',k))==sorted(re.findall(r'\{\d\}',v)) and k.count('\n')==v.count('\n'),(l,n)
        if v!=k: o[k]=v
    json.dump(o,open(R%l,'w'),ensure_ascii=False,indent=0,sort_keys=True)
print(len(K),'textos en',len(L),'idiomas')
