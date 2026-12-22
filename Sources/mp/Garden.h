#pragma once
#include <stdlib.h>
// Volatile edit pulses only. No text, ranges, document state or persistence.
typedef struct { int count; double last,next; } MPBloomState;
typedef struct { MPBloomState bloom; double now; int sky; } MPGardenSnapshot;
static inline BOOL mpGardenBloomEqual(MPBloomState a,MPBloomState b){
    return a.count==b.count&&a.last==b.last;
}
static void mpSeed(MPBloomState *b,double now){
    if(now-b->last>=14.)b->count=0;
    b->count=MIN(36,b->count+1);b->last=now;
}
// Only the 30 rows the meadow paints (canvas rows 54..83) are allocated and
// cleared, not the full 84-row room: petals, stems and the butterfly never
// reach above that. The per-frame CGImage stays, because the butterfly moves
// continuously (quantizing it to the 9 Hz tick would cost its smooth flight).
enum { MPMeadowTop=54, MPMeadowRows=30 };
typedef struct { uint8_t rgba[MPMeadowRows][152][4]; } MPMeadowCanvas;
static inline void meadowRect(MPMeadowCanvas *c,int x,int y,int w,int h,int color){
    for(int j=y;j<y+h;j++){
        if(j<MPMeadowTop||j>=MPMeadowTop+MPMeadowRows)continue;
        for(int i=x;i<x+w;i++){
            if(i<0||i>=152)continue;
            uint8_t *p=c->rgba[j-MPMeadowTop][i];p[0]=(color>>16)&255;p[1]=(color>>8)&255;p[2]=color&255;p[3]=255;
        }
    }
}
static void mpMeadowCanvasRelease(void *info,const void *data,size_t size){
    (void)data;(void)size;free(info);
}
static CGImageRef meadowImage(MPMeadowCanvas *c){
    const size_t bytes=(size_t)(152*MPMeadowRows*4);
    CGDataProviderRef dp=CGDataProviderCreateWithData(c,c->rgba,bytes,mpMeadowCanvasRelease);
    if(!dp){free(c);return NULL;}
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    if(!cs){CGDataProviderRelease(dp);return NULL;}
    CGImageRef cg=CGImageCreate(152,MPMeadowRows,8,32,152*4,cs,
                                kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big,
                                dp,NULL,false,kCGRenderingIntentDefault);
    CGColorSpaceRelease(cs);CGDataProviderRelease(dp);return cg;
}
static CGImageRef mpMeadow(MPBloomState b,double now,int key){
    MPMeadowCanvas *c=calloc(1,sizeof *c);
    if(!c)return NULL;
    int tick=(int)fmod(now*9.,3600.),season=key/4;
    static const int petal[4][3]={{0xff729d,0xffc5dd,0xf6a5ff},{0xffc442,0xffef92,0xff8473},
                                  {0xff7952,0xffc869,0xf06577},{0xb0eeff,0xbbadff,0xffffff}};
    static const int order[]={1,10,4,7,0,11,3,8,2,9,5,6};
    int n=(b.count+2)/3;
    for(int i=0;i<n;i++){
        int x=10+order[i]*12,h=8+i*5%6;
        int stage=MIN(3,b.count-3*i),y=82-h*stage/3;
        meadowRect(c,x-5,82,11,1,0x452947);
        meadowRect(c,x-1,y,3,82-y,0x185552);meadowRect(c,x,y,1,82-y,0xacf67e);
        for(int j=0;j<2;j++){
            int u=x+(j?1:-5),v=79+j;
            meadowRect(c,u,v,5,2,0x399669);meadowRect(c,u+j,v-1,4,1,0x96e96b);
        }
        if(stage==1)continue;
        int color=petal[season][i%3];
        if(stage==2){meadowRect(c,x-1,y-2,3,4,color);meadowRect(c,x,y-2,1,2,0xfff7cb);continue;}
        x+=(int)round(sin(tick*.45+i));
        for(int j=-4;j<=4;j++){
            int w=(int[]){3,4,4,3,1}[abs(j)];
            meadowRect(c,x-w,y+j,2*w+1,1,0x662b50);
            if(abs(j)<4)meadowRect(c,x-w+1,y+j,2*w-1,1,color);
        }
        meadowRect(c,x-2,y-2,2,1,0xfff5fa);meadowRect(c,x-1,y-1,3,3,0xa75939);
        meadowRect(c,x-1,y-1,3,2,0xffed75);meadowRect(c,x,y-1,1,1,0xffffea);
    }
    double age=now-b.last;
    if(age>=1.4){
        double phase=(age-1.4)*1.55;
        int x=76+(int)(60*sin(phase)),y=60+(int)(3*sin(3*phase));
        if(key%4==3){
            for(int i=0;i<3;i++){
                int u=i?76+(int)(61*sin(phase+2*i)):x,v=y+i*2;
                meadowRect(c,u-1,v-2,3,5,0xd69637);meadowRect(c,u-2,v-1,5,3,0xd69637);
                meadowRect(c,u-1,v-1,3,3,(tick+i)%4?0xfaef61:0xfffcce);meadowRect(c,u,v,1,1,0xffffff);
            }
        }else{
            int w=2+tick%4;
            for(int d=-1;d<=1;d+=2){
                int u=x+(d<0?-w:1);
                meadowRect(c,u,y-3,w,5,0x502952);meadowRect(c,u,y-2,w,3,0x50e7fa);
                meadowRect(c,x+(d<0?-2:1),y+1,2,2,0xff8cd3);
                meadowRect(c,x+2*d,y-2,1,1,0xffffff);
            }
            meadowRect(c,x,y-1,1,4,0x412948);
        }
    }
    return meadowImage(c);
}
