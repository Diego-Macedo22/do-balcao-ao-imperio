import sys
from PIL import Image
import numpy as np
src,dst=sys.argv[1],sys.argv[2]
im=Image.open(src).convert('RGB');a=np.asarray(im).astype(int)
m=a.sum(2)>60
rows=np.where(m.mean(1)>0.2)[0];cols=np.where(m.mean(0)>0.2)[0]
im.crop((cols[0]+2,rows[0]+2,cols[-1]-1,rows[-1]-1)).save(dst,quality=92)
print(dst,im.crop((cols[0],rows[0],cols[-1],rows[-1])).size)
