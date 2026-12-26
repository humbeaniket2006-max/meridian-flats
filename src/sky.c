// Ray-marched cumulus over a scattering sky, baked once to a panorama. Costs the phone one texture read.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifndef W
#define W 4096
#define H 2048
#endif
#define N 128
typedef struct{float x,y,z;}v3; static v3 V(float a,float b,float c){v3 r={a,b,c};return r;} static float dot(v3 a,v3 b){return a.x*b.x+a.y*b.y+a.z*b.z;} static v3 mad(v3 a,v3 d,float t){return V(a.x+d.x*t,a.y+d.y*t,a.z+d.z*t);} static v3 nrm(v3 a){float l=1/sqrtf(dot(a,a));return V(a.x*l,a.y*l,a.z*l);}
static float cl(float v,float a,float b){return v<a?a:v>b?b:v;} static float ss(float a,float b,float v){v=cl((v-a)/(b-a),0,1);return v*v*(3-2*v);} static float lerp(float a,float b,float t){return a+(b-a)*t;}
static unsigned hs(int x,int y,int z){unsigned h=x*374761393u+y*668265263u+z*2147483647u*3u+z*1274126177u;h=(h^(h>>13))*1274126177u;return h^(h>>16);} static float hf(int x,int y,int z){return hs(x,y,z)/4294967296.f;}
static int md(int a,int n){a%=n;return a<0?a+n:a;}
static float grad(int x,int y,int z,int p,float dx,float dy,float dz){unsigned h=hs(md(x,p),md(y,p),md(z,p))&15;float u=h<8?dx:dy,v=h<4?dy:(h==12||h==14)?dx:dz;return((h&1)?-u:u)+((h&2)?-v:v);}
static float perlin(float x,float y,float z,int p){int i=floorf(x),j=floorf(y),k=floorf(z);x-=i;y-=j;z-=k;float u=x*x*x*(x*(x*6-15)+10),v=y*y*y*(y*(y*6-15)+10),w=z*z*z*(z*(z*6-15)+10);
#define G(a,b,c) grad(i+a,j+b,k+c,p,x-a,y-b,z-c)
return lerp(lerp(lerp(G(0,0,0),G(1,0,0),u),lerp(G(0,1,0),G(1,1,0),u),v),lerp(lerp(G(0,0,1),G(1,0,1),u),lerp(G(0,1,1),G(1,1,1),u),v),w);}
static float worley(float x,float y,float z,int p){int i=floorf(x),j=floorf(y),k=floorf(z);float m=9;for(int a=-1;a<2;a++)for(int b=-1;b<2;b++)for(int c=-1;c<2;c++){int X=md(i+a,p),Y=md(j+b,p),Z=md(k+c,p);float dx=i+a+hf(X,Y,Z)-x,dy=j+b+hf(X+71,Y+13,Z+5)-y,dz=k+c+hf(X+7,Y+91,Z+37)-z,d=dx*dx+dy*dy+dz*dz;if(d<m)m=d;}return 1-sqrtf(m);}
static float *B,*D; static float tri(const float*T,float x,float y,float z){x=x-floorf(x);y=y-floorf(y);z=z-floorf(z);x*=N;y*=N;z*=N;int i=x,j=y,k=z;x-=i;y-=j;z-=k;i&=N-1;j&=N-1;k&=N-1;int I=(i+1)&(N-1),J=(j+1)&(N-1),K=(k+1)&(N-1);
#define T_(a,b,c) T[((c)*N+(b))*N+(a)]
return lerp(lerp(lerp(T_(i,j,k),T_(I,j,k),x),lerp(T_(i,J,k),T_(I,J,k),x),y),lerp(lerp(T_(i,j,K),T_(I,j,K),x),lerp(T_(i,J,K),T_(I,J,K),x),y),z);}
#define R 6360000.f
#define C0 1500.f
#define C1 3700.f
static float cover,OX=.31f; static float dens(v3 p,int det){float h=(sqrtf(p.x*p.x+(p.y+R)*(p.y+R)+p.z*p.z)-R-C0)/(C1-C0);if(h<=0||h>=1)return 0;
 float w=tri(B,p.x/15000+OX,p.z/15000+.7,.37)*.6f+tri(B,p.x/5600+.1,p.z/5600,.11)*.4f; float c=ss(1-cover,1-cover+.28f,w); if(c<=0)return 0; float top=lerp(.22f,1,c*c); float pr=ss(0,.06,h)*(1-ss(top*.55f,top,h)); 
 float b=tri(B,p.x/3300,p.y/3000,p.z/3300); float d=(b-(1-c*pr*.92f))/(c*pr*.92f+.02f); if(d<=0)return 0; if(det){float e=tri(D,p.x/900,p.y/800,p.z/900)*.55f+tri(D,p.x/290,p.y/290,p.z/290)*.45f; d-=(1-e)*.72f*(1-d*.5f);} return d<=0?0:cl(d*2.2f,0,1);}
