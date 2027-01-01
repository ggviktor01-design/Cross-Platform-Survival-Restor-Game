#include "runtime.h"
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <stdarg.h>
#include <assert.h>

#define W 1280
#define H 720
#define PI 3.141592653589793
#define MAXOBJ 420
#define RANGE 94
#define SPEED 198
#define WHITE 0xf4fcff
#define GOLD 0xffc56a
#define DARK 0x11283f
#define MINT 0x72edd3
#define ICE 0xa2c8e3
#define SQ(a) ((a)*(a))

enum Kind {TREE, CABIN, FIRE, RADIO, WOOD, PART, CELL};
typedef struct { int k,x,y,variant; double size; } Obj;
typedef struct { double x,y,heat; int wood,part,cell,stage; unsigned long long taken; } Save;
static Save s;
static Obj objs[MAXOBJ];
static int n,interactive,paused,saveErr,dir=1,acting=-1,needNew;
static double tick,work,walk,noticeTime;
static char notice[192],savefile[4096];
static Ptr c,surface;
static uint32_t pixels[H][W];
static unsigned seed;
static unsigned rnd(void){seed=seed*1664525u+1013904223u;return seed>>8;}
static double clamp(double a,double b,double d){return fmax(b,fmin(a,d));}
static double dist(double x,double y){return hypot(s.x-x,s.y-y);}
static int gone(int i){return i<64 && ((s.taken>>i)&1);}
static void add(int k,int x,int y,double scale){assert(n<MAXOBJ);objs[n++]=(Obj){k,x,y,(int)(rnd()%4),scale};}
static void newgame(void){s=(Save){.x=70,.y=58,.heat=100};work=walk=noticeTime=0;acting=-1;paused=needNew=0;}
static void world(void){
 seed=734;n=0;
 add(FIRE,0,0,1);add(CABIN,-130,-72,1);add(RADIO,840,-390,1);
 int supply[][2]={{-220,94},{250,-75},{340,138},{-420,-120},{-490,260},{76,323},{-150,-310},{490,-360},{790,60},{-754,-291},{-640,490},{620,420}};
 for(int i=0;i<12;i++)add(WOOD,supply[i][0],supply[i][1],1);
 int parts[][2]={{-332,-38},{125,-202},{410,16},{-210,270},{460,-200},{-607,-471},{-520,37},{679,222}};
 for(int i=0;i<8;i++)add(PART,parts[i][0],parts[i][1],1);
 add(CELL,-765,128,1);add(CELL,290,518,1);add(CELL,760,-177,1);add(CELL,-510,-512,1);
 interactive=n;
 for(int i=0;i<1200&&n<320;i++){
  int x=(int)(rnd()%2700)-1350,y=(int)(rnd()%1800)-900;
  if((abs(x)<380&&abs(y)<210)||fabs(y-60*sin(x*.006))<72||fabs(y+.45*x)<60||fabs(x-.55*y)<65)continue;
  int ok=1;
  for(int j=0;j<n;j++)if(hypot(x-objs[j].x,y-objs[j].y)<(j<interactive?120:75)){ok=0;break;}
  if(ok)add(TREE,x,y,.6+(rnd()%70)/100.);
 }
}
static void tell(const char *msg){snprintf(notice,sizeof notice,"%s",msg);noticeTime=2.3;}
static void savegame(void){
 if(!savefile[0])return;
 char tmp[4110];snprintf(tmp,sizeof tmp,"%s.tmp",savefile);
 FILE *f=fopen(tmp,"w");if(!f){saveErr=1;return;}
 int ok=fprintf(f,"HF1 %.3f %.3f %.3f %d %d %d %d %llu\n",s.x,s.y,s.heat,s.wood,s.part,s.cell,s.stage,s.taken)>0;
 if(fclose(f)||!ok||rename(tmp,savefile))saveErr=1;
}
static void loadgame(void){
 FILE *f=fopen(savefile,"r");if(!f)return;
 Save a={0};int k=fscanf(f,"HF1 %lf %lf %lf %d %d %d %d %llu",&a.x,&a.y,&a.heat,&a.wood,&a.part,&a.cell,&a.stage,&a.taken);fclose(f);
 if(k==8&&fabs(a.x)<=1050&&fabs(a.y)<=640&&a.heat>0&&a.heat<=100&&a.stage>=0&&a.stage<=3&&a.wood>=0&&a.wood<=12&&a.part>=0&&a.part<=8&&a.cell>=0&&a.cell<=4&&a.taken<(1ULL<<interactive)&&!(a.taken&7))s=a;
 else tell("A mentés nem olvasható.");
}
static int canstand(double x,double y){
 for(int i=0;i<n;i++){
 Obj a=objs[i];double dx=x-a.x,dy=y-a.y;
 if(a.k==CABIN&&fabs(dx)<86&&dy<20&&dy>-67)return 0;
 if(a.k==TREE&&fabs(dx)<25&&fabs(dy)<20&&SQ(dx)+SQ(1.35*dy)<SQ(19*a.size))return 0;
 if(a.k==RADIO&&fabs(dx)<31&&fabs(dy)<16)return 0;
 }
 return 1;
}
static int target(void){
 int k=(s.stage==0?(s.wood>=3?FIRE:WOOD):s.stage==1?(s.part>=3?CABIN:PART):(s.cell>=2?RADIO:CELL));
 double best=1e6;int id=0;
 for(int i=0;i<interactive;i++)if(!gone(i)&&objs[i].k==k){
 double d=dist(objs[i].x,objs[i].y);if(d<best){best=d;id=i;}}
 return id;
}
static int near(void){
 int id=-1;double best=RANGE;int goal=target();
 for(int i=0;i<interactive;i++)if(!gone(i)){
 double d=dist(objs[i].x,objs[i].y);
 if(i==goal&&d<RANGE)return i;
 if(d<best){best=d;id=i;}}
 return id;
}
static const char *action(int i,int *ok){
 *ok=1;
 switch(objs[i].k){
 case WOOD:return "Hó eltakarítása · tűzifa";
 case PART:return "Láda kibontása · alkatrész";
 case CELL:if(s.stage>=2)return "Jég feltörése · akkumulátor";
 *ok=0;return "A jéghez erősített lapát kell";
 case FIRE:if(!s.stage&&s.wood>=3)return "Tűzhely fejlesztése";
 *ok=0;return !s.stage?"A fejlesztéshez 3 fa kell":"A tűznél visszamelegszel";
 case CABIN:if(s.stage==1&&s.part>=3)return "Lapát megerősítése";
 *ok=0;return !s.stage?"Előbb fejleszd a tűzhelyet":s.stage==1?"A lapáthoz 3 alkatrész kell":"A lapát már megerősítve";
 default:if(s.stage==2&&s.cell>=2)return "Rádióadó bekapcsolása";
 *ok=0;return "Az adóhoz 2 akkumulátor kell";}
}
static void finish(int i){
 int k=objs[i].k;
 if(k>=WOOD)s.taken|=1ULL<<i;
 switch(k){
 case WOOD:s.wood++;tell("+1 tűzifa");break;
 case PART:s.part++;tell("+1 alkatrész");break;
 case CELL:s.cell++;tell("+1 akkumulátor");break;
 case FIRE:s.wood-=3;s.stage=1;s.heat=100;tell("Nagyobb tűz · lassabban hűlsz ki");break;
 case CABIN:s.part-=3;s.stage=2;tell("Erősített lapát · már feltörheted a jeget");break;
 case RADIO:s.cell-=2;s.stage=3;break;
 }
 acting=-1;work=0;savegame();
}
static void step(double dt,int dx,int dy,int use){
 if(paused||s.stage==3)return;
 tick+=dt;noticeTime-=dt;
 double speed=SPEED*dt/(dx&&dy?sqrt(2):1);
 if(dx)dir=dx;
 double x=clamp(s.x+speed*dx,-1050,1050),y=clamp(s.y+speed*dy,-640,640);
 if(canstand(x,s.y))s.x=x;
 if(canstand(s.x,y))s.y=y;
 if(dx||dy)walk+=dt*12;else walk=0;
 s.heat=clamp(s.heat+dt*(dist(0,0)<(s.stage?179:125)?34:s.stage?-1.35:-2.3),0,100);
 if(s.heat<=0){s.x=70;s.y=58;s.heat=100;acting=-1;work=0;tell("Átfáztál. Visszakerültél a tűzhöz.");savegame();return;}
 int i=near(),ok=0;
 if(i>=0)action(i,&ok);
 if(!use||!ok){acting=-1;work=0;return;}
 if(acting!=i){acting=i;work=0;}
 work+=dt/(objs[i].k==CELL?1.45:s.stage>=2?.55:.95);
 if(work>=1)finish(i);
}
static void ink(int v,double a){cairo_set_source_rgba(c,(v>>16)/255.,((v>>8)&255)/255.,(v&255)/255.,a);}
static void start(double x,double y,double z){cairo_save(c);cairo_translate(c,x,y);cairo_scale(c,z,z);}
static void end(void){cairo_restore(c);}
static void rect(double x,double y,double w,double h,int col){ink(col,1);cairo_rectangle(c,x,y,w,h);cairo_fill(c);}
static void oval(double x,double y,double w,double h,int col,double a){
 start(x,y,1);cairo_scale(c,w,h);ink(col,a);cairo_arc(c,0,0,1,0,2*PI);cairo_fill(c);end();}
