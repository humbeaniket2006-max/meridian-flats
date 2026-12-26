// How thick the body is behind each vertex, in metres: a ray goes inwards until it leaves the mesh. gcc -O3 -march=native -ffast-math -shared -fPIC -fopenmp
#include <math.h>
#include <stdlib.h>
#include <string.h>
void thick(const float*p,const float*n,int nv,const int*ix,int nt,float*out){
#pragma omp parallel for schedule(dynamic,64)
 for(int i=0;i<nv;i++){ float o[3],d[3],b=1.f; for(int k=0;k<3;k++){d[k]=-n[i*3+k];o[k]=p[i*3+k]+d[k]*.002f;}
  for(int t=0;t<nt;t++){const float*A=p+3*ix[t*3],*B=p+3*ix[t*3+1],*C=p+3*ix[t*3+2]; float e[3],f[3],h[3],s[3],q[3]; for(int k=0;k<3;k++){e[k]=B[k]-A[k];f[k]=C[k]-A[k];s[k]=o[k]-A[k];}
   h[0]=d[1]*f[2]-d[2]*f[1];h[1]=d[2]*f[0]-d[0]*f[2];h[2]=d[0]*f[1]-d[1]*f[0]; float a=e[0]*h[0]+e[1]*h[1]+e[2]*h[2]; if(fabsf(a)<1e-12f)continue; a=1/a; float u=a*(s[0]*h[0]+s[1]*h[1]+s[2]*h[2]); if(u<0||u>1)continue;
   q[0]=s[1]*e[2]-s[2]*e[1];q[1]=s[2]*e[0]-s[0]*e[2];q[2]=s[0]*e[1]-s[1]*e[0]; float v=a*(d[0]*q[0]+d[1]*q[1]+d[2]*q[2]); if(v<0||u+v>1)continue; float r=a*(f[0]*q[0]+f[1]*q[1]+f[2]*q[2]); if(r>.004f&&r<b)b=r;}
  out[i]=b;}}

// Ambient occlusion with a small grid to skip empty space. Each hit counts less the further away it is.
typedef struct{float lo[3],c;int n[3];int*st,*li;}G;
static void grid(G*g,const float*p,const int*ix,int nt,int nv){float hi[3];for(int k=0;k<3;k++){g->lo[k]=1e9;hi[k]=-1e9;}for(int i=0;i<nv;i++)for(int k=0;k<3;k++){float v=p[i*3+k];if(v<g->lo[k])g->lo[k]=v;if(v>hi[k])hi[k]=v;}
 float s=0;for(int k=0;k<3;k++){g->lo[k]-=.01f;hi[k]+=.01f;if(hi[k]-g->lo[k]>s)s=hi[k]-g->lo[k];}g->c=s/40;for(int k=0;k<3;k++)g->n[k]=(int)((hi[k]-g->lo[k])/g->c)+1;int N=g->n[0]*g->n[1]*g->n[2];g->st=calloc(N+1,4);
 for(int pass=0;pass<2;pass++){if(pass){int a=0;for(int i=0;i<=N;i++){int b=g->st[i];g->st[i]=a;a+=b;}g->li=malloc(4*(a+1));}
  for(int t=0;t<nt;t++){int a[3],b[3];for(int k=0;k<3;k++){float l=1e9,h=-1e9;for(int j=0;j<3;j++){float v=p[3*ix[t*3+j]+k];if(v<l)l=v;if(v>h)h=v;}a[k]=(l-g->lo[k])/g->c;b[k]=(h-g->lo[k])/g->c;}
   for(int z=a[2];z<=b[2];z++)for(int y=a[1];y<=b[1];y++)for(int x=a[0];x<=b[0];x++){int q=(z*g->n[1]+y)*g->n[0]+x;if(!pass)g->st[q]++;else g->li[g->st[q]++]=t;}}
  if(pass){memmove(g->st+1,g->st,4*N);g->st[0]=0;}}}
