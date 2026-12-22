// Original 152x84 pixel sky. Geometry and progress never depend on editor content.
#pragma once
#define MPAtlasCount 6
typedef struct { int action,color,count; CGPoint stars[10]; int extraA,extraB; } MPChart;
static const MPChart mpCharts[MPAtlasCount]={
 {MPLove,0xff94ae,8,{{76,20},{61,10},{45,16},{42,32},{76,57},{110,32},{107,16},{91,10}},0,0},
 {MPFirefly,0x82f1eb,9,{{43,30},{44,8},{63,20},{89,20},{108,8},{109,30},{101,48},{76,56},{51,48}},0,0},
 {MPPlane,0xffd980,6,{{34,27},{116,9},{91,54},{70,40},{55,54},{55,35}},1,5},
 {MPBubbles,0x88d8ff,10,{{32,34},{48,19},{73,18},{94,34},{106,32},{119,19},{116,40},{97,49},{68,56},{45,51}},0,0},
 {MPSparkler,0xe6b3ff,10,{{76,6},{86,23},{107,26},{92,39},{95,58},{76,49},{57,58},{60,39},{45,26},{66,23}},0,0},
 {MPStarLamp,0xffb477,7,{{41,30},{76,7},{111,30},{100,30},{100,55},{52,55},{52,30}},3,6}
};
static NSString *mpChartName(int i){return @[@"心跳",@"小墨",@"纸飞机",@"小鲸鱼",@"北极星",@"小橘的家"][i];}
static NSString *mpWish(int i){return @[@"你一来，星星就亮了。",@"找到了！是小墨的耳朵。",@"把今天的好消息寄给明天。",@"这片星海，够我们游好久。",@"迷路了就抬头，我在这里。",@"最亮的那扇窗，是给你留的。"][i];}
static unsigned mpChartFull(int i){return (1u<<mpCharts[i].count)-1u;}
static void mpSkyLine(RoomCanvas *c,int x,int y,int a,int b,int color,int dash){
    int k=MAX(abs(a-x),abs(b-y));if(!k)return;
    for(int i=0;i<=k;i++)if(!dash||i%4==0)roomRect(c,x+(a-x)*i/k,y+(b-y)*i/k,1,1,color);
}
static void mpNova(RoomCanvas *c,int x,int y,int col,int r){
    roomRect(c,x-r,y,2*r+1,1,col);roomRect(c,x,y-r,1,2*r+1,col);
    if(r>2)roomRect(c,x-1,y-1,3,3,col);
    roomRect(c,x,y,1,1,0xfffdeb);
}
static void mpNightLake(RoomCanvas *c){
    const int sky[]={0x101336,0x161940,0x1b2151,0x22275e,0x292d69,0x323576,0x413c81,0x57468b,0x775296,0xb06599,0xf38799};
    for(int y=0;y<=65;y++)roomRect(c,0,y,152,1,sky[MIN(10,y/6)]);
    for(int i=1;i<156;i++){
        int x=(29*i+11*i*i+31*(i/7))%152,y=(37*i+5*(i/3)+i*i)%59;
        if((x<31||x>121)&&i%9==0)mpNova(c,x,y,0x9aa8e2,1);
        else roomRect(c,x,y,1,1,i%4?0x6674a8:0xb1c5ef);
    }
    for(int y=-7;y<=7;y++)for(int x=-7;x<=7;x++)if(x*x+y*y<=46&&(x-3)*(x-3)+(y+2)*(y+2)>37)
        roomRect(c,134+x,14+y,1,1,0xffdfa4);
    for(int j=0;j<2;j++)for(int x=0;x<152;x++){
        int h=(int)(4.+4.*sin(.125*x+j*3.)+fabs(3.*cos(.31*x))+abs(x-76)*.095)-j*5;
        if(h>0)roomRect(c,x,66-h,1,h,j?0x21214f:0x39366d);
    }
    roomRect(c,0,66,152,18,0x1a2854);
    for(int j=0;j<18;j++){
        roomRect(c,0,66+j,152,1,j<2?0x835496:j<6?0x453976:j<12?0x293166:0x19234b);
        for(int i=0;i<8;i++)roomRect(c,(i*53+j*17)%152,66+j,2+(i*j%8),1,i%2?0x6d599e:0x323d79);
        roomRect(c,76-((j*9)%14),66+j,4+(j*17%11),1,j%3?0xfb9c9f:0xf8d3a8);
    }
    for(int x=0;x<152;x++){
        int h=MAX(0,MAX(38-x,x-111)/4+2+(x*5%3));roomRect(c,x,84-h,1,h,0x10152f);
        if(h>=7&&x%3==0)roomRect(c,x,83-h,1,1,x%2?0xffb264:0xfc91b3);
    }
    for(int i=0;i<8;i++){
        int x=(int[]){3,11,38,109,119,127,140,149}[i];
        for(int j=0;j<13;j++){
            int w=(j%4+j/3)/2;roomRect(c,x-w,62+j-(x%7),w*2+1,1,0x121831);
        }
    }
    roomRect(c,125,61,13,10,0x392944);roomRect(c,127,63,3,4,0xffdb86);
    roomRect(c,133,63,3,4,0xffb473);roomRect(c,134,54,2,5,0x372b4c);
    for(int i=0;i<=8;i++)roomRect(c,131-i,54+i,i*2+1,1,i==8?0xff9467:0x912f54);
}
// No display-loop bitmap creation. Only selections or a newly lit star update the chart.
static UIImage *mpChartImage(int page,unsigned lit,BOOL lake,BOOL rainbow){
    RoomCanvas pixels={0};RoomCanvas *c=&pixels;MPChart q=mpCharts[page];
    if(lake)mpNightLake(c);
    for(int i=0;i<q.count+(q.extraB>0);i++){
        int a=i==q.count?q.extraA:i,b=i==q.count?q.extraB:(i+1)%q.count;
        CGPoint p=q.stars[a],t=q.stars[b];BOOL on=(lit&(1u<<a))&&(lit&(1u<<b));
        int color=rainbow?mpCharts[i%MPAtlasCount].color:q.color;
        if(on||lake){
            if(on)mpSkyLine(c,p.x,p.y+1,t.x,t.y+1,0x382c61,0);
            mpSkyLine(c,p.x,p.y,t.x,t.y,on?color:0x898dda,!on);
        }
    }
    for(int i=0;i<q.count;i++){
        int x=q.stars[i].x,y=q.stars[i].y,color=rainbow?mpCharts[i%MPAtlasCount].color:q.color;
        if(lit&(1u<<i)){
            for(int k=-3;k<=3;k++)roomRect(c,x-3+abs(k),y+k,7-2*abs(k),1,0x633a71);
            mpNova(c,x,y,color,5);mpNova(c,x,y,0xfff8df,2);
        }else if(lake){
            for(int k=-3;k<=3;k++){
                int m=3-abs(k);roomRect(c,x-m,y+k,2*m+1,1,0x99bcff);
                if(m)roomRect(c,x-m+1,y+k,2*m-1,1,0x202354);
            }
            roomRect(c,x,y,1,1,0xd3eaff);
        }
    }
    if(lit==mpChartFull(page)){
        if(page==1){mpNova(c,62,35,0xffcc61,2);mpNova(c,90,35,0xffcc61,2);roomRect(c,74,40,5,2,0xff93ae);}
        if(page==3){mpNova(c,51,35,0xfdebc3,2);mpNova(c,65,10,0x76f2ff,1);mpNova(c,73,6,0x76f2ff,1);}
        if(page==5){roomRect(c,68,36,16,13,0xffce82);roomRect(c,75,36,2,13,0x684675);roomRect(c,68,42,16,1,0x684675);}
    }
    return mpRoomSlice(c,0);
}
// Touch samples are local to the collection board. Sweep instead of relying on
// individual move events; never bridge across excursions outside the control.
@interface MPStarBoard : UIControl
@property(nonatomic) int page;
@property(nonatomic) unsigned lit;
@property(nonatomic) CGPoint previous;
@property(nonatomic) BOOL insideBoard;
@property(nonatomic,copy) void (^changed)(MPStarBoard *);
@end
@implementation MPStarBoard
- (void)light:(unsigned)bits {
    unsigned fresh=bits&mpChartFull(_page)&~_lit;
    if(!fresh)return;
    _lit|=fresh;if(self.changed)self.changed(self);
}
- (void)trace:(CGPoint)p begin:(BOOL)begin {
    if(!CGRectContainsPoint(self.bounds,p)){_insideBoard=NO;return;}
    CGPoint a=begin||!_insideBoard?p:_previous;_previous=p;_insideBoard=YES;
    CGFloat dx=p.x-a.x,dy=p.y-a.y,d=dx*dx+dy*dy;
    unsigned bits=0;MPChart q=mpCharts[_page];CGFloat nearest=18.;
    for(int i=0;i<q.count;i++){
        CGFloat x=q.stars[i].x*self.bounds.size.width/152.-a.x;
        CGFloat y=q.stars[i].y*self.bounds.size.height/84.-a.y;
        CGFloat u=d>.001?mpClamp((dx*x+dy*y)/d,0.,1.):0.;
        CGFloat distance=hypot(x-dx*u,y-dy*u);
        if(d<=9.){
            if(distance<nearest){nearest=distance;bits=1u<<i;}
        }else if(distance<=12.)bits|=1u<<i;
    }
    [self light:bits];
}
- (BOOL)beginTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)event {[self trace:[t locationInView:self] begin:YES];return YES;}
- (BOOL)continueTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)event {[self trace:[t locationInView:self] begin:NO];return YES;}
- (void)endTrackingWithTouch:(UITouch *)t withEvent:(UIEvent *)event {if(t)[self trace:[t locationInView:self] begin:NO];_insideBoard=NO;}
- (void)cancelTrackingWithEvent:(UIEvent *)event {_insideBoard=NO;}
- (BOOL)accessibilityActivate {
    unsigned missing=mpChartFull(_page)&~_lit;
    if(!missing)return NO;
    [self light:missing&(~missing+1u)];return YES;
}
@end