static void dot(double x,double y,double r,int col){oval(x,y,r,r,col,1);}
static void line(double x,double y,double u,double v,double width,int col,double alpha){
 ink(col,alpha);cairo_set_line_width(c,width);cairo_move_to(c,x,y);cairo_line_to(c,u,v);cairo_stroke(c);}
static void poly(int col,int n,...){
 va_list ap;va_start(ap,n);
 for(int i=0;i<n;i++){int x=va_arg(ap,int);int y=va_arg(ap,int);if(!i)cairo_move_to(c,x,y);else cairo_line_to(c,x,y);}
 va_end(ap);ink(col,1);cairo_close_path(c);cairo_fill(c);}
static void stop(Ptr p,double k,int v,double alpha){cairo_pattern_add_color_stop_rgba(p,k,(v>>16)/255.,((v>>8)&255)/255.,(v&255)/255.,alpha);}
static void glow(double x,double y,double r,int col,double alpha){
 Ptr p=cairo_pattern_create_radial(x,y,0,x,y,r);stop(p,0,col,alpha);stop(p,.5,col,alpha*.45);stop(p,1,col,0);
 cairo_set_source(c,p);cairo_rectangle(c,x-r,y-r,r*2,r*2);cairo_fill(c);cairo_pattern_destroy(p);}
