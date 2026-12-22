#pragma once
// Bounded full-screen pixel art. All canvases are transparent and nearest-scaled;
// there is deliberately no central constellation/_fxArt artwork in auto playback.
#define MPFullW 196
#define MPFullH 426
typedef struct { uint8_t rgba[MPFullH][MPFullW][4]; } FullCanvas;
static inline void mpFullRect(FullCanvas *c,int x,int y,int w,int h,int color){
    if(x<0){w+=x;x=0;}if(y<0){h+=y;y=0;}
    if(x+w>MPFullW)w=MPFullW-x;if(y+h>MPFullH)h=MPFullH-y;
    if(w<=0||h<=0)return;
    for(int j=y;j<y+h;j++)for(int i=x;i<x+w;i++){
        uint8_t *p=c->rgba[j][i];p[0]=(color>>16)&255;p[1]=(color>>8)&255;p[2]=color&255;p[3]=255;
    }
}
static inline void mpFullNova(FullCanvas *c,int x,int y,int color,int r){
    mpFullRect(c,x,y,1,1,color);
    if(r>0){mpFullRect(c,x-r,y,2*r+1,1,color);mpFullRect(c,x,y-r,1,2*r+1,color);}
    if(r>1){mpFullRect(c,x-r+1,y-1,2*r-1,1,color);mpFullRect(c,x-1,y-r+1,1,2*r-1,color);}
}
static const int mpFullColors[6]={0xff8ca8,0x7ff2e1,0xffd477,0xe6b3ff,0x88d8ff,0xffb477};
static void mpFullRainDraw(FullCanvas *c,int tick){
    for(int i=0;i<64;i++){
        int color=mpFullColors[i%6];
        int y=((i*97)%MPFullH + tick*(13+i%4))%MPFullH;
        int x=((i*53)%MPFullW + (i%3)*2 + (tick*(i%2?1:-1)))%MPFullW;if(x<0)x+=MPFullW;
        int len=5+(i%4)*2;
        for(int k=0;k<len;k++){int yy=y-k;if(yy<0)yy+=MPFullH;mpFullRect(c,x,yy,1,1,k==0?0xfff6d0:(k<2?color:(color&0x777777)));}
        if(i%9==0)mpFullNova(c,x,y,0xffffff,1);
    }
    for(int i=0;i<20;i++)mpFullRect(c,(i*71+7)%MPFullW,(i*133+31)%MPFullH,1,1,0x9ba3d7);
}
static void mpFullMeteorDraw(FullCanvas *c,int tick,BOOL reduced){
    int phase=reduced?7:((tick%12)+12)%12;
    int x=-28+phase*20,y=34+phase*25;
    for(int k=0;k<34;k++){
        int px=x-k*2,py=y-k*3;if(px>=0&&py>=0)mpFullRect(c,px,py,2,2,k<3?0xfff6d0:mpFullColors[(k+phase)%6]);
    }
    for(int i=0;i<28;i++){int sx=(i*43+phase*3)%MPFullW,sy=(i*71+phase)%MPFullH;mpFullNova(c,sx,sy,mpFullColors[i%6],i%11==0?1:0);}
    mpFullNova(c,MIN(MPFullW-2,MAX(1,x)),MIN(MPFullH-2,MAX(1,y)),0xffffff,reduced?3:2);
}
static void mpFullFireflyDraw(FullCanvas *c,int tick,BOOL reduced){
    int phase=reduced?0:((tick%12)+12)%12;
    for(int i=0;i<88;i++){
        int x=(i*37+((phase*(i%5+1))>>1))%MPFullW;
        int y=(i*79+phase*(i%3+1))%MPFullH;
        int color=mpFullColors[(i+phase/3)%6];
        mpFullNova(c,x,y,color,reduced?(i%13==0?1:0):(i%9==0?2:0));
        if(!reduced&&i%7==0)mpFullRect(c,(x+1)%MPFullW,y,2,1,0xfff6d0);
    }
    for(int i=0;i<18;i++)mpFullRect(c,(i*61+phase)%MPFullW,(i*107+20)%MPFullH,1,1,0xfff6d0);
}
static void mpFullHeartDraw(FullCanvas *c,int tick,BOOL reduced){
    int phase=reduced?8:((tick%12)+12)%12;
    for(int i=0;i<72;i++){
        int x=(i*47+phase*(i%4))%MPFullW,y=(i*73+phase*(i%5))%MPFullH;
        mpFullNova(c,x,y,mpFullColors[(i+phase)%6],i%10==0?1:0);
    }
    int cx=MPFullW/2,cy=MPFullH/2,scale=reduced?28:20+phase;
    // Pixel heart outline, deliberately small and surrounded by full-screen dust.
    const int pts[][2]={{0,-2},{-1,-3},{-2,-3},{-3,-2},{-3,-1},{0,3},{3,-1},{3,-2},{2,-3},{1,-3}};
    for(size_t i=0;i<sizeof(pts)/sizeof(pts[0]);i++){
        int x=cx+pts[i][0]*scale/2,y=cy+pts[i][1]*scale/2;
        mpFullNova(c,x,y,mpFullColors[(i+phase)%6],reduced?2:1);
    }
    for(int i=0;i<18;i++){
        int x=(i*29+cx-scale+phase)%MPFullW,y=(i*43+cy+scale/2)%MPFullH;
        mpFullRect(c,x,y,2,1,0xfff6d0);
    }
}
static UIImage *mpFullCanvasImage(const FullCanvas *c){
    NSData *raw=[NSData dataWithBytes:&c->rgba[0][0][0] length:MPFullW*MPFullH*4];
    CGDataProviderRef dp=CGDataProviderCreateWithCFData((__bridge CFDataRef)raw);
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    CGImageRef cg=CGImageCreate(MPFullW,MPFullH,8,32,MPFullW*4,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big,dp,NULL,false,kCGRenderingIntentDefault);
    CGColorSpaceRelease(cs);CGDataProviderRelease(dp);if(!cg)return nil;
    UIImage *im=[UIImage imageWithCGImage:cg];CGImageRelease(cg);return im;
}
static const char mpFullReleaseTags[] __attribute__((used))="mpFullRainFrame mpFullCelebrationFrame mpFullMeteorFrame mpFullFireflyFrame mpFullHeartFrame mpFullCanvas";
static UIImage *mpFullRainFrames[12],*mpFullCelebrationFrames[2][12],*mpFullMeteorFrames[2][12],*mpFullFireflyFrames[2][12],*mpFullHeartFrames[2][12];
// The serial queue, frame slots and Running are owned by the main thread;
// only the generation is observed by the worker for early cancellation.
static dispatch_queue_t mpFullWarmQueue;
static BOOL mpFullWarmRunning;
static uint32_t mpFullWarmGeneration;
static uint32_t mpFullWarmGenerationLoad(void){
    return __atomic_load_n(&mpFullWarmGeneration,__ATOMIC_ACQUIRE);
}
static uint32_t mpFullWarmGenerationNext(void){
    return __atomic_add_fetch(&mpFullWarmGeneration,1,__ATOMIC_ACQ_REL);
}
static UIImage *__strong *mpFullFrameSlot(int kind,BOOL reduced,int slot){
    if(kind==1||kind==2)return &mpFullRainFrames[((slot%12)+12)%12];
    int bank=reduced?1:0,cell=((slot%12)+12)%12;
    switch(kind){
        case 3:return &mpFullCelebrationFrames[bank][reduced?0:cell];
        case 4:return &mpFullMeteorFrames[bank][reduced?0:cell];
        case 5:return &mpFullFireflyFrames[bank][reduced?0:cell];
        case 6:return &mpFullHeartFrames[bank][reduced?0:cell];
        default:return NULL;
    }
}
static int mpFullFrameCount(int kind,BOOL reduced){return (kind==1||kind==2||!reduced)?12:1;}
static BOOL mpFullKindReady(int kind,BOOL reduced){
    int count=mpFullFrameCount(kind,reduced);
    for(int i=0;i<count;i++){UIImage *__strong *slot=mpFullFrameSlot(kind,reduced,i);if(!slot||!*slot)return NO;}
    return YES;
}
static void mpFullCelebrationDraw(FullCanvas *c,int slot,BOOL reduced){
    memset(c,0,sizeof *c);
    mpFullRainDraw(c,reduced?0:slot);
    for(int j=0;j<6;j++){
        int cx=(j%2?139:48)+(j%3-1)*11;
        int cy=MIN(MPFullH-24,54+j*62+(j%2?18:0));
        int p=reduced?7:((slot+j*3)%12);
        int radius=reduced?25:(3+p*2);
        int color=mpFullColors[(j+slot/3)%6];
        for(int ray=0;ray<12;ray++){
            double angle=ray*M_PI/6.+(reduced?0:j*.17);
            int x=cx+(int)round(cos(angle)*radius);
            int y=cy+(int)round(sin(angle)*radius);
            mpFullNova(c,x,y,color,reduced?2:(radius>11?2:1));
            if(!reduced&&radius>8)mpFullRect(c,cx+(int)round(cos(angle)*(radius-5)),cy+(int)round(sin(angle)*(radius-5)),2,2,color);
        }
        if(reduced||p<8)mpFullNova(c,cx,cy,0xfff6d0,reduced?3:(p<4?3:1));
    }
    for(int x=0;x<MPFullW;x+=7)mpFullRect(c,x,MPFullH-10-(x/7+slot)%3,4,2,mpFullColors[((x/7)+slot/2)%6]);
}
static UIImage *mpFullBuildFrame(int kind,int slot,BOOL reduced){
    FullCanvas *c=calloc(1,sizeof *c);if(!c)return nil;
    switch(kind){
        case 1:case 2:mpFullRainDraw(c,slot);break;
        case 3:mpFullCelebrationDraw(c,slot,reduced);break;
        case 4:mpFullMeteorDraw(c,slot,reduced);break;
        case 5:mpFullFireflyDraw(c,slot,reduced);break;
        case 6:mpFullHeartDraw(c,slot,reduced);break;
        default:free(c);return nil;
    }
    UIImage *image=mpFullCanvasImage(c);free(c);return image;
}
// Invalidation never frees the queue slot; the worker still owes a reply.
static void mpFullCancelWarm(void){(void)mpFullWarmGenerationNext();}
static __attribute__((unused)) void mpFullWarm(int kind,BOOL reduced){
    if(mpFullWarmRunning||mpFullKindReady(kind,reduced))return;
    NSMutableArray *slots=[NSMutableArray array];int count=mpFullFrameCount(kind,reduced);
    for(int i=0;i<count;i++){UIImage *__strong *slot=mpFullFrameSlot(kind,reduced,i);if(slot&&!*slot)[slots addObject:@(i)];}
    if(!slots.count)return;
    if(!mpFullWarmQueue)mpFullWarmQueue=dispatch_queue_create("local.minispip.fullscreen-prewarm",DISPATCH_QUEUE_SERIAL);
    uint32_t generation=mpFullWarmGenerationNext();mpFullWarmRunning=YES;
    dispatch_async(mpFullWarmQueue,^{@autoreleasepool{
        NSMutableArray *images=[NSMutableArray arrayWithCapacity:slots.count];
        for(NSNumber *n in slots){
            if(mpFullWarmGenerationLoad()!=generation)break;
            @autoreleasepool{UIImage *image=mpFullBuildFrame(kind,n.intValue,reduced);[images addObject:image?:[NSNull null]];}
        }
        if(mpFullWarmGenerationLoad()!=generation)images=nil;
        dispatch_async(dispatch_get_main_queue(),^{
            mpFullWarmRunning=NO;
            if(mpFullWarmGenerationLoad()!=generation)return;
            for(NSUInteger i=0;i<images.count;i++){id image=images[i];if(image==[NSNull null])continue;UIImage *__strong *slot=mpFullFrameSlot(kind,reduced,[slots[i] intValue]);if(slot&&!*slot)*slot=image;}
        });
    }});
}
// One process-wide canvas for the synchronous preview/fixture builders only.
// The production worker uses its own canvas and playback only reads the banks.
static FullCanvas mpFullCanvas;
static void mpFullCanvasClear(void){memset(&mpFullCanvas,0,sizeof mpFullCanvas);}
static __attribute__((unused)) UIImage *mpFullRainFrame(int tick){
    tick=((tick%12)+12)%12;if(mpFullRainFrames[tick])return mpFullRainFrames[tick];
    mpFullCanvasClear();mpFullRainDraw(&mpFullCanvas,tick);
    return mpFullRainFrames[tick]=mpFullCanvasImage(&mpFullCanvas);
}
static __attribute__((unused)) UIImage *mpFullCelebrationFrame(int tick,BOOL reduced){
    int bank=reduced?1:0,slot=reduced?0:((tick%12)+12)%12;if(mpFullCelebrationFrames[bank][slot])return mpFullCelebrationFrames[bank][slot];
    mpFullCelebrationDraw(&mpFullCanvas,slot,reduced);
    return mpFullCelebrationFrames[bank][slot]=mpFullCanvasImage(&mpFullCanvas);
}
static __attribute__((unused)) UIImage *mpFullMeteorFrame(int tick,BOOL reduced){int bank=reduced?1:0,slot=reduced?0:((tick%12)+12)%12;if(mpFullMeteorFrames[bank][slot])return mpFullMeteorFrames[bank][slot];mpFullCanvasClear();mpFullMeteorDraw(&mpFullCanvas,slot,reduced);return mpFullMeteorFrames[bank][slot]=mpFullCanvasImage(&mpFullCanvas);}
static __attribute__((unused)) UIImage *mpFullFireflyFrame(int tick,BOOL reduced){int bank=reduced?1:0,slot=reduced?0:((tick%12)+12)%12;if(mpFullFireflyFrames[bank][slot])return mpFullFireflyFrames[bank][slot];mpFullCanvasClear();mpFullFireflyDraw(&mpFullCanvas,slot,reduced);return mpFullFireflyFrames[bank][slot]=mpFullCanvasImage(&mpFullCanvas);}
static __attribute__((unused)) UIImage *mpFullHeartFrame(int tick,BOOL reduced){int bank=reduced?1:0,slot=reduced?0:((tick%12)+12)%12;if(mpFullHeartFrames[bank][slot])return mpFullHeartFrames[bank][slot];mpFullCanvasClear();mpFullHeartDraw(&mpFullCanvas,slot,reduced);return mpFullHeartFrames[bank][slot]=mpFullCanvasImage(&mpFullCanvas);}
static void mpFullClearFrameCache(void){
    mpFullCancelWarm();
    for(int i=0;i<12;i++){mpFullRainFrames[i]=nil;for(int b=0;b<2;b++){mpFullCelebrationFrames[b][i]=nil;mpFullMeteorFrames[b][i]=nil;mpFullFireflyFrames[b][i]=nil;mpFullHeartFrames[b][i]=nil;}}
}
