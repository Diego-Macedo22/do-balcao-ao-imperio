# Trilha original do trailer: violão de bossa, baixo, percussão, metais e cordas. 112 bpm, 44 compassos.
import numpy as np, sys
from scipy.signal import butter, sosfilt, fftconvolve
SR=44100; BPM=112; B=60/BPM; C=4*B; N=44
T=int((N*C+3)*SR); rng=np.random.default_rng(7)
faixas={k:np.zeros((T,2)) for k in "violao baixo bateria perc metais cordas sino".split()}
f=lambda m:440*2**((m-69)/12)
def filt(x,fc,t='low',o=2): return sosfilt(butter(o,np.array(fc)/(SR/2),t,output='sos'),x)
def por(k,t,x,v=1,pan=0):
    i=int(t*SR); 
    if i>=T: return
    x=x[:T-i]; l=np.cos((pan+1)*np.pi/4); r=np.sin((pan+1)*np.pi/4)
    faixas[k][i:i+len(x),0]+=x*v*l*1.3; faixas[k][i:i+len(x),1]+=x*v*r*1.3
cache={}
def corda(m,d=1.6,brilho=.5):
    k=(m,d,brilho)
    if k in cache: return cache[k]
    n=int(d*SR); p=SR/f(m); L=int(round(p-.5)); n=int(n*1.03); b=rng.uniform(-1,1,L); b=np.convolve(b,np.ones(3)/3,'same')*brilho+np.convolve(b,np.ones(9)/9,'same')*(1-brilho)*1.6
    b-=b.mean(); y=np.zeros(n+L+1); y[:L]=b; g=.9965**(1 if m<60 else 1.3)
    for i in range(L,n,L-1 if L>2 else 1):
        e=min(i+L-1,n); a=y[i-L:e-L]; c=y[i-L-1:e-L-1] if i-L-1>=0 else np.concatenate([[0],y[:e-L-1]])
        y[i:e]=g*.5*(a+c[:len(a)]) if len(c)>=len(a) else g*a
    n0=int(d*SR); y=np.interp(np.arange(n0)*(L+.5)/p,np.arange(n),y[:n]); n=n0; y=y*np.minimum(1,np.arange(n)/40)*np.exp(-np.arange(n)/SR*1.4); y=filt(y,6000); y/=abs(y).max()+1e-9
    cache[k]=y; return y
def env(n,a,d,s,r):
    t=np.arange(n)/SR; D=n/SR; e=np.minimum(1,t/a)*(s+(1-s)*np.exp(-t/d)); return e*np.clip((D-t)/r,0,1)
def baixo(m,d): n=int(d*SR); t=np.arange(n)/SR; x=np.sin(2*np.pi*f(m)*t)+.35*np.sin(4*np.pi*f(m)*t)+.12*np.sin(6*np.pi*f(m)*t); return np.tanh(x*1.3*env(n,.006,.25,.55,.05))
def serra(m,d,a=.02,fc=3000,s=.7):
    n=int(d*SR); t=np.arange(n)/SR; x=sum((2*((f(m)*(1+q)*t+rng.random())%1)-1) for q in (-.004,0,.0045)); return filt(x*env(n,a,.3,s,.09),fc)/3
def sino(m,d=1.4): n=int(d*SR); t=np.arange(n)/SR; x=np.sin(2*np.pi*f(m)*t)*np.exp(-t*3.5)+.4*np.sin(2*np.pi*f(m)*3.99*t)*np.exp(-t*9)+.15*np.sin(2*np.pi*f(m)*9.2*t)*np.exp(-t*22); return x
def bumbo(): n=int(.35*SR); t=np.arange(n)/SR; return np.tanh(1.6*np.sin(2*np.pi*(46*t+26*(1-np.exp(-t*32))/1.0*.16*6))*np.exp(-t*9))
def caixa(): n=int(.22*SR); t=np.arange(n)/SR; return filt(rng.normal(size=n),[1200,9000],'band')*np.exp(-t*20)*.7+np.sin(2*np.pi*185*t)*np.exp(-t*26)*.6
def palma(): 
    n=int(.25*SR); t=np.arange(n)/SR; x=filt(rng.normal(size=n),[900,5200],'band'); e=sum(np.exp(-np.clip(t-o,0,9)*70)*(t>=o) for o in (0,.011,.022))+np.exp(-t*16)*.5; return x*e*.5