static void panel(double x,double y,double w,double h,double r,int col,double a){
 ink(col,a);cairo_arc(c,x+w-r,y+r,r,-PI/2,0);cairo_arc(c,x+w-r,y+h-r,r,0,PI/2);cairo_arc(c,x+r,y+h-r,r,PI/2,PI);cairo_arc(c,x+r,y+r,r,PI,PI*1.5);cairo_close_path(c);cairo_fill(c);}
static void label(double x,double y,int size,int color,int center,const char *fmt,...){
 char buf[300];va_list ap;va_start(ap,fmt);vsnprintf(buf,sizeof buf,fmt,ap);va_end(ap);
 cairo_select_font_face(c,"DejaVu Sans",0,1);cairo_set_font_size(c,size);
 if(center){TextSize q;cairo_text_extents(c,buf,&q);x-=q.dx/2;}
 ink(color,1);cairo_move_to(c,x,y);cairo_show_text(c,buf);cairo_new_path(c);}
static void pine(int variant){
 oval(14,3,44,12,0x354e7a,.29);rect(-6,-35,12,38,0x3c465e);
 for(int j=0;j<3;j++){
 start(0,-j*32,1-j*.19);
 poly(0x153753,7,-47,-15,-24,-48,0,-89,46,-19,16,-14,0,-7,-15,-14);
 poly(variant%2?0x226074:0x25546b,6,-45,-24,-12,-64,0,-92,12,-47,30,-21,-8,-16);
 poly(0x90b4d7,9,-45,-30,-24,-56,0,-91,42,-30,20,-33,22,-24,0,-31,-18,-24,-15,-33);
 poly(0xe4f6ff,8,-45,-30,-19,-65,0,-93,13,-58,7,-60,14,-42,-14,-50,-18,-41);
 poly(0xc2e0f6,5,-18,-41,0,-68,12,-50,21,-40,1,-44);end();}
}
static void cabin(void){
 oval(4,-3,122,32,0x36557d,.4);rect(-81,-86,162,94,0x4a3544);
 for(int i=0;i<7;i++)rect(-79,-80+i*12,158,10,i%2?0xa64a3f:0xb85642);
 rect(-80,-70,8,77,0x653441);rect(72,-70,8,77,0x653441);
 rect(-20,-49,40,57,0x352e40);rect(-15,-45,30,53,0x426176);
 rect(-11,-41,22,18,GOLD);rect(-1,-41,2,18,0x734238);dot(9,-9,2,WHITE);
 for(int x=-49;x<60;x+=98){
 rect(x-17,-50,34,32,0x53333a);rect(x-14,-47,28,26,0xffac55);
 rect(x-13,-47,25,11,0xffdf85);rect(x-2,-47,4,26,0x734238);
 rect(x-14,-36,28,3,0x734238);panel(x-20,-21,40,6,3,WHITE,1);glow(x,-34,49,0xffa442,.42);}
 rect(40,-143,19,47,0x4a3e4b);rect(37,-145,25,7,0xa5483b);panel(35,-149,28,6,3,WHITE,1);
 for(int j=0;j<6;j++){double p=fmod(tick*.35+j/6.,1);oval(50+p*37,-153-50*p,5+13*p,5+10*p,WHITE,.6*(1-p));}
 poly(0x322c40,4,-97,-61,-55,-125,57,-125,98,-61);
 poly(0x94bbd8,4,-97,-69,-56,-129,57,-129,98,-69);
 poly(0xe4f6ff,7,-97,-75,-56,-129,57,-129,84,-93,47,-98,38,-79,-27,-83);
 panel(-98,-77,196,10,5,0xd4eaff,1);
 for(int j=-86;j<93;j+=17)line(j,-71,j,-65-(j*j%7)+6,3,0xd4eaff,1);
 panel(-40,-101,80,24,4,0x264456,1);label(0,-84,14,WHITE,1,"MŰHELY");
 for(int j=0;j<3;j++)rect(-23-j*4,5+j*5,46+j*8,4,0x61505b);
 oval(-62,8,31,7,0xd4edff,1);oval(53,8,25,8,0xdaefff,1);
}
static void fire(void){
 oval(0,0,54,30,0x41607b,.75);
 for(int i=0;i<12;i++){
 double a=i*PI/6;oval(38*cos(a),20*sin(a),10,8,0x324359,1);oval(38*cos(a),20*sin(a)-3,9,6,0x8097ad,1);}
 for(int i=-1;i<=1;i+=2){
 line(-26,i*12,26,-i*12,13,0x4f3030,1);line(-26,i*12-3,26,-i*12-3,5,0xac5730,1);}
 start(0,0,s.stage?1.27:1);
 glow(0,-13,94,0xff8a30,.84);
 for(int i=-2;i<=2;i++){
 int x=i*7,h=(int)(39+7*sin(tick*9+i)-abs(i)*8);
 poly(0xff652e,5,x-9,-4,x-10,-22,x+3,-h-10,x+6,-21,x+10,-5);
 oval(x,-14,7,h*.37,0xffb025,1);}
 oval(0,-12,13,12,0xffeb83,1);
 poly(0xfff1a6,3,-10,-11,2,-33,8,-9);
 for(int i=0;i<11;i++){double a=fmod(tick*.7+i/11.,1);dot(14*sin(a*7+i)+a*8,-23-55*a,2.1-a*1.9,0xffea8a);}
 end();
}
static void tower(void){
 oval(4,4,58,14,0x385676,.5);
 for(int i=0;i<6;i++){
 line(-31+4*i,-i*28,27-4*i,-28-i*28,4,0x344961,1);
 line(31-4*i,-i*28,-27+4*i,-28-i*28,4,0x47657b,1);
 for(int j=-1;j<=1;j+=2)line(j*(31-4*i),-i*28,j*(27-4*i),-28-i*28,7,i%2?0xd55440:WHITE,1);}
 for(int j=0;j<3;j++)line(-23,-159-j*13,23,-159-j*13,4,0x33465a,1);
 line(0,-146,0,-198,5,0x39516c,1);int col=s.stage==3?MINT:0xff623e;
 glow(0,-198,36,col,.6+.35*sin(tick*6));dot(0,-198,6,col);
 rect(-24,-42,48,46,DARK);rect(-20,-38,40,33,0x487282);
 rect(-14,-32,28,10,col);for(int i=0;i<3;i++)rect(-10,-19+i*4,20,2,DARK);
}
static void supply(int k){
 oval(4,4,41,12,0x385676,.34);
 oval(-3,-5,37,17,0xe5f6ff,1);
 if(k==WOOD){
 for(int i=0;i<3;i++){int x=i*10-8,y=-7-i%2*13;
 line(x-13,y,x+12,y-11,14,0x663c35,1);line(x-13,y-3,x+12,y-14,6,0xad6241,1);
 dot(x-13,y,6,0xe9a762);dot(x-13,y,3,0x9a5035);}
 }else if(k==PART){
 rect(-21,-27,42,30,0x653e34);rect(-18,-24,36,23,0xcd7133);
 for(int i=-13;i<=13;i+=26)rect(i-2,-27,5,30,0x465063);
 rect(-22,-18,44,3,0x693932);rect(-5,-19,10,7,0xf5c160);
 panel(-24,-31,47,7,3,WHITE,1);
 }else{
 poly(0x297ea7,6,-30,-6,-17,-43,12,-50,32,-14,17,2,-14,5);
 poly(0x6ed9f4,4,-28,-10,-15,-43,11,-49,3,-6);
 poly(0xb9f9ff,3,-16,-43,9,-49,22,-28);
 rect(-10,-32,20,28,DARK);rect(-5,-36,10,4,DARK);
 poly(MINT,6,2,-30,-6,-17,0,-17,-3,-7,7,-21,1,-21);}
 oval(-16,1,15,5,0xd1e9fa,1);oval(20,1,12,6,0xe9f9ff,1);
}
static void player(void){
 oval(3,3,24,9,DARK,.38);
 start(0,0,1);cairo_scale(c,dir,1);
 for(int j=-1;j<=1;j+=2){
 int x=8*j+(int)(sin(walk)*5*j);line(7*j,-16,x,-3,10,DARK,1);panel(x-5,-8,14,9,4,0x192a3f,1);}
 start(0,-fabs(sin(walk))*2,1);
 panel(-20,-38,18,28,5,0x693d35,1);rect(-19,-29,7,4,GOLD);
 panel(-14,-41,30,29,9,0xb43725,1);panel(-13,-40,28,23,8,0xef582a,1);
 rect(3,-34,2,16,0xffc448);panel(-16,-42,34,9,4,0x1d5260,1);
 double swing=acting>=0?sin(tick*15)*10:0;
 line(14,-24,29,-5+swing,4,0x61402e,1);
 start(29,-5+swing,1);poly(DARK,4,-7,-3,5,-7,11,1,1,6);poly(s.stage>=2?GOLD:ICE,4,-6,-3,5,-6,9,0,1,4);end();
 line(-8,-33,6,-23+swing*.4,11,0xff782f,1);dot(9,-23+swing*.4,6,DARK);
 dot(0,-52,20,0xa43628);dot(0,-54,19,0xff753a);dot(1,-72,5,GOLD);
 panel(-11,-62,31,19,8,DARK,1);panel(-7,-59,24,10,4,0x35889b,1);
 line(-4,-56,8,-56,3,0x9deffd,1);dot(13,-56,1.8,WHITE);end();end();}
