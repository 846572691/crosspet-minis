// 152 x 84 world shared by the room viewer and the bottom-anchored composer.
// The compact wall has three safe heights; furniture coordinates never change.
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#include <stdint.h>
#include <math.h>
#include <string.h>

typedef struct { uint8_t rgba[84][152][4]; } RoomCanvas;
// Actual capability of the screen showing this view (60 offscreen/in tests).
static inline NSInteger mpScreenHz(UIView *v){
    NSInteger hz=v.window.screen.maximumFramesPerSecond;
    return hz>=100?120:hz>0?hz:60;
}
static inline void roomRect(RoomCanvas *c,int x,int y,int w,int h,int color){
    for(int j=y;j<y+h;j++)for(int i=x;i<x+w;i++){
        if(i<0||i>=152||j<0||j>=84)continue;
        uint8_t *p=c->rgba[j][i];p[0]=(color>>16)&255;p[1]=(color>>8)&255;p[2]=color&255;p[3]=255;
    }
}
#define RR(x,y,w,h,rgb) roomRect(c,(x),(y),(w),(h),(rgb))
#define RP(x,y,rgb) RR(x,y,1,1,rgb)
#include "Furniture.inc"
static void mpInlineView(RoomCanvas *,int,int,int);
static void mpWall(RoomCanvas *c,int theme,int lit){
    const int dark=theme==2;
    const int wall=(int[]){0xffe1aa,0xffc7bb,0x58537e}[theme],band=(int[]){0xfbd79d,0xf8bdb4,0x534f77}[theme];
    const int wood=(int[]){0x9c5743,0x8c485a,0x383254}[theme],oak=(int[]){0xd38b52,0xc7776a,0x756093}[theme];
    const int trim=(int[]){0xfff1c5,0xffede1,0xab9ad1}[theme],line=dark?0x30284d:0x733f41;
    int curtain=(int[]){0x3a9890,0xc75479,0x3e517e}[theme],fold=(int[]){0x68b6a2,0xec8494,0x6576a9}[theme];
    RR(0,0,152,84,wall);
    for(int i=0;i<152;i+=6)RR(i,0,2,62,band);
    for(int j=0;j<61;j+=11)for(int i=4+(j%2)*6;i<150;i+=12){
        RP(i,j+3,trim);RP(i-1,j+2,trim);RP(i+1,j+2,trim);
    }
    RR(0,0,152,3,wood);RR(0,3,152,1,oak);RR(0,4,152,1,trim);
    RR(0,59,152,12,oak);RR(0,58,152,2,wood);RR(0,58,152,1,trim);
    for(int x=0;x<152;x+=8){RR(x,60,1,10,wood);RR(x+1,60,1,10,trim);}
    RR(0,68,152,3,wood);RR(0,68,152,1,oak);RR(0,70,152,1,line);
    for(int j=0;j<3;j++){
        int y=71+j*5;
        RR(0,y,152,5,oak);RR(0,y+4,152,1,wood);
        for(int x=(j%2)*13;x<152;x+=26){RR(x,y,1,4,wood);RR(x+3,y,11,1,dark?0x8c74ad:0xefab77);RR(x+13,y+2,6,1,wood);}
    }
    // Recessed double window with three different views, divided glazing,
    // gingham curtains and a deep wooden sill.
    RR(43,10,48,32,wood);RR(44,11,46,30,trim);
    mpInlineView(c,theme,12,28);
    for(int j=12;j<40;j++){
        memcpy(c->rgba[j][45],c->rgba[j][47],8);
        memcpy(c->rgba[j][88],c->rgba[j][87],4);
    }
    RR(66,11,2,29,trim);RR(45,28,44,1,trim);
    for(int s=0;s<2;s++){
        for(int y=11;y<=39;y++){
            int w=y<30?12-(y-11)*8/19:5+(y-30)/3;
            int x=s?93-w:41;
            RR(x,y,w,1,curtain);RR(s?x+2:x+w-4,y,2,1,fold);RP(s?x:x+w-1,y,trim);
        }
        RR(s?87:40,29,7,2,0xffba59);
    }
    RR(40,8,54,2,line);RR(42,8,50,1,oak);RR(39,7,3,4,wood);RR(92,7,3,4,wood);
    RR(39,40,56,3,wood);RR(39,40,56,1,trim);RR(42,43,50,1,oak);
    // Brass dome pendant and clock.
    RR(29,4,1,10,line);RR(27,13,5,3,wood);
    for(int j=0;j<6;j++)RR(26-j,15+j,7+2*j,1,j==5?wood:0xe17b4e);
    RR(22,19,15,1,0xffb654);RR(27,21,5,2,lit?0xfffdce:trim);RR(28,23,3,1,lit?0xfff18f:oak);
    if(lit){RR(29,26,1,3,0xfff3c0);RP(23,25,trim);RP(35,25,trim);}
    for(int j=-8;j<=8;j++)for(int i=-8;i<=8;i++){
        int d=i*i+j*j;if(d<=69)RP(109+i,17+j,d>48?wood:0xffefbb);
    }
    RR(109,12,1,6,line);RR(110,17,3,1,line);RP(113,18,line);RP(109,17,0xe3704b);
    // Framed family portrait, orange and leaf. A bookshelf full of souvenirs.
    RR(5,12,14,18,wood);RR(6,13,12,16,trim);RR(7,14,10,14,dark?0x7972ba:0x65afaf);
    RR(8,19,8,6,0xf98959);RR(9,18,6,8,0xf98959);RR(12,16,3,2,0x307768);
    RP(10,21,0x482c3e);RP(14,21,0x482c3e);RP(12,23,0xffd48c);
    RR(100,41,25,2,wood);RR(102,43,3,2,oak);RR(120,43,3,2,oak);
    RR(102,33,7,8,line);RR(103,34,5,6,trim);RR(104,36,3,2,0xfb8860);
    RR(111,35,6,6,curtain);RR(113,32,2,4,curtain);RR(112,36,1,3,trim);
    RR(119,33,2,8,0xcf5c69);RR(121,31,3,10,oak);RR(121,33,3,1,trim);
    // Suspended trailing pothos and a row of warm fairy lights.
    for(int i=0;i<12;i++){RP(136-i/2,4+i,line);RP(136+i/2,4+i,line);}
    RR(129,16,15,2,wood);RR(130,18,13,5,0xb05b46);RR(131,22,11,2,wood);RR(131,18,8,2,0xe99861);
    for(int i=0;i<6;i++){
        int x=126+i*4,y=13+i%3;RR(x,y,4,3,0x216454);RR(x+1,y-1,3,2,0x7bb858);
        if(i==0||i==5||i==3)for(int k=0;k<3+(i==0);k++){
            int v=17+4*k;RR(x+1,v,1,5,0x266055);RR(x-1+(k%2)*2,v+2,3,3,0x368766);RP(x+k%2,v+2,0x9dcc6d);
        }
    }
    for(int i=0;i<28;i++){
        int y=26+i*(28-i)/36;RP(98+i,y,wood);
        if(i%6==1){RR(98+i,y+1,2,2,lit?0xffaf35:oak);RP(99+i,y+2,lit?0xfff5b8:trim);}
    }
}
#include "InlineWall.inc"
#undef RR
#undef RP
static UIImage *mpRoomSlice(const RoomCanvas *c,int top){
    int h=84-top;
    NSData *raw=[NSData dataWithBytes:&c->rgba[top][0][0] length:152*h*4];
    CGDataProviderRef dp=CGDataProviderCreateWithCFData((__bridge CFDataRef)raw);
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    CGImageRef cg=CGImageCreate(152,h,8,32,152*4,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big,dp,NULL,false,kCGRenderingIntentDefault);
    CGColorSpaceRelease(cs);CGDataProviderRelease(dp);
    if(!cg)return nil;
    UIImage *im=[UIImage imageWithCGImage:cg];CGImageRelease(cg);return im;
}
// Both room caches live at file scope so a memory warning can drop them
// (mpRoomArtClearCaches). Only this file's two lookups touch them.
static UIImage *mpRoomPictures[3][2][2];
static int mpRoomPicturesSky[3][2];
static UIImage *mpInlineRooms[3][2][3];
static int mpInlineRoomsSky[3][2][3];
// Drop every cached room bitmap. Sky stamps return to 0, so the first lookup
// afterwards re-validates against mpSky() and rebuilds an identical image.
static inline void mpRoomArtClearCaches(void){
    for(int t=0;t<3;t++)for(int l=0;l<2;l++){
        for(int f=0;f<2;f++)mpRoomPictures[t][l][f]=nil;
        mpRoomPicturesSky[t][l]=0;
        for(int s=0;s<3;s++){mpInlineRooms[t][l][s]=nil;mpInlineRoomsSky[t][l][s]=0;}
    }
}
static UIImage *mpRoomImage(int theme,BOOL light,BOOL full){
    theme=theme==1?1:theme==2?2:0;
    if(full&&mpRoomPicturesSky[theme][!!light]!=mpSky()){
        mpRoomPicturesSky[theme][!!light]=mpSky();mpRoomPictures[theme][!!light][1]=nil;
    }
    UIImage *cached=mpRoomPictures[theme][!!light][!!full];if(cached)return cached;
    RoomCanvas c={0};if(full)mpWall(&c,theme,light);roomFurniture(&c,theme,light);
    return mpRoomPictures[theme][!!light][!!full]=mpRoomSlice(&c,full?0:40);
}
enum { MPBareRoom=84 };
static const int mpWallCuts[]={22,30,40};
static CGRect mpInlineRoomFrame(CGRect furniture,int cut){
    if(cut==MPBareRoom)return furniture;
    CGFloat h=(84-cut)*CGRectGetWidth(furniture)/152.;
    return CGRectMake(furniture.origin.x,CGRectGetMaxY(furniture)-h,furniture.size.width,h);
}
static int mpInlineWallCut(CGRect furniture,CGFloat clearBelow){
    for(int i=0;i<3;i++)if(CGRectGetMinY(mpInlineRoomFrame(furniture,mpWallCuts[i]))>=clearBelow)return mpWallCuts[i];
    return MPBareRoom;
}
static UIImage *mpInlineRoomImage(int theme,BOOL light,int cut){
    int slot=cut==22?0:cut==30?1:cut==40?2:-1;
    if(slot<0)return mpRoomImage(theme,light,NO);
    theme=theme==1?1:theme==2?2:0;
    if(mpInlineRoomsSky[theme][!!light][slot]!=mpSky()){
        mpInlineRoomsSky[theme][!!light][slot]=mpSky();mpInlineRooms[theme][!!light][slot]=nil;
    }
    UIImage *im=mpInlineRooms[theme][!!light][slot];if(im)return im;
    RoomCanvas c={0};mpInlineWall(&c,theme,light,cut);roomFurniture(&c,theme,light);
    return mpInlineRooms[theme][!!light][slot]=mpRoomSlice(&c,cut);
}
static UIImageView *mpFurnishing(void){
    UIImageView *v=[UIImageView new];v.opaque=NO;v.userInteractionEnabled=NO;
    v.isAccessibilityElement=NO;v.accessibilityElementsHidden=YES;
    v.layer.magnificationFilter=kCAFilterNearest;v.layer.minificationFilter=kCAFilterNearest;
    return v;
}