def chic(d=.05): n=int(d*3*SR); t=np.arange(n)/SR; return filt(rng.normal(size=n),7500,'high')*np.exp(-t/d*1.6)
def aro(): n=int(.06*SR); t=np.arange(n)/SR; return (np.sin(2*np.pi*1750*t)+.6*np.sin(2*np.pi*2630*t))*np.exp(-t*90)
def prato(d=2.2): n=int(d*SR); t=np.arange(n)/SR; return filt(rng.normal(size=n),4200,'high')*np.exp(-t*1.9)*np.minimum(1,t/.003)
def surdo(): n=int(.5*SR); t=np.arange(n)/SR; return np.sin(2*np.pi*(62*t-6*t*t))*np.exp(-t*6)
def sobe(d): n=int(d*SR); t=np.arange(n)/SR; x=rng.normal(size=n); return filt(x,[2500,11000],'band')*(t/d)**2.6
# acordes: Dmaj9 | Bm9 | Em9 | A13
AC=[([62,66,69,73,76],38),([62,66,69,71,73],35),([64,67,71,74,78],40),([61,64,67,71,78],33)]
AF=[([67,71,74,78],43),([69,73,76,79],45),([66,69,73,76],42),([62,66,71,74],35)]  # G A F#m Bm
def ac(c): return (AF if 32<=c<40 else AC)[c%4]
sec=lambda c: 'intro' if c<4 else 'verso' if c<12 else 'cheio' if c<20 else 'mundos' if c<28 else 'calma' if c<32 else 'final' if c<40 else 'fim'
MEL=[(0,78),(1,76),(1.5,73),(2.5,74),(3,69),(4,71),(5,73),(5.5,74),(6.5,76),(8,79),(9,78),(9.5,76),(10.5,74),(11,71),(12,73),(13,76),(13.5,78),(14.5,81)]
for c in range(N):
    t=c*C; s=sec(c); notas,bx=ac(c)
    if c<41:
        pad=[0,1.5,2.5,4-.5] if s!='calma' else [0,2]
        for q in pad:
            for i,m in enumerate(notas[:4]): por('violao',t+q*B+i*.009+rng.normal()*.003,corda(m-12 if m>70 else m,1.5),.15 if s in('intro','calma') else .12,-.25)
        if s in('intro','calma'):
            for k,q in enumerate([.5,1,2,3]): por('violao',t+q*B,corda(notas[k%4]+(0 if s=='intro' else 12),1.8,.8),.15,.3)
        por('violao',t,corda(bx+12,2),.18,-.1)
    if s in('verso','cheio','mundos','final'):
        for q,m,d in [(0,bx,.7),(1.5,bx+7,.4),(2,bx+12,.5),(3.5,bx+7,.4)]: por('baixo',t+q*B,baixo(m if m>=33 else m+12,d*B*1.6),.34)
        K=[0,1.5,2] if s=='verso' else [0,1,2,3]
        for q in K: por('bateria',t+q*B,bumbo(),.55)
        for q in (1,3): por('bateria',t+q*B,caixa() if s!='verso' else aro(),.34 if s!='verso' else .2,.05)
        if s in('cheio','mundos','final'):
            for q in (1,3): por('bateria',t+q*B,palma(),.35,-.15)
        for k in range(16):
            por('perc',t+k*B/4+(.012 if k%2 else 0),chic(.045 if k%4!=2 else .09),(.10 if k%2==0 else .055)*(1.25 if s!='verso' else 1),.35)
        for q in ([0,.75,1.5,2.5,3] if c%2==0 else [.5,1.25,2,2.75,3.5]): por('perc',t+q*B,aro(),.085,-.45)  # clave
        if s in('mundos','final'):
            por('perc',t+1*B,surdo(),.3); por('perc',t+3*B,surdo(),.42)
    if s in('cheio','final') or (s=='mundos' and c%2==1):
        for q,d in ([(0,.9),(1.5,.35),(2.5,.35)] if s!='final' else [(0,1.3),(1.5,.45),(2,.45),(3,.8)]):
            for i,m in enumerate(notas[1:4]): por('metais',t+q*B,serra(m,d*B,.018,3400 if s=='final' else 2600),.105,-.3+.3*i)
    if s in('calma','final','fim') or c in(2,3) or s=='mundos':
        for i,m in enumerate(notas[:4]):
            v={'final':.075,'calma':.10,'mundos':.045}.get(s,.07); por('cordas',t,serra(m+(0 if i else 0),C*1.06 if c<43 else 3,.35,1900 if s!='final' else 3200,.95),v,-.6+.4*i)
    if s in('verso','cheio','final') or s=='intro' and c>=2:
        bl=(c%4)*4
        for q,m in MEL:
            if bl<=q<bl+4: por('sino',t+(q-bl)*B,sino(m+(5 if s=='final' and c%8>=4 else 0),1.3),.13 if s!='intro' else .09,.2)
        if s=='final':
            for q,m in MEL:
                if bl<=q<bl+4: por('metais',t+(q-bl)*B,serra(m-12,B*.9,.03,3800),.11,.1)
