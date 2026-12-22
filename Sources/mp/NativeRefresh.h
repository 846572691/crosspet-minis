// Pure policy checks plus a real CADisplayLink range round-trip. No run loop.
#define MPRT(c) do{if(!(c)){printf("refresh failed line=%d check=%s\n",__LINE__,#c);return NO;}}while(0)
@interface MPInsetProbeWindow : UIWindow
@property(nonatomic) CGFloat testTop;
@end
@implementation MPInsetProbeWindow
- (UIEdgeInsets)safeAreaInsets {return UIEdgeInsetsMake(_testTop,0,0,0);}
@end
static BOOL mpRefreshTest(void){
    @autoreleasepool {
        MPPipHost *reader=[MPPipHost new];
        CGRect bounds=CGRectMake(0,0,393,852),edge=CGRectMake(12,700,369,97);
        MPInsetProbeWindow *one=[[MPInsetProbeWindow alloc] initWithFrame:bounds];
        MPInsetProbeWindow *two=[[MPInsetProbeWindow alloc] initWithFrame:bounds];
#define MP_READ_TOP(w,t) [reader frameInsetsForWindow:w bounds:bounds edge:edge now:t].top
        one.testTop=47;two.testTop=54;
        MPRT(MP_READ_TOP(one,1.)==47);
        one.testTop=51;MPRT(MP_READ_TOP(one,1.01)==47);
        MPRT(MP_READ_TOP(one,1.09)==51);
        MPRT(MP_READ_TOP(two,1.10)==54);
        edge.origin.y-=2;two.testTop=57;MPRT(MP_READ_TOP(two,1.11)==57);
        bounds.size.height-=20;two.testTop=44;MPRT(MP_READ_TOP(two,1.12)==44);
        [reader waitForEdge:1.125];two.testTop=55;MPRT(MP_READ_TOP(two,1.13)==55);
        edge.origin.y=105;MPRT(MP_READ_TOP(two,1.14)==55);
        two.testTop=59;MPRT(MP_READ_TOP(two,1.15)==59);
        edge.origin.y=700;MPRT(MP_READ_TOP(two,1.155)==59);
        [reader stop:nil];two.testTop=40;MPRT(MP_READ_TOP(two,1.16)==40);
#undef MP_READ_TOP
        puts("Insets OK: stable, expiry, window, motion, resize, reattach, near top, stop");
    }
    MPRT(mpRefreshMax(120,NO)==120);
    MPRT(mpRefreshMax(120,YES)==60);
    MPRT(mpRefreshMax(60,NO)==60);
    MPRT(mpRefreshMax(60,YES)==60);
    MPRT(mpRefreshMax(0,NO)==60);
    MPRT(mpRefreshMax(144,NO)==120);
    UIView *loose=[[UIView alloc]initWithFrame:CGRectMake(0,0,10,10)];
    MPRT(mpScreenHz(loose)==60);
    MPRT(mpKittenStep(120,1)==1./60.);
    MPRT(mpKittenStep(120,0)==1./60.);
    MPRT(mpKittenStep(60,1)==1./30.);
    MPRT(mpKittenStep(60,0)==1./30.);
    UIWindow *w=[[UIWindow alloc]initWithFrame:CGRectMake(0,0,393,852)];
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,100,100)];[w addSubview:host];
    NSInteger screen=UIScreen.mainScreen.maximumFramesPerSecond;
    MPRT(mpScreenHz(host)==(screen>=100?120:screen>0?screen:60));
    NSObject *target=[NSObject new];
    CADisplayLink *link=[CADisplayLink displayLinkWithTarget:target selector:@selector(description)];
    MPRT(link!=nil);
    MPHeartbeat b={0};
    MPRT(mpGapKind(b,.1355,10.1355,.1189,.0167)==MPGapUnknown);
    mpBeat(&b,10.,9.7,9.99);MPRT(!b.count);
    mpBeat(&b,10.,9.95,10.002);MPRT(fabs(b.peak-.002)<1e-8);
    MPRT(mpGapKind(b,.10,10.1,0.,.1)==MPGapUnknown);
    mpBeat(&b,10.,10.05,10.051);
    MPRT(mpGapKind(b,.10,10.1,0.,.1)==MPGapLink);
    MPRT(mpGapKind(b,.10,10.2,0.,.1)==MPGapLink);
    MPRT(mpGapKind(b,.10,10.3,0.,.1)==MPGapUnknown);
    MPRT(mpGapKind(b,.10,10.1,.081,.019)==MPGapUnknown);
    MPRT(mpGapKind(b,.70,10.7,0.,.7)==MPGapUnknown);
    mpBeat(&b,10.,10.1,10.69);
    MPRT(mpGapKind(b,.70,10.7,0.,.7)==MPGapMain);
    // 50 ms ping cadence: two real replies land inside a ~120 ms frame gap
    // and still attribute it to the link; a single reply cannot.
    MPHeartbeat fast={0},solo={0};
    mpBeat(&fast,10.,10.05,10.052);
    mpBeat(&fast,10.,10.10,10.102);
    MPRT(fast.count==2);
    MPRT(mpGapKind(fast,.12,10.122,0.,.12)==MPGapLink);
    mpBeat(&solo,10.,10.05,10.052);
    MPRT(solo.count==1);
    MPRT(mpGapKind(solo,.12,10.122,0.,.12)==MPGapUnknown);
    // Serial ping gate: during a long main-thread stall the in-flight ping is
    // never released, so the window reports 0 or 1 replies and the wake-up
    // lands on the newest vsync (delay ~0). That is main-thread congestion,
    // not an unknown/system cause; only a stall of >= 4 ping beats (4 x 50 ms)
    // with delay ~0 counts, and the long-stall-with-delay case stays unknown.
    MPRT(fabs(mpGapMainStall-.200)<1e-12);
    MPHeartbeat none={0},one={0},two={0};
    MPRT(mpGapKind(none,.5742,10.5742,0.,.5742)==MPGapMain);
    MPRT(mpGapKind(none,.4497,10.4497,0.,.4497)==MPGapMain);
    MPRT(mpGapKind(none,.4461,10.4461,0.,.447)==MPGapMain);
    MPRT(mpGapKind(none,.1034,10.1034,0.,.1034)==MPGapUnknown);
    mpBeat(&one,10.,10.42,10.435);
    MPRT(one.count==1);
    MPRT(mpGapKind(one,.4497,10.4497,0.,.4497)==MPGapMain);
    MPRT(mpGapKind(one,.2221,10.2221,0.,.2221)==MPGapMain);
    MPRT(mpGapKind(one,.199,10.199,0.,.199)==MPGapUnknown);
    MPRT(mpGapKind(one,.4497,10.4497,.030,.4497)==MPGapUnknown);
    // The one 2.0.6 stall that really was link-shaped: two replies ~50 ms
    // apart, 13.2 ms peak, delay 0, vsync == stall.
    mpBeat(&two,10.,10.05,10.0632);
    mpBeat(&two,10.,10.10,10.1132);
    MPRT(two.count==2);
    MPRT(mpGapKind(two,.1034,10.1532,0.,.1034)==MPGapLink);
    // 687 ms stall with a 457.7 ms delay: the callback waited for an old
    // vsync, which neither rule may claim as proof.
    MPRT(mpGapKind(two,.687,11.322,.4577,.2293)==MPGapUnknown);
    MPFrameStats p=mpNextWindow(10.,.004);MPRT(p.lastWork==.004&&p.work==0.);
    mpFrameSample(&p,10.22,10.221,10.22,10.23);
    MPRT(p.frames==1&&p.intervals==1&&fabs(p.gap-.22)<1e-8&&p.from==10.&&fabs(p.lastWork-.001)<1e-8);
    unsigned clean=0;
    NSInteger cap=mpNextCap(0,&clean,2);MPRT(cap==0);
    cap=mpNextCap(cap,&clean,3);MPRT(cap==60);
    cap=mpNextCap(cap,&clean,0);MPRT(clean==1);
    cap=mpNextCap(cap,&clean,1);MPRT(!clean&&cap==60);
    for(int j=1;j<=5;j++){cap=mpNextCap(cap,&clean,0);MPRT(cap==(j==5?0:60));}
    MPRT(!clean);
    double next=0.,idle=0.,slow=0.,prev=0.;int n=0,r=0,h=0,old=0;
    for(int i=0;i<120;i++){
        double t=2.+i/120.-(i%2?.000133333333:0.);
        if(t+.000001>=prev){old++;prev=t+1./120.;}
        n+=mpPaintDue(t,mpKittenStep(120,1),&next,NO);
        r+=mpPaintDue(t,mpKittenStep(120,0),&idle,NO);
        if(!(i%2))h+=mpPaintDue(t,mpKittenStep(60,1),&slow,NO);
    }
    MPRT(old==60&&n==60&&r==60&&h==30);
    MPRT(mpPaintDue(5.,1./30.,&slow,NO)&&!mpPaintDue(5.001,1./30.,&slow,NO));
    MPRT(mpPaintDue(5.002,1./30.,&slow,YES));
    // Room bitmap caches: a lookup is memoized, a purge drops the tables and
    // the next lookup rebuilds the same geometry with a fresh bitmap.
    mpTestSky=0;
    UIImage *roomA=mpRoomImage(1,YES,YES),*roomB=mpRoomImage(1,YES,YES);
    UIImage *inlineA=mpInlineRoomImage(2,NO,30),*inlineB=mpInlineRoomImage(2,NO,30);
    MPRT(roomA&&roomA==roomB&&roomA.size.width==152&&roomA.size.height==84);
    MPRT(inlineA&&inlineA==inlineB&&inlineA.size.width==152&&inlineA.size.height==54);
    mpRoomArtClearCaches();
    UIImage *roomC=mpRoomImage(1,YES,YES),*inlineC=mpInlineRoomImage(2,NO,30);
    MPRT(roomC&&roomC!=roomA&&roomC.size.width==152&&roomC.size.height==84);
    MPRT(inlineC&&inlineC!=inlineA&&inlineC.size.width==152&&inlineC.size.height==54);
    mpRoomArtClearCaches();
    mpTestSky=-1;
    printf("Timing OK: jitter callback paint slots %d -> %d/120, kitten=%d/120, idle=%d/120, standard=%d/60; unknown, overlap, missing-reply main-thread rule (>=200 ms, 0-1 replies, delay~0), rollover and 5 clean windows\n",old,n,n,r,h);
    mpApplyRefresh(link,screen,0);
    NSInteger want=mpRefreshMax(screen,NSProcessInfo.processInfo.lowPowerModeEnabled);
    MPRT((NSInteger)link.preferredFrameRateRange.maximum==want);
    MPRT((NSInteger)link.preferredFrameRateRange.preferred==want);
    MPRT((NSInteger)link.preferredFrameRateRange.minimum==30);
    mpApplyRefresh(link,screen,60);
    MPRT((NSInteger)link.preferredFrameRateRange.maximum==MIN(want,(NSInteger)60));
    MPRT((NSInteger)link.preferredFrameRateRange.preferred==MIN(want,(NSInteger)60));
    mpApplyRefresh(link,screen,0);
    [link invalidate];
    printf("Refresh OK: screen=%ld Hz capability, ProMotion 120, low power 60, detached 60, link range [30,%ld,%ld]\n",
           (long)screen,(long)want,(long)want);fflush(stdout);
    return YES;
}
#undef MPRT
