import ctypes,numpy as np,join,os,pickle,warnings
L=ctypes.CDLL('/home/claude/bib/cfing.so');PR=(ctypes.c_double*32).in_dll(L,'PR')
def run(notes,d,lock=None):
    a=np.array([x[0] for x in notes],float);b=np.array([x[1] for x in notes],float);m=np.array([x[2] for x in notes],np.int32);o=np.zeros(len(notes),np.int32)
    k=np.array(lock if lock is not None else [0]*len(notes),np.int32)
    P=lambda z,t:z.ctypes.data_as(ctypes.POINTER(t))
    L.fing(len(notes),P(a,ctypes.c_double),P(b,ctypes.c_double),P(m,ctypes.c_int),d,P(k,ctypes.c_int),P(o,ctypes.c_int));return o
def data():
    if os.path.exists('ft.pkl'): return pickle.load(open('ft.pkl','rb'))
    D={}
    for f in('cat.txt','ex.txt'):
        for l in open(f):
            i=l.split('|')[0]
            if os.path.exists(f'w/{i}/al.pkl'):
                o,_,_=join.load(i)
                for h in(0,1):
                    x=[z[:5] for z in o if z[3]==h]
                    if sum(z[4]>0 for z in x)>8: D[i,h]=x
    pickle.dump(D,open('ft.pkl','wb'));return D
def score(D,verb=0):
    A=T=0;S=[]
    for (i,h),x in D.items():
        r=run(x,1-2*h);k=[(a==b[4]) for a,b in zip(r,x) if b[4]];A+=sum(k);T+=len(k);S.append(sum(k)/len(k))
        if verb: print(i,'DI'[h],f'{sum(k)}/{len(k)} {100*sum(k)/len(k):.0f}%')
    return A/T,sum(S)/len(S),T
if __name__=='__main__':
    D=data();print(score(D,1))