for c in (4,12,20,32): por('bateria',c*C,prato(),.28); por('perc',c*C-C,sobe(C),.20)
por('perc',30*C,sobe(2*C),.13)
for c in (11,19,31):  # viradas
    for k in range(8): por('bateria',c*C+2*B+k*B/4,caixa(),.12+.035*k,-.3+.08*k)
# fim: acorde aberto e um último "plim"
por('bateria',40*C,prato(3.5),.38); por('bateria',40*C,bumbo(),.8)
for i,m in enumerate([38,50,57,62,66,69,73,76,81]): por('violao',40*C+i*.03,corda(m,4,.8),.2,-.5+i*.12); por('cordas',40*C,serra(m,C*3.2,.05,2600,.9),.05,.5-i*.12)
for k,m in enumerate([74,78,81,86]): por('sino',41*C+k*B/2,sino(m,2.5),.16)
por('sino',43*C,sino(90,3),.14)
ir=rng.normal(size=(int(1.6*SR),2))*np.exp(-np.arange(int(1.6*SR))/SR*3.6)[:,None]; ir=np.stack([filt(ir[:,0],5200),filt(ir[:,1],5200)],1); ir/=np.sqrt((ir**2).sum(0))
env_rev=dict(violao=.22,baixo=.0,bateria=.10,perc=.14,metais=.28,cordas=.45,sino=.45)
mix=np.zeros((T,2)); rev=np.zeros((T,2))
for k,x in faixas.items():
    if k=='violao': x=np.stack([filt(x[:,i],130,'high') for i in (0,1)],1)
    mix+=x; rev+=x*env_rev[k]
for i in (0,1): mix[:,i]+=fftconvolve(rev[:,i],ir[:,i])[:T]*.55
# a batida abaixa um tiquinho o resto
pk=np.abs(mix).max(1); e=np.maximum.accumulate(pk*0)+0
mix=np.tanh(mix*1.25)/np.tanh(1.25); mix/=abs(mix).max()/.89
fade=np.ones(T); a=int((N*C)*SR); fade[a:]=np.linspace(1,0,T-a); mix*=fade[:,None]
from scipy.io import wavfile
wavfile.write('musica.wav',SR,(mix*32767).astype(np.int16)); np.save('tempos.npy',np.arange(N+1)*C); print('ok',T/SR,'compasso',C)
for c in range(0,44,4): i=int(c*C*SR); j=int((c+4)*C*SR); print(sec(c),c,round(float(20*np.log10(np.sqrt((mix[i:j]**2).mean())+1e-9)),1),end=' | ')
