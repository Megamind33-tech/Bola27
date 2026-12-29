// Cloth simulation for the kit: splits the garment into an even fine mesh, then lets it hang on the player under gravity (small-step XPBD).
// Folds come out of the cloth's own stiffness and weight, not from a painted pattern.   g++ -O3 -march=native -o drape art/drape.cpp
// drape mesh <in> <out> <edge>                      in/out: u32 nv nf, f32 pos[nv*3], u32 tri[nf*3]
// drape hang <in> <out> <seconds> <bend> <ease>     in: u32 nv nf nb nk, f32 rest, u32 tri, f32 pin[nv], f32 target[nk][nv*3], f32 body[nk][nb*6]
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cmath>
#include <vector>
#include <unordered_map>
#include <algorithm>
#include <random>
using namespace std; typedef unsigned u; typedef unsigned long long ull;
struct V{float x,y,z;}; static V operator+(V a,V b){return{a.x+b.x,a.y+b.y,a.z+b.z};} static V operator-(V a,V b){return{a.x-b.x,a.y-b.y,a.z-b.z};} static V operator*(V a,float k){return{a.x*k,a.y*k,a.z*k};}
static float dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;} static V cross(V a,V b){return{a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};} static float len(V a){return sqrtf(dot(a,a));}
static ull key(u a,u b){if(a>b)swap(a,b);return((ull)a<<32)|b;}
struct E{u a,b;int f0,f1;};
static vector<E> edges(const vector<u>&F){unordered_map<ull,int>m;m.reserve(F.size());vector<E>e;for(size_t i=0;i<F.size();i++){u a=F[i],b=F[i-i%3+(i+1)%3];ull k=key(a,b);auto it=m.find(k);if(it==m.end()){m[k]=e.size();e.push_back({a,b,(int)(i/3),-1});}else if(e[it->second].f1<0)e[it->second].f1=i/3;}return e;}
static u opp(const vector<u>&F,int f,u a,u b){for(int k=0;k<3;k++){u c=F[f*3+k];if(c!=a&&c!=b)return c;}return a;}
static void rd(FILE*f,void*p,size_t n){if(fread(p,1,n,f)!=n){fprintf(stderr,"short file\n");exit(1);}}
struct Grid{float h;unordered_map<ull,vector<u>>m;ull k(int x,int y,int z)const{return((ull)(x+4096)<<40)|((ull)(y+4096)<<20)|(ull)(z+4096);}int c(float v)const{return(int)floorf(v/h);}void put(V p,u i){m[k(c(p.x),c(p.y),c(p.z))].push_back(i);}
 template<class T>void look(V p,T fn)const{int x=c(p.x),y=c(p.y),z=c(p.z);for(int a=-1;a<2;a++)for(int b=-1;b<2;b++)for(int d=-1;d<2;d++){auto it=m.find(k(x+a,y+b,z+d));if(it!=m.end())for(u i:it->second)fn(i);}}};
