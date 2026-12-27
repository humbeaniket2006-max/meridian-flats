// Mountain ring: warped ridges, rain erosion, then a wrap-around picture (colour, bumps) baked in log-polar space.
#include <math.h>
#include <stdlib.h>
#include <string.h>
#define N 2048
static const float EXT=4600.f; static float C=2*4600.f/N; static float P[512*512]; static int ready=0;
static unsigned sd=1; static inline float rnd(){sd^=sd<<13;sd^=sd>>17;sd^=sd<<5;return (sd&0xffffff)/16777216.f;}
static void init(){if(ready)return;sd=77;for(int i=0;i<512*512;i++)P[i]=rnd();ready=1;}
static inline float ss(float a,float b,float x){x=(x-a)/(b-a);x=x<0?0:x>1?1:x;return x*x*(3-2*x);}
static inline float vn(float x,float y){int i=floorf(x),j=floorf(y);float f=x-i,g=y-j;f=f*f*f*(f*(f*6-15)+10);g=g*g*g*(g*(g*6-15)+10);
 #define Q(a,b) P[(((j+b)&511)<<9)|((i+a)&511)]
 return (Q(0,0)*(1-f)+Q(1,0)*f)*(1-g)+(Q(0,1)*(1-f)+Q(1,1)*f)*g;}
static float fbm(float x,float y,int o){float s=0,a=.5,t=0;for(int k=0;k<o;k++){s+=a*vn(x,y);t+=a;a*=.5;float q=x*1.62f-y*1.21f+17.3f;y=x*1.21f+y*1.62f+5.1f;x=q;}return s/t;}
static float ridge(float x,float y,int o){float s=0,a=.5,t=0,w=1;for(int k=0;k<o;k++){float n=1-fabsf(2*vn(x,y)-1);n*=n;n*=w;w=n*1.6f;if(w>1)w=1;s+=a*n;t+=a;a*=.52;float q=x*1.62f-y*1.21f+9.7f;y=x*1.21f+y*1.62f+3.3f;x=q;}return s/t;}
void heights(float*H){init();for(int j=0;j<N;j++)for(int i=0;i<N;i++){
  float x=(i+.5f)*C-EXT,y=(j+.5f)*C-EXT,ax=fabsf(x),ay=fabsf(y),r=powf(powf(ax,4)+powf(ay,4),.25f),an=atan2f(x,-y); // an 0 = north (-z)
  float amp=.62f+.38f*cosf(an-.35f)+.20f*(vn(cosf(an)*1.9f+40,sinf(an)*1.9f+33)-.5f); // tallest to the north, low in the west where the sun sets
  amp*=1-.42f*expf(-powf((an+1.75f)/.55f,2)); amp=amp<.26f?.26f:amp;
  float wx=x+(fbm(x*.0011f+3,y*.0011f,4)-.5f)*620,wy=y+(fbm(x*.0011f+50,y*.0011f+9,4)-.5f)*620;
  float m=ridge(wx*.00078f+11,wy*.00078f+4,7),big=fbm(wx*.0006f+7,wy*.0006f+2,3);
  float f=ridge(wx*.0021f+31,wy*.0021f+14,6)*.6f+fbm(x*.003f,y*.003f,5)*.4f;
  float e1=ss(600,1350,r),e2=ss(1150,2750,r);
  H[j*N+i]=-14+e1*(22+120*f*(.55f+.6f*amp))+e2*amp*(150+640*powf(m,1.12f)*(.55f+.75f*big))-ss(3900,4600,r)*200;}}
