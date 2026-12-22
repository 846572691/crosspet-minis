#define CELEB(c) do{if(!(c)){printf("celebration failed %d %s\n",__LINE__,#c);return NO;}}while(0)
@interface MPCelebrationTestHost : MPPipHost
@end
@implementation MPCelebrationTestHost
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (BOOL)exercise {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,180)];
    _actor=[MPPipActor new];[host addSubview:_actor];_furnished=YES;_home=YES;
    _furniture=mpFurnishing();_furniture.frame=CGRectMake(12,80,369,44);[host addSubview:_furniture];
    for(int i=0;i<MPAtlasCount;i++)_chartBits[i]=mpChartFull(i);
    double now=1.;
    [self startCelebrationAt:now];CELEB(_celebration&&_celebration.image);
    UIImage *first=_celebration.image;[self celebrationAt:now+.2];
    CELEB(_celebrationFrame>0&&_celebration.image&&_celebration.image!=first);
    _celebrationStill=YES;[self celebrationAt:now+.4];UIImage *still=_celebration.image;
    [self celebrationAt:now+.8];CELEB(_celebration.image==still);
    _drag=YES;[self celebrationAt:now+1.];CELEB(!_celebration);
    UIImage *cachedStrip=mpCelebrationFrame(3,NO);
    CELEB(cachedStrip&&mpCelebrationFrame(3,NO)==cachedStrip);
    mpCelebrationClearCache();
    UIImage *rebuiltStrip=mpCelebrationFrame(3,NO);
    CELEB(rebuiltStrip&&rebuiltStrip!=cachedStrip);
    _drag=NO;_chartBits[0]=0;[self startCelebrationAt:now+1.];CELEB(!_celebration);
    for(int i=0;i<MPAtlasCount;i++)_chartBits[i]=mpChartFull(i);
    [self startCelebrationAt:now+2.];CELEB(_celebration);
    // The inline celebration yields the full-screen overlay first, and that
    // teardown hides the overlay root view instead of reordering its window.
    _fxRoot=[UIViewController new];_fxRoot.view.hidden=NO;
    _fxArt=mpFurnishing();_fxArt.hidden=YES;
    _fxBack=mpFurnishing();_fxBack.image=mpCelebrationFrame(1,NO);
    _fxActive=YES;_fxKind=4;_fxFrame=3;_fxAt=now;
    [self startCelebrationAt:now+3.];
    CELEB(_celebration&&!_fxActive&&!_fxKind&&_fxRoot.view.hidden&&!_fxBack.image&&!_fxArt.image&&_fxArt.hidden);
    [self stop:nil];CELEB(!_celebration&&!_comet&&!_kittenView&&!_projection&&!_actor.superview&&!_fxActive&&_fxRoot.view.hidden);
    puts("Celebration OK: enter, cached frames, cache clear, Reduce Motion, drag interruption, no collection, overlay teardown, stop cleanup");return YES;
}
@end
static BOOL mpCelebrationTest(void){return [[MPCelebrationTestHost new] exercise];}
#undef CELEB
