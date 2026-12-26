import cv2,sys
o,c,*n=sys.argv[1:]; c=int(c)
I=[cv2.resize(cv2.imread(f'/tmp/s/g_{k}.jpg'),(800,450),interpolation=3) for k in n]
cv2.imwrite(o,cv2.vconcat([cv2.hconcat(I[k:k+c]) for k in range(0,len(I),c)]))