void erode(float*H,int drops,int seed){init();sd=seed; const int R=3;static float W[49];float wt=0;for(int a=-R;a<=R;a++)for(int b=-R;b<=R;b++){float w=R+.5f-sqrtf(a*a+b*b);if(w<0)w=0;W[(b+R)*7+a+R]=w;wt+=w;}for(int k=0;k<49;k++)W[k]/=wt;
 float S=1/C; for(int i=0;i<N*N;i++)H[i]*=S;
 for(int d=0;d<drops;d++){float x=rnd()*(N-10)+5,y=rnd()*(N-10)+5,dx=0,dy=0,v=1,w=1,s=0;
  for(int l=0;l<70;l++){int i=x,j=y;float u=x-i,t=y-j;float*q=H+j*N+i;float gx=(q[1]-q[0])*(1-t)+(q[N+1]-q[N])*t,gy=(q[N]-q[0])*(1-u)+(q[N+1]-q[1])*u,h=q[0]*(1-u)*(1-t)+q[1]*u*(1-t)+q[N]*(1-u)*t+q[N+1]*u*t;
   dx=dx*.08f-gx*.92f;dy=dy*.08f-gy*.92f;float ln=sqrtf(dx*dx+dy*dy);if(ln<1e-6f)break;dx/=ln;dy/=ln;float X=x+dx,Y=y+dy;if(X<5||Y<5||X>N-6||Y>N-6)break;int a=X,b=Y;float U=X-a,T=Y-b;float*z=H+b*N+a;float h2=z[0]*(1-U)*(1-T)+z[1]*U*(1-T)+z[N]*(1-U)*T+z[N+1]*U*T,dh=h2-h;
   float cap=fmaxf(-dh*v*w*5.f,.012f);
   if(s>cap||dh>0){float dep=dh>0?fminf(dh,s):(s-cap)*.28f;s-=dep;q[0]+=dep*(1-u)*(1-t);q[1]+=dep*u*(1-t);q[N]+=dep*(1-u)*t;q[N+1]+=dep*u*t;}
   else{float er=fminf((cap-s)*.22f,-dh);for(int n=-R;n<=R;n++)for(int m=-R;m<=R;m++){float k=er*W[(n+R)*7+m+R];H[(j+n)*N+i+m]-=k;}s+=er;}
   v=sqrtf(fmaxf(0,v*v-dh*3.f));w*=.985f;x=X;y=Y;}}
 for(int i=0;i<N*N;i++)H[i]*=C;}
