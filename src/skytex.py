import numpy as np,cv2
a=np.fromfile('/tmp/sky.f32','<f4').reshape(2048,4096,3)
b=cv2.resize(a[:1100],(1600,430),interpolation=cv2.INTER_AREA)*1.1; b=(b*(2.51*b+.03))/(b*(2.43*b+.59)+.14); cv2.imwrite('/tmp/s/sky.jpg',(np.clip(b,0,1)**(1/2.2)*255)[...,::-1].astype('u1'))
cv2.imwrite('tex/sky.hdr',cv2.resize(a,(2560,1280),interpolation=cv2.INTER_AREA)[...,::-1])
