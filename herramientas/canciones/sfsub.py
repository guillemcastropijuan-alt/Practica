"""Saca de un SF2 solo unos instrumentos: python sfsub.py origen destino banco:programa..."""
import struct,sys
from array import array
src,dst=sys.argv[1:3];want=[tuple(map(int,a.split(':'))) for a in sys.argv[3:]]
d=open(src,'rb').read();ch={}
def walk(a,b):
    while a<b:
        t=d[a:a+4];n=struct.unpack('<I',d[a+4:a+8])[0]
        if t==b'LIST': walk(a+12,a+8+n)
        else: ch[t.decode()]=(a+8,n)
        a+=8+n+(n&1)
walk(12,len(d))
def recs(k,f):
    a,n=ch[k];z=struct.calcsize(f);return [struct.unpack(f,d[i:i+z]) for i in range(a,a+n,z)]
KEYS=[36,37,38,42,46,49];keys=None
ph=recs('phdr','<20sHHHIII');pb=recs('pbag','<HH');pg=recs('pgen','<Hh');pm=recs('pmod','<HHhHH')
ih=recs('inst','<20sH');ib=recs('ibag','<HH');ig=recs('igen','<Hh');im=recs('imod','<HHhHH')
sh=recs('shdr','<20sIIIIIBbHH');smp=ch['smpl'][0]
names=[(p[2],p[1],p[0].split(b'\0')[0].decode()) for p in ph[:-1]]
if not want: print([n for n in names if n[0]==128 or n[1] in(32,33,35,44,45,48,49,50)]);sys.exit()
nph=[];npb=[];npg=[];npm=[];nih=[];nib=[];nig=[];nim=[];nsh=[];imap={};smap={};pool=bytearray()
def sample(i):
    if i in smap: return smap[i]
    smap[i]=len(nsh);n,a,b,l,m,r,k,c,lk,t=sh[i];off=len(pool)//2
    pool.extend(d[smp+2*a:smp+2*b]);pool.extend(bytes(92))
    nsh.append([n,off,off+b-a,off+l-a,off+m-a,r,k,c,lk,t]);
    return smap[i]
def inst(i):
    if i in imap: return imap[i]
    imap[i]=len(nih);nih.append(None);k=imap[i];first=len(nib);L=[]
    for z in range(ih[i][1],ih[i+1][1]):
        kr=dict(ig[ib[z][0]:ib[z+1][0]]).get(43)
        if keys and kr is not None and not any((kr&255)<=q<=((kr>>8)&255) for q in keys): continue
        L.append(([(o,sample(v) if o==53 else v) for o,v in ig[ib[z][0]:ib[z+1][0]]],im[ib[z][1]:ib[z+1][1]]))
    zones[k]=L;nih[k]=ih[i][0];return k
zones={}
for w in want:
    keys=KEYS if w[0]==128 else None
    i=next(i for i,p in enumerate(ph[:-1]) if (p[2],p[1])==w);P=[]
    for z in range(ph[i][3],ph[i+1][3]): P.append(([(o,inst(v) if o==41 else v) for o,v in pg[pb[z][0]:pb[z+1][0]]],pm[pb[z][1]:pb[z+1][1]]))
    nph.append((ph[i],P))
def pack(L):
    b=[];g=[];m=[]
    for G,M in L: b.append((len(g),len(m)));g+=G;m+=M
    b.append((len(g),len(m)));g.append((0,0));m.append((0,0,0,0,0));return b,g,m
allp=[z for _,P in nph for z in P];b1,g1,m1=pack(allp);k=0;PH=[]
for p,P in nph: PH.append(struct.pack('<20sHHHIII',p[0],p[1],p[2],k,0,0,0));k+=len(P)
PH.append(struct.pack('<20sHHHIII',b'EOP',0,0,k,0,0,0))
alli=[z for q in range(len(nih)) for z in zones[q]];b2,g2,m2=pack(alli);k=0;IH=[]
for q,n in enumerate(nih): IH.append(struct.pack('<20sH',n,k));k+=len(zones[q])
IH.append(struct.pack('<20sH',b'EOI',k))
for i,o in smap.items():
    l=nsh[o][8];nsh[o][8]=smap.get(l,0)
    if l not in smap and nsh[o][9] in(2,4,8): nsh[o][9]=1
SH=[struct.pack('<20sIIIIIBbHH',*s) for s in nsh]+[struct.pack('<20sIIIIIBbHH',b'EOS',0,0,0,0,0,0,0,0,0)]
def c(t,x): x=bytes(x);return t+struct.pack('<I',len(x))+x+(b'\0' if len(x)&1 else b'')
def li(t,x): return c(b'LIST',t+x)
J=lambda f,L:b''.join(struct.pack(f,*x) for x in L)
info=c(b'ifil',struct.pack('<HH',2,1))+c(b'isng',b'EMU8000\0')+c(b'INAM',b'Banda (FluidR3 GM)\0\0')+c(b'ICOP',b'Frank Wen, MIT license\0\0')
pd=c(b'phdr',b''.join(PH))+c(b'pbag',J('<HH',b1))+c(b'pmod',J('<HHhHH',m1))+c(b'pgen',J('<Hh',g1))+c(b'inst',b''.join(IH))+c(b'ibag',J('<HH',b2))+c(b'imod',J('<HHhHH',m2))+c(b'igen',J('<Hh',g2))+c(b'shdr',b''.join(SH))
open(dst,'wb').write(c(b'RIFF',b'sfbk'+li(b'INFO',info)+li(b'sdta',c(b'smpl',pool))+li(b'pdta',pd)))
print(dst,len(pool)//1024,'KB',len(nsh),'muestras')
