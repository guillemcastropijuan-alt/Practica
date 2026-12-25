import torch,torch.nn as nn,torch.nn.functional as F
NC=32;NA=13
def cb(i,o,k=3,s=1): return nn.Sequential(nn.Conv2d(i,o,k,s,k//2,bias=False),nn.BatchNorm2d(o),nn.ReLU(inplace=True))
class R(nn.Module):
    def __init__(s,c): super().__init__();s.c=cb(c,c)
    def forward(s,x): return x+s.c(x)
class Net(nn.Module):
    # orden de capas = orden en omr_net.h
    def __init__(s,a=16,b=32,c=56,d=80):
        super().__init__()
        s.a0=cb(1,a,3,2);s.a1=cb(a,a)
        s.b0=cb(a,b,3,2);s.b1=R(b);s.b2=R(b)
        s.c0=cb(b,c,3,2);s.c1=R(c);s.c2=R(c);s.c3=R(c)
        s.d0=cb(c,d,3,2);s.d1=R(d);s.d2=R(d);s.d3=R(d);s.d4=R(d)
        s.u3=cb(d,c,1);s.e1=R(c);s.e2=R(c)
        s.u2=cb(c,b,1);s.f1=R(b);s.f2=R(b)
        s.u1=cb(b,a,1);s.g1=cb(a,b);
        s.h=nn.Conv2d(b,NC+NA+2,1);nn.init.constant_(s.h.bias[:NC],-4.6)
    def forward(s,x):
        x1=s.a1(s.a0(x));x2=s.b2(s.b1(s.b0(x1)));x3=s.c3(s.c2(s.c1(s.c0(x2))));x4=s.d4(s.d3(s.d2(s.d1(s.d0(x3)))))
        up=lambda z:F.interpolate(z,scale_factor=2,mode='nearest')
        y=s.e2(s.e1(x3+up(s.u3(x4))));y=s.f2(s.f1(x2+up(s.u2(y))));return s.h(s.g1(x1+up(s.u1(y))))
