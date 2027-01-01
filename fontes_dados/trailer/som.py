# Música + sons do próprio jogo nos cortes -> som.wav
import numpy as np,subprocess,os,sys
from roteiro import SONS,FIM
D=os.path.dirname(os.path.abspath(__file__)); SR=44100; C=4*60/112; A='/home/user/do-balcao-ao-imperio/assets/audio/sfx/'
def le(p):
    b=subprocess.run(['ffmpeg','-loglevel','error','-i',p,'-f','s16le','-ac','2','-ar',str(SR),'-'],capture_output=True).stdout
    return np.frombuffer(b,np.int16).reshape(-1,2)/32768
m=le(f'{D}/musica.wav'); n=int(FIM*C*SR); m=np.vstack([m,np.zeros((max(0,n-len(m)),2))])[:n]; s=np.zeros_like(m)
for t,arq,v,*r in SONS:
    dur=r[0] if r else None; x=le(next(A+arq+e for e in('.wav','.ogg','.mp3','_1.wav') if os.path.exists(A+arq+e)))
    if dur: x=np.tile(x,(int(np.ceil(dur*SR/len(x))),1))[:int(dur*SR)].copy()
    f=min(len(x)//4,int(.25*SR) if dur else 400); x=x.copy(); x[-f:]*=np.linspace(1,0,f)[:,None]
    if dur: x[:f]*=np.linspace(0,1,f)[:,None]
    i=int(t*C*SR); x=x[:n-i]; pk=abs(x).max()+1e-6; s[i:i+len(x)]+=x/pk*v
o=m*.86+s; o=np.tanh(o*1.05); o*=.89/abs(o).max(); k=int(.9*SR); o[-k:]*=np.linspace(1,0,k)[:,None]
subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac','2','-i','-',f'{D}/som.wav'],input=(o*32767).astype(np.int16).tobytes()); print('som',n/SR)