static int order[MAXOBJ+1];
static int compare(const void *p,const void *q){
 int i=*(const int*)p,j=*(const int*)q;
 double d=(i==n?s.y:objs[i].y)-(j==n?s.y:objs[j].y);return (d>0)-(d<0);
}
static void draw(void){
 Ptr pat=cairo_pattern_create_linear(0,0,180,H);stop(pat,0,0x7299c1,1);stop(pat,1,0xc0e2f5,1);
 cairo_set_source(c,pat);cairo_paint(c);cairo_pattern_destroy(pat);
 int goal=target(),close=near(),m=0;
 start(640-s.x,395-s.y,1);
 seed=77;
 for(int i=0;i<5000;i++){
 int x=(int)(rnd()%3620)-1810,y=(int)(rnd()%2220)-1110;
 if(fabs(x-s.x)>770||fabs(y-s.y)>500)continue;
 if(i%27==0)oval(x,y,90,25,0xe3f6ff,.095);
 else line(x,y,x+i%9+1,y-1,i%3+1,i%5?0xebf8ff:0x2d6798,.25);}
 for(int i=-160;i<=160;i++){
 double x=i*10.0;
 for(int j=0;j<3;j++){
 double u=j==2?x*.55:x, v=j==2?x:j==0?60*sin(x*.006):-.45*x;
 if(fabs(u-s.x)>720||fabs(v-s.y)>465)continue;
 oval(u,v,48,30,0xefffff,.08);
 if(i%3==0){line(u-3,v-4,u,v,3,0x6184a7,.5);line(u+8,v+5,u+11,v+9,3,0x6184a7,.5);}
 }}
 for(int k=-1;k<=1;k+=2){
 line(-1070,660*k,1070,660*k,3,DARK,.5);line(1070*k,-660,1070*k,660,3,DARK,.5);
 for(int i=-1000;i<=1000;i+=100){
 line(i,660*k,i,660*k-21,6,0x405e75,1);line(1070*k,i*.6,1070*k,i*.6-22,6,0x405e75,1);}}
 glow(0,-8,s.stage?248:172,0xffd576,.76);
 for(int i=0;i<n;i++){
 Obj a=objs[i];if(gone(i)||fabs(a.x-s.x)>770||a.y-s.y < -460||a.y-s.y>565)continue;
 order[m++]=i;if(a.k==TREE)oval(a.x+23,a.y+13,45*a.size,15*a.size,0x476d96,.23);}
 order[m++]=n;qsort(order,m,sizeof(int),compare);
 for(int j=0;j<m;j++){
 int i=order[j];if(i==n){start(s.x,s.y,1);player();end();continue;}
 Obj a=objs[i];start(a.x,a.y,a.size);
 if(i==goal||i==close){double r=a.k==CABIN?92:47;oval(0,2,r+4,r*.45+4,i==goal?GOLD:WHITE,.96);oval(0,2,r,r*.45,0x779abe,.92);}
 switch(a.k){case TREE:pine(a.variant);break;case FIRE:fire();break;case CABIN:cabin();break;case RADIO:tower();break;default:supply(a.k);break;}end();}
 end();
 seed=122;
 for(int i=0;i<145;i++){
 double x=fmod(rnd()%W+tick*(15+i%19),W),y=fmod(rnd()%H+tick*(26+i%30),H);
 oval(x,y,1+i%3*.55,1+i%3*.55,WHITE,.76);}
 double gx=objs[goal].x-s.x,gy=objs[goal].y-s.y;
 double u=clamp(640+gx,53,W-53),v=clamp(395+gy-(goal==1?160:goal==2?220:70),151,H-135)+4*sin(tick*3);
 if(s.stage<3){
 dot(u,v,18,DARK);
 if(fabs(gx)>590||gy < -235||gy>242){
 double a=atan2(gy,gx);line(u-7*cos(a),v-7*sin(a),u+9*cos(a),v+9*sin(a),3,GOLD,1);
 for(int i=-1;i<=1;i+=2)line(u+9*cos(a),v+9*sin(a),u+8*cos(a+i*1.35),v+8*sin(a+i*1.35),3,GOLD,1);
 }else{line(u-7,v-3,u,v+5,4,GOLD,1);line(u+7,v-3,u,v+5,4,GOLD,1);}}
 panel(24,22,295,78,17,DARK,.94);dot(52,68,8,s.heat<25?0xff654b:GOLD);line(52,46,52,68,7,GOLD,1);
 label(75,55,15,WHITE,0,"MELEGSÉG");label(249,55,16,GOLD,0,"%d%%",(int)ceil(s.heat));
 panel(76,68,217,9,4,0x39536a,1);if(s.heat>4)panel(76,68,217*s.heat/100,9,4,s.heat<25?0xff674c:GOLD,1);
 panel(344,22,590,78,17,DARK,.94);
 label(639,49,13,MINT,1,"H A T Á R F É N Y     /     %s",s.stage==0?"TŰZHELY":s.stage==1?"MŰHELY":s.stage==2?"RÁDIÓADÓ":"VÉTEL");
 const char *goalText[]={"Gyűjts tűzifát a hó alól","Keress alkatrészt a ládákban","Törj fel jeget az akkumulátorokért","Az adó működik"};
 const char *task[]={"Fejleszd a tűzhelyet","Erősítsd meg a lapátot a műhelynél","Kapcsold be az adót északkeleten",""};
 int amount=s.stage==0?s.wood:s.stage==1?s.part:s.cell,need=s.stage==2?2:3;
 if(s.stage<3&&amount>=need)label(639,79,20,WHITE,1,"%s",task[s.stage]);
 else if(s.stage<3)label(639,79,20,WHITE,1,"%s   %d/%d",goalText[s.stage],amount,need);
 else label(639,79,20,WHITE,1,"%s",goalText[3]);
 panel(959,22,297,78,17,DARK,.94);
 for(int i=0;i<3;i++){start(995+i*96,70,.63);supply(WOOD+i);end();label(1030+i*96,69,21,WHITE,1,"%d",i==0?s.wood:i==1?s.part:s.cell);}
 if(close>=0&&s.stage<3&&(objs[close].k!=FIRE||close==goal||s.heat<97)){
 int ok;const char *str=action(close,&ok);
 panel(383,578,514,55,15,DARK,.95);label(640,611,18,ok?WHITE:ICE,1,"%s%s",ok?"E nyomva  ·  ":"",str);
 if(work>0)rect(398,624,484*work,4,MINT);}
 if(noticeTime>0||saveErr||s.heat<25){
 panel(398,117,484,40,13,DARK,.93);label(640,144,16,GOLD,1,"%s",saveErr?"Nem sikerült menteni":s.heat<25?"Fázol! Menj vissza a tűzhöz.":notice);}
 panel(240,656,800,43,14,DARK,.87);label(640,684,16,WHITE,1,"WASD / nyilak   Mozgás       E   Művelet       F11   Teljes képernyő       Esc   Menü");
 if(paused||s.stage==3){
 panel(0,0,W,H,0,DARK,.58);panel(342,201,596,318,27,DARK,.98);
 label(640,264,16,MINT,1,"H A T Á R F É N Y");
 label(640,332,38,WHITE,1,"%s",needNew?"Újrakezded?":s.stage==3?"Megjött a válasz!":"Szünet");
 label(640,383,18,ICE,1,"%s",needNew?"Az eddigi mentésed felülíródik.":s.stage==3?"Az állomás újra kapcsolatban van a völggyel.":"A játék kilépéskor automatikusan ment.");
 label(640,457,18,GOLD,1,"%s",needNew?"Enter   Új játék       Esc   Mégse":s.stage==3?"R   Új játék         Q   Kilépés":"Esc   Folytatás       R   Újrakezdés       Q   Kilépés");}
 cairo_surface_flush(surface);
}
static void renderInit(void){
 surface=cairo_image_surface_create_for_data((unsigned char*)pixels,0,W,H,W*4);
 c=cairo_create(surface);cairo_set_line_cap(c,1);cairo_set_line_join(c,1);}
