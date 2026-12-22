// 2.0.6 world-event policy: detached, local-only, no input text and no window.
#define WORLD(c) do{if(!(c)){printf("world event FAIL %d %s\n",__LINE__,#c);fflush(stdout);return NO;}}while(0)
@interface MPWorldEventTest : MPPipHost { BOOL _fxReady; }
- (BOOL)exercise;
@end
@implementation MPWorldEventTest
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now { (void)event;(void)now; }
// The scene token is only passed to the mock prepare, never to UIKit.
- (UIWindowScene *)fullEffectScene { return _fxReady?(UIWindowScene *)self:nil; }
- (BOOL)prepareFullEffectInScene:(UIWindowScene *)scene { return scene==(UIWindowScene *)self; }
- (BOOL)check {
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    [self loadWorldEffectPreferences];
    WORLD(_fxRainEnabled&&_fxCelebrationEnabled&&_fxMeteorEnabled&&_fxFireflyEnabled&&_fxHeartEnabled&&_autoSkyEnabled);
    for(NSNumber *kind in @[@1,@2,@3,@4,@5,@6])WORLD([self worldEffectEnabled:kind.intValue]);
    // Each event has 12 cached motion frames and one static Reduce Motion frame.
    UIImage *m0=mpFullMeteorFrame(0,NO),*m1=mpFullMeteorFrame(1,NO),*ms=mpFullMeteorFrame(9,YES);
    UIImage *f0=mpFullFireflyFrame(0,NO),*f1=mpFullFireflyFrame(1,NO),*fs=mpFullFireflyFrame(9,YES);
    UIImage *h0=mpFullHeartFrame(0,NO),*h1=mpFullHeartFrame(1,NO),*hs=mpFullHeartFrame(9,YES);
    for(UIImage *im in @[m0,m1,ms,f0,f1,fs,h0,h1,hs])WORLD(im&&CGImageGetWidth(im.CGImage)==MPFullW&&CGImageGetHeight(im.CGImage)==MPFullH);
    WORLD(m0!=m1&&m0!=ms&&f0!=f1&&f0!=fs&&h0!=h1&&h0!=hs);
    WORLD(mpFullMeteorFrame(9,YES)==ms&&mpFullFireflyFrame(0,YES)==fs&&mpFullHeartFrame(1,YES)==hs);
    // Every toggle off: showFullEffectKind must refuse, leave no active state
    // and push the world lane back instead of retrying every frame.
    _fxRainEnabled=_fxCelebrationEnabled=_fxMeteorEnabled=_fxFireflyEnabled=_fxHeartEnabled=_autoSkyEnabled=NO;
    for(NSNumber *kind in @[@1,@2,@3,@4,@5,@6]){
        _fxActive=NO;_worldEvent=0;_worldNextAt=0.;
        BOOL shown=[self showFullEffectKind:kind.intValue page:0 now:1.];
        WORLD(!shown&&!_fxActive&&!_worldEvent&&!_autoSky&&_worldNextAt>=11.);
    }
    // Success path (mocked prepare): state, cooldown and hidden _fxArt layer.
    _fxRainEnabled=_fxCelebrationEnabled=_fxMeteorEnabled=_fxFireflyEnabled=_fxHeartEnabled=_autoSkyEnabled=YES;
    _fxArt=mpFurnishing();_fxArt.hidden=NO;_fxBack=mpFurnishing();
    // The overlay starts and stops by showing its root view; the window is
    // only ordered in once at creation, never per effect.
    _fxRoot=[UIViewController new];_fxRoot.view.hidden=YES;
    for(int i=0;i<12;i++){
        (void)mpFullMeteorFrame(i,NO);(void)mpFullFireflyFrame(i,NO);(void)mpFullHeartFrame(i,NO);
    }
    _fxReady=YES;_fxActive=NO;_worldEvent=0;_autoSky=NO;_worldCooldownUntil=0.;_worldNextAt=0.;
    BOOL ok=[self showFullEffectKind:4 page:0 now:2.];
    WORLD(ok&&_fxActive&&_fxKind==4&&_worldEvent==4&&!_autoSky&&_fxArt.hidden&&!_fxArt.image);
    WORLD(_fxRoot.view.hidden==NO&&_fxWindow==nil);
    WORLD(_worldCooldownUntil>=14.&&_worldNextAt>=27.);
    [self endFullEffect];
    WORLD(!_fxActive&&!_autoSky&&!_worldEvent&&_fxKind==0&&_fxArt.hidden&&_fxRoot.view.hidden);
    // Cooldown blocks a second world event and serial only advances on a
    // really started effect; after the 12 s gate the next one is accepted.
    _worldSerial=0;_worldCooldownUntil=0.;_worldNextAt=0.;_fxActive=NO;_worldEvent=0;
    [self startWorldEvent:4 now:10. reason:@"order"];
    WORLD(_fxActive&&_fxKind==4&&_worldEvent==4&&_worldSerial==1&&_worldCooldownUntil>=22.&&_worldNextAt>=35.&&_fxArt.hidden);
    WORLD(_fxRoot.view.hidden==NO);
    [self endFullEffect];
    WORLD(_fxRoot.view.hidden);
    [self startWorldEvent:5 now:11. reason:@"cooldown"];WORLD(_worldSerial==1&&!_fxActive);
    [self startWorldEvent:5 now:21.9 reason:@"cooldown"];WORLD(_worldSerial==1&&!_fxActive&&_fxRoot.view.hidden);
    [self startWorldEvent:5 now:22.1 reason:@"afterCooldown"];WORLD(_worldSerial==2&&_fxActive&&_fxKind==5&&_worldCooldownUntil>=34.1&&_fxRoot.view.hidden==NO);
    [self endFullEffect];
    // An active effect blocks another world event even outside cooldown.
    _fxActive=YES;_fxKind=5;_worldEvent=5;_worldCooldownUntil=0.;_worldNextAt=0.;_worldSerial=2;
    [self startWorldEvent:6 now:30. reason:@"busy"];WORLD(_worldSerial==2&&_fxKind==5&&_worldEvent==5);
    _fxActive=NO;_fxKind=0;_worldEvent=0;
    // A disabled toggle never starts a world event.
    _fxMeteorEnabled=NO;_worldCooldownUntil=0.;_worldNextAt=0.;
    [self startWorldEvent:4 now:40. reason:@"disabled"];WORLD(_worldSerial==2&&!_fxActive&&!_worldEvent);
    _fxMeteorEnabled=YES;
    // Failed prepare does not consume the serial or arm the cooldown.
    _fxReady=NO;_worldSerial=2;_worldCooldownUntil=0.;_worldNextAt=0.;_worldEvent=0;
    [self startWorldEvent:4 now:50. reason:@"noScene"];
    WORLD(_worldSerial==2&&!_fxActive&&!_worldEvent&&_worldCooldownUntil==0.&&_worldNextAt>=60.);
    _worldNextAt=0.;_worldCooldownUntil=0.;
    // Input interruption still tears down a full-screen effect.
    _fxReady=YES;_fxActive=YES;_fxKind=4;_fxAt=1.;_drag=YES;[self fullEffectAt:2.];WORLD(!_fxActive);_drag=NO;
    _fxActive=YES;_fxKind=4;_fxAt=1.;_worldEvent=4;_fxWindow=nil;[self fullEffectAt:2.];
    WORLD(!_fxActive&&!_worldEvent&&_fxArt.hidden);_fxWindow=nil;
    // Preferences round-trip (exercise restores the original defaults).
    [d setBool:NO forKey:MPWorldMeteorKey];[self loadWorldEffectPreferences];WORLD(!_fxMeteorEnabled);
    [d setBool:YES forKey:MPWorldMeteorKey];[self loadWorldEffectPreferences];WORLD(_fxMeteorEnabled);
    _fxReady=YES;_fxActive=YES;_fxKind=3;_autoSky=YES;_worldEvent=3;_fxArt.hidden=NO;
    [self waitForEdge:3.];WORLD(!_fxActive&&!_worldEvent&&!_autoSky&&!_fxWindow&&(!_fxArt||_fxArt.hidden));
    WORLD(_worldCooldownUntil==0.&&_worldNextAt==0.);
    puts("World events OK: six toggles, persistent defaults, 3 new frame banks, Reduce Motion, full bounds, hidden _fxArt, cooldown/serial, cleanup");return YES;
}
- (BOOL)exercise {
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    NSArray *keys=@[MPWorldRainKey,MPWorldFireworkKey,MPWorldMeteorKey,MPWorldDustKey,MPWorldHeartKey,MPWorldSkyKey];
    NSMutableDictionary *old=[NSMutableDictionary dictionary];
    for(NSString *key in keys){id value=[d objectForKey:key];if(value)old[key]=value;[d removeObjectForKey:key];}
    BOOL ok=[self check];
    // Always restore the defaults, even when an assertion above fails.
    for(NSString *key in keys){if(old[key])[d setObject:old[key] forKey:key];else [d removeObjectForKey:key];}
    return ok;
}
@end
static BOOL mpWorldEventTest(void){return [[MPWorldEventTest new] exercise];}
#undef WORLD
