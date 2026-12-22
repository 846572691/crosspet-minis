// Synthetic UIKit controls only. Verify both the production image generator
// and the host interaction path; all writes here are counted, never persisted.
#define DREAM(c) do{if(!(c)){printf("dream FAIL %d %s\n",__LINE__,#c);fflush(stdout);return NO;}}while(0)
@interface MPDreamTestHost : MPPipHost { int _writes; }
@end
@implementation MPDreamTestHost
- (void)saveAtlas {++_writes;}
- (void)save {++_writes;}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)t {}
- (BOOL)exerciseDream:(BOOL)capture {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,150)];host.backgroundColor=[UIColor colorWithRed:.075 green:.09 blue:.17 alpha:1.];
    CGRect b=CGRectMake(12,43,369,97);
    UIView *card=[[UIView alloc]initWithFrame:b];[host addSubview:card];card.clipsToBounds=YES;card.layer.cornerRadius=20;
    card.backgroundColor=[UIColor colorWithWhite:.14 alpha:1.];
    MPPanTestEditor *e=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,20)];
    e.accessibilityIdentifier=@"composerTextView";e.backgroundColor=UIColor.clearColor;[card addSubview:e];_field=e;
    NSMutableArray<UIButton *> *buttons=[NSMutableArray array];
    for(int j=0;j<4;j++){
        UIButton *v=[UIButton buttonWithType:UIButtonTypeCustom];v.frame=CGRectMake((int[]){12,58,271,320}[j],50,34,34);
        v.layer.cornerRadius=17;v.backgroundColor=UIColor.darkGrayColor;v.tintColor=UIColor.whiteColor;
        [v setImage:[UIImage systemImageNamed:@[@"plus",@"slash.circle",@"mic",@"arrow.up"][j]] forState:UIControlStateNormal];[card addSubview:v];[buttons addObject:v];
    }
    _actor=[MPPipActor new];[host addSubview:_actor];_home=YES;_size=28;_roam=YES;_homeX=.63;_homeName=MPHomeNameDefault;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];mpInit(&_pet,99);_pet.pos=.63;mpSetInterval(&_pet,30.);
    [self loadRoom:@{@"style":@2,@"lights":@NO}];[self waitForEdge:1.];
    MPComposerSample s={b,b,b,card.bounds};double now=1.;
    for(int k=0;k<30;k++)[self followSample:s source:card viewport:host.bounds grid:3 safe:0 now:(now+=1./30.)];
    [self endToy];[self endSeat];_toyDue=10000.;_autoSkyDue=10000.;_sofaAfter=10000.;
    _skyShow=3;DREAM([self charmPage]==3&&_kittenView.image&&_panorama.image);
    for(int page=0;page<6;page++){
        _chartIndex=page;_chartBits[page]=mpChartFull(page);
        [self prepareProjection:page bits:mpChartFull(page) now:now];
        UIImage *still=_projection.image;[self projectAt:now+2.99];DREAM(_projection.image==still&&_filmFrame==-1);
        [self showFinale:3. reduced:YES];UIImage *reduced=_projection.image;
        [self showFinale:5.8 reduced:YES];DREAM(_projection.image==reduced&&reduced!=still);
        int changed=0;NSData *prior=nil;
        for(int t=0;t<36;t++){@autoreleasepool{
            [self showFinale:3.+(t+.15)/12. reduced:NO];
            DREAM(_filmFrame==t&&_projection.image&&_filmPage==page);
            UIImage *im=_projection.image;[self showFinale:3.+(t+.35)/12. reduced:NO];DREAM(im==_projection.image);
            NSData *data=mpPanImageBytes(im);DREAM(data.length==152*84*4);if(![data isEqual:prior])changed++;prior=data;
            if(capture)DREAM(([UIImagePNGRepresentation(im) writeToFile:[NSString stringWithFormat:@"dream-film-%d-%02d.png",page,t] atomically:YES]));
        }}
        DREAM(changed>=24);[self projectAt:now+6.05];DREAM(!_projection);
        [self kickYarn];[self followSample:s source:card viewport:host.bounds grid:3 safe:0 now:(now+=1./30.)];
        DREAM(_comet&&_cometPage==page&&_comet.image&&_comet.superview==_furniture&&!_comet.userInteractionEnabled);
        DREAM(_cometRainbow==(page==5));
        for(int i=0;i<50;i++){@autoreleasepool{
            [self followSample:s source:card viewport:host.bounds grid:3 safe:0 now:(now+=1./30.)];
            if(i<41){
                DREAM(CGRectEqualToRect(_comet.frame,_furniture.bounds));
                CGRect r=[_comet convertRect:_comet.bounds toView:card];DREAM(!CGRectIntersectsRect(r,e.frame));
                for(UIButton *v in buttons)DREAM(!CGRectIntersectsRect(r,v.frame)&&[card hitTest:v.center withEvent:nil]==v);
                if(capture&&i%3==0){[host layoutIfNeeded];DREAM(([UIImagePNGRepresentation(mpPanTestSnapshot(host,2)) writeToFile:[NSString stringWithFormat:@"dream-yarn-%d-%02d.png",page,i] atomically:YES]));}
            }
        }}
        DREAM(!_comet);
    }
    // Force a sixth volley, then another during the same trail. It cannot
    // extend that trail or enable a decoration with automatic life off.
    for(int j=0;j<3;j++){
        if(j==2){[self clearComet];_lifeEnabled=NO;}
        _kittenState=(MPKittenState){.x=30.,.ballX=44.,.ballY=74.,.face=1,.side=-1,.turn=5,.thread=1};
        now+=.04;_kittenAt=now-.02;
        CGRect band=[self roomRectFor:b];
        [self kittenAt:now actorX:band.origin.x+band.size.width*.8 feet:CGRectGetMaxY(band) band:band];
        DREAM(_kittenState.tricks==1);
        if(j==0)DREAM(_comet&&_cometAt==now);
        if(j==1)DREAM(_comet&&_cometAt<now-.03);
        if(j==2)DREAM(!_comet);
    }
    _lifeEnabled=YES;
    DREAM(!_writes&&[self collectedCharts]==6);
    _chartBits[4]=0;_chartIndex=4;DREAM([self charmPage]==5);
    [self respondAt:now];[self followSample:s source:card viewport:host.bounds grid:3 safe:0 now:(now+=.035)];
    DREAM(_comet&&_cometPage==5);[self removeKitten];DREAM(!_comet);
    [self stop:nil];DREAM(!_projection&&!_comet&&!_actor.superview);
    puts("Dream OK: 6 x 36 phases, reuse, Reduce Motion, six yarn charms, tap, safe controls, cleanup, no writes");return YES;
}
@end
static BOOL mpDreamTest(BOOL capture){return [[MPDreamTestHost new] exerciseDream:capture];}
#undef DREAM
