# Monta o trailer: corta no compasso da música, põe letras animadas, sons do jogo por cima e fecha em mp4.
import os,sys,subprocess,glob,math
from multiprocessing import Pool
import numpy as np
from PIL import Image,ImageFilter,ImageEnhance
D=os.path.dirname(os.path.abspath(__file__)); Q=sys.argv[1]; OUT=sys.argv[2]; W,H=(int(x) for x in (sys.argv[3] if len(sys.argv)>3 else '1920x1080').split('x'))
C=4*60/112; FPS=30; k=W/1920
# (início em compassos, cena, quadro inicial, opções)
from roteiro import CORTES,LETRAS,FIM
fr=lambda c:int(round(c*C*FPS)); N=fr(FIM)
lista=sorted(CORTES,key=lambda x:x[0]); nq={}
def quadros(c):
    if c not in nq: nq[c]=sorted(glob.glob(f'{Q}/{c}/*.jpg'))
    return nq[c]
def cena(c,i):
    q=quadros(c); i=int(i); f=f'{Q}/{c}/{i:04d}.jpg'
    if not os.path.exists(f): f=min(q,key=lambda x:abs(int(os.path.basename(x)[:4])-i))
    im=Image.open(f).convert('RGB')
    return im if im.size==(W,H) else im.resize((W,H),Image.LANCZOS)
letra={}
def png(n):
    if n not in letra:
        im=Image.open(f'{D}/letras/{n}.png').convert('RGBA'); im=im.crop(im.getbbox()); letra[n]=im
    return letra[n]
suave=lambda x:0 if x<=0 else 1 if x>=1 else x*x*(3-2*x)
def mola(x): return 0 if x<=0 else 1+ -math.exp(-7*x)*math.cos(11*x)
def quadro(f):
    j=max(i for i in range(len(lista)) if fr(lista[i][0])<=f); ini,c,s0,op=lista[j]; a=fr(ini); d=f-a; prox=fr(lista[j+1][0]) if j+1<len(lista) else N
    v=op.get('v',1.0); im=cena(c,s0+d*v)
    z=op.get('zoom',0)*d/max(1,prox-a)
    soco=op.get('soco',0.045)*math.exp(-d/3.2) if op.get('corte','soco')=='soco' else 0  # cada corte chega com um soquinho
    e=1+z+soco
    if e>1.001:
        w,h=W/e,H/e; im=im.transform((W,H),Image.AFFINE,(1/e,0,(W-w)/2,0,1/e,(H-h)/2),Image.BICUBIC)
    if op.get('corte')=='funde' and d<14 and j>0:
        p=lista[j-1]; im=Image.blend(cena(p[1],p[2]+(f-fr(p[0]))*p[3].get('v',1.0)),im,suave(d/14))
    if op.get('fundo'): im=ImageEnhance.Brightness(im.filter(ImageFilter.GaussianBlur(op['fundo']*k))).enhance(.86)
    if op.get('clarao') and d<9: im=Image.blend(im,Image.new('RGB',(W,H),(255,250,236)),(1-d/9)**2*.85)
    im=ImageEnhance.Color(im).enhance(1.06)
    for (t0,t1,n,o) in LETRAS:
        a0,a1=fr(t0),fr(t1)
        if not a0<=f<a1: continue
        t=(f-a0)/FPS; r=(a1-f)/FPS; L=png(n); esc=o.get('esc',1)*k; alfa=suave(r/.28); y=o.get('y',.84)
        if o.get('mola'): esc*=mola(t*1.15); alfa*=min(1,t*12)
        else: alfa*=suave(t/.3); y+=.03*(1-suave(t/.45))
        esc*=1+.012*t
        if esc*L.width<2: continue
        M=L.resize((max(1,int(L.width*esc)),max(1,int(L.height*esc))),Image.LANCZOS)
        if alfa<1: M.putalpha(M.getchannel('A').point(lambda q:int(q*alfa)))
        im.paste(M,(int(W*o.get('x',.5)-M.width/2),int(H*y-M.height/2)),M)
    b=min(1,f/20,(N-1-f)/26)
    if b<1: im=ImageEnhance.Brightness(im).enhance(max(0,b))
    return np.asarray(im).tobytes()
if __name__=='__main__':
    falta=[c for _,c,_,_ in lista if not quadros(c)]
    if falta: print('FALTA',falta); sys.exit(1)
    for i,(a,c,s0,o) in enumerate(lista):
        p=fr(lista[i+1][0]) if i+1<len(lista) else N; u=s0+(p-fr(a))*o.get('v',1)
        if u>int(os.path.basename(quadros(c)[-1])[:4])+2: print('curta:',c,'usa até',u,'tem',len(quadros(c)))
    if len(sys.argv)>4:  # folha de conferência
        L=[Image.frombytes('RGB',(W,H),quadro(f)).resize((480,270)) for f in np.linspace(8,N-4,int(sys.argv[4])).astype(int)]
        F=Image.new('RGB',(480*6,270*((len(L)+5)//6)))
        for i,x in enumerate(L): F.paste(x,(480*(i%6),270*(i//6)))
        F.save(OUT); sys.exit()
    ff=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-i',f'{D}/som.wav','-map','0:v','-map','1:a','-c:v','libx264','-preset','medium','-crf','20','-pix_fmt','yuv420p','-af','volume=-2.5dB,alimiter=limit=0.84:level=false','-c:a','aac','-b:a','192k','-movflags','+faststart','-shortest',OUT],stdin=subprocess.PIPE)
    with Pool(4) as p:
        for b in p.imap(quadro,range(N),chunksize=4): ff.stdin.write(b)
    ff.stdin.close(); ff.wait(); print('pronto',N/FPS,'s')
