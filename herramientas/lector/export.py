import torch,numpy as np,sys
from net import Net
n=Net();n.load_state_dict(torch.load(sys.argv[1] if len(sys.argv)>1 else 'net.pt',map_location='cpu'));n.eval();out=[]
for m in n.modules():
    if isinstance(m,torch.nn.Sequential) and isinstance(m[0],torch.nn.Conv2d):
        c,b=m[0],m[1];g=(b.weight/torch.sqrt(b.running_var+b.eps));out+=[(c.weight*g[:,None,None,None]).detach().numpy().ravel(),(b.bias-b.running_mean*g).detach().numpy()]
out+=[n.h.weight.detach().numpy().ravel(),n.h.bias.detach().numpy()]
v=np.concatenate(out).astype(np.float32);v.astype(np.float16).tofile('omr.bin');print(len(v),abs(v).max())
