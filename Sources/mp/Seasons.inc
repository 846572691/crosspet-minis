// Index = northern meteorological season * 4 + local solar palette.
#include <time.h>
static inline int mpAlmanac(int month,int hour){
    return ((month+9)%12)/3*4+(hour<5||hour>=20?3:hour<9?0:hour<17?1:2);
}
#ifdef MP_SEASON_TEST
static int mpTestSky=-1;
#endif
static inline int mpSky(void){
#ifdef MP_SEASON_TEST
    if(mpTestSky>=0)return mpTestSky;
#endif
    static int key=1;static double until;
    double now=CACurrentMediaTime();
    if(now>=until){
        time_t t=time(NULL);struct tm stamp;
        if(localtime_r(&t,&stamp))key=mpAlmanac(stamp.tm_mon+1,stamp.tm_hour);
        until=now+10.;
    }
    return key;
}

// Compact tree, with petal, lime, maple and snow accents.
static void mpOrchard(RoomCanvas *c,int y,int h,int key){
    int s=key/4,night=key%4==3;
    int high=(int[]){0xffc3d5,0xcefa76,0xffcc52,0xf5fdff}[s];
    int low=(int[]){0xdf688e,0x239670,0xd84e2f,0x7195ba}[s];
    if(night)low=mpInlineMix(low,0x212344,1,3);
    int base=y+h-1,top=base-(h<10?5:h<16?8:11);
    RR(56,top+2,2,base-top-1,0x68434c);
    for(int i=-6;i<=6;i++){
        int a=mpInlineAbs(i),q=top+(a>4?2:a>2?1:0)+(i==2);
        int d=(s==3?1:2)+(a<5)+(h>10&&a<3);
        RR(57+i,q,1,d,low);RR(57+i,q,1,1+(i%3==0),high);
    }
    for(int i=0;i<4;i++){
        RP(62+i%2*3,y+1+i*(h-2)/4,high);
        RP(70+i*4,base-1-i%2,s==3?high:low);
    }
    if(s==3)RR(49,base,36,1,high);
}
