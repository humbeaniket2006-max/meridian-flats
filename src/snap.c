// Draws triangles flat onto a picture from one side (no perspective): colour, cut-out, bumps. Used to photograph scanned plants.
#include <math.h>
typedef unsigned char u8; static inline float mn(float a,float b){return a<b?a:b;} static inline float mx(float a,float b){return a>b?a:b;}
// v: per corner x,y (pixels), z (towards the viewer is larger), u, v, nx, ny, nz ; tex rgb + alpha
void draw(const float*v,const int*ix,int nt,const u8*tx,const u8*al,int tw,int th,int W,int H,float*Z,u8*C,float*N,float shade){
 for(int t=0;t<nt;t++){const float*a=v+8*ix[3*t],*b=v+8*ix[3*t+1],*c=v+8*ix[3*t+2]; float D=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]); if(fabsf(D)<1e-9f)continue;
  int x0=floorf(mn(a[0],mn(b[0],c[0]))),x1=ceilf(mx(a[0],mx(b[0],c[0]))),y0=floorf(mn(a[1],mn(b[1],c[1]))),y1=ceilf(mx(a[1],mx(b[1],c[1])));if(x0<0)x0=0;if(y0<0)y0=0;if(x1>=W)x1=W-1;if(y1>=H)y1=H-1; float e=1/D;
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float px=x+.5f-a[0],py=y+.5f-a[1],p=(px*(c[1]-a[1])-py*(c[0]-a[0]))*e,q=(py*(b[0]-a[0])-px*(b[1]-a[1]))*e; if(p<0||q<0||p+q>1)continue; float z=a[2]+p*(b[2]-a[2])+q*(c[2]-a[2]); int i=y*W+x; if(z<=Z[i])continue;
   float u=a[3]+p*(b[3]-a[3])+q*(c[3]-a[3]),w=a[4]+p*(b[4]-a[4])+q*(c[4]-a[4]);u-=floorf(u);w-=floorf(w);int k=((int)(w*th)%th)*tw+(int)(u*tw)%tw; if(al&&al[k]<110)continue; Z[i]=z; for(int g=0;g<3;g++){C[4*i+g]=tx[3*k+g];} C[4*i+3]=255; float n[3],l=0; for(int g=0;g<3;g++){n[g]=a[5+g]+p*(b[5+g]-a[5+g])+q*(c[5+g]-a[5+g]);l+=n[g]*n[g];} l=1/sqrtf(l+1e-12f); if(n[2]<0)l=-l; for(int g=0;g<3;g++)N[3*i+g]=n[g]*l;}}}
