import pymupdf as fitz,sys,glyphs,collections
sys.path.insert(0,'/tmp/fing')
LET=[0,2,4,5,7,9,11]
def read(path):
    d=fitz.open(path);allf=glyphs.names(d);pages=[]
    for pn,pg in enumerate(d):
        order={}
        for f in pg.get_fonts(full=True):
            if f[0] in allf and isinstance(allf[f[0]][1],list): order[allf[f[0]][0]]=allf[f[0]][1]
        H=collections.defaultdict(list);V=[]
        for dr in pg.get_drawings():
            for it in dr['items']:
                if it[0]=='l': 
                    a,b=it[1],it[2]
                    x0,x1,y0,y1=min(a.x,b.x),max(a.x,b.x),min(a.y,b.y),max(a.y,b.y);w=dr.get('width')or 0
                    if y1-y0<.05 and x1-x0>40: H[round((y0+y1)/2,1)].append((x0,x1))
                    elif x1-x0<.05: V.append((x0,y0,y1,w))
                elif it[0]=='re':
                    r=it[1]
                    if r.height<1.2 and r.width>40: H[round((r.y0+r.y1)/2,1)].append((r.x0,r.x1))
                    elif r.width<4 and r.height>8: V.append(((r.x0+r.x1)/2,r.y0,r.y1,r.width))
        ys=sorted(H);
        # une valores casi iguales
        L=[]
        for y in ys:
            x0=min(a for a,b in H[y]);x1=max(b for a,b in H[y])
            if L and y-L[-1][0]<.35: L[-1]=(L[-1][0],min(x0,L[-1][1]),max(x1,L[-1][2]))
            else: L.append((y,x0,x1))
        staves=[];i=0
        while i+4<len(L):
            g=[L[i+k+1][0]-L[i+k][0] for k in range(4)]
            if max(g)-min(g)<.5 and 2.5<g[0]<8 and abs(L[i][1]-L[i+4][1])<3: 
                staves.append(dict(top=L[i][0],sp=sum(g)/4,x0=L[i][1],x1=L[i][2]));i+=5
            else: i+=1
        G=[]
        for sp in pg.get_texttrace():
            o=order.get(sp['font'].split('+')[-1])
            if not o: continue
            for c in sp['chars']:
                if c[1]<len(o): G.append((o[c[1]],c[2][0],c[2][1],sp['size']))
        pages.append(dict(n=pn,staves=staves,V=V,G=G,w=pg.rect.width,h=pg.rect.height))
    return pages
if __name__=='__main__':
    import glob
    for p in sorted(glob.glob('/home/claude/practica/contenido/biblioteca/*.pdf')):
        P=read(p);c=collections.Counter(g[0] for q in P for g in q['G'])
        print(p.split('/')[-1][:-4],[len(q['staves']) for q in P],sum(v for k,v in c.items() if k.startswith('noteheads')),{k:v for k,v in c.items() if k.startswith(('noteheads','clefs'))},len(P[0]['V']))
