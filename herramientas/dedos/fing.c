#include <math.h>
#include <stdlib.h>
#include <string.h>
double SP[10][6]={{-5,-3,1,5,8,10},{-4,-2,3,7,10,12},{-3,-1,5,9,12,14},{-1,1,7,11,13,15},{1,1,1,2,3,5},{1,1,3,4,5,7},{2,2,5,6,8,10},{1,1,1,2,2,4},{1,1,3,4,5,7},{1,1,1,2,3,5}};
double PR[32]={.5,10,5,5,14, .9,1, 9,.5, 4, 5, 1.5,1,.6,.3, 1,2,2,10, .35,1.3, 10, 24, 0,0,1,1,1,.5,0,0,0};
/* 0 paso 1-4 cruce con 2,3,4,5 | 5 cambio de mano 6 tolerancia | 7,8 mismo dedo otra tecla | 9 otra dedo misma tecla | 10 pulgar negro al cruzar | 11 pulgar negra 12 meñique negra 13 cuarto 14 quinto | 15,16 rel pulgar/otros | 17 comodo 18 imposible | 19 relajado 20 acordes | 21 cruce ancho 22 tope 23 3-4 negra/blanca 24 repetida cambia dedo premio 25 debil fuerte */
double home[5]={0,2,4,5.5,7.5};
static int blk(int m){m%=12;return m==1||m==3||m==6||m==8||m==10;}
static int pidx(int a,int b){return a==1?b-2:a==2?b+1:a==3?b+3:9;}
static double span(int a,int b,double s,int ch){if(a>b){int t=a;a=b;b=t;s=-s;}double*t=SP[pidx(a,b)],w=a==1?PR[15]:PR[16],c=0;
 if(s<t[2])c+=(t[2]-s)*w;if(s>t[3])c+=(s-t[3])*w;if(s<t[1])c+=(t[1]-s)*PR[17];if(s>t[4])c+=(s-t[4])*PR[17];if(s<t[0]||s>t[5])c+=PR[18];return ch?c:fmin(c,PR[22]);}
static double mv(int f1,double p1,int f2,double p2,int b1,int b2){double s=p2-p1;if(s==0)return f1==f2?0:PR[9];if(f1==f2)return PR[7]+fmin(fabs(s),12)*PR[8];
 int u=f2==1&&s>0,o=f1==1&&s<0;double c;if(u||o){int x=u?f1:f2;c=fabs(s)*PR[0]+PR[x-1];if(fabs(s)>5)c+=PR[21];if((u&&b2)||(o&&b1))c+=PR[10];}
 else {c=span(f1,f2,s,0);if((f1==3&&f2==4)||(f1==4&&f2==3)){int b3=f1==3?b1:b2,b4=f1==3?b2:b1;if(b3&&!b4)c+=PR[23];}}
 double sh=fabs((p2-home[f2-1])-(p1-home[f1-1]));return c+PR[5]*fmax(0,sh-PR[6]);}
