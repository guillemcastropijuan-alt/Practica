import torch,torch.nn.functional as F,numpy as np,cv2,pickle,glob,random,time,sys,os
from net import *
torch.set_num_threads(2);cv2.setNumThreads(1)
H,W=208,384
def aug(im,l,rg=np.random):
    f=rg.uniform(.94,1.06);sh=rg.uniform(-.03,.03) if rg.rand()<.4 else 0;fx=f*rg.uniform(.93,1.08);dy=rg.uniform(-1.5,1.5);x0=rg.uniform(-20,max(1,im.shape[1]-W*.6))
    rot=rg.uniform(-.012,.012) if rg.rand()<.4 else 0
    # x'=fx*(x-x0)  y'=f*(y-104)+104+dy+rot*(x'-W/2)
    M=np.float32([[fx,sh*.3,-fx*x0-sh*.3*104],[rot*fx,f,-f*104+104+dy-rot*(fx*x0+W/2)]])
    im=cv2.warpAffine(im,M,(W,H),flags=cv2.INTER_LINEAR,borderValue=255).astype(np.float32)
    if len(l):
        l=l.copy();p=l[:,1:3]@M[:,:2].T+M[:,2];l[:,1:3]=p;l=l[(p[:,0]>2)&(p[:,0]<W-3)&(p[:,1]>2)&(p[:,1]<H-3)]
    r=rg.rand()
    if r<.25: k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2,2));im=cv2.erode(im,k) if rg.rand()<.5 else im*.5+.5*cv2.dilate(im,k)
    if rg.rand()<.6: im=cv2.GaussianBlur(im,(0,0),rg.uniform(.3,1.1))
    if rg.rand()<.35:
        lo=rg.uniform(0,90);hi=rg.uniform(180,255);g=cv2.resize(rg.uniform(-25,25,(3,4)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)
        im=lo+im/255*(hi-lo)+g+rg.normal(0,rg.uniform(1,9),im.shape)
    if rg.rand()<.15: im=np.where(im<rg.uniform(110,170),0,255)
    im=np.ascontiguousarray(im,np.float32)
    if rg.rand()<.2:
        for _ in range(rg.randint(1,12)): cv2.circle(im,(rg.randint(W),rg.randint(H)),rg.randint(1,3),float(rg.randint(0,200)),-1)
    im=np.clip(im,0,255)
    lo,hi=np.percentile(im,1),np.percentile(im,95);im=np.clip((im-lo)/max(20,hi-lo),0,1)
    return (1-im).astype(np.float32),l
YY,XX=np.mgrid[-3:4,-3:4];GS=np.exp(-(XX**2+YY**2)/(2*.85**2)).astype(np.float32)
def target(l):
    h=np.zeros((NC,H//2+6,W//2+6),np.float32);pts=[]
    for q in l:
        c=int(q[0]);x,y=q[1]/2,q[2]/2;ix,iy=int(x),int(y)
        z=h[c,iy:iy+7,ix:ix+7];np.maximum(z,GS,out=z);pts.append((iy,ix,c)+tuple(q[3:])+(y-iy,x-ix))
    return h[:,3:-3,3:-3],pts
def load(files):
    D=[]
    for f in files:
        for i,l in pickle.load(open(f,'rb')): D.append((i,l))
    return D
def batch(D,n):
    X=[];T=[];P=[]
    for b in range(n):
        i,l=random.choice(D);im,l=aug(cv2.imdecode(i,0),l);h,p=target(l);X.append(im);T.append(h);P+=[(b,)+q for q in p]
    return np.stack(X)[:,None],(1-np.stack(T))**4,np.array(P,np.float32).reshape(-1,11)
class Neg(torch.autograd.Function):
    """Pérdida focal de los sitios vacíos, con su gradiente hecho a mano (mucho más rápido)"""
    @staticmethod
    def forward(cx,o,W):
        g=torch.zeros_like(o);x=o[:,:NC];p=torch.sigmoid(x).clamp_(max=1-1e-6);q=torch.log1p(-p).neg_();p2=p*p;p2.mul_(W);L=(p2*q).sum()
        q.mul_(1-p).mul_(2).add_(p).mul_(p2);g[:,:NC]=q;cx.save_for_backward(g);return L
    @staticmethod
    def backward(cx,g): return cx.saved_tensors[0]*g,None
def losses(o,W,P):
    b,y,x,c=[P[:,i].long() for i in range(4)];z=o[b,:,y,x][torch.arange(len(P)),c];n=max(1,len(P))
    p=torch.sigmoid(z);L=(Neg.apply(o,W)-((1-p)**2*F.logsigmoid(z)).sum())/n
    b,y,x,c=[P[:,i].long() for i in range(4)];a=o[b,:,y,x][:,NC:]
    hd=c<3;q=a[hd];z=P[hd]
    La=F.cross_entropy(q[:,:5],z[:,4].long())+F.cross_entropy(q[:,5:8],z[:,5].long())
    dd=(c<3)|((c>=9)&(c<15));La=La+F.cross_entropy(a[dd][:,8:11],P[dd][:,6].long())
    w=torch.tensor(4.);La=La+F.binary_cross_entropy_with_logits(q[:,11],z[:,7],pos_weight=w)+F.binary_cross_entropy_with_logits(q[:,12],z[:,8],pos_weight=w)
    Lo=F.l1_loss(torch.sigmoid(a[:,13:15]),P[:,9:11]);return L,La,Lo
def main():
    mins=float(sys.argv[1]);lr=float(sys.argv[2]);fs=sorted(glob.glob('ds/*.pkl'));D=load([f for f in fs if f!='ds/0.pkl' and '/ly' not in f]);D2=load([f for f in fs if '/ly' in f]);print(len(D),len(D2),flush=True)
    n=Net().to(memory_format=torch.channels_last)
    if os.path.exists('net.pt') and len(sys.argv)<4: n.load_state_dict(torch.load('net.pt'))
    opt=torch.optim.AdamW(n.parameters(),lr=lr,weight_decay=1e-4);t0=time.time();it=0;S=np.zeros(3)
    import torch.multiprocessing as mp
    qx=mp.Queue(8)
    def work(k):
        torch.set_num_threads(1);np.random.seed(k*991+int(time.time())%9999);random.seed(k*77+int(time.time()))
        while True: qx.put([torch.from_numpy(z) for z in batch(D2 if random.random()<.45 else D,10)])
    ps=[mp.Process(target=work,args=(k,),daemon=True) for k in range(2)];[p.start() for p in ps]
    while True:
        f=(time.time()-t0)/60/mins
        if f>=1: break
        for g in opt.param_groups: g['lr']=lr*min(1,it/200+.05)*(.02+.98*.5*(1+np.cos(np.pi*f)))
        X,T,P=qx.get()
        with torch.autocast('cpu',torch.bfloat16): o=n(X.to(memory_format=torch.channels_last))
        o=o.float();l=losses(o,T,P);L=l[0]+.5*l[1]+l[2];opt.zero_grad();L.backward();torch.nn.utils.clip_grad_norm_(n.parameters(),5.);opt.step();it+=1;S+=[float(z) for z in l]
        if it%500==0: print(it,round((time.time()-t0)/60,1),(S/500).round(3),flush=True);S[:]=0;torch.save(n.state_dict(),'net.pt')
    torch.save(n.state_dict(),'net.pt');print('fin',it,flush=True);[p.kill() for p in ps]

if __name__=='__main__': main()
