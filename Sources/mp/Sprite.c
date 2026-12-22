#include "Sprite.h"
#include <string.h>
// Original pixel choreography adapted from the customer's supplied image.
typedef MPImage Canvas;
enum {Shell=0xe87e5b, Deep=0xc65a42, Light=0xfa9870, Ink=0x210f19,
      Milk=0xfff4da, Sun=0xffc653, Lagoon=0x58dbc4, Navy=0x30355c, Lilac=0x9686fc,
      Rose=0xff5276, Berry=0x972f52, Tan=0xaf6932, Bark=0x61341e, Cloud=0xb5ddd9};
static void rect(Canvas *c,int x,int y,int w,int h,int col){
    for(int j=y;j<y+h;j++) for(int i=x;i<x+w;i++) if(i>=0&&j>=0&&i<MPW&&j<MPH){
        uint8_t *p=c->rgba[j][i]; p[0]=col>>16; p[1]=col>>8; p[2]=col; p[3]=255;
    }
}
#define R(x,y,w,h,color) rect(c,(x),(y),(w),(h),(color))
#define P(x,y,col) R(x,y,1,1,col)
static void glint(Canvas*c,int x,int y,int n,int color){
    R(x-n,y,2*n+1,1,color); R(x,y-n,1,2*n+1,color); P(x,y,Milk);
}
static void note(Canvas*c,int x,int y,int color){
    R(x,y,1,4,color);R(x-2,y+3,3,2,color); R(x,y,3,1,color);P(x+2,y+1,color);
}
static void heart(Canvas*c,int x,int y){
    R(x-3,y,2,1,Rose);R(x+1,y,2,1,Rose);R(x-4,y+1,9,3,Rose);
    R(x-3,y+4,7,1,Rose);R(x-2,y+5,5,1,Rose);R(x-1,y+6,3,1,Rose);P(x,y+7,Rose);
    R(x-2,y+1,2,1,Milk);P(x-3,y+2,Milk);R(x-1,y+6,3,1,0xe33763);
}
static void eye(Canvas*c,int x,int y,int pose){
    if(pose==0) R(x,y,2,2,Ink);
    if(pose==1) R(x,y+1,3,1,Ink);
    if(pose==2){ R(x,y,2,1,Ink);P(x-1,y+1,Ink);P(x+2,y+1,Ink); }
    if(pose==3){ R(x,y+1,2,1,Ink);P(x-1,y,Ink);P(x+2,y,Ink); }
}
static void phones(Canvas*c,int x,int y){
    R(x-5,y-5,10,1,Navy);R(x-4,y-5,8,1,Cloud);
    for(int s=-1;s<=1;s+=2){
        int q=x+(s<0?-10:7);
        R(x+(s<0?-8:5),y-4,3,2,Navy);R(x+(s<0?-9:8),y-2,1,4,Navy);
        R(q,y+1,3,6,0x254c91);R(q+(s<0?0:1),y+2,2,4,0x4c8cd7);R(q+1,y+2,1,1,Cloud);
    }
}
static void hat(Canvas*c,int x,int y){
    R(x-7,y-5,14,5,0x854421);R(x-6,y-7,5,3,Tan);R(x+1,y-7,5,3,Tan);
    R(x-7,y-4,14,2,Tan);R(x-7,y-2,14,2,Bark);R(x+2,y-2,2,2,Sun);
    R(x-13,y-1,4,2,0x854421);R(x+9,y-1,4,2,0x854421);R(x-12,y,24,2,0x854421);
}
// A pose can squash or stretch above the floor without sliding its four feet off it.
static void stance(Canvas*c,int x,int y,int w,int bottom,int l,int r){
    int e=x-w/2;
    const int feet[]={0,4,w-6,w-2};
    for(int i=0;i<4;i++)R(e+feet[i],bottom-1,2,37-bottom,Shell);
    R(e-4,y+l,4,4,Shell);R(e+w,y+r,4,4,Shell);
    R(e,y,w,bottom-y,Shell);R(e,bottom-1,w,1,0xe47654);
}
static void eyes(Canvas*c,int x,int y,int pose){
    eye(c,x-6,y,pose);eye(c,x+4,y,pose);
}
static void lid(Canvas*c,int x,int y,int look){
    R(x,y,3,1,Ink);P(x+look,y+1,Ink);
}
static void puff(Canvas*c,int x,int y,int w,int shade,int lit){
    R(x+1,y,w-2,1,lit);R(x,y+1,w,2,shade);R(x+1,y+1,w-2,1,lit);
}
static void bored(Canvas*c,int t){
    int glance=t>=12&&t<23, tap=(t>=10&&t<24)?(t%6<3):0;
    int x=20,y=22+(t<6||t>=24);
    stance(c,x,y,16,33,2,5-tap);
    R(x-10,y+1,3,5,Light);R(x-10,y+4,2,2,Deep);
    lid(c,x-6,y+3,glance?2:0);lid(c,x+4,y+3,glance?2:0);
    R(x-1,y+7,3,1,Deep);
    if(tap){R(32,y+8,2,1,0xd4a586);P(33,y+6,0xd4a586);}
}
static void yawn(Canvas*c,int t){
    int open=t<5?t/2:t<9?3:t<17?5:t<21?3:t<24?1:0;
    int y=21-open/2;
    stance(c,20,y,16,32,4,t>=14&&t<23?1:4);
    eyes(c,20,y+2,open?3:0);
    if(open>=3){
        R(20-open/2,y+6,open,open,Ink);
        R(21-open/2,y+5,open-2,open+2,Ink);
        R(21-open/2,y+open+5,open-2,1,Rose);
        if(t>=14){R(26,y+7,4,3,Shell);R(24,y+6,3,3,Light);}
    }else R(19,y+7,3,1,Deep);
    if(t>=9&&t<23){
        int d=(t-9)/3;
        puff(c,28+d,y-3-d,5,Cloud,Milk);P(33+d,y-4-d,Cloud);
    }
}
static void stretch(Canvas*c,int t){
    int d=t<8?t/2:t<15?4:t<22?(22-t)/2:0;
    int x=20+d/3,y=20+d-(t==22),w=16+d*2;
    stance(c,x,y,w,32,4,3+d/2);
    eyes(c,x+d/2,y+2,d>=3?2:0);
    if(d){
        R(x+w/2+2,y+4+d/2,2+d/2,3,Shell);
        R(x-w/2+1,y,w-2,1,Light);
        if(d>=3){R(x+w/2+5,y+2,2,1,Sun);P(x+w/2+5,y,Sun);}
    }
}
static void sniff(Canvas*c,int t){
    int n=t%8,d=n<4?n:7-n,x=19+d,y=20+d;
    stance(c,x,y,16,32,4,4-d/2);
    eye(c,x-4,y+2,d>=2?1:0);eye(c,x+5,y+2,0);
    R(x+6,y+6,3,2,Light);P(x+8,y+6,Ink);
    R(35,29,1,6,0x2a9c85);R(33+((t/4)%2),32,2,1,0x2a9c85);
    R(33,27,5,2,Rose);R(34,26,3,4,Rose);P(35,28,Sun);
    int sx=37-n/2,sy=17+n;
    R(sx-2,sy,3,1,Cloud);P(sx-3,sy-1,Lagoon);
    if(n<5)P(sx+1,sy-2,Cloud);
}
static void tea(Canvas*c,int t){
    int d=t<8?0:t<13?t-8:t<21?5:t<26?26-t:0;
    int x=19,y=20+d/3,u=28-d/3,v=28-d;
    stance(c,x,y,16,32,4,4-d/2);
    eyes(c,x,y+2,d>=4?2:0);
    R(x+5,y+7,3,d>=4?1:2,d>=4?Ink:Deep);
    R(u+5,v+1,4,3,0x278f8e);P(u+7,v+2,Milk);
    R(u,v,6,5,Milk);R(u+1,v+4,5,1,0x278f8e);
    R(u,v+2,6,2,Lagoon);R(u+1,v,4,1,Bark);P(u+1,v+1,Sun);
    if(d<4){
        int p=(t/3)%4;
        R(u+2+p%2,v-3-p,2,1,Cloud);P(u+2,v-2-p,Cloud);
        R(u+2+p/2,v-5-p,2,1,Milk);
        if(t>=28)glint(c,33,19,1,Sun);
    }
}
static void book(Canvas*c,int t){
    int scan=t>=10&&t<24,flip=(t>=14&&t<19)?t-13:(t>=29&&t<34)?34-t:0;
    int y=19+(t>=8&&t<29),v=27;
    stance(c,20,y,16,32,5,5);
    lid(c,14,y+3,scan?2:0);lid(c,24,y+3,scan?2:0);
    R(10,v+1,20,5,Berry);R(11,v+5,18,1,Rose);R(19,v+5,2,2,Berry);
    R(11,v-1,7,6,Milk);R(22,v-1,7,6,Milk);R(18,v,4,5,Milk);
    R(19,v,2,5,0xe4b990);R(12,v+1,5,1,0xd0a288);R(23,v+1,5,1,0xd0a288);
    R(12,v+3,4+scan,1,0xd0a288);R(23,v+3,4,1,0xd0a288);
    if(flip){
        int s=flip<3?1:-1,h=flip<3?flip+1:7-flip;
        for(int i=0;i<h;i++)R(19+s*i,v-i,3,2,i==0?0xe4b990:Milk);
    }
    R(8,v+2,4,3,Light);R(28,v+2,4,3,Light);
}
static void drum(Canvas*c,int t){
    int p=t%6,side=t/6%2,hit=p==3||p==4,y=19+hit,v=28+hit;
    stance(c,20,y,16,32,3,3);
    eyes(c,20,y+2,hit?2:0);R(19,y+6,3,1,Deep);
    R(13,v+1,14,5,0x278f8e);R(12,v+1,16,2,Navy);
    R(13,v,14,2,Milk);R(15,v,10,1,Sun);
    R(14,v+3,12,2,Lagoon);R(16,v+3,1,2,Sun);R(23,v+3,1,2,Sun);
    R(15,v+5,10,1,Navy);
    for(int i=0;i<2;i++){
        int q=i==side?p:1,dx=i==0?1:-1,x=i==0?9:30;
        int h=(int[]){22,21,24,26,27,24}[q];
        R(x-1,h,3,3,Shell);
        for(int j=1;j<=5;j++){
            int u=x+dx*(q<2?(j+1)/2:j),v=h+(q<2?-j:q==3?3*j/5:q==4?2*j/5:-j/2);
            R(u,v,1,q<2?2:1,j==5?Sun:Tan);
        }
    }
    if(hit)glint(c,side?26:13,v-3,1,Sun);
    note(c,side?5:34,15-(t%12)/3,side?Lilac:Lagoon);
}
static void sneeze(Canvas*c,int t){
    int in=t<4?t%2:t<10?2+(t>=7):0;
    int out=t>=10&&t<17?(t<13?3:t<15?2:1):0;
    int x=20-in/2+out/2,y=20-in+out,w=16+(out>=2)*2;
    stance(c,x,y,w,32,4,3+(out>0));
    eyes(c,x,y+2,out?3:in>1?1:0);
    if(out){
        R(x+4,y+6,4,3,Ink);R(x-6,y+6,3,1,0xffae88);
        int u=30+(t-10)/2,v=25-(t-10)/2;
        puff(c,u,v,out==3?6:5,Cloud,Milk);
        P(u+2,v-2,Lilac);R(u+1,v+4,out==3?4:2,1,Cloud);
        if(out==3){R(33,21,3,1,Lagoon);P(38,24,Lagoon);}
    }else{
        R(x+3,y+6,2,1+in/2,Ink);
        if(in>=2){R(29,y-2,2,1,Cloud);P(32,y-4,Cloud);}
    }
}
static void umbrella(Canvas*c,int t){
    int u=23+(t/8)%2,v=6+(t/4)%2;
    for(int i=0;i<5;i++){
        int x=(int[]){4,7,9,36,38}[i],y=5+(t*2+i*7)%27;
        R(x,y,1,2,i%2?Lagoon:Cloud);P(x-1,y+2,Cloud);
    }
    if(t%8>3){R(4,34,3,1,Cloud);P(36,33,Lagoon);P(38,34,Cloud);}
    stance(c,18,20+(t/6)%2,16,32,4,3);
    eye(c,12,22,0);eye(c,22,21,0);R(17,26,3,1,Deep);
    for(int j=0;j<5;j++)R(u+j,v+8+j*3,1,4,Navy);
    R(u+4,v+21,4,1,Navy);P(u+7,v+20,Navy);
    R(u+2,24+(t/6)%2,4,2,Light);
    R(u,v-1,1,3,Navy);R(u-5,v+1,11,2,0x5a479e);
    R(u-9,v+3,19,2,0x5a479e);R(u-12,v+5,25,3,0x5a479e);
    R(u-13,v+8,27,1,Navy);P(u-13,v+9,Navy);P(u+13,v+9,Navy);
    R(u-5,v+2,10,6,Lilac);R(u-7,v+5,14,3,Lilac);
    R(u-4,v+2,5,1,Milk);R(u-7,v+4,3,1,Lilac);P(u-9,v+5,Lilac);
    P(u-5,v+9,Navy);P(u+5,v+9,Navy);
}
static void butterfly(Canvas*c,int t){
    static const int bx[]={31,33,32,31,33,31,27,27,30,31};
    static const int by[]={13,12,16,20,18,14,11,9,11,13};
    int p=t/4,f=t%4,x=(bx[p]*(4-f)+bx[p+1]*f)/4,y=(by[p]*(4-f)+by[p+1]*f)/4;
    int body=19+(t>=10&&t<23),reach=y>=15,wide=t%4!=1;
    stance(c,body,20+reach,16,32,4,reach?0:3);
    eye(c,body-5,22,0);eye(c,body+5,21,0);R(body+1,26,2,1,Deep);
    if(reach)R(body+10,19,2,3,Light);
    if(wide){
        R(x-4,y-2,3,3,Berry);R(x+2,y-2,3,3,Berry);
        R(x-3,y-3,2,3,Rose);R(x+2,y-3,2,3,Rose);
        R(x-3,y+1,3,2,Lilac);R(x+1,y+1,3,2,Lilac);
        P(x-2,y-1,Sun);P(x+2,y-1,Sun);
    }else{
        R(x-2,y-4,2,6,Rose);R(x+1,y-4,2,6,Berry);
        P(x-1,y-3,Milk);P(x+1,y+1,Lilac);
    }
    R(x,y-2,1,4,Navy);P(x-1,y-4,Navy);P(x+1,y-4,Navy);
    if(f>=2){P(x+6,y+2,Sun);P(x+4,y+4,Cloud);}
}
static void dangle(Canvas*c,int t){
    static const int sway[]={0,0,1,1,2,2,1,0,-1,-2,-1,0};
    int x=20+sway[t],y=17+(t>=3&&t<8),q=t/3;
    for(int i=0;i<4;i++){
        int e=x+(int[]){-7,-3,2,5}[i],k=(q+(i>=2))%3-1;
        R(e,y+12,2,3,Shell);R(e+k,y+14,2,2+(i+q)%3,Shell);
    }
    R(x-10,y+5,4,4,Shell);R(x-10,y+8,3,4+(q%2),Shell);
    R(x+6,y+6,4,4,Shell);R(x+8,y+8,2,5-(q%2),Shell);
    R(x-7,y+1,14,13,Shell);R(x-5,y,10,2,Shell);
    R(x-7,y+13,14,1,0xe47654);
    R(x-5,y+2,3,1,Deep);R(x+3,y+2,3,1,Deep);
    eyes(c,x,y+4,t==6?1:0);R(x-1,y+8,2,2+(q%2),Ink);
}
static void tumble(Canvas*c,int t){
    // Inverse-map every pixel of the whole dangling pose. Fixed-point turns
    // accelerate from a wobble to a roll, ending head to the right, feet left.
    static const int turn[18][2]={
        {256,0},{255,22},{247,66},{224,124},{175,187},{96,237},
        {-18,255},{-139,215},{-230,112},{-255,-27},{-196,-165},{-66,-247},
        {88,-241},{207,-150},{255,-18},{224,124},{124,224},{0,256}
    };
    Canvas seed={0};dangle(&seed,0);
    int cs=turn[t][0],sn=turn[t][1],yc=(t==0||t>=16)?49:47;
    // The pivot is (19.5,24.5) in the source; multiply coordinates by 512.
    for(int y=0;y<MPH;y++)for(int x=0;x<MPW;x++){
        int dx=2*x-39,dy=2*y-yc;
        int u=39*256+dx*cs+dy*sn+256,v=49*256+dy*cs-dx*sn+256;
        if(u>=0&&u<MPW*512&&v>=0&&v<MPH*512)memcpy(c->rgba[y][x],seed.rgba[v/512][u/512],4);
    }
    if(t>=3&&t<17){
        int k=(t/2)%4;
        R(4+k,13+2*k,4,1,Cloud);P(3+k,12+2*k,Lilac);
        R(32-k,24+2*k,4,1,Cloud);P(36-k,25+2*k,Lilac);
    }
}
static void crossEye(Canvas*c,int x,int y){
    P(x-1,y-1,Ink);P(x+1,y-1,Ink);P(x,y,Ink);P(x-1,y+1,Ink);P(x+1,y+1,Ink);
}
static void sprawl(Canvas*c,int s,int face){
    int y=26+s;
    R(11-s,y,16+2*s,2,Shell);R(23,y-1,5+s/2,2,Shell);
    R(9-s,y+2,20+2*s,33-(y+2),Shell);R(8-s,33,24+2*s,2,Shell);
    R(10-s,34,20+2*s,1,0xe47654);
    R(8-s,32,4,4,Deep);R(7-s,32,3,3,Shell);R(12-s,34,4,2,Shell);
    R(23+s,34,4,2,Shell);R(28+s,32,4,4,Shell);
    R(13-s,30+s/2,5,2,Deep);R(13-s,30+s/2,4,1,Light);
    if(face==1){crossEye(c,20,y+3);crossEye(c,27,y+2);}
    else {eye(c,19,y+2,3);eye(c,26,y+1,face==2?0:3);}
    R(23,y+5+(s==0),face==1?2:3,1,Ink);
}
static void thud(Canvas*c,int t){
    int s=(7-t)/2;
    sprawl(c,s,t>=5?1:0);
    if(t<7){
        int u=3-t/2,v=30-t/2,w=t<3?5:3;
        puff(c,u,v,w,0xd4ab89,Milk);puff(c,MPW-u-w,v-1,w,0xd4ab89,Milk);
        if(t<4){R(5+t,23+t,2,1,Sun);R(33-t,22+t,2,1,Sun);P(3,25+t,0xd4ab89);}
    }
}
static void stars(Canvas*c,int t){
    static const int xs[]={9,10,12,15,18,22,26,29,30,29,27,24,20,16,12,10};
    static const int ys[]={20,18,17,16,15,15,16,17,19,21,22,23,23,23,22,21};
    int k=(t+8)%16,trail=(t+14)%16;
    glint(c,xs[t],ys[t],2,Sun);P(xs[t],ys[t]+2,0xd58a36);
    glint(c,xs[k],ys[k],1,Lilac);P(xs[trail],ys[trail],Cloud);
}
static void rise(Canvas*c,int t){
    if(t<2){
        sprawl(c,0,t==0?1:2);
        if(t==0)stars(c,15);else glint(c,14,20,1,Sun);
        return;
    }
    static const int xs[]={20,20,21,21,21,20,19,20,20,20};
    static const int ys[]={26,26,25,24,23,22,21,19,20,20};
    int x=xs[t],y=ys[t],w=t<5?26-2*t:16;
    stance(c,x,y,w,t<4?33:32,t<5?6:4,t<5?6:4);
    eyes(c,x+(t<5?5-t:0),y+2,t<4?3:t<6?2:0);
    if(t<=5)R(x+(t<5?3:0),y+6,2,1,Deep);
    if(t==2)P(12,18,Sun);
    if(t==5||t==6){R(5,y+1,3,1,Cloud);R(32,y-1,3,1,Cloud);}
}
// Reach up, lock the upper hand, then haul the body past it. The host
// translates the whole climb and can run this same cycle in reverse.
static void climb(Canvas*c,int t){
    static const int grip[]={24,21,17,13,11,11,13,15,17,19,21,23};
    int n=t%6,x=20+(int[]){1,1,1,0,-1,-1,-1,-1,-1,0,1,1}[t];
    int y=18+(int[]){0,0,1,2,2,1}[n],b=30+(n==3||n==4);
    for(int i=0;i<4;i++){
        int q=(t+(int[]){6,4,10,0}[i])%12;
        int u=x+(int[]){-8,-4,2,6}[i],s=i<2?-1:1;
        int h=(int[]){5,5,4,3,2,2,2,3,4,4,5,5}[q];
        R(u,b-1,2,h,Shell);R(u-(s<0),b+h-1,3,1,Light);
        if(h==2)P(u+(s<0?-1:2),b,Shell);
    }
    for(int i=0;i<2;i++){
        int q=(t+6*i)%12,v=grip[q],s=i?1:-1;
        int u=x+s*(10+(q<4)),elbow=y+4;
        R(x+(i?7:-11),elbow-1,4,4,Shell);
        R(u-1,v+1,3,elbow+2-v,Shell);
        R(u-2,v,5,3,Shell);R(u-1,v-1,3,2,Light);
        if(q==4||q==5){R(u-2,v+2,5,1,Deep);glint(c,u+s*4,v-2,1,Sun);}
        if(q>=1&&q<=3)R(u+s*4,v+4,1,4,Cloud);
    }
    R(x-8,y,16,b-y,Shell);R(x-8,b-1,16,1,0xe47654);
    eyes(c,x,y+1,n==1?1:0);R(x-1,y+5,2,1+(n>=3),Ink);
}
// Keep the feet planted as the near arm hooks down to the baseline.
static void pluck(Canvas*c,int t){
    static const int dip[]={0,1,2,3,4,4,4,3,3,4,4,3,2,1,0,0};
    int d=dip[t],tug=t>=6&&t<=11,x=20+d/2-(tug&&d==3),y=20+d;
    int u=30+d/2-(t>=5?2:0),v=24+2*d+(t>=5&&t<10);
    if(t>=11)v=30-(t-11)/2;
    stance(c,20,y,16,32+d/2,3-d,4);
    R(26,y,2+d/2,7,Shell);R(28,y+4,3,v-y-2,Shell);
    R(u-2,v-1,5,3,Shell);R(u-2,v,4,2,Light);
    if(t<6){R(u-2,v+1,2,2,Light);P(u+2,v+2,Light);}
    else R(u-1,v+2,3,1,Deep);
    eyes(c,x+1,y+2+(d>2),tug&&d==3?3:0);
    R(x+1,y+6,3,1,Ink);
    if(tug){int k=(t-6)%3;R(34+k,v-3,2,1,Sun);P(34+k,v-5,Sun);}
    if(t==12||t==13)glint(c,35,26-(t-12)*2,2,Sun);
}
// The glyph belongs to the host. Both the bite and the little jet below
// meet it at (27,26) from the upper left (+7,-10 from the floor pivot).
static void bite(Canvas*c,int t){
    int g=(int[]){0,1,2,3,3,4,4,4,3,1,0,0}[t],y=20-(g+1)/2+(t==9);
    stance(c,20,y,16,32,4+g/2,29-y);
    eyes(c,20,y+1,t>=9?3:0);
    R(13,y+6,3,1,Light);
    R(27,25-g,3,g+2,Shell);R(27,27,3,g+1,Shell);
    R(25-g/2,26-g,5+g/2,2*g+1,Ink);
    if(g>=2){
        R(24-g/2,27-g,2,2*g-1,Ink);
        R(26,26-g,2,1,Milk);R(24,26+g,4,1,Rose);P(25,25+g,Rose);
    }
    if(t==9||t==10){R(32,24,3,1,Sun);R(31,21,1,2,Sun);P(33,27,Sun);}
}
static void chew(Canvas*c,int t){
    int n=t%5,d=(int[]){0,1,2,2,1}[n],s=t/5%2?1:-1,y=20+d;
    stance(c,20,y,16,32,2-d,2-d);
    eyes(c,20,y+1,d==2?2:t<2?3:0);
    for(int i=-1;i<=1;i+=2){
        int w=4+(i==s?d+1:0),x=i<0?16-w:24;
        R(x,26,w,5,Light);R(x+1,25,w-2,7,Light);
        R(x+1,27,w-2,1,0xffae88);R(x+1,31,w-2,1,Deep);
    }
    int u=19+s*(d==2);
    R(u,27,3,1+(d==0),Ink);if(d==2)P(u-1,26,Ink);
    if(n==2||n==3){int a=20+14*s;R(a-1,27,3,1,Sun);P(a-s,25,Sun);}
}
static void spit(Canvas*c,int t){
    int blow=t>=2&&t<9,x=20-(t<2)+(t>=7&&t<=9),y=20+(t==2||t==3);
    stance(c,x,y,16,32,4-blow*2,4+blow*4);
    eyes(c,x+1,y+2,t<2?3:t<6?1:t>=10?2:0);
    if(t<10){
        int d=t<3?3:t<5?2:1;
        R(14-d,25,4+d,5,Light);R(15-d,24,2+d,7,Light);
        R(25,24,5,5,Shell);R(26,25,3,3,Ink);
        if(blow)P(27,26,Rose);
    }
    if(blow){
        int u=29+t;
        R(u,24,3,1,Lagoon);R(u-1,28,3,1,Cloud);
        if(t<6){P(u+2,23,Lagoon);P(u+1,29,Cloud);}
    }
    if(t>=10&&t<=12)glint(c,32,32-(t-10),1,Sun);
}
// Open the palm towards the viewer and give a second, smaller pat.
static void pat(Canvas*c,int t){
    static const int h[]={0,0,2,5,8,9,9,8,6,7,9,8,6,3,1,0};
    int d=h[t],y=20+(t==1)-(d>4),x=29+d/3,v=24-d;
    stance(c,20,y,16,32,4+d/3,4-d/3);
    eyes(c,20,y+2,d>=4?2:0);
    if(d>=4){
        R(14,y+6,3,1,0xffae88);R(24,y+6,3,1,0xffae88);
        R(19,y+6,3,2,Ink);P(20,y+7,Rose);
    }
    R(x-2,v+2,3,y+6-d/3-v,Shell);
    if(d){
        R(x-3,v,6,4,Shell);R(x-2,v-1,4,5,Light);R(x-1,v+1,2,2,Berry);
        for(int i=-2;i<=2;i+=2)P(x+i,v-(i==0),Deep);
    }
    if(d>=8){
        int p=t<9?t-4:t-9;
        glint(c,x+4,v-3-p,1+(d==9),Sun);R(x-5,v-3,2,1,Lagoon);P(x-4,v-5,Lagoon);
    }
}
static void shy(Canvas*c,int t){
    int d=t<5?t:t<17?5:21-t,y=20+d/2,peek=t>=10&&t<14;
    stance(c,20,y,16,32+d/4,5,5);
    eye(c,14,y+3,d>=3?3:0);eye(c,24,y+3,d>=3&&!peek?3:0);
    R(19,y+7,2,1,Deep);
    if(d)for(int i=-1;i<=1;i+=2){
        int u=i<0?12:25,x=i<0?8+d:28-d,v=y+7-d+(i>0&&peek?4:0);
        R(x-1,v+2,6,4,Deep);R(x-1,v+1,6,4,Shell);R(x,v,4,4,Light);
        R(x+1,v,2,1,0xffae88);
        R(u,y+6,3,2,Rose);P(u+1,y+6,0xffae88);P(u+2,y+7,0xffae88);
    }
    if(t>=6&&t<19){
        int u=24+(t-6)/3,v=13-(t-6)/2;
        if(t<9||t>16)glint(c,u,v+3,1,Rose);else heart(c,u,v);
    }
}
// Upright pirouette: project the feet and arms through a twelve-step
// turn. The near arm passes in front; don't roll the sprite like a tumble.
static void spin(Canvas*c,int t){
    static const int wave[]={0,4,7,8,7,4,0,-4,-7,-8,-7,-4};
    int a=t<2?0:t<14?t-2:0,cs=wave[(a+3)%12],sn=wave[a];
    int side=cs<0?-cs:cs,w=10+side*3/4,y=20+(t==1||t==15)-(a>0);
    int left=20-w/2,span=10*cs/8*(sn<0?-1:1);
    int near=20-span,far=20+span;
    for(int i=0;i<4;i++){
        int x=19+((int[]){-7,-3,3,7}[i]*cs+(i%2?3:-3)*sn)/8;
        R(x,31,2,5-(a&&i==1),Shell);
    }
    R(far-2,y+3-sn/3,5,4,Shell);
    R(left,y,w,12+(y<20),Shell);R(left,31,w,1,0xe47654);
    if(cs>=0){
        int x=20+sn+(t==1?-2:t==14?1:0);
        if(x-6>=left)eye(c,x-6,y+2,t>=14?2:0);
        if(x+5<left+w)eye(c,x+4,y+2,t>=14?2:0);
    }
    R(near-2,y+5,5,4,Shell);
    if(sn){R(near-2,y+8,5,1,Deep);R(near-1,y+5,3,1,Light);}
    if(a){
        int k=a%4;
        R(3+k,25,6-k,1,Cloud);R(31,28,3+k,1,Lilac);
        R(14+k*3,15,4,1,Sun);P(13+k*3,16,Sun);
    }else if(t>=14&&t<=16)glint(c,31,18-(t-14),2,Sun);
}
static void confetti(Canvas*c,int t){
    int n=t-4,up=n>=0&&n<12,y=t<4?20+t:up?18+n/4:20;
    stance(c,20,y,16,32,up?0:4,up?0:4);
    eyes(c,20,y+2,t<2||t>19?0:up?2:3);
    if(up){
        R(8,y-3,3,5,Shell);R(29,y-3,3,5,Shell);
        R(19,y+6,3,3,Ink);R(19,y+8,3,1,Rose);
    }
    if(n<0)return;
    // Small integer parabolas, with alternating face-on/edge-on paper.
    static const int colors[]={Rose,Lagoon,Sun,Lilac};
    for(int i=0;i<14;i++){
        int q=n-i%3;if(q<0)continue;
        int s=i%2?1:-1,k=i/2;
        int x=20+s*(10+(k-3)*q/3)+(q+k)%3-1;
        int v=16+q*(q-10-(3*k+i%2)%6)/4;
        if(x<1||x>38||v<1||v>33)continue;
        if(x>=12&&x<=27&&v>=y&&v<y+6)continue;
        int col=colors[(i+k)%4];P(x,v,col);
        if((q+i)%3)P(x+s,v+((q+i)%2),col);
        else P(x,v+1,col);
    }
    if(n<5){glint(c,6-n,14-n,1,Sun);glint(c,33+n,14-n,1,Sun);}
}
static void swish(Canvas*c,int t){
    int n=t%12,d=(int[]){0,1,2,3,3,2,0,-1,-2,-3,-3,-2}[n];
    int x=20+d,y=20+(n%6<2)-(n%6==4),s=n<6?1:-1;
    int hips=20+d/2;
    for(int i=0;i<4;i++){
        int u=20+(int[]){-8,-4,2,6}[i],kick=(i==(s<0?0:3)&&n%6>=2);
        R(u+d/2,31,2,3,Shell);
        if(kick)R(u+d/2+(s<0?-2:0),33,4,1,Light);
        else R(u,33,2,3,Shell);
    }
    R(x-8,y,16,30-y,Shell);R(hips-8,30,16,2,Shell);R(hips-8,31,16,1,0xe47654);
    eyes(c,x,y+2,n%6<2?3:2);
    R(x-6,y+6,3,1,0xffae88);R(x+4,y+6,3,1,0xffae88);
    for(int i=-1;i<=1;i+=2){
        int u=i<0?x-12:x+8,v=y+4-i*d;
        R(u,v,4,4,Shell);R(u+(i>0?1:0),v-i*d,3,4,Shell);
    }
    int p=t%6;
    note(c,20-s*(13+p/2),16-p,t<12?Lagoon:Lilac);
    if(p>=2){R(19-s*14,30-p,3,1,Sun);P(20-s*13,28-p,Sun);}
}
#include "DayActs.inc"
#include "NightActs.inc"
#include "Polish.inc"
static void newPose(Canvas*c,int a,int t){
    if(a>=MPBubbles&&a<=MPPinwheel){mpDayPose(c,a-MPBubbles,t);return;}
    if(a>=MPScope&&a<=MPSparkler){mpNightPose(c,a-MPScope,t);return;}
    if(a==MPRope){mpRopePose(c,t);return;}
    switch(a){
    case MPBored:bored(c,t);break;
    case MPYawn:yawn(c,t);break;
    case MPStretch:stretch(c,t);break;
    case MPSniff:sniff(c,t);break;
    case MPTea:tea(c,t);break;
    case MPBook:book(c,t);break;
    case MPDrum:drum(c,t);break;
    case MPSneeze:sneeze(c,t);break;
    case MPUmbrella:umbrella(c,t);break;
    case MPButterfly:butterfly(c,t);break;
    case MPGrab:
        dangle(c,t);
        if(t>=2&&t<10){R(6+(t/3)%2,24,2,1,Lilac);P(7,22,Cloud);R(32+(t/3)%2,26,2,1,Cloud);}
        break;
    case MPTumble:tumble(c,t);break;
    case MPThud:thud(c,t);break;
    case MPStun:sprawl(c,0,t==13?2:1);stars(c,t);break;
    case MPRise:rise(c,t);break;
    case MPClimb:climb(c,t);break;
    case MPPluck:pluck(c,t);break;
    case MPBite:bite(c,t);break;
    case MPChew:chew(c,t);break;
    case MPSpit:spit(c,t);break;
    case MPPat:pat(c,t);break;
    case MPShy:shy(c,t);break;
    case MPSpin:spin(c,t);break;
    case MPConfetti:confetti(c,t);break;
    case MPSwish:swish(c,t);break;
    default:break;
    }
}
int MPPeriod(int a){
    static const int values[MPCount]={
        48,8,6,12,16,24,24,24,24,36,12,24,24,24,16,16,
        30,26,24,24,36,36,24,26,32,36,
        12,18,8,16,10,
        12,16,12,16,14,    // climb, pluck, bite, chew, spit
        16,22,18,24,24     // pat, shy, spin, confetti, swish
    };
    if(a>=MPBubbles&&a<=MPSparkler)return 36;
    if(a==MPRope)return 24;
    return (a<0||a>=MPCount)?1:values[a];
}
// Minimum occupied row over each complete loop, measured from all RGBA cels.
// tests.c recomputes every entry and rejects stale values when the art changes.
int MPTop(int a){
    static const unsigned char row[]={20,19,18,16,6,4,11,17,10,11,8,3,15,9,20,12,
        14,13,17,15,12,19,12,13,5,5,13,12,22,13,14,8,20,18,20,20,8,8,14,4,11,
        2,3,13,2,15,10,3,7,1,7,7,18,4,2,6,1,5};
    _Static_assert(sizeof(row)==MPCount,"check new cel bounds");
    return a>=0&&a<MPCount?row[a]:0;
}
int MPLift(int a,int t){
    const int jump[]={0,-1,-2,0,4,8,11,13,13,11,8,4,0,-2,-1,0};
    if(t<0) t=0;
    if(a==MPJump)return jump[t%16];
    if(a==MPRope)return mpRopeLift(t);
    if(a==MPRun)return t%3==1?2:0;
    if(a==MPWalk)return t%4==2?1:0;
    if(a==MPSkate)return 4;
    return 0;
}
static void classic(Canvas *c,int a,int t){
    int b=(t/3)%2, hop=MPLift(a,t), y=20-hop,x=20;
    int moving=a==MPRun||a==MPWalk, smile=0, wink=0;
    if(a==MPIdle){y+=(t>=8&&t<16)||(t>=29&&t<39);wink=(t==17||t==19||t==37);}
    if(a==MPSleep){y+=4+(t>=12&&t<27);wink=1;}
    if(a==MPWave)y+=(int[]){1,1,0,0,-1,-1,0,1,0,-1,0,0}[t];
    if(a==MPLove||a==MPWave||a==MPMagic||a==MPJump)smile=2;
    if(a==MPBeats||a==MPKeys){y+=b;x+=a==MPBeats?(t%12<6?1:-1):0;smile=3;}
    if(a==MPWork||a==MPCook||a==MPCowboy)y+=b;
    if(a==MPSkate)y+=1+b;
    if(a==MPLens||a==MPCowboy)wink=t>=11&&t<16;
    int bottom=32-(hop>0?hop:0)+(a==MPSleep?2:0),h=bottom-y;
    for(int i=0;i<4;i++){
        int fx=x+(int[]){-8,-4,2,6}[i],dy=0,dx=0;
        if(moving){int n=(t+(i%2?MPPeriod(a)/2:0))%MPPeriod(a);
            dx=a==MPWalk?(int[]){-1,0,1,1,1,0,-1,-1}[n]:(int[]){-2,0,2,2,0,-2}[n];
            dy=n<MPPeriod(a)/2? (a==MPRun?2:1):0;}
        if(a==MPJump&&hop>0){dx=i<2?-1:1;dy=i%2;}
        if(a==MPBall&&i==3&&t<4){dx=2;dy=1;}
        int len=36-bottom-dy-(hop>0?hop:0);
        R(fx,bottom-1,2,2,Shell);R(fx+dx,bottom+1,2,len-1,Shell);
    }
    // Arms / body; keep the four feet and wide square silhouette readable at 32 pt.
    int left=4,right=4;
    if(a==MPJump||a==MPLove)left=right=hop<0?5:1;
    if(a==MPWave)right=(int[]){4,3,1,0,-1,0,2,1,-1,0,2,4}[t];
    if(a==MPBeats||a==MPCowboy)right=1+b*2;
    if(a==MPBeats)left=3-b*2;
    if(moving){left=3+t%MPPeriod(a)*2/MPPeriod(a)*2;right=8-left;}
    if(a==MPMagic)right=5-b;
    if(a==MPSleep)left=right=5;
    R(x-12,y+left,4,4,Shell);R(x+8,y+right,4,4,Shell);
    if(a==MPWave||a==MPJump||a==MPLove){R(x+10,y+right-2,2,3,Shell);if(a!=MPWave)R(x-12,y+left-2,2,3,Shell);}
    if(a==MPWave && b){R(x+13,y-2,2,1,Sun);R(x+14,y+1,2,1,Sun);}
    R(x-8,y,16,h,Shell);R(x-8,bottom-1,16,1,0xe47654);
    int gy=y+(a==MPSleep?3:2),gx=x+(moving||a==MPBall||a==MPSkate?1:0);
    if(a==MPIdle){gx+=t>=6&&t<15?1:t>=26&&t<37?-1:0;}
    if(a==MPBall&&t>=4&&t<12)--gy;
    if(a==MPLens)gx+=t>=10&&t<18?1:0;
    if(a==MPJump)wink=(t==2||t==13);
    eye(c,gx-6,gy,wink?1:smile);eye(c,gx+4,gy,wink?1:smile);
    if(a==MPIdle&&t>=21&&t<31){R(19,y+6,2,1,Deep);P(21,y+5,Deep);}
    if(a==MPWave){R(19,y+6,3,2,Ink);R(20,y+7,2,1,Rose);}
    if(a==MPSleep){int d=(t%18)/3;d=d>3?6-d:d;int x0=x+7+d/2,y0=gy+2-d;
        R(x0,y0,2+d,2+d,0x77beb8);R(x0,y0,2+d,1+d,Cloud);P(x0,y0,Milk);}
    if(a==MPLove||a==MPWave){R(x-7,gy+3,3,1,0xffae88);R(x+4,gy+3,3,1,0xffae88);}
    switch(a){
    case MPLove:
        if(t<21){heart(c,x+(t/5)%2,y-9-t/3);if(t>5){glint(c,x-8,y-8,t%3,Sun);glint(c,x+8,y-12,1,Milk);}}
        else {glint(c,x,y-12,1,Sun);P(x-2,y-16,Rose);P(x+3,y-15,Rose);} break;
    case MPBeats:
        phones(c,x,y); note(c,x-13,y-4-(t/3)%5,Lagoon); note(c,x+12,y-4-(t/3+3)%6,Sun);break;
    case MPSkate:
        R(9,31,22,2,Berry); R(8,30,3,2,Berry);R(29,30,3,2,Berry);R(9,31,21,1,0xe95e86);
        for(int j=12;j<=25;j+=13){R(j,33,3,3,Sun);P(j+1+b,34,Bark);}
        R(2+t%4,y+8,4,1,Cloud);R(5-t%4,y+12,3,1,Lagoon);break;
    case MPMagic:{
        R(x-10,y-1,20,2,Navy);R(x-7,y-3,14,2,Lilac);R(x-6,y-6,12,3,0x5a479e);
        R(x-5,y-9,8,4,0x5a479e);R(x-8,y-10,7,2,0x5a479e);R(x-9,y-9,2,2,0x5a479e);
        P(x-4,y-8,Milk);glint(c,x+1,y-5,1,Sun);P(x-4,y-4,Lilac);P(x+4,y-5,Milk);
        for(int j=0;j<5;j++)R(x+10+j,y+6-j-b,2,2,Navy);
        glint(c,x+15,y+1-b,1+t%3,Sun);glint(c,x+11,y-4-t%5,1,Milk);P(x+17,y-5,Lilac);P(x+13,y-7,Sun);break;}
    case MPSleep:{
        int sx=26+t/12,sy=y-5-t%12/3;
        R(sx,sy,4,1,Lilac);P(sx+2,sy+1,Lilac);P(sx+1,sy+2,Lilac);R(sx,sy+3,4,1,Lilac);
        if(t%12>4){R(sx+5,sy-5,3,1,Cloud);P(sx+6,sy-4,Cloud);R(sx+5,sy-3,3,1,Cloud);}
        R(x-10,bottom-2,20,2,Deep);R(x-8,bottom-3,4,3,Shell);R(x+4,bottom-3,4,3,Shell);break;}
    case MPKeys:
        phones(c,x,y); R(12,31,23,2,Navy);R(13,33,2,3,Cloud);R(32,33,2,3,Cloud);
        for(int i=0;i<7;i++){int xx=13+i*3;R(xx,30,3,2,i==3+b?Lagoon:Milk);P(xx+2,30,Navy);}
        R(14,27+b,4,2,Deep);R(24,28-b,4,2,Deep);note(c,31,13-t%6,Lagoon);break;
    case MPCowboy:{
        hat(c,x,y);int ox=30+(t%12<6?0:-3),oy=7+(t%12<6?0:2);
        R(31,y+2,1,5,Sun);R(31,oy+4,1,y-oy-2,Sun);
        R(ox-5,oy-4,11,1,Sun);R(ox-5,oy+4,11,1,Sun);
        for(int i=-1;i<=1;i+=2){R(ox+7*i,oy-2,1,5,Sun);P(ox+6*i,oy-3,Sun);P(ox+6*i,oy+3,Sun);}break;}
    case MPLens:{
        R(x-9,y-1,18,2,Ink);R(x-6,y-5,12,4,Ink);R(x-6,y-3,12,2,Tan);
        int lx=x+5+(t/6)%2,ly=gy+1;
        R(lx-3,ly-4,6,1,Navy);R(lx-3,ly+3,6,1,Navy);
        R(lx-4,ly-3,1,6,Navy);R(lx+3,ly-3,1,6,Navy);
        for(int i=0;i<4;i++)R(lx+2+i,ly+2+i,2,2,Navy);
        R(lx-2,ly-2,4,4,Ink);R(lx-2,ly-2,1,2,Cloud);P(lx-1,ly-2,Milk);break;}
    case MPCook:{
        R(x-7,y-6,14,6,Milk);R(x-8,y-8,16,4,Milk);R(x-6,y-9,12,2,Milk);R(x-3,y-11,6,3,Milk);
        R(x-7,y-1,14,1,Cloud);R(x+10,y+6,8,1,Navy);R(x+13,y+5,6,1,Cloud);
        int flip=(int[]){0,0,1,3,6,8,9,9,7,5,2,0,0,1,0,0,0,0,1,2,2,1,0,0}[t];
        int q=x+14+(flip>5),v=y+3-flip;
        R(q-2,v,6,1,Milk);R(q-1,v-1,4,3,Milk);R(q,v-2,2,2,Sun);
        if(t==11||t==12){P(x+12,y+1,Sun);P(x+18,y+2,Sun);}break;}
    case MPBall:{
        const int arc[]={0,2,4,6,7,8,9,9,9,9,8,7,6,4,2,0};
        int fx=x+9+arc[t]/2,fy=30-arc[t];
        R(fx+1,fy,4,6,Milk);R(fx,fy+1,6,4,Milk);R(fx+2,fy+2,2,2,Ink);
        if(b){P(fx+1,fy+1,Ink);P(fx+4,fy+1,Ink);P(fx+4,fy+4,Ink);P(fx+1,fy+4,Ink);}
        else {P(fx+3,fy,Ink);P(fx+3,fy+5,Ink);P(fx,fy+3,Ink);P(fx+5,fy+3,Ink);}break;}
    case MPWork:{
        R(12,y-5,16,5,Sun);R(14,y-7,12,2,Sun);R(17,y-8,6,7,0xd58a36);R(18,y-8,4,6,Sun);
        R(11,y-2,18,2,0xd58a36);R(10,y-1,20,2,Sun);R(19,y-6,2,4,Milk);R(18,y-5,4,2,Milk);
        int yy=(int[]){24,22,19,17,17,19,23,27,29,29,27,26,26,26,25,25}[t];
        R(31,yy,2,6,Bark);R(28,yy,8,3,0x8199ac);R(28,yy,2,3,Cloud);
        R(30,yy+3,3,2,Light);P(31,yy+3,Milk);
        if(t>=7&&t<=11){glint(c,36,30-(t-7),1,Sun);P(34,27-(t-7),Milk);}break;}
    default:break;
    }
}
#include "Chores.inc"
#include "Lounge.inc"
void MPLoungeRender(Canvas *c,int mode,int tick){
    memset(c,0,sizeof *c);
    mpSofaPose(c,(mode>=0&&mode<3)?mode:0,tick>=0?tick%48:0);
    mpShellFinish(c);
}
void MPHouseRender(Canvas *c,int mode,int tick,int facing){
    if(mode<3){MPLoungeRender(c,mode,tick);return;}
    int t=tick<0?0:tick%48;
    memset(c,0,sizeof *c);
    if(mode==6){
        classic(c,MPWalk,t%8);
        int y=26-(t%4==2);
        R(14,y,14,7,Navy);R(15,y,13,6,Lagoon);R(16,y+1,11,1,Milk);
        R(14,y,2,7,0x267b76);R(20,y+3,4,1,Sun);
        R(12,y+2,5,3,Light);R(25,y+2,5,3,Light);
    }else mpChorePose(c,mode-3,t);
    mpShellFinish(c);
    if(facing<0)for(int j=0;j<MPH;j++)for(int i=0;i<MPW/2;i++){
        uint8_t px[4],*p=c->rgba[j][i],*q=c->rgba[j][MPW-1-i];
        memcpy(px,p,4);memcpy(p,q,4);memcpy(q,px,4);
    }
}
void MPRender(Canvas *c,int a,int tick,int facing){
    memset(c,0,sizeof *c);
    int t=tick>=0?tick%MPPeriod(a):0;
    if(a>=MPBored&&a<MPCount)newPose(c,a,t);
    else classic(c,a,t);
    mpActDetails(c,a,t);
    if(facing<0)for(int j=0;j<MPH;j++)for(int i=0;i<MPW/2;i++){
        uint8_t px[4],*p=c->rgba[j][i],*q=c->rgba[j][MPW-1-i];
        memcpy(px,p,4);memcpy(p,q,4);memcpy(q,px,4);
    }
}