static int CB[6][10][5],CN[6];static int init=0;
typedef struct{double t;int n,m[5],nw[5];}G;
int fing(int n,const double*st,const double*du,const int*mi,int d,const int*lock,int*out){
 if(!init){init=1;for(int m=1;m<32;m++){int c=0,f[5];for(int i=0;i<5;i++)if(m>>i&1)f[c++]=i+1;memcpy(CB[c][CN[c]++],f,c*4);}}
 G*g=calloc(n,sizeof(G));int ng=0;int act[256],na=0;char*done=calloc(n,1);
 for(int i=0;i<n;){int j=i;while(j<n&&st[j]-st[i]<.001)j++;int u[64],nu=0;
  /* orden por posicion */
  int ord[64],no=0;for(int k=i;k<j&&no<64;k++)ord[no++]=k;for(int a=1;a<no;a++)for(int b=a;b>0&&d*mi[ord[b]]<d*mi[ord[b-1]];b--){int t=ord[b];ord[b]=ord[b-1];ord[b-1]=t;}
  for(int a=0;a<no;a++)if(!nu||mi[u[nu-1]]!=mi[ord[a]])u[nu++]=ord[a];
  if(nu>5){int v[5]={u[0],u[1],u[nu-3],u[nu-2],u[nu-1]};memcpy(u,v,20);nu=5;}
  double t=st[i];int k=0;for(int a=0;a<na;a++){int x=act[a],ok=st[x]+du[x]>t+.06;for(int b=0;b<nu;b++)if(mi[u[b]]==mi[x])ok=0;if(ok)act[k++]=x;}na=k;
  int hd[5],nh=0;double lo=1e9,hi=-1e9;for(int b=0;b<nu;b++){double p=mi[u[b]];if(p<lo)lo=p;if(p>hi)hi=p;}
  for(int a=na-1;a>=0&&nu+nh<5;a--){double p=mi[act[a]];double l=fmin(lo,p),h=fmax(hi,p);if(h-l<=12){hd[nh++]=act[a];lo=l;hi=h;}}
  G*q=&g[ng++];q->t=t;for(int b=0;b<nu;b++){q->m[q->n]=u[b];q->nw[q->n++]=1;}for(int b=0;b<nh;b++){q->m[q->n]=hd[b];q->nw[q->n++]=0;}
  for(int a=1;a<q->n;a++)for(int b=a;b>0&&d*mi[q->m[b]]<d*mi[q->m[b-1]];b--){int z=q->m[b];q->m[b]=q->m[b-1];q->m[b-1]=z;z=q->nw[b];q->nw[b]=q->nw[b-1];q->nw[b-1]=z;}
  for(int b=0;b<nu&&na<250;b++)act[na++]=u[b];i=j;}
 double pc[10],nc[10];int(*bk)[10]=malloc(ng*40);
 for(int x=0;x<ng;x++){G*q=&g[x];for(int s=0;s<CN[q->n];s++){int*f=CB[q->n][s];double own=0;
   for(int a=0;a<q->n;a++){int i=q->m[a],b=blk(mi[i]);if(b&&f[a]==1)own+=PR[11];if(b&&f[a]==5)own+=PR[12];if(f[a]==4)own+=PR[13];if(f[a]==5)own+=PR[14];if(lock&&lock[i]&&lock[i]!=f[a]&&q->nw[a])own+=40;
    for(int c=a+1;c<q->n;c++)own+=span(f[a],f[c],d*(mi[q->m[c]]-mi[i]),1)*((c==a+1||(a==0&&c==q->n-1))?1:.3);}
   if(!x){nc[s]=own;bk[0][s]=0;continue;}
   G*p=&g[x-1];double end=-1;for(int a=0;a<p->n;a++)end=fmax(end,st[p->m[a]]+du[p->m[a]]);double rx=q->t-end>=.45?PR[19]:1,best=1e18;int bi=0;
   for(int r=0;r<CN[p->n];r++){if(pc[r]>=best)continue;int*e=CB[p->n][r];double sum=0,c=0;
    for(int a=0;a<p->n;a++)for(int b=0;b<q->n;b++){int i=p->m[a],j=q->m[b];double w=1;if(p->n>1||q->n>1){int top=a==p->n-1&&b==q->n-1,bot=!a&&!b;w=top?PR[25]:bot?PR[26]:PR[27];}if(!q->nw[b]){if(i==j&&e[a]!=f[b])sum+=60;continue;}
     if(q->n>1&&p->n>1&&e[a]==f[b])sum+=w*fmin(abs(mi[i]-mi[j]),12)*PR[28];else sum+=w*mv(e[a],d*mi[i],f[b],d*mi[j],blk(mi[i]),blk(mi[j]));c+=w;}
    double tt=pc[r]+(c>0?sum/c:sum)*rx*(p->n*q->n<=1?1:PR[20]);if(tt<best){best=tt;bi=r;}}
   nc[s]=best+own;bk[x][s]=bi;}
  memcpy(pc,nc,sizeof pc);}
 int s=0;for(int k=1;k<CN[g[ng-1].n];k++)if(pc[k]<pc[s])s=k;memset(out,0,n*4);
 for(int x=ng-1;x>=0;x--){for(int a=0;a<g[x].n;a++)if(g[x].nw[a])out[g[x].m[a]]=CB[g[x].n][s][a];s=bk[x][s];}
 for(int i=0;i<n;i++)if(!out[i]){int b=-1;for(int j=0;j<n;j++)if(fabs(st[j]-st[i])<.001&&out[j]&&j!=i&&(b<0||abs(mi[j]-mi[i])<abs(mi[b]-mi[i])))b=j;out[i]=b<0?1:out[b];}
 free(g);free(bk);free(done);return ng;}