static v3 S; static float hg(float c,float g){return(1-g*g)/(4*M_PI*powf(1+g*g-2*g*c,1.5f));}
static void atmo(v3 d,float*o){ // Rayleigh and Mie, single scattering
 float br[3]={5.8e-6f,13.5e-6f,33.1e-6f},bm=9e-6f,hr=8000,hm=1200;v3 p=V(0,R+100,0);float b=dot(p,d),c=dot(p,p)-(R+60000.f)*(R+60000.f),t=-b+sqrtf(b*b-c),dt=t/40;double sr[3]={0},sm[3]={0};float or=0,om=0;
 for(int i=0;i<40;i++){float u=(i+.5f)/40;u=u*u;float l=t*u,st=t*2*(i+.5f)/40/40;v3 q=mad(p,d,l);float h=sqrtf(dot(q,q))-R;if(h<0)h=0;float er=expf(-h/hr)*st,em=expf(-h/hm)*st;or+=er;om+=em;float b2=dot(q,S),c2=dot(q,q)-(R+60000.f)*(R+60000.f),t2=-b2+sqrtf(b2*b2-c2);float lr=0,lm=0;for(int j=0;j<10;j++){v3 s=mad(q,S,t2*(j+.5f)/10);float hh=sqrtf(dot(s,s))-R;if(hh<0)hh=0;lr+=expf(-hh/hr)*t2/10;lm+=expf(-hh/hm)*t2/10;}
  for(int k=0;k<3;k++){float a=expf(-br[k]*(or+lr)-bm*1.1f*(om+lm));sr[k]+=a*er;sm[k]+=a*em;}}
 float mu=dot(d,S),pr=3/(16*M_PI)*(1+mu*mu),pm=hg(mu,.72f);for(int k=0;k<3;k++)o[k]=22*(sr[k]*br[k]*pr+sm[k]*bm*pm);(void)dt;}
int main(int c,char**a){cover=c>2?atof(a[2]):.52f;OX=c>3?atof(a[3]):.31f;S=nrm(V(-.55,.62,.56));B=malloc(N*N*N*4);D=malloc(N*N*N*4);
#pragma omp parallel for
 for(int z=0;z<N;z++)for(int y=0;y<N;y++)for(int x=0;x<N;x++){float u=(x+.5f)/N,v=(y+.5f)/N,w=(z+.5f)/N,p=0,am=.5f;for(int o=0,f=4;o<4;o++,f*=2,am*=.5f)p+=am*perlin(u*f,v*f,w*f,f);p=cl(p*.9f+.5f,0,1);float wo=worley(u*4,v*4,w*4,4)*.6f+worley(u*8,v*8,w*8,8)*.28f+worley(u*16,v*16,w*16,16)*.12f;B[(z*N+y)*N+x]=cl((p-(wo-1)*.55f)/(1+.55f)*1.25f-.12f+wo*.12f,0,1);D[(z*N+y)*N+x]=cl(worley(u*6,v*6,w*6,6)*.55f+worley(u*13,v*13,w*13,13)*.3f+worley(u*27,v*27,w*27,27)*.15f,0,1);}
 float*I=calloc(W*H*3,4);float amb[3],hor[3];atmo(V(0,1,0),amb);atmo(nrm(V(.7,.03,-.7)),hor);
#pragma omp parallel for schedule(dynamic,4)
 for(int j=0;j<H;j++)for(int i=0;i<W;i++){float ph=(i+.5f)/W*2*M_PI,th=(j+.5f)/H*M_PI;v3 d=V(sinf(th)*sinf(ph),cosf(th),-sinf(th)*cosf(ph));float*o=I+(j*W+i)*3;v3 e=d;if(e.y<.004f)e.y=.004f;e=nrm(e);atmo(e,o);if(d.y<.012f)continue;
  float b=R*d.y,t0=-b+sqrtf(b*b+2*R*C0+C0*C0),t1=-b+sqrtf(b*b+2*R*C1+C1*C1);if(t0>90000)continue;if(t1>t0+16000)t1=t0+16000;int n=d.y<.15?150:110;float st=(t1-t0)/n,T=1,L[3]={0},dsum=0,wsum=0,mu=dot(d,S),p1=lerp(hg(mu,.75f),hg(mu,-.15f),.45f),p2=lerp(hg(mu,.4f),hg(mu,-.1f),.5f),t=t0+st*hf(i,j,3);
  for(int k=0;k<n&&T>.01f;k++,t+=st){v3 p=mad(V(0,0,0),d,t);float r=dens(p,1);if(r<=0)continue;float od=0,ls=70;v3 q=p;for(int m=0;m<7;m++){q=mad(q,S,ls);od+=dens(q,m<3)*ls;ls*=1.45f;}float sg=.045f,h=cl((p.y-C0)/(C1-C0),0,1),a1=expf(-od*sg),a2=expf(-od*sg*.22f),a3=expf(-od*sg*.06f),pw=1-expf(-r*st*sg*2-.6f);float sun=(a1*p1*1.f+a2*p2*.55f+a3*.05f)*pw*17;float dT=expf(-r*st*sg);float sc[3]={1,.94f,.85f};for(int m=0;m<3;m++){float am=(amb[m]*1.15f+.10f)*lerp(.42f,1,h)+hor[m]*.16f;L[m]+=T*(1-dT)*(sun*sc[m]+am);}dsum+=t*T*(1-dT);wsum+=T*(1-dT);T*=dT;}
  if(wsum>0){float D_=dsum/wsum,f=expf(-D_/36000);f*=ss(.012f,.07f,d.y);for(int m=0;m<3;m++)o[m]=lerp(o[m],o[m]*T+L[m],f);}}
 FILE*f=fopen(a[1],"wb");fwrite(I,4,W*H*3,f);fclose(f);return 0;}
