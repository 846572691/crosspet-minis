// Full-screen easter egg art and cleanup checks. No real window is created in
// this detached fixture; production uses the overlay window below.
#define FX(c) do{if(!(c)){printf("fullscreen FAIL %d %s\n",__LINE__,#c);fflush(stdout);return NO;}}while(0)
static BOOL mpFullPumpWarmUntilIdle(CFTimeInterval timeout){
    CFTimeInterval deadline=CACurrentMediaTime()+timeout;
    while(mpFullWarmRunning&&CACurrentMediaTime()<deadline)CFRunLoopRunInMode(kCFRunLoopDefaultMode,.01,true);
    return !mpFullWarmRunning;
}
@interface MPFullScreenTest : MPPipHost { BOOL _fxHasScene; int _fxPrepareCalls; }
- (BOOL)exercise;
@end
@implementation MPFullScreenTest
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
// A non-nil token is passed only to our mock prepare, never to UIKit.
- (UIWindowScene *)fullEffectScene { return _fxHasScene?(UIWindowScene *)self:nil; }
- (BOOL)prepareFullEffectInScene:(UIWindowScene *)scene {
    _fxPrepareCalls++;
    return scene==(UIWindowScene *)self&&_fxRoot&&_fxBack&&_fxArt;
}
- (BOOL)exercise {
    FX(NSThread.isMainThread);
    UIImage *r0=mpFullRainFrame(0),*r1=mpFullRainFrame(1),*r12=mpFullRainFrame(12);
    FX(r0&&r1&&r0!=r1&&r0==r12);
    FX(CGImageGetWidth(r0.CGImage)==MPFullW&&CGImageGetHeight(r0.CGImage)==MPFullH);
    UIImage *c0=mpFullCelebrationFrame(0,NO),*c1=mpFullCelebrationFrame(1,NO);
    FX(c0&&c1&&c0!=c1);
    FX(CGImageGetWidth(c0.CGImage)==MPFullW&&CGImageGetHeight(c0.CGImage)==MPFullH);
    UIImage *s0=mpFullCelebrationFrame(0,YES),*s1=mpFullCelebrationFrame(9,YES);
    FX(s0&&s0==s1);
    UIImage *keep=mpFullRainFrame(5);
    FX(keep!=nil&&mpFullRainFrame(5)==keep);
    _fxArt=mpFurnishing();_fxArt.hidden=NO;
    _fxActive=YES;_fxKind=2;_fxAt=1.;_fxWindow=nil;
    [self endFullEffect];
    FX(!_fxActive&&!_autoSky&&!_fxWindow&&_fxArt.hidden&&!_fxArt.image);
    // Ending an effect keeps the bounded frame banks for reuse in the next
    // round; only the explicit memory-warning clear drops them.
    FX(mpFullRainFrame(5)==keep);
    _fxActive=YES;_fxKind=1;_fxWindow=nil;
    [self endFullEffect];
    FX(!_fxActive&&!_autoSky&&mpFullRainFrame(5)==keep);
    BOOL reduced=UIAccessibilityIsReduceMotionEnabled();
    _fxFireflyEnabled=YES;
    mpFullClearFrameCache();
    FX(!mpFullWarmRunning&&!mpFullKindReady(5,reduced));
    // Missing scene takes the existing 10 s failure path even with cold art.
    FX(![self showFullEffectKind:5 page:0 now:1.]&&_worldNextAt==11.);
    FX(!_fxActive&&!_fxPrepareCalls&&!mpFullWarmRunning);
    _fxHasScene=YES;_worldNextAt=0.;
    // With a scene, a cold start actually queues an async job and defers by
    // .25 s without touching prepare or committing the scheduler gates.
    FX(![self showFullEffectKind:5 page:0 now:3.]&&_worldNextAt==3.25);
    FX(mpFullWarmRunning&&!_fxActive&&!_fxPrepareCalls&&_worldCooldownUntil==0.);
    // Let the real worker render before purging, but do not pump the main
    // queue yet. This exercises invalidation of an already queued result.
    dispatch_semaphore_t workerDone=dispatch_semaphore_create(0);
    dispatch_async(mpFullWarmQueue,^{dispatch_semaphore_signal(workerDone);});
    FX(dispatch_semaphore_wait(workerDone,dispatch_time(DISPATCH_TIME_NOW,5*NSEC_PER_SEC))==0);
    FX(mpFullWarmRunning&&!mpFullKindReady(5,reduced));
    mpFullClearFrameCache();
    FX(mpFullWarmRunning);
    for(int i=0;i<3;i++){
        mpFullCancelWarm();
        uint32_t cancelled=mpFullWarmGenerationLoad();
        mpFullWarm(5,reduced);
        FX(mpFullWarmRunning&&mpFullWarmGenerationLoad()==cancelled);
    }
    FX(mpFullPumpWarmUntilIdle(5.));
    for(int i=0;i<mpFullFrameCount(5,reduced);i++)FX(!*mpFullFrameSlot(5,reduced,i));
    // The next retry can once again submit work; its current completion fills
    // the bank, but does not prepare the window or start playback itself.
    FX(![self showFullEffectKind:5 page:0 now:3.25]&&_worldNextAt==3.5);
    FX(mpFullWarmRunning&&!_fxActive&&!_fxPrepareCalls);
    FX(mpFullPumpWarmUntilIdle(5.)&&mpFullKindReady(5,reduced));
    UIImage *ready=*mpFullFrameSlot(5,reduced,0);
    FX(ready&&CGImageGetWidth(ready.CGImage)==MPFullW&&CGImageGetHeight(ready.CGImage)==MPFullH);
    FX(!_fxActive&&!_fxPrepareCalls&&!mpFullKindReady(5,!reduced));
    // A genuine prepare attempt (mock objects still absent) keeps the 10 s
    // retry even after the frame bank is present.
    FX(![self showFullEffectKind:5 page:0 now:3.5]&&_worldNextAt==13.5);
    FX(!_fxActive&&_fxPrepareCalls==1&&_worldCooldownUntil==0.&&!mpFullWarmRunning);
    // Start/stop stays a root-view toggle and uses the now-ready bank.
    _fxRoot=[UIViewController new];_fxRoot.view.hidden=YES;
    _fxBack=mpFurnishing();_fxBack.image=r0;
    FX([self showFullEffectKind:5 page:0 now:13.5]&&_fxActive&&_fxKind==5&&_worldEvent==5&&_fxPrepareCalls==2);
    FX(_fxStill==reduced&&_fxRoot.view.hidden==NO&&_fxArt.hidden&&!_fxArt.image&&!_fxBack.image&&_fxWindow==nil);
    FX(_worldCooldownUntil>=25.5&&_worldNextAt>=38.5);
    // A missing window still tears the effect down on the next tick.
    [self fullEffectAt:13.6];
    FX(!_fxActive&&!_worldEvent&&_fxKind==0&&_fxRoot.view.hidden&&!_fxBack.image&&!_fxArt.image&&_fxArt.hidden);
    // Repeating end on an already idle overlay keeps it hidden and silent.
    [self endFullEffect];
    FX(_fxRoot.view.hidden&&!_fxBack.image&&!_fxArt.image);
    mpFullClearFrameCache();
    UIImage *rebuilt=mpFullRainFrame(5);
    FX(rebuilt&&rebuilt!=keep);
    puts("FullScreen OK: 196x426 rain/fireworks frames, retained/cleared cache, Reduce Motion, hidden art, root-view start/stop, async cancel/completion, cleanup");return YES;
}
@end
static BOOL mpFullScreenTest(BOOL capture){
    (void)capture;return [[MPFullScreenTest new] exercise];
}
#undef FX