static float cast(const G*g,const float*p,const int*ix,const float*o,const float*d,float reach){float b=reach;int c[3],s[3];float tm[3],td[3];for(int k=0;k<3;k++){float r=(o[k]-g->lo[k])/g->c;c[k]=(int)floorf(r);if(c[k]<0||c[k]>=g->n[k])return b;s[k]=d[k]>0?1:-1;float id=fabsf(d[k])<1e-6f?1e6f:1/fabsf(d[k]);td[k]=g->c*id;tm[k]=(d[k]>0?(c[k]+1-r):(r-c[k]))*g->c*id;}
 for(;;){int q=(c[2]*g->n[1]+c[1])*g->n[0]+c[0];for(int i=g->st[q];i<g->st[q+1];i++){const int*T=ix+3*g->li[i];const float*A=p+3*T[0],*B=p+3*T[1],*C=p+3*T[2];float e[3],f[3],h[3],w[3],v3[3];for(int k=0;k<3;k++){e[k]=B[k]-A[k];f[k]=C[k]-A[k];w[k]=o[k]-A[k];}
   h[0]=d[1]*f[2]-d[2]*f[1];h[1]=d[2]*f[0]-d[0]*f[2];h[2]=d[0]*f[1]-d[1]*f[0];float a=e[0]*h[0]+e[1]*h[1]+e[2]*h[2];if(fabsf(a)<1e-12f)continue;a=1/a;float u=a*(w[0]*h[0]+w[1]*h[1]+w[2]*h[2]);if(u<0||u>1)continue;v3[0]=w[1]*e[2]-w[2]*e[1];v3[1]=w[2]*e[0]-w[0]*e[2];v3[2]=w[0]*e[1]-w[1]*e[0];float v=a*(d[0]*v3[0]+d[1]*v3[1]+d[2]*v3[2]);if(v<0||u+v>1)continue;float r=a*(f[0]*v3[0]+f[1]*v3[1]+f[2]*v3[2]);if(r>1e-3f&&r<b)b=r;}
  int k=tm[0]<tm[1]?(tm[0]<tm[2]?0:2):(tm[1]<tm[2]?1:2);if(tm[k]>b)return b;c[k]+=s[k];if(c[k]<0||c[k]>=g->n[k])return b;tm[k]+=td[k];}}
void occlude(const float*p,const float*n,int nv,const int*ix,int nt,float*out,int rays,float reach,float fl){G g;grid(&g,p,ix,nt,nv);
#pragma omp parallel for schedule(dynamic,64)
 for(int i=0;i<nv;i++){const float*N=n+3*i;float t[3]={fabsf(N[1])<.9f?0:1,fabsf(N[1])<.9f?1:0,0},u[3],v[3];u[0]=N[1]*t[2]-N[2]*t[1];u[1]=N[2]*t[0]-N[0]*t[2];u[2]=N[0]*t[1]-N[1]*t[0];float l=1/sqrtf(u[0]*u[0]+u[1]*u[1]+u[2]*u[2]+1e-9f);for(int k=0;k<3;k++)u[k]*=l;v[0]=N[1]*u[2]-N[2]*u[1];v[1]=N[2]*u[0]-N[0]*u[2];v[2]=N[0]*u[1]-N[1]*u[0];float a=0;
  for(int r=0;r<rays;r++){float z=sqrtf((r+.5f)/rays),q=sqrtf(1-z*z),ph=r*2.39996f+i*.7f,d[3],o[3];for(int k=0;k<3;k++){d[k]=N[k]*z+(u[k]*cosf(ph)+v[k]*sinf(ph))*q;o[k]=p[i*3+k]+N[k]*.012f;}float h=cast(&g,p,ix,o,d,reach);if(d[1]<-1e-3f){float f=(fl-o[1])/d[1];if(f>0&&f<h)h=f*1.4f<reach?f*1.4f:reach;}a+=powf(h/reach,.6f);}
  out[i]=a/rays;}free(g.st);free(g.li);}