int main(int n,char**v){
 FILE*f=fopen(v[2],"rb");u nv,nf;rd(f,&nv,4);rd(f,&nf,4);
 if(!strcmp(v[1],"mesh")){
  vector<V>P(nv);vector<u>F(nf*3);rd(f,P.data(),nv*12);rd(f,F.data(),nf*12);fclose(f);float h=atof(v[4]);
  for(int pass=0;pass<9;pass++){
   // split the longest edges first; each triangle is touched once a pass
   auto e=edges(F);vector<pair<float,int>>o;for(size_t i=0;i<e.size();i++){float l=len(P[e[i].a]-P[e[i].b]);if(l>h*1.33f)o.push_back({-l,(int)i});}sort(o.begin(),o.end());vector<char>used(F.size()/3,0);
   for(auto&q:o){E&g=e[q.second];if(used[g.f0]||(g.f1>=0&&used[g.f1]))continue;u m=P.size();P.push_back((P[g.a]+P[g.b])*.5f);for(int t:{g.f0,g.f1})if(t>=0){used[t]=1;u T[3]={F[t*3],F[t*3+1],F[t*3+2]};for(int k=0;k<3;k++){F[t*3+k]=T[k]==g.a?m:T[k];}for(int k=0;k<3;k++)F.push_back(T[k]==g.b?m:T[k]);}}
   // turn edges that make thin triangles
   for(int r=0;r<3;r++){e=edges(F);unordered_map<ull,char>has;for(auto&g:e)has[key(g.a,g.b)]=1;used.assign(F.size()/3,0);for(auto&g:e)if(g.f1>=0&&!used[g.f0]&&!used[g.f1]){u c=opp(F,g.f0,g.a,g.b),d=opp(F,g.f1,g.a,g.b);if(c==d||has.count(key(c,d)))continue;auto an=[&](u q){V a=P[g.a]-P[q],b=P[g.b]-P[q];return acosf(max(-1.f,min(1.f,dot(a,b)/(len(a)*len(b)+1e-12f))));};if(an(c)+an(d)<3.20f)continue;V n0=cross(P[F[g.f0*3+1]]-P[F[g.f0*3]],P[F[g.f0*3+2]]-P[F[g.f0*3]]),n1=cross(P[F[g.f1*3+1]]-P[F[g.f1*3]],P[F[g.f1*3+2]]-P[F[g.f1*3]]);if(dot(n0,n1)<.7f*len(n0)*len(n1))continue;
     u A=g.a,B=g.b;for(int k=0;k<3;k++)if(F[g.f0*3+k]==g.b&&F[g.f0*3+(k+1)%3]==g.a)swap(A,B);u T0[3]={A,d,c},T1[3]={d,B,c};for(int k=0;k<3;k++){F[g.f0*3+k]=T0[k];F[g.f1*3+k]=T1[k];}used[g.f0]=used[g.f1]=1;has[key(c,d)]=1;}}
   // even out, sliding only along the surface; open edges stay put
   e=edges(F);vector<V>S(P.size(),{0,0,0}),N(P.size(),{0,0,0});vector<int>C(P.size(),0);vector<char>B(P.size(),0);for(auto&g:e){S[g.a]=S[g.a]+P[g.b];S[g.b]=S[g.b]+P[g.a];C[g.a]++;C[g.b]++;if(g.f1<0)B[g.a]=B[g.b]=1;}for(size_t t=0;t<F.size();t+=3){V m=cross(P[F[t+1]]-P[F[t]],P[F[t+2]]-P[F[t]]);for(int k=0;k<3;k++)N[F[t+k]]=N[F[t+k]]+m;}
   for(size_t i=0;i<P.size();i++)if(!B[i]&&C[i]){V d=S[i]*(1.f/C[i])-P[i],m=N[i]*(1/(len(N[i])+1e-12f));P[i]=P[i]+(d-m*dot(d,m))*.6f;}
  }
  f=fopen(v[3],"wb");nv=P.size();nf=F.size()/3;fwrite(&nv,4,1,f);fwrite(&nf,4,1,f);fwrite(P.data(),12,nv,f);fwrite(F.data(),12,nf,f);fclose(f);printf("even mesh %u verts %u tris\n",nv,nf);return 0;}
 u nb,nk;rd(f,&nb,4);rd(f,&nk,4);vector<V>R(nv),X(nv),O(nv),U(nv,{0,0,0}),T(nv*nk),B(nb*nk*2),bp(nb),bn(nb);vector<u>F(nf*3);vector<float>pin(nv);rd(f,R.data(),nv*12);rd(f,F.data(),nf*12);rd(f,pin.data(),nv*4);rd(f,T.data(),nv*nk*12);rd(f,B.data(),nb*nk*24);fclose(f);
 float secs=atof(v[4]),bend=atof(v[5]),ease=atof(v[6]);X.assign(T.begin(),T.begin()+nv);
 struct C{u a,b;float l,c;};vector<C>cs;auto e=edges(F);double L=0;for(auto&g:e){float l=len(R[g.a]-R[g.b]);L+=l;cs.push_back({g.a,g.b,l*ease,1e-10f});}L/=e.size();
 for(auto&g:e)if(g.f1>=0){u c=opp(F,g.f0,g.a,g.b),d=opp(F,g.f1,g.a,g.b);if(c!=d)cs.push_back({c,d,len(R[c]-R[d])*ease,bend});}
 // no point can hang further from the seam that holds it than the cloth between them is long
 vector<float>gd(nv,1e9f);vector<u>an(nv,0);bool any=false;for(u i=0;i<nv;i++)if(pin[i]>0){gd[i]=0;an[i]=i;any=true;}for(int it=0;it<600&&any;it++){bool ch=false;for(auto&g:e){float l=len(R[g.a]-R[g.b])*ease;if(gd[g.a]+l<gd[g.b]-1e-6f){gd[g.b]=gd[g.a]+l;an[g.b]=an[g.a];ch=true;}if(gd[g.b]+l<gd[g.a]-1e-6f){gd[g.a]=gd[g.b]+l;an[g.a]=an[g.b];ch=true;}}if(!ch)break;}
 mt19937 rg(7);shuffle(cs.begin(),cs.end(),rg);uniform_real_distribution<float>rn(-1,1);for(auto&x:X)x=x+V{rn(rg),rn(rg),rn(rg)}*.0006f;
 const int sub=30;const float dt=1/60.f/sub,thick=.0022f,apart=.0045f;int frames=(int)(secs*60);vector<int>nr(nv);vector<pair<u,u>>sc;
 for(int fr=0;fr<frames;fr++){
  float t=min(1.f,fr/(frames*.45f))*(nk-1);int a=min((int)t,(int)nk-2);if(a<0)a=0;float w=nk>1?t-a:0;int b=nk>1?a+1:a;for(u i=0;i<nb;i++){bp[i]=B[(a*nb+i)*2]*(1-w)+B[(b*nb+i)*2]*w;bn[i]=B[(a*nb+i)*2+1]*(1-w)+B[(b*nb+i)*2+1]*w;bn[i]=bn[i]*(1/(len(bn[i])+1e-9f));}
  Grid G;G.h=.03f;for(u i=0;i<nb;i++)G.put(bp[i],i);
  #pragma omp parallel for schedule(dynamic,512)
  for(int i=0;i<(int)nv;i++){float d=1e9;int q=-1;G.look(X[i],[&](u k){V r=X[i]-bp[k];float m=dot(r,r);if(m<d){d=m;q=k;}});nr[i]=q;}
  if(fr%2==0){sc.clear();Grid S;S.h=apart*1.4f;for(u i=0;i<nv;i++)S.put(X[i],i);for(u i=0;i<nv;i++)S.look(X[i],[&](u k){if(k>i&&len(R[i]-R[k])>apart*3.f&&len(X[i]-X[k])<apart*1.4f)sc.push_back({i,k});});}
  float damp=fr>frames*.75?.996f:.999f;
  for(int s=0;s<sub;s++){
   for(u i=0;i<nv;i++){O[i]=X[i];U[i]=U[i]*damp;U[i].y-=2.6f*dt;float m=len(U[i]);if(m>2.5f)U[i]=U[i]*(2.5f/m);X[i]=X[i]+U[i]*dt;}
   for(auto&c:cs){V d=X[c.a]-X[c.b];float l=len(d);if(l<1e-9f)continue;float al=c.c/(dt*dt)*30.f;/* per-vertex mass folded in */float k=(l-c.l)/(l*(2+al));V m=d*k;X[c.a]=X[c.a]-m;X[c.b]=X[c.b]+m;}
   if(any)for(u i=0;i<nv;i++)if(pin[i]<=0){V d=X[i]-X[an[i]];float l=len(d);if(l>gd[i])X[i]=X[an[i]]+d*(gd[i]/l);}
   for(auto&c:sc){V d=X[c.first]-X[c.second];float l=len(d);if(l<apart&&l>1e-7f){V m=d*((apart-l)/l*.25f);X[c.first]=X[c.first]+m;X[c.second]=X[c.second]-m;}}
   for(u i=0;i<nv;i++){if(nr[i]>=0){V m=bn[nr[i]];float d=dot(X[i]-bp[nr[i]],m);if(d<thick&&d>-.05f){X[i]=X[i]+m*(thick-d);V g=X[i]-O[i];g=g-m*dot(g,m);X[i]=X[i]-g*.35f;}}if(pin[i]>0){V g=T[a*nv+i]*(1-w)+T[b*nv+i]*w;X[i]=X[i]+(g-X[i])*pin[i];}U[i]=(X[i]-O[i])*(1/dt);}
  }}
 double st=0;for(auto&g:e)st+=len(X[g.a]-X[g.b]);printf("hung %u verts, mean edge %.2f mm, stretch %.3f\n",nv,L*1000,st/(L*e.size()*ease));
 f=fopen(v[3],"wb");fwrite(X.data(),12,nv,f);fclose(f);}
