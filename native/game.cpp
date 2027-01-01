extern "C" {
#include "runtime.h"
}
#include <cmath>
#include <vector>
#include <string>
#include <algorithm>
#include <cassert>
#include <cstring>
#include <cstdio>
#include <unistd.h>
using namespace std;
using C=uint32_t;
constexpr int W=1280,H=720;
constexpr float PI=3.14159265f,S=66,T=.65f,U=.7599342f;
constexpr C white=0xf9fcff,ink=0x102e45,mint=0x77f1cc,gold=0xffc465,sky=0xb6d5e8;
constexpr C colors[]={0xffb468,0xb6c4df,0xff7963,0x68f7ef};
const char* materials[]={"Fa","Kő","Fém","Kristály"};
struct V{
 float x=0,y=0,z=0;
 V operator+(V b) const{return {x+b.x,y+b.y,z+b.z};}
 V operator-(V b) const{return {x-b.x,y-b.y,z-b.z};}
 V operator*(float f) const{return {x*f,y*f,z*f};}
 float len()const{return sqrtf(x*x+y*y+z*z);}
 V unit()const{return *this*(1/max(.0001f,len()));}
};
V cross(V a,V b){return {a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
float dist(V a,V b){return (a-b).len();}
float sat(float v){return clamp(v,0.f,1.f);}
unsigned seed=420;
float rnd(){seed=1664525u*seed+1013904223u;return (seed>>8)/16777216.f;}
struct Goal{V pos;const char* name;const char* reward;int need[4];};
constexpr Goal goals[]={
 {{3,-2},"Szerszámműhely","Gyorsabb fejsze és csákány",{6,3}},
 {{-2.6,-2.8},"Erdei szállás","Futás +20%",{9,6}},
 {{8.6,1},"Folyami híd","Megnyílik a roncstelep",{15,9}},
 {{-4.9,2.1},"Fűrésztelep","12 másodpercenként +2 fa",{9,6,6}},
 {{3,-2},"Acélszerszámok","Ütésenként kétszeres erő",{12,12,12}},
 {{3.9,4.1},"Kőzúzó","10 másodpercenként +2 kő",{16,15,12}},
 {{19,-6.8},"Bányakapu","Megnyílik a kristálymező",{20,16,16}},
 {{-2.6,-2.8},"Expedíciós központ","Minden lelőhely +2 nyersanyag",{20,16,16,9}},
 {{-4.9,2.1},"Gépi fűrész","A fatermelés megduplázódik",{24,25,15,12}},
 {{3,-2},"Kristályszerszámok","Nagyobb hatótáv és sebzés",{30,24,25,15}},
 {{3.9,4.1},"Válogatószalag","A kőzúzó fémet is termel",{28,25,30,20}},
 {{19,-14},"Északi jeladó","Helyreáll a rádiókapcsolat",{40,40,40,25}}
};
constexpr int N=sizeof(goals)/sizeof(Goal);
struct Node{V p;int kind;float size,yaw;int damage=0;float timer=0,shake=0;};
struct Pop{V p,v;float life;C col;string label;};
struct Game{V p;int stage=0,stock[4]={};float lumber=0,stone=0;} g;
vector<Node> nodes;
vector<Pop> pops;
V stick,origin;
int64_t finger;
int menu=0,target=-1;
bool dragging=false,quit=false,full=false,ioerr=false,moving=false,muted=false;
float timeNow=0,walk=0,angle=-.35f,swing=0,notice=0,autosave=0;
string msg,path;
Ptr window,ctx,surf;
C pixels[H*W],audioDevice;
float depth[H*W];
void sound(int type){
 if(!audioDevice||muted)return;
 int16_t samples[8400];int n=type==4?8400:3600;
 float f=type==0?130:type==1?370:type==2?790:type==3?1230:230;
 unsigned r=385;
 for(int i=0;i<n;i++){
  float t=i/24000.f,a=1.f-i/float(n);r=r*1103515245u+12345;
  samples[i]=a*a*(3600*sinf(2*PI*t*f*(1+(type==4?2.f:-1.3f)*t))+(int(r>>16)-32768)*.22f*a*a);
 }
 SDL_QueueAudio(audioDevice,samples,n*2);
}
void tell(string s){msg=s;notice=2.7;}
bool land(V p,int stage){
 if(p.x < -12||p.x>28||p.y>11||p.y< -19)return false;
 if(p.x>9&&p.x<13)return stage>=3&&fabsf(p.y-1)<1.07;
 if(p.x<=9)return p.y>=-11;
 if(stage<3)return false;
 return p.y>=-7.5||(stage>=7&&(p.y< -9.5||fabsf(p.x-19)<1.25));
}
void world(){
 seed=672;nodes.clear();
 auto add=[](float x,float y,int k,float s){nodes.push_back({{x,y},k,s,(rnd()-.5f)*1.5f});};
 add(-2.87,1.79,0,.91);add(2,1.85,1,1);add(5.8,-1,0,1.16);
 add(-6.3,-1.7,0,1.19);add(-7.3,-2.5,0,.81);add(-5.5,-4.5,1,1.2);
 add(-1.5,4.45,0,.79);add(5.9,4.15,0,.95);add(6.7,3.8,0,.66);
 add(7.5,-3,1,1.2);add(-7,3.4,1,1.1);add(1,-5.7,0,.9);add(0,-6,0,1.11);
 for(int i=0;i<1300;i++){
  V p={rnd()*39-11.7f,rnd()*29-18.5f};
  if(!land(p,12)||!land({p.x+.85f,p.y},12)||!land({p.x-.85f,p.y},12)||
    (p.x>8&&p.x<14)||fabsf(p.y-1)<1.3||(p.x>13&&fabsf(p.y+8.5f)<1.85)||
    (fabsf(p.x)<5.4&&fabsf(p.y)<5.4)||fabsf(p.x-19)<1.15)continue;
  bool ok=true;
  for(auto b:goals)if(dist(p,b.pos)<2.7)ok=false;
  for(auto &b:nodes)if(dist(p,b.p)<1.97)ok=false;
  if(ok){
   float size=.77f+.42f*rnd();
   int kind=p.x<9?(rnd()<.63?0:1):p.y> -8?(rnd()<.66?2:int(rnd()*2)):3;
   add(p.x,p.y,kind,size);
  }
 }
}
void save(){
 if(path.empty())return;
 string tmp=path+".new";FILE* f=fopen(tmp.c_str(),"w");
 if(!f){ioerr=true;return;}
 fprintf(f,"HF3 %f %f %d %d %d %d %d %f %f %zu\n",g.p.x,g.p.y,g.stage,g.stock[0],g.stock[1],g.stock[2],g.stock[3],g.lumber,g.stone,nodes.size());
 for(auto &n:nodes)fprintf(f,"%d %.4f\n",n.damage,n.timer);
 int err=ferror(f);ioerr=fclose(f)||err||rename(tmp.c_str(),path.c_str());
}
bool load(){
 FILE* f=fopen(path.c_str(),"r");if(!f)return false;
 Game a;size_t count;auto tmp=nodes;
 bool ok=fscanf(f,"HF3 %f %f %d %d %d %d %d %f %f %zu",&a.p.x,&a.p.y,&a.stage,&a.stock[0],&a.stock[1],&a.stock[2],&a.stock[3],&a.lumber,&a.stone,&count)==10&&count==tmp.size()&&a.stage>=0&&a.stage<=N&&land(a.p,a.stage)&&a.lumber>=0&&a.lumber<=12&&a.stone>=0&&a.stone<=10;
 for(int k:a.stock)if(k<0||k>999999)ok=false;
 for(auto &n:tmp)if(fscanf(f,"%d %f",&n.damage,&n.timer)!=2||n.damage<0||n.damage>6||!(n.timer>=0&&n.timer<=60))ok=false;
 fclose(f);
 if(ok){nodes=tmp;g=a;}else tell("Hibás mentés");
 return ok;
}
int missing(){
 if(g.stage<N)for(int i=0;i<4;i++)if(g.stock[i]<goals[g.stage].need[i])return i;
 return -1;
}
bool closeToSite(){return g.stage<N&&dist(g.p,goals[g.stage].pos)<2.8;}
void burst(V p,C c,string text){
 pops.push_back({p+V{0,0,1.1},{0,0,1.6},1.2f,c,text});
 for(int j=0;j<12;j++)pops.push_back({p+V{0,0,.65},{rnd()*4-2,rnd()*4-2,1+3*rnd()},.55f,c,""});
}
void build(){
 if(!closeToSite()||missing()>=0)return;
 auto &b=goals[g.stage++];
 for(int i=0;i<4;i++)g.stock[i]-=b.need[i];
 burst(b.pos,gold,"KÉSZ");tell(b.reward);sound(4);save();
}
void give(int i,int n){g.stock[i]=min(999999,g.stock[i]+n);}
int hp(int k){return k+3;}
float period(){return g.stage>=10?.21f:g.stage?.32f:.48f;}
void step(float dt,V v){
 if(menu)return;
 timeNow+=dt;notice-=dt;autosave+=dt;
 if(autosave>=5){save();autosave=0;}
 if(g.stage>=4&&(g.lumber+=dt)>=12){give(0,g.stage>=9?4:2);g.lumber-=12;}
 if(g.stage>=6&&(g.stone+=dt)>=10){give(1,2);if(g.stage>=11)give(2,2);g.stone-=10;}
 for(auto &p:pops){p.life-=dt;p.p=p.p+p.v*dt;if(p.label.empty())p.v.z-=12*dt;}
 pops.erase(remove_if(pops.begin(),pops.end(),[](auto&p){return p.life<=0;}),pops.end());
 if(v.len()>1)v=v.unit();
 moving=v.len()>.09;
 if(moving){
  walk+=dt*13;angle=atan2f(-v.x,v.y);
  V a=v*(dt*(g.stage>=2?5.4f:4.5f));
  auto move=[](V p){
   if(!land(p,g.stage))return;
   for(int i:{0,1,3,5,11})if((i==1||i<g.stage)&&dist(p,goals[i].pos)<(i==1?1.52:1.04)&&dist(p,goals[i].pos)<dist(g.p,goals[i].pos))return;
   for(auto &n:nodes)if(n.timer==0&&dist(p,n.p)<.58&&dist(p,n.p)<dist(g.p,n.p))return;
   g.p=p;
  };
  move(g.p+V{a.x,0});move(g.p+V{0,a.y});
 }
 float reach=g.stage>=10?2.36:1.72;
 int near=-1;
 for(size_t i=0;i<nodes.size();i++){
  Node &n=nodes[i];n.shake=max(0.f,n.shake-dt);
  if(n.timer>0){n.timer=max(0.f,n.timer-dt);if(n.timer>0)continue;}
  float d=dist(g.p,n.p);
  if(d<reach){near=i;reach=d;}
 }
 if(target!=near){swing=0;target=near;}
 if(near>=0){
  Node &n=nodes[near];angle=atan2f(g.p.x-n.p.x,n.p.y-g.p.y);
  swing+=dt;
  if(swing>=period()){
   swing-=period();n.damage+=g.stage>=10?3:g.stage>=5?2:1;
   n.shake=.16;sound(n.kind);
   if(n.damage>=hp(n.kind)){
    int amount=3+(g.stage>=8?2:0);give(n.kind,amount);
    burst(n.p,colors[n.kind],"+"+to_string(amount)+" "+materials[n.kind]);
    n.damage=0;n.timer=32+4*n.kind;target=-1;swing=0;
   }else for(int i=0;i<5;i++)pops.push_back({n.p+V{0,0,.7},{rnd()*3-1.5f,rnd()*3-1.5f,2+rnd()},.45f,colors[n.kind],""});
  }
 }
}
// Orthographic camera. Screen depth grows toward the player.
V project(V a){return {640+(a.x-g.p.x)*S,404+((a.y-g.p.y)*T-a.z*U)*S,a.y*U+a.z*T};}
C shade(C c,float f){
 auto mul=[f](int a){return min(255,int((a&255)*f));};
 return (mul(c>>16)<<16)|(mul(c>>8)<<8)|mul(c);
}
void tri(V a,V b,V c,C color){
 V u=b-a,v=c-a;
 float area=u.x*v.y-v.x*u.y;
 if(fabsf(area)<.001f)return;
 int x1=max(0,int(floorf(min({a.x,b.x,c.x})))),x2=min(W-1,int(max({a.x,b.x,c.x})));
 int y1=max(0,int(floorf(min({a.y,b.y,c.y})))),y2=min(H-1,int(max({a.y,b.y,c.y})));
 float sign=area>0?1:-1;
 for(int y=y1;y<=y2;y++){
  float i=((x1-a.x)*v.y-(y-a.y)*v.x)*sign,j=((y-a.y)*u.x-(x1-a.x)*u.y)*sign;
  for(int x=x1;x<=x2;x++,i+=v.y*sign,j-=u.y*sign){
   if(i<-.001||j<-.001||i+j>fabsf(area)+.001)continue;
   float z=a.z+(i*u.z+j*v.z)/fabsf(area);int k=y*W+x;
   if(z>=depth[k]){depth[k]=z;pixels[k]=0xff000000|color;}
  }
 }
}
struct Mesh{
 V pos;float cs,sn,scale;
 Mesh(V p,float rot=0,float s=1):pos(p),cs(cosf(rot)),sn(sinf(rot)),scale(s){}
 V turn(V a){return {cs*a.x-sn*a.y,cs*a.y+sn*a.x,a.z};}
 V point(V a){return pos+turn(a)*scale;}
 void face(V a,V b,V c,V d,C col){
  V n=turn(cross(b-a,c-a)).unit();
  if(n.y*U+n.z*T<-.001)return;
  float light=.76f+.3f*n.z-.21f*n.x+.095f*n.y;
  C lc=shade(col,light);
  a=project(point(a));b=project(point(b));c=project(point(c));d=project(point(d));
  tri(a,b,c,lc);tri(a,c,d,lc);
 }
 void box(float x,float y,float z,float w,float l,float h,C col,float tilt=0,float pitch=0){
  V p[8];float ct=cosf(tilt),st=sinf(tilt),cp=cosf(pitch),sp=sinf(pitch);
  for(int i=0;i<8;i++){
   float a=(i&1?.5f:-.5f)*w,b=(i&2?.5f:-.5f)*l,c=(i&4?.5f:-.5f)*h,q=sp*b+cp*c;
   p[i]={x+ct*a-st*q,y+cp*b-sp*c,z+st*a+ct*q};
  }
  auto f=[&](int a,int b,int c,int d){face(p[a],p[b],p[c],p[d],col);};
  f(4,5,7,6);f(0,2,3,1);f(3,2,6,7);f(0,1,5,4);f(1,3,7,5);f(2,0,4,6);
 }
 void cone(float x,float y,float z,float r,float R,float h,C col,int count=8,float stretch=1){
  V top={x,y,z+h};
  auto side=[&](float a){return V{cosf(a),sinf(a)*stretch,0};};
  V a=side(0);
  for(int i=1;i<=count;i++){
   V b=side(2*PI*i/count);
   face(V{x,y,z}+a*r,V{x,y,z}+b*r,top+b*R,top+a*R,col);
   if(R>0)face(top,top+a*R,top+b*R,top,col);
   a=b;
  }
 }
};
constexpr C snow=0xe6f6ff,wood=0xb76036,trim=0x663747,steel=0x345577,amber=0xffac37;
void pine(Mesh m){
 m.cone(0,0,0,.2,.13,1.3,wood,7);
 for(int j=0;j<3;j++){
  float z=.48f+j*.67f,r=.95f-j*.173f;
  m.cone(0,0,z,r,.07,1.32,j==0?0x125163:j==1?0x147071:0x1b8682,9);
  m.cone(-.04,0,z+.19,r*.914,.02,1.27,j==2?snow:0xccedff,9);
 }
}
void rock(Mesh m,bool gem){
 m.cone(0,0,0,.79,.55,.44,0x59688b,7,.82);
 if(gem){
  for(int j=-1;j<=1;j++){
   float h=j?.98:1.55;
   m.cone(j*.35,j*.22,.2,.29,.26,h-.2,j?0x28bfc7:0x53f1ee,5);
   m.cone(j*.35,j*.22,h,.26,0,.36,0xa0fffa,5);
  }
 }else{
  m.cone(-.14,-.12,.33,.57,.34,.58,0x8497b3,6);
  m.cone(-.18,-.13,.8,.42,.3,.17,snow,6);
  m.cone(.33,.31,0,.36,.25,.49,0x9cadc9,5);
  m.cone(-.5,.32,0,.28,.16,.29,0x495e7f,6);
 }
}
void crate(Mesh m){
 m.box(0,0,.46,1.37,1,.92,0xd95138);
 for(float x:{-.51f,.51f}){
  m.box(x,0,.49,.14,1.06,1,steel);
  m.box(x,.54,.48,.1,.02,.16,amber);
 }
 m.box(0,0,.73,1.4,1.08,.1,trim);
 m.box(0,.55,.61,.22,.07,.29,amber);m.box(-.16,-.06,1,.95,.81,.11,snow);
}
void cabin(Mesh m,int tier,C color){
 m.box(0,0,.16,3.55,2.85,.32,steel);
 for(int i=0;i<8;i++)m.box(0,0,.44+.21*i,3.22,2.52,.213,i%2?color:shade(color,.92));
 for(float x:{-1.54f,1.54f})for(float y:{-1.24f,1.24f})m.box(x,y,1.16,.19,.19,1.84,trim);
 for(float y:{-1.25f,1.25f}){
  V a={-1.62f,y,1.95},b={1.62f,y,1.95},c={0,y,3.18};
  if(y>0)swap(a,b);
  m.face(a,b,c,c,color);
 }
 for(int i:{-1,1}){
  m.box(.97*i,0,2.48,2.45,3.1,.24,0x294863,-.6*i);
  m.box(.97*i,0,2.65,2.45,3.18,.19,snow,-.6*i);
  m.box(.97*i,1.56,2.47,2.45,.09,.16,0xd45532,-.6*i);
 }
 m.box(0,0,3.36,.23,3.22,.14,snow);
 m.box(0,1.29,1,.82,.16,1.64,trim);
 m.box(0,1.39,.97,.66,.08,1.52,0x286077);
 m.box(0,1.44,1.32,.43,.04,.48,0xffd469);
 m.box(.22,1.46,.82,.1,.08,.08,gold);
 for(float x:{-1.f,1.f}){
  m.box(x,1.29,1.21,.77,.1,.86,trim);
  m.box(x,1.36,1.21,.61,.06,.71,0xffe691);
  m.box(x,1.41,1.21,.05,.05,.72,wood);m.box(x,1.41,1.21,.62,.05,.05,wood);
  m.box(x,1.42,.82,.84,.25,.09,snow);
 }
 m.box(0,1.58,.16,1.23,.73,.32,wood);
 m.box(0,2,.07,1.45,.3,.14,wood);
 m.box(-1.04,-.55,2.97,.45,.43,1.34,trim);
 m.box(-1.04,-.55,3.66,.58,.55,.16,steel);
 if(tier){
  m.box(0,1.77,2.03,2,1.15,.18,0x288881,0,-.17);
  for(float x:{-.86f,.86f})m.box(x,2.15,1,.12,.12,2,wood);
 }
 if(tier>1){
  m.cone(.63,0,2.68,.065,.045,2.2,steel);
  m.box(1.05,0,4.52,.83,.08,.53,0xff6234);
  m.box(.9,.05,4.52,.13,.04,.5,white);
 }
}
void plant(int id){
 V pos=goals[id].pos;Mesh m(pos,id==1?.34f:-.28f);
 if(id==1){cabin(m,(g.stage>=2)+(g.stage>=8),0xc97142);return;}
 if(id==2){
  if(g.stage<3)return;
  Mesh b({11,1});
  for(int j=-7;j<=7;j++)b.box(.32*j,0,.01,.3,2.52,.15,j%2?0xa66642:0xc58751);
  for(float y:{-1.19f,1.19f}){
   b.box(0,y,.65,4.88,.1,.13,trim);
   for(int j=-2;j<=2;j++){b.box(j*1.14,y,.42,.19,.2,.84,wood);b.box(j*1.14,y,.89,.23,.25,.13,snow);}
  }return;
 }
 if(id==6)return;
 if(g.stage<=id){
  m.box(0,0,.05,2.4,1.72,.1,0x829ebb);
  for(float x:{-1.12f,1.12f})for(float y:{-.78f,.78f}){
   m.box(x,y,.27,.11,.11,.54,wood);m.box(x,y,.54,.15,.15,.11,gold);
  }
  for(int i=0;i<3;i++)m.box(-.2,.03,.17+.14*i,1.4,.47,.12,0xd6914f);
  return;
 }
 if(id==0){cabin(Mesh(pos,-.32,.77),g.stage>=10?2:g.stage>=5?1:0,0x257780);return;}
 if(id==11){
  m.cone(0,0,0,1.35,.86,.54,steel);m.cone(0,0,.54,.72,.24,4.7,0xf55c35);
  for(int j=1;j<=4;j++)m.cone(0,0,j,.88f-.1f*j,.85f-.1f*j,.27,snow);
  m.cone(0,0,5.25,.44,.44,.54,mint);m.cone(0,0,5.79,.61,.03,.39,steel);return;
 }
 bool saw=id==3,advanced=g.stage>=(saw?9:11);
 m.box(0,0,.41,2.27,1.67,.82,steel);
 m.box(0,0,.8,2.44,1.86,.19,amber);
 for(int i:{-1,1}){
  m.box(i*1.03,-.74,1.41,.17,.18,2.7,trim);
  m.box(i*.62,-.13,2.63,1.49,2,.18,0x238481,i*-.34);
  m.box(i*.62,-.13,2.76,1.49,2,.11,snow,i*-.34);
 }
 for(int j=0;j<8;j++)m.box(0,.1,1.35,1.1,.13,.26,0xb5d0dc,j*PI/8+timeNow*2);
 m.box(0,.22,1.35,.28,.13,.28,0xff6332);
 if(saw)for(int j=0;j<3;j++)m.box(-.75+j*.76,.51,1.06,.56,.52,.33,wood);
 else m.cone(.66,.38,.9,.39,.2,.45,0x627590,6);
 if(advanced){m.box(.7,-.55,2.66,.35,.4,1.76,steel);m.box(.7,-.55,3.55,.4,.45,.16,mint);}
}
void hero(){
 float gait=moving?sinf(walk):0;
 Mesh m(g.p+V{0,0,.06f*fabsf(gait)},angle);
 for(int s:{-1,1}){
  m.box(.16*s,.14*gait*s,.36,.265,.33,.47,0x214260,0,gait*s*.35);
  m.box(.16*s,.055+.2*gait*s,.13,.3,.47,.23,0x233349);
 }
 m.cone(0,0,.47,.39,.34,.64,0xfc6325,9,.84);
 m.cone(0,0,.57,.4,.39,.08,0xffc753,9,.84);
 m.box(0,-.34,.83,.57,.34,.65,0x166675);m.box(0,-.52,.77,.44,.09,.33,0x39b6aa);
 m.box(0,-.59,.78,.28,.05,.075,white);m.box(0,-.59,.78,.07,.05,.25,white);
 m.cone(0,0,1.09,.39,.42,.15,0xffc23f);
 m.cone(0,0,1.19,.385,.43,.38,0x28374e,10);
 m.cone(0,0,1.52,.452,.4,.22,0xff6227,10);
 m.cone(0,0,1.74,.4,.2,.16,0xff7928,10);
 m.cone(0,0,1.9,.13,.08,.13,gold);
 m.box(0,.37,1.48,.68,.22,.32,0x172b46);
 m.box(0,.49,1.49,.57,.04,.205,0x46dce9);
 m.box(-.14,.52,1.51,.19,.02,.06,0xd1ffff);
 m.box(.38,-gait*.16,.84,.22,.32,.49,0xff721d,0,gait*.5);
 m.box(.38,-gait*.2,.61,.24,.31,.23,ink);
 float a=target<0?.45f:1.25f-1.74f*powf(swing/period(),2);
 m.box(-.39,.22,.92,.235,.52,.26,0xff8222,0,a*.6);
 m.box(-.39,.46,.91+.2*sinf(a),.24,.25,.26,ink);
 float y=.46+.87*cosf(a),z=.91+1.07*sinf(a);
 m.box(-.39,.46+.32*cosf(a),.91+.52*sinf(a),.1,1.19,.1,wood,0,a);
 m.box(-.39,y,z,.17,.24,.64,g.stage>=10?mint:steel,0,a);
 m.box(-.39,y+.27*sinf(a),z-.27*cosf(a),.21,.42,.14,g.stage>=5?gold:snow,0,a);
}
void color(C a,float alpha=1){cairo_set_source_rgba(ctx,(a>>16)/255.,((a>>8)&255)/255.,(a&255)/255.,alpha);}
void panel(float x,float y,float w,float h,float r,C c,float a=1){
 color(c,a);cairo_new_path(ctx);
 cairo_arc(ctx,x+w-r,y+r,r,-PI/2,0);cairo_arc(ctx,x+w-r,y+h-r,r,0,PI/2);
 cairo_arc(ctx,x+r,y+h-r,r,PI/2,PI);cairo_arc(ctx,x+r,y+r,r,PI,1.5*PI);
 cairo_close_path(ctx);cairo_fill(ctx);
}
void txt(float x,float y,int size,string s,C c=white,bool center=false){
 cairo_set_font_size(ctx,size);TextSize e;
 if(center){cairo_text_extents(ctx,s.c_str(),&e);x-=e.dx*.5;}
 color(c);cairo_move_to(ctx,x,y);cairo_show_text(ctx,s.c_str());cairo_new_path(ctx);
}
void ellipse(float x,float y,float w,float h,C c,float alpha=1,bool outline=false){
 cairo_save(ctx);cairo_translate(ctx,x,y);cairo_scale(ctx,w,h);
 cairo_arc(ctx,0,0,1,0,2*PI);cairo_restore(ctx);color(c,alpha);
 if(outline){cairo_set_line_width(ctx,3);cairo_stroke(ctx);}else cairo_fill(ctx);
}
void disc(V a,float r,C c,float alpha=1,bool outline=false){
 V b=project(a);ellipse(b.x,b.y,r*S,r*S*T,c,alpha,outline);
}
void stripe(V a,V b,float w,C c,float alpha=1){
 a=project(a);b=project(b);color(c,alpha);cairo_set_line_width(ctx,w);
 cairo_move_to(ctx,a.x,a.y);cairo_line_to(ctx,b.x,b.y);cairo_stroke(ctx);
}
bool seen(V p){V a=project(p);return a.x> -230&&a.x<W+230&&a.y> -180&&a.y<H+410;}
void terrain(){
 color(0xdceff9);cairo_paint(ctx);
 seed=12;
 int left=floorf(g.p.x)-12,top=floorf(g.p.y)-12;
 for(int y=top;y<top+25;y++)for(int x=left;x<left+25;x++){
  seed=unsigned(x)*273867u+unsigned(y)*1673451u;
  V p={x+rnd(),y+rnd()};
  if(!seen(p))continue;
  disc(p,.18f+.85f*rnd(),rnd()>.5?0xffffff:0x9bc7e6,.16);
  if(rnd()<.42)disc(p,.045,0x71a1cb,.26);
 }
 for(int j=0;j<2;j++){
  float width=j?75:97;
  C c=j?0xc7dfea:0xd3e7f2;
  for(V p:{V{-3,-2.5},V{3,-2},V{-5,2},V{4,4},V{8.8,1}})stripe({0,.42},p,width,c);
  stripe({13,1},{19,1},width,c);stripe({19,1},{19,-14},width,c);
 }
 for(int i=-16;i<20;i++){
  V a={float(i),1};
  if(i>=0&&i<19)for(float y:{-.43f,.43f})stripe(a+V{0,y},a+V{.67f,y},4,0x95bace,.37);
 }
 for(float x:{9.f,13.f}){
  stripe({x,-40},{x,30},25,0xffffff);stripe({x,-40},{x,30},10,0x8db3d3);
 }
 stripe({11,-40},{11,40},4*S,0x3599b1);stripe({11,-40},{11,40},3.6*S,0x50c5d4);
 seed=68;
 for(int i=0;i<200;i++){
  V a={9.1f+rnd()*3.4f,rnd()*44-23};
  stripe(a,a+V{rnd()*.47f,0},2+4*rnd(),white,.51);
 }
 for(auto &n:nodes)if(!n.timer&&seen(n.p)){
  V a=n.p;
  stripe(a,a+V{.76f,-.41f}*n.size,n.size*56,0x6391bc,.27);
  disc(a,.86*n.size,0x4c79a9,.19);disc(a,.55*n.size,0x4c79a9,.25);
 }
 for(int i:{0,1,3,5,11})if(g.stage>i||i==1)disc(goals[i].pos,1.93,0x5779a2,.23);
 disc(g.p,.48,0x245085,.32);disc(g.p,.34,ink,.19);
 if(g.stage<N){
  V p=goals[g.stage].pos;
  disc(p,1.83,missing()<0?0x00c5a5:0xff9a22,.22);
  for(int j=0;j<12;j++){
   float a=timeNow*.39f+j*PI/6;
   stripe(p+V{cosf(a),sinf(a)}*1.83f,p+V{cosf(a+.32f),sinf(a+.32f)}*1.83f,5,missing()<0?0x00ab8e:0xf28d13);
  }
 }
 if(target>=0)disc(nodes[target].p,1.02,0xff9239,1,true);
}
void scene(){
 terrain();cairo_surface_flush(surf);fill(depth,depth+W*H,-1e5f);
 for(int j=-13;j<=13;j++)for(V p:{V{-13.1f,j*1.f},V{29.1f,j*1.f},V{j*1.f,12.25},V{j*1.f+26,12.25},V{j*1.f,-12.1f},V{j*1.f+24,-20.1f},V{j*1.f+24,-8.6f},V{11.95f,j-8.f},V{29.1f,j-8.f}}){
  if(!seen(p)||(p.y==-12.1f&&p.x>9&&p.x<11.9f)||(p.y==-8.6f&&(p.x<13||(g.stage>=7&&fabsf(p.x-19)<1.9)))||(p.x==11.95f&&p.y> -8))continue;
  float s=1.5f+.41f*sinf(p.x*7+p.y*2);if(p.y>11)s=.79;
  rock(Mesh(p,p.x+p.y,s),false);
 }
 for(int i:{0,1,2,3,5,6,11})if(seen(goals[i].pos))plant(i);
 for(auto &n:nodes)if(seen(n.p)){
  Mesh m(n.p+V{n.shake*.47f*sinf(n.shake*61),0},n.yaw,n.size);
  if(n.timer){if(!n.kind)m.cone(0,0,0,.24,.21,.23,wood);else m.cone(0,0,0,.31,.14,.12,steel);continue;}
  if(n.kind==0)pine(m);
  else if(n.kind==2)crate(m);
  else rock(m,n.kind==3);
 }
 for(int j:{-1,1}){
  Mesh b({j*1.57f,-.61f});
  b.cone(0,0,0,.12,.065,1.39,steel);b.cone(0,0,1.34,.19,.19,.39,0xffc333);
  b.cone(0,0,1.73,.27,.05,.22,steel);
 }
 for(auto &p:pops)if(p.label.empty())Mesh(p.p,timeNow*5).box(0,0,0,.13,.09,.13,p.col,.7);
 // Cut through foreground occluders only inside the avatar silhouette.
 for(int y=285;y<430;y++)for(int x=561;x<719;x++)depth[y*W+x]=-1e5f;
 hero();cairo_surface_mark_dirty(surf);
 for(int j:{-1,1}){
  V b=project({j*1.57f,-.61f,1.55});
  for(int i=1;i<=5;i++)ellipse(b.x,b.y,i*8,i*8,gold,.085);
 }
 V chimney=Mesh(goals[1].pos,.34).point({-1.04,-.55,3.8});
 for(int j=0;j<7;j++){
  float f=fmodf(timeNow*.41f+j/7.f,1);
  V a=project(chimney+V{f*f+.13f*sinf(9*f),0,f*2.35f});
  ellipse(a.x,a.y,9+16*f,8+14*f,white,.7f*(1-f));
 }
 seed=52;
 for(int i=0;i<95;i++){
  float speed=15+28*rnd(),a=fmodf(rnd()*1400+timeNow*speed*.47f-g.p.x*28+1800,1400)-35;
  float b=fmodf(rnd()*810+timeNow*speed-g.p.y*16+900,810)-40;
  ellipse(a,b,speed*.053,speed*.059,white,.9);
 }
}
struct Guide{V dest;int k;};
Guide guide(){
 if(g.stage>=N)return {g.p,-1};
 int k=missing();V dest=goals[g.stage].pos;
 if(k>=0){
  float best=1e6;
  for(auto &n:nodes)if(n.kind==k&&land(n.p,g.stage)){
   float score=dist(g.p,n.p)+3*n.timer;
   if(score<best){best=score;dest=n.p;}
  }
 }
 if(g.p.x>12&&((g.p.y<-7.5)!=(dest.x>12&&dest.y<-7.5))){
  if(fabsf(g.p.x-19)>1.1)dest={19,g.p.y<-7.5f?-10.2f:-6.9f};
  else dest={19,g.p.y<-7.5f?-6.5f:-10.5f};
  k=-2;
 }else if((g.p.x<=9&&dest.x>12)||(g.p.x>=13&&dest.x<10)||(g.p.x>9&&g.p.x<13)){
  bool east=dest.x>11;
  dest={fabsf(g.p.y-1)>1?(east?8.5f:13.5f):(east?13.5f:8.5f),1};
  k=-3;
 }
 return {dest,k};
}
void button(float x,float y,float w,string s,C col){
 panel(x,y+4,w,54,15,0x081d2b,.58);panel(x,y,w,54,15,col);txt(x+w/2,y+35,20,s,ink,true);
}
void showMap(){
 panel(0,0,W,H,0,ink,.68);
 panel(176,23,928,674,28,ink);
 txt(211,72,29,"Fenyőrév",white);txt(446,71,17,"TÉRKÉP      /      M vagy érintés a bezáráshoz",sky);
 txt(1042,75,31,"×");
 auto mapPos=[](V a){return V{523+a.x*16,417+a.y*16};};
 panel(212,99,856,523,18,0x296783);
 panel(325,231,347,370,15,0xc3deed);
 panel(724,292,257,309,15,g.stage>=3?0xc3deed:0x52819a);
 panel(724,105,257,167,15,g.stage>=7?0xc3deed:0x52819a);
 if(g.stage>=3)panel(658,416,79,34,4,0xb67549);
 if(g.stage>=7)panel(807,255,40,52,5,0xc3deed);
 for(auto &n:nodes)if(!n.timer&&land(n.p,g.stage)){
  V a=mapPos(n.p);ellipse(a.x,a.y,6,6,ink);ellipse(a.x,a.y,4,4,colors[n.kind]);
 }
 for(int id:{0,1,3,5,11}){if(id==11&&g.stage<7)continue;
  V a=mapPos(goals[id].pos);panel(a.x-9,a.y-9,18,18,4,ink);panel(a.x-6,a.y-6,12,12,2,(g.stage>id||id==1)?0x22b3a0:sky);
 }
 if(g.stage<N){
  V a=mapPos(goals[g.stage].pos);ellipse(a.x,a.y,16,16,0xef701e,1,true);
 }
 V a=mapPos(g.p);ellipse(a.x,a.y,10,10,ink);ellipse(a.x,a.y,7,7,white);
 txt(480,210,18,"FENYŐRÉV",white,true);
 if(g.stage<3)txt(852,450,17,"Roncstelep   •   3. szint",white,true);
 if(g.stage<7)txt(852,191,16,"Kristálymező   •   7. szint",white,true);
 int x=224;
 for(int i=0;i<6;i++){
  ellipse(x,657,7,7,i<4?colors[i]:i==4?white:0xef701e);
  txt(x+15,663,17,i<4?materials[i]:i==4?"Te":"Építés");x+=143;
 }
}

void hud(){
 for(auto &p:pops)if(!p.label.empty()){
  V a=project(p.p);panel(a.x-75,a.y-25,150,34,14,ink,.95);txt(a.x,a.y,20,p.label,p.col,true);
 }
 if(target>=0){
  Node& n=nodes[target];V p=project(n.p);
  float y=p.y+48,f=(n.damage+swing/period())/hp(n.kind);
  panel(p.x-51,y,102,13,6,ink);panel(p.x-48,y+3,max(7.f,96*f),7,3,gold);
 }
 panel(22,20,387,123,20,ink,.96);
 txt(44,49,15,g.stage<N?"BÁZISFEJLESZTÉS    "+to_string(g.stage+1)+" / 12":"FENYŐRÉV     •     12 / 12",mint);
 if(g.stage<N){
  auto &b=goals[g.stage];txt(43,83,25,b.name);
  float x=43;
  for(int i=0;i<4;i++)if(b.need[i]){
   int q=b.need[i];ellipse(x+6,113,6,6,colors[i]);
   txt(x+18,119,16,to_string(min(q,g.stock[i]))+"/"+to_string(q),g.stock[i]>=q?mint:white);
   x+=89;
  }
  auto [dest,k]=guide();
  if((dist(g.p,dest)>1.72||k<=-2)&&!(missing()<0&&closeToSite())){
   V d=project(dest)-project(g.p);d.z=0;V a=V{640,404}+d.unit()*clamp(d.len(),79.f,143.f);
   float y=a.y+8*sinf(timeNow*3);
   cairo_save(ctx);cairo_translate(ctx,a.x,y);cairo_rotate(ctx,atan2f(d.y,d.x));
   color(ink);cairo_move_to(ctx,21,0);cairo_line_to(ctx,-11,-16);cairo_line_to(ctx,-5,0);cairo_line_to(ctx,-11,16);cairo_close_path(ctx);
   cairo_fill(ctx);color(gold);cairo_move_to(ctx,15,0);cairo_line_to(ctx,-5,-10);cairo_line_to(ctx,0,0);cairo_line_to(ctx,-5,10);cairo_close_path(ctx);cairo_fill(ctx);cairo_restore(ctx);
   if(d.len()>255||k<=-2){
    string l=k>=0?materials[k]:k==-2?"Átjáró":k==-3?"Híd":"Építés";
    panel(a.x-44,y+22,88,27,12,ink,.92);txt(a.x,y+41,15,l,white,true);
   }
  }
  if(missing()<0&&closeToSite())button(484,620,312,"Építés    [ E ]",mint);
  else if(!g.stage&&timeNow<18){
   panel(357,641,566,52,18,ink,.93);
   txt(640,674,18,"WASD vagy húzás   •   Lépj közel a kitermeléshez!",white,true);
  }else{
   panel(403,651,474,44,16,ink,.9);
   txt(640,679,17,missing()<0?"Menj a jelölt építési helyhez!":string("Jutalom   •   ")+b.reward,white,true);
  }
 }else{txt(43,83,25,"A jeladó működik!");txt(43,118,17,"Szabad felfedezés",gold);}
 panel(671,20,507,63,18,ink,.96);
 for(int j=0;j<4;j++){
  int x=688+125*j;C c=colors[j];txt(x+33,44,14,materials[j],sky);txt(x+33,69,21,to_string(g.stock[j]));
  if(!j){panel(x,43,26,17,7,0xc17a45);ellipse(x+6,51,7,9,c);ellipse(x+6,51,4,5,wood,true,true);}
  if(j==1){ellipse(x+12,51,13,10,c);ellipse(x+16,47,7,7,white,.65);}
  if(j==2){panel(x,40,25,22,4,c);panel(x+9,40,6,22,2,trim);}
  if(j==3){cairo_save(ctx);cairo_translate(ctx,x+13,51);cairo_rotate(ctx,.785);panel(-10,-10,20,20,3,c);cairo_restore(ctx);}
 }
 panel(1194,20,64,63,18,ink,.96);for(int x:{1215,1230})panel(x,39,8,26,3,white);
 if(notice>0||ioerr){panel(399,158,482,46,16,ink,.96);txt(640,188,19,ioerr?"A mentés sikertelen":msg,gold,true);}
 if(dragging||timeNow<12){
  V a=dragging?origin:V{124,578};
  ellipse(a.x,a.y,73,73,ink,.24);ellipse(a.x,a.y,72,72,white,.81,true);
  a=a+stick*57;ellipse(a.x,a.y,31,31,white,.87);ellipse(a.x,a.y,25,25,0x61bbae,.86);
 }
 panel(1100,96,158,48,15,ink,.94);txt(1179,127,17,"Térkép  [ M ]",white,true);
 if(menu==3)showMap();
 else if(menu){
  panel(0,0,W,H,0,ink,.64);panel(376,67,528,589,28,ink);
  txt(640,127,33,"Határfény   /   Fenyőrév",white,true);
  txt(640,170,18,menu==2?"Felülírod az eddigi mentést?":"Automatikus mentés   •   F11 teljes képernyő",sky,true);
  button(436,205,408,menu==2?"Mégse":"Folytatás    [ Esc ]",mint);
  if(menu==1){
   button(436,282,408,full?"Ablakos mód":"Teljes képernyő",sky);
   button(436,359,408,muted?"Hang bekapcsolása":"Némítás",sky);
   button(436,436,408,"Új játék",sky);button(436,513,408,"Mentés és kilépés",gold);
   txt(640,617,17,"Mozgás húzással vagy WASD-vel   •   Építés E-vel",white,true);
  }else button(436,282,408,"Újrakezdés",gold);
 }
 cairo_surface_flush(surf);
}
void draw(){scene();hud();}
void pauseGame(int n){menu=n;dragging=false;stick={};if(menu)save();}
void fullscreen(){if(!SDL_SetWindowFullscreen(window,full?0:0x1001))full=!full;}
void down(V p,int64_t id){
 if(menu==3){pauseGame(0);return;}
 if(!menu&&p.x>=1090&&p.y>92&&p.y<=155){pauseGame(3);return;}
 if(menu){
  if(p.x<436||p.x>844)return;
  int i=int(floorf((p.y-205)/77));if(i<0||p.y-205-77*i>54)return;
  if(menu==2){
   if(i==0)menu=1;
   if(i==1){g={};world();pops.clear();target=-1;timeNow=notice=walk=swing=0;angle=-.35;pauseGame(0);save();}
  }else if(!i)pauseGame(0);
  else if(i==1)fullscreen();
  else if(i==2)muted=!muted;
  else if(i==3)menu=2;
  else if(i==4)quit=true;
  return;
 }
 if(p.x>=1180&&p.y<=100){pauseGame(1);return;}
 if(p.x>=484&&p.x<=796&&p.y>=610&&p.y<=690&&closeToSite()&&missing()<0){build();return;}
 if(!dragging){finger=id;origin=p;dragging=true;stick={};}
}
void event(const Event&e){
 if(e.type==0x100)quit=true;
 if(e.type==0x200&&e.data[12]==13&&!menu)pauseGame(1);
 if(e.type==0x300&&!e.key.repeat){
  int k=e.key.scancode;
  if(k==41)pauseGame(menu==2?1:!menu);
  if(k==68)fullscreen();
  if(k==16&&(menu==0||menu==3))pauseGame(menu?0:3);
  if(k==8&&!menu)build();
  if(k==20&&menu==1)quit=true;
 }
 if((e.type>=0x700&&e.type<=0x702)||(e.type>=0x400&&e.type<=0x402)){
  int64_t id;V p;int kind;
  if(e.type>=0x700){
   Finger f;memcpy(&f,e.data,sizeof f);id=f.id;p={f.x*W,f.y*H};kind=e.type-0x700;
  }else{
   int xy[2];C dev;memcpy(&dev,e.data+12,4);if(dev==0xffffffffu)return;
   memcpy(xy,e.data+20,8);p={float(xy[0]),float(xy[1])};id=-999;kind=e.type==0x400?2:e.type-0x401;
  }
  if(kind==0)down(p,id);
  if(!dragging||finger!=id)return;
  if(kind==1){stick={};dragging=false;}
  if(kind==2){stick=(p-origin)*(1.f/57);if(stick.len()>1)stick=stick.unit();}
 }
}
void tests(){
 auto touch=[](int kind,float x,float y){Finger f={0x700u+unsigned(kind),0,1,77,x/W,y/H,0,0,1,0};Event e={};memcpy(e.data,&f,sizeof f);event(e);};
 touch(0,200,300);touch(2,270,300);step(.05,stick);assert(g.p.x>.2);touch(1,270,300);assert(!dragging&&!stick.len());
 touch(0,1220,52);assert(menu==1);touch(0,540,230);assert(!menu);
 touch(0,1150,115);assert(menu==3);draw();assert(!cairo_surface_write_to_png(surf,"map.png"));touch(0,248,134);assert(!menu);
 // Walk up to the nearest tree and cut it down without a key press.
 for(int i=0;i<18;i++)step(.03,{-1,.6});
 for(int i=0;i<60;i++)step(.03,{});
 assert(g.stock[0]>=3);
 g={};world();target=-1;pops.clear();
 // Stand in range while a resource regenerates. Harvesting must resume.
 g.p=nodes[0].p+V{.68f,0};nodes[0].timer=1;
 for(int f=0;f<80;f++)step(.05,{});
 assert(g.stock[0]>=3);
 g={};world();target=-1;pops.clear();
 assert(!land({11,1},2)&&land({11,1},3)&&!land({19,-12},6)&&land({19,-12},7));
 char tmp[]="/tmp/HF3-XXXXXX";assert(mkdtemp(tmp));path=string(tmp)+"/test";
 for(int i=0;i<N;i++){
  assert(g.stage==i);
  int tries=0;
  while(missing()>=0){
   int k=missing();int prev=g.stock[k];float best=1e6;
   for(auto &n:nodes)if(k==n.kind&&land(n.p,g.stage)&&n.timer<best){best=n.timer;g.p=n.p+V{n.p.x>25?-.88f:.88f,0};}
   if(!(best<60))fprintf(stderr,"no resource at stage %d type %d\n",i,k);
   assert(best<60);
   for(int f=0;f<1200&&g.stock[k]==prev;f++)step(.05,{});
   if(g.stock[k]<=prev)fprintf(stderr,"no yield at stage %d type %d wait %.2f\n",i,k,best);
   assert(g.stock[k]>prev);assert(++tries<160);
  }
  g.p=goals[i].pos+V{0,1.9};assert(land(g.p,g.stage));touch(0,620,636);
  assert(g.stage==i+1);
  g={};assert(load()&&g.stage==i+1);
  if(i==2){
   g.p={8,1};for(int f=0;f<27;f++)step(.05,{1,0});assert(g.p.x>13);
   draw();assert(!cairo_surface_write_to_png(surf,"bridge.png"));
  }
  if(i==6){
   g.p={19,-6};for(int f=0;f<18;f++)step(.05,{0,-1});assert(g.p.y< -10);
   draw();assert(!cairo_surface_write_to_png(surf,"north.png"));
  }
  if(i==7){g.p={0,0};pops.clear();target=-1;notice=0;angle=-.35;draw();assert(!cairo_surface_write_to_png(surf,"base.png"));}
 }
 assert(g.stage==N);
 remove(path.c_str());rmdir(tmp);path.clear();g={};world();pops.clear();target=-1;timeNow=notice=walk=autosave=0;angle=-.35;
 puts("PASS touch joystick, pause, gates, auto-harvest, 12 builds, persistent save, free play");
}
int main(int argc,char**argv){
 bool test=argc>1&&!strcmp(argv[1],"--test");
 SDL_SetHint("SDL_TOUCH_MOUSE_EVENTS","0");SDL_SetHint("SDL_MOUSE_TOUCH_EVENTS","0");
 SDL_SetHint("SDL_RENDER_SCALE_QUALITY","1");
 auto fail=[](){fprintf(stderr,"SDL2: %s\n",SDL_GetError());return 1;};
 if(SDL_Init(32))return fail();
 window=SDL_CreateWindow("Határfény • Fenyőrév",0x2fff0000,0x2fff0000,1152,648,0x24);
 if(!window)return fail();
 Ptr r=SDL_CreateRenderer(window,-1,0);if(!r||SDL_RenderSetLogicalSize(r,W,H))return fail();
 Ptr tex=SDL_CreateTexture(r,0x16362004,1,W,H);if(!tex)return fail();
 surf=cairo_image_surface_create_for_data((unsigned char*)pixels,0,W,H,4*W);ctx=cairo_create(surf);
 cairo_select_font_face(ctx,"DejaVu Sans",0,1);cairo_set_line_cap(ctx,1);world();
 if(test)tests();
 else{
  char* dir=SDL_GetPrefPath("NorthernStation","Hatarfeny3D");
  if(dir){path=string(dir)+"fenyorev.save";SDL_free(dir);load();}else ioerr=true;
  if(!SDL_InitSubSystem(16)){
   Spec spec={24000,0x8010,1,0,512,0,0,nullptr,nullptr};
   audioDevice=SDL_OpenAudioDevice(nullptr,0,&spec,nullptr,0);
   if(audioDevice)SDL_PauseAudioDevice(audioDevice,0);
  }
 }
 uint32_t last=SDL_GetTicks();
 do{
  uint32_t now=SDL_GetTicks();float dt=min(.08f,(now-last)*.001f);last=now;
  Event e;while(SDL_PollEvent(&e))if(!test)event(e);
  auto k=SDL_GetKeyboardState(nullptr);
  V a={float((k[7]||k[79])-(k[4]||k[80])),float((k[22]||k[81])-(k[26]||k[82]))};
  step(dt,dragging?stick:a);draw();
  if(SDL_UpdateTexture(tex,nullptr,pixels,W*4)||SDL_RenderClear(r)||SDL_RenderCopy(r,tex,nullptr,nullptr))return fail();
  SDL_RenderPresent(r);
  if(test){assert(!cairo_surface_write_to_png(surf,"preview.png"));break;}
  int elapsed=SDL_GetTicks()-now;if(elapsed<16)SDL_Delay(16-elapsed);
 }while(!quit);
 if(!test)save();
 cairo_destroy(ctx);cairo_surface_destroy(surf);SDL_DestroyTexture(tex);SDL_DestroyRenderer(r);SDL_DestroyWindow(window);SDL_Quit();return 0;
}