static void selftest(void){
 for(int j=0;j<11&&s.stage<3;j++){
 int k=target();s.x=objs[k].x;s.y=objs[k].y+32;
 assert(canstand(s.x,s.y));for(int f=0;f<100;f++)step(.016,0,0,1);
 }
 assert(s.stage==3);newgame();s.x=400;s.heat=.01;step(.02,0,0,0);assert(s.x==70&&s.heat==100);
 newgame();step(.02,1,0,0);assert(s.x>70);newgame();
 puts("OK: gathering, upgrades, ice, radio, cold recovery, movement");
}
int main(int argc,char **argv){
 world();newgame();int test=argc>1&&strcmp(argv[1],"--test")==0;
 if(test)selftest();
 if(SDL_Init(32)!=0)goto error;
 SDL_SetHint("SDL_RENDER_SCALE_QUALITY","1");
 Ptr win=SDL_CreateWindow("Határfény",0x2fff0000,0x2fff0000,1152,648,36);
 if(!win)goto error;
 Ptr r=SDL_CreateRenderer(win,-1,0);if(!r)goto error;
 if(SDL_RenderSetLogicalSize(r,W,H))goto error;
 Ptr tex=SDL_CreateTexture(r,0x16362004,1,W,H);if(!tex)goto error;
 renderInit();
 if(!test){
 char *path=SDL_GetPrefPath("NorthernStation","Hatarfeny");
 if(path){snprintf(savefile,sizeof savefile,"%sstate-v1",path);SDL_free(path);loadgame();}else saveErr=1;}
 int quit=0,full=0;uint32_t prev=SDL_GetTicks();
 while(!quit){
 uint32_t now=SDL_GetTicks();double dt=clamp((now-prev)*.001,.001,.05);prev=now;
 Event e;
 while(SDL_PollEvent(&e)){
 if(e.type==0x100)quit=1;
 if(e.type==0x200&&e.data[12]==13&&!test)paused=1;
 if(e.type!=0x300||e.key.repeat)continue;
 int key=e.key.scancode;
 if(key==68){full=!full;SDL_SetWindowFullscreen(win,full?0x1001:0);}
 if(key==41){if(needNew)needNew=0;else paused=!paused;}
 if(paused||s.stage==3){
 if(key==20)quit=1;
 if(key==21)needNew=1;
 if(key==40&&needNew){newgame();savegame();}}
 }
 const uint8_t *keys=SDL_GetKeyboardState(NULL);
 step(dt,(keys[7]||keys[79])-(keys[4]||keys[80]),(keys[22]||keys[81])-(keys[26]||keys[82]),keys[8]);
 draw();
 if(SDL_UpdateTexture(tex,NULL,pixels,W*4)||SDL_RenderClear(r)||SDL_RenderCopy(r,tex,NULL,NULL))goto error;
 SDL_RenderPresent(r);
 if(test){if(cairo_surface_write_to_png(surface,"preview.png"))return 2;quit=1;}
 uint32_t elapsed=SDL_GetTicks()-now;if(elapsed<16)SDL_Delay(16-elapsed);
 }
 if(!test)savegame();
 cairo_destroy(c);cairo_surface_destroy(surface);SDL_DestroyTexture(tex);SDL_DestroyRenderer(r);SDL_DestroyWindow(win);SDL_Quit();return 0;
 error:fprintf(stderr,"SDL2: %s\n",SDL_GetError());SDL_Quit();return 1;
}