static float hb(const float*H,float x,float y){x=(x+EXT)/C-.5f;y=(y+EXT)/C-.5f;x=x<1?1:x>N-3?N-3:x;y=y<1?1:y>N-3?N-3:y;int i=x,j=y;float f=x-i,g=y-j;const float*q=H+(j-1)*N+i-1;float r[4];for(int k=0;k<4;k++,q+=N)r[k]=q[1]+.5f*f*(q[2]-q[0]+f*(2*q[0]-5*q[1]+4*q[2]-q[3]+f*(3*(q[1]-q[2])+q[3]-q[0])));return r[1]+.5f*g*(r[2]-r[0]+g*(2*r[0]-5*r[1]+4*r[2]-r[3]+g*(3*(r[1]-r[2])+r[3]-r[0])));}
void sample(const float*H,const float*xy,float*out,int n){for(int i=0;i<n;i++)out[i]=hb(H,xy[2*i],xy[2*i+1]);}
static float crowns(float x,float y,float s,float*tone){int i=floorf(x/s),j=floorf(y/s);float b=0;*tone=0;for(int a=-1;a<2;a++)for(int c=-1;c<2;c++){float r1=P[(((j+c)&511)<<9)|((i+a)&511)],r2=P[(((j+c+91)&511)<<9)|((i+a+37)&511)],r3=P[(((j+c+17)&511)<<9)|((i+a+201)&511)];float dx=(i+a+.15f+.7f*r1)*s-x,dy=(j+c+.15f+.7f*r2)*s-y,d=sqrtf(dx*dx+dy*dy)/(s*(.50f+.28f*r3)),h=(1-d)*(.6f+.6f*r3);if(h>b){b=h;*tone=r3;}}return b;}
float forest(const float*H,float x,float y,float h,float sl){float n=fbm(x*.0035f+5,y*.0035f,5),line=235+200*(n-.5f)*2;return (1-ss(line-60,line+50,h))*(1-ss(.85f,1.25f,sl))*ss(.36f,.46f,fbm(x*.0052f+80,y*.0052f+3,4)+(h>40?.10f:.0f));}
void bake(const float*H,const float*B1,const float*B2,unsigned char*A,unsigned char*M,int W_,int Hh,float r0,float r1){
 #pragma omp parallel for
 for(int j=0;j<Hh;j++){float v=(j+.5f)/Hh,r=r0*powf(r1/r0,v),px=6.2832f*r/W_;for(int i=0;i<W_;i++){float an=(i+.5f)/W_*6.2831853f,x=sinf(an)*r,y=-cosf(an)*r,e=fmaxf(px,2.2f);
  float h=hb(H,x,y),gx=(hb(H,x+e,y)-hb(H,x-e,y))/(2*e),gy=(hb(H,x,y+e)-hb(H,x,y-e))/(2*e),sl=sqrtf(gx*gx+gy*gy);
  float crag=ss(.45f,1.0f,sl);{float q=6;float c0=ridge(x*.03f,y*.03f+h*.02f,4),c1=ridge((x+q)*.03f,y*.03f+h*.02f,4),c2=ridge(x*.03f,(y+q)*.03f+h*.02f,4);gx+=(c1-c0)/q*9*crag;gy+=(c2-c0)/q*9*crag;} // cracks in the steep faces
  float occ=ss(-42,16,h-hb(B1,x,y))*.55f+ss(-160,70,h-hb(B2,x,y))*.45f, n=fbm(x*.012f,y*.012f,5),big=fbm(x*.0016f+9,y*.0016f,4);
  float st=.5f+.5f*sinf(h*.11f+fbm(x*.006f,y*.006f,3)*14); float c[3]={.120f+.060f*n+.024f*st,.113f+.055f*n+.021f*st,.108f+.050f*n+.018f*st}; float k=.62f+.55f*occ; for(int q=0;q<3;q++)c[q]*=k;
  float gr=(1-ss(.55f,.95f,sl))*(1-ss(270,430,h+120*(n-.5f))); float g3[3]={.105f+.05f*n,.108f+.03f*n,.050f}; for(int q=0;q<3;q++)c[q]+=(g3[q]-c[q])*gr; // alpine meadow
  float f=forest(H,x,y,h,sl),ti=0,tr=0; {float lim=r<900?8.f:9.5f;tr=crowns(x,y,lim,&ti);float a=crowns(x+2,y,lim,&k),b=crowns(x,y+2,lim,&k);float m=ss(.08f,.30f,f*1.35f-.42f*P[(((int)floorf(y/11)&511)<<9)|((int)floorf(x/11)&511)]);f=m; gx=gx*(1-.25f*m)+(a-tr)/2*4.2f*m; gy=gy*(1-.25f*m)+(b-tr)/2*4.2f*m;} float tc[3]={.030f+.026f*ti,.046f+.030f*ti,.027f+.012f*ti}; float dk=.34f+.95f*ss(0,.75f,tr); for(int q=0;q<3;q++)c[q]+=(tc[q]*dk*(.7f+.5f*occ)-c[q])*f;
  float line=345+130*(big-.5f)*2+90*(n-.5f)+70*sinf(an*3); float sn=ss(line-50,line+110,h+120*(.55f-occ))*(1-ss(1.02f,1.55f,sl+.35f*(n-.5f)))*(1-f); float s3[3]={.70f,.74f,.80f}; for(int q=0;q<3;q++)c[q]+=(s3[q]*(.80f+.2f*occ)-c[q])*sn; gx*=1-.35f*sn;gy*=1-.35f*sn;
  float il=1/sqrtf(gx*gx+gy*gy+1),nx=-gx*il,nz=-gy*il; unsigned char*a=A+3*(j*W_+i),*m=M+3*(j*W_+i); for(int q=0;q<3;q++){float z=c[q]<=.0031308f?12.92f*c[q]:1.055f*powf(c[q],1/2.4f)-.055f;a[2-q]=z>1?255:z*255;} m[2]=(nx*.5f+.5f)*255;m[1]=(nz*.5f+.5f)*255;m[0]=(.35f+.65f*occ)*(1-.45f*f*(1-ss(0,.6f,tr)))*255;}}}
