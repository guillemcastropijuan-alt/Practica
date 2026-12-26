import sys,json,mido,subprocess,banda,wave,numpy as np
B='/home/claude/practica/contenido/biblioteca/'
def go(id,beat,speed=.8,prog=(0,1,2)):
    m=mido.MidiFile(B+id+'.mid');sc=json.load(open(B+id+'.score.json'));q=m.ticks_per_beat;N=[];bpm=90
    for tr in m.tracks:
        t=0;on={}
        for e in tr:
            t+=e.time
            if e.type=='set_tempo': bpm=60e6/e.tempo
            if e.type=='note_on' and e.velocity: on[e.note]=t
            elif e.type in('note_off','note_on') and e.note in on: a=on.pop(e.note);N.append((a/q,(t-a)/q,e.note))
    end=max(a+d for a,d,_ in N);bar=sc['compas'];pk=sc.get('anacrusa',0) or 0
    import time;z=time.time();c=banda.chords(N,bar,pk,beat,end);ev=banda.band(c,bar,pk,beat,end,bpm*speed)
    nm='Do Do# Re Mib Mi Fa Fa# Sol Lab La Sib Si'.split();print(id,round(time.time()-z,2),'s',bpm,' '.join(nm[r]+['','m','7','dim'][k] for a,b,r,k,_ in c[:24]))
    def mid(evs,ch,pr,f):
        x=mido.MidiFile(ticks_per_beat=480);tr=mido.MidiTrack();x.tracks.append(tr);tr.append(mido.MetaMessage('set_tempo',tempo=int(6e7/(bpm*speed))))
        if pr is not None: tr.append(mido.Message('program_change',channel=ch,program=pr))
        L=[]
        for t,d,p,v in evs: L+=[(int(t*480),1,p,v),(int((t+d)*480),0,p,0)]
        L.sort();o=0
        for t,k,p,v in L: tr.append(mido.Message('note_on' if k else 'note_off',channel=ch,note=p,velocity=v,time=t-o));o=t
        x.save(f)
    W=[]
    for nme,evs,ch,pr,sf in [('piano',[(a,d,p,85) for a,d,p in N],0,0,'/home/claude/practica/Practica/Sonido/Piano.sf2')]+[(('bajo','cuerdas','bateria')[i],[e[:4] for e in ev if e[4]==i],9 if i==2 else 0,(32,48,None)[i],'Banda.sf2') for i in prog]:
        mid(evs,ch,pr,'/tmp/x.mid');subprocess.run(['fluidsynth','-ni','-R','0','-C','0','-g','0.5','-r','44100','-F',f'/tmp/{nme}.wav',sf,'/tmp/x.mid'],capture_output=True)
        w=wave.open(f'/tmp/{nme}.wav');x=np.frombuffer(w.readframes(10**9),np.int16).astype(float);W.append(x);print('  ',nme,'rms',round(20*np.log10(np.sqrt((x**2).mean())/32768+1e-9),1),'pico',round(20*np.log10(abs(x).max()/32768+1e-9),1))
if __name__=='__main__':
    go('pop-rising-2',1.5);go('pop-saints-2',1);go('pop-lacrimosa-2',1.5,1);go('bach-minueto-sol',1);go('pop-nochedepaz-2',1)
