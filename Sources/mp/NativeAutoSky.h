// Detached test, never opens the menu or writes to NSUserDefaults.
#define SKY(c) do{if(!(c)){printf("auto sky failed %d %s\n",__LINE__,#c);fflush(stdout);return NO;}}while(0)
@interface MPSkyRun : MPPipHost {int writes;}
@end
@implementation MPSkyRun
- (void)saveAtlas {writes++;}
- (void)save {writes++;}
- (void)pulse {}
- (void)record:(NSString *)s time:(double)t {}
- (BOOL)exercise:(BOOL)capture {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,150)];host.backgroundColor=[UIColor colorWithRed:.075 green:.09 blue:.17 alpha:1.];
    CGRect b=CGRectMake(12,43,369,97);
    UIView *card=[[UIView alloc]initWithFrame:b];[host addSubview:card];card.clipsToBounds=YES;card.layer.cornerRadius=20;
    card.backgroundColor=[UIColor colorWithWhite:.14 alpha:1.];
    MPPanTestEditor *e=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,20)];
    e.accessibilityIdentifier=@"composerTextView";e.backgroundColor=UIColor.clearColor;[card addSubview:e];_field=e;
    for(int j=0;j<4;j++){
        UIButton *v=[UIButton buttonWithType:UIButtonTypeCustom];v.frame=CGRectMake((int[]){12,58,271,320}[j],50,34,34);
        v.layer.cornerRadius=17;v.backgroundColor=UIColor.darkGrayColor;v.tintColor=UIColor.whiteColor;
        [v setImage:[UIImage systemImageNamed:@[@"plus",@"slash.circle",@"mic",@"arrow.up"][j]] forState:UIControlStateNormal];[card addSubview:v];
    }
    _actor=[MPPipActor new];[host addSubview:_actor];_home=YES;_size=28;_roam=YES;_homeX=.63;_homeName=MPHomeNameDefault;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];mpInit(&_pet,99);_pet.pos=.63;mpSetInterval(&_pet,30.);
    [self loadRoom:@{@"style":@2,@"lights":@NO}];[self waitForEdge:1.];
    NSArray *state=[self atlasValues];MPComposerSample s={b,b,b,card.bounds};double now=1.,last=0.;
    int shows=0,complete=0,photos=0,seen=0;BOOL playing=NO,life=NO,toy=NO;
    for(int j=0;j<30*390&&complete<6;j++){@autoreleasepool{
        now+=1./30.;[self followSample:s source:card viewport:host.bounds grid:3 safe:0 now:now];
        if(_toyActive)toy=YES;if(_sofaActive)life=YES;
        if(_autoSky){
            SKY(!_toyActive&&!_sofaActive&&!_panel&&!_atlas&&_projection.image&&_projection.superview==_furniture);
            SKY(!_projection.userInteractionEnabled&&!CGRectIntersectsRect([_projection convertRect:_projection.bounds toView:card],e.frame));
            SKY(_lastA==mpCharts[_skyShow].action&&CGRectContainsRect(CGRectInset(_furniture.bounds,-.1,-.1),_projection.frame));
            if(!playing){
                SKY(!shows?now-1.>=3.&&now-1.<18.:now-last>=45.-.001);
                printf("skyAuto=%d at %.2f seconds\n",_skyShow,now-1.);
                last=now;shows++;seen|=1<<_skyShow;playing=YES;
            }
            SKY(_filmPage==_skyShow);
            if(now-last>=3.01)SKY(_skyPhase==(unsigned)mpCharts[_skyShow].count&&_filmFrame>=0);
            if(now-last<2.99)SKY(_filmFrame==-1);
            if(capture&&shows==1&&((int)round((now-last)*30.))%3==0){
                [host layoutIfNeeded];[card.layer displayIfNeeded];
                SKY(([UIImagePNGRepresentation(mpPanTestSnapshot(host,2)) writeToFile:[NSString stringWithFormat:@"autosky-%03d.png",photos++] atomically:YES]));
            }
        }else if(playing){
            SKY(now-last>=5.99&&now-last<6.05&&!_projection);playing=NO;complete++;if(capture)break;
        }
    }}
    if(capture)return photos>=59;
    SKY(seen==63&&complete==6&&shows==6&&life&&toy&&writes==0&&[[self atlasValues] isEqualToArray:state]);
    [self endToy];[self endSeat];_autoSkyDue=now;
    _lifeEnabled=NO;[self autoSkyAt:now clear:YES];SKY(!_projection);_lifeEnabled=YES;
    _roam=NO;[self autoSkyAt:now+5. clear:YES];SKY(!_projection);_roam=YES;
    _manualUntil=now+15.;[self autoSkyAt:now+10. clear:YES];SKY(!_projection);
    [self autoSkyAt:now+16. clear:YES];SKY(_autoSky);
    e.text=@"草稿";e.selectedRange=NSMakeRange(1,1);[self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:e]];
    SKY(!_projection&&[e.text isEqualToString:@"草稿"]&&NSEqualRanges(e.selectedRange,NSMakeRange(1,1)));
    [self autoSkyAt:now+70. clear:NO];SKY(!_projection);e.text=@"";_typingUntil=0;_typed=0;
    [self autoSkyAt:now+75. clear:YES];SKY(_autoSky);[self respondAt:now+75.2];SKY(!_projection);
    [self stop:nil];SKY(!_autoSky&&!_projection&&!_autoSkyDue&&[self collectedCharts]==0);
    puts("Auto sky OK: 6/6 automatic cycles with toys and lounge, interruption, progress unchanged");return YES;
}
@end
// Scheduler policy fixture: no UIWindow or scene is created. The scene token
// is only passed to the mock prepare, never to UIKit.
@interface MPAutoSkyPolicyTest : MPPipHost { BOOL _fxReady; int _records; }
- (BOOL)exercise;
@end
@implementation MPAutoSkyPolicyTest
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now { (void)event;(void)now;_records++; }
- (UIWindowScene *)fullEffectScene { return _fxReady?(UIWindowScene *)self:nil; }
- (BOOL)prepareFullEffectInScene:(UIWindowScene *)scene { return scene==(UIWindowScene *)self; }
- (BOOL)exercise {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    _actor=[MPPipActor new];[host addSubview:_actor];
    _stunt=(MPStunt){MPGrounded,0.,0.,0.};
    _fxArt=mpFurnishing();_fxArt.hidden=YES;
    // 0) Duty-cycle budget (fix 3). All six toggles stay on; the schedule below
    //    is what changed. The 2.0.6 numbers (world 10 s, cooldown 7 s, wish
    //    45 s, fireworks 90 s, rain 30 s) hold an overlay on screen 51 % of the
    //    time in the offline simulation of this scheduler; 25/12/90/180/60
    //    gives 22.7 %. Every interval must keep at least ~4 idle seconds per
    //    second of effect, and the shared gate must exceed the 6 s wish.
    SKY(fabs(mpFxWorldGap-25.)<1e-9&&fabs(mpFxCooldown-12.)<1e-9&&fabs(mpFxSkyGap-90.)<1e-9);
    SKY(fabs(mpFxCelebGap-180.)<1e-9&&fabs(mpFxRainGap-60.)<1e-9&&fabs(mpFxRetry-10.)<1e-9);
    SKY(fabs(mpFxTypedGate-3.)<1e-9&&mpFxCooldown>=6.&&mpFxCooldown<mpFxWorldGap);
    SKY(mpFxWorldGap>=5.*4.2&&mpFxRainGap>=10.*4.2&&mpFxSkyGap>=15.*6.&&mpFxCelebGap>=25.*3.6);
    // Idle gate: 3 s after the last input (_typed) or VoiceOver blocks an
    // automatic start; a VoiceOver overlay would be invisible to the user.
    SKY(mpAutoEffectBlocked(400.,399.,NO)&&!mpAutoEffectBlocked(400.,397.,NO));
    SKY(mpAutoEffectBlocked(400.,0.,YES)&&!mpAutoEffectBlocked(400.,0.,NO));
    // 1) Failure path: no effect, _autoSky rolled back, star lane delayed,
    //    cooldown never armed and the turn counter never advances.
    _fxReady=NO;_records=0;
    _autoSkyEnabled=YES;_fxRainEnabled=_fxCelebrationEnabled=_fxMeteorEnabled=_fxFireflyEnabled=_fxHeartEnabled=NO;
    _autoSkyDue=0.;_fxCelebDue=0.;_fxRainDue=0.;_worldNextAt=0.;_worldCooldownUntil=0.;
    _autoSky=NO;_fxActive=NO;_fxKind=0;_worldEvent=0;_worldSerial=0;_skyTurn=0;_skyShow=0;_projectAt=0.;
    [self autoSkyAt:100. clear:YES];
    SKY(!_fxActive&&!_autoSky&&!_worldEvent&&fabs(_autoSkyDue-103.)<1e-6);
    [self autoSkyAt:103. clear:YES];
    SKY(!_fxActive&&!_autoSky&&!_worldEvent&&_skyTurn==0&&_records==0);
    SKY(_autoSkyDue>=113.-1e-6&&_worldCooldownUntil==0.&&_fxArt.hidden&&!mpFullWarmRunning);
    // 2) Star wish success: cooldown/next-at and both other lanes move,
    //    _projectAt resets, _skyShow/_skyTurn advance, art stays hidden.
    _fxReady=YES;
    BOOL reduced=UIAccessibilityIsReduceMotionEnabled();
    for(int i=0;i<12;i++){
        (void)mpFullRainFrame(i);(void)mpFullCelebrationFrame(i,reduced);
        (void)mpFullMeteorFrame(i,reduced);(void)mpFullFireflyFrame(i,reduced);(void)mpFullHeartFrame(i,reduced);
    }
    _autoSkyEnabled=YES;_fxCelebrationEnabled=YES;_fxRainEnabled=YES;
    _fxMeteorEnabled=_fxFireflyEnabled=_fxHeartEnabled=NO;
    _autoSkyDue=200.;_fxCelebDue=200.;_fxRainDue=200.;_worldNextAt=200.;_worldCooldownUntil=0.;
    _autoSky=NO;_fxActive=NO;_fxKind=0;_worldEvent=0;_worldSerial=0;_skyTurn=0;_skyShow=0;_projectAt=0.;_fxArt.hidden=NO;
    int before=_records;
    [self autoSkyAt:200. clear:YES];
    SKY(_fxActive&&_fxKind==1&&_worldEvent==1&&_autoSky&&_fxArt.hidden);
    SKY(_skyTurn==1&&_skyShow==0&&_projectAt==200.&&_records==before+1);
    SKY(_autoSkyDue>=290.-1e-6&&_worldCooldownUntil>=212.-1e-6&&_worldNextAt>=225.-1e-6);
    SKY(_fxCelebDue>=212.-1e-6&&_fxRainDue>=212.-1e-6);
    [self autoSkyAt:201. clear:YES];
    SKY(_fxActive&&_fxKind==1&&_skyTurn==1&&_records==before+1);
    [self endFullEffect];
    SKY(!_fxActive&&!_autoSky&&!_worldEvent&&_fxKind==0&&_fxArt.hidden);
    [self autoSkyAt:206.5 clear:YES];SKY(!_fxActive&&!_autoSky);
    [self autoSkyAt:212. clear:YES];
    SKY(_fxActive&&_fxKind==3&&_worldEvent==3&&!_autoSky&&_fxArt.hidden);
    SKY(_worldCooldownUntil>=224.-1e-6&&_worldNextAt>=237.-1e-6);
    SKY(_fxCelebDue>=392.-1e-6&&_fxRainDue>=224.-1e-6&&_autoSkyDue>=290.-1e-6&&_projectAt==200.);
    [self endFullEffect];
    [self autoSkyAt:223.9 clear:YES];SKY(!_fxActive&&!_worldEvent);
    [self autoSkyAt:224. clear:YES];
    SKY(_fxActive&&_fxKind==2&&_worldEvent==2&&!_autoSky&&_fxArt.hidden);
    SKY(_worldCooldownUntil>=236.-1e-6&&_worldNextAt>=249.-1e-6&&_fxRainDue>=284.-1e-6&&_fxCelebDue>=392.-1e-6);
    [self endFullEffect];
    // 3) Unsafe hold staggers star -> fireworks -> rain -> world 7 s apart;
    //    a repeated unsafe frame only moves the same pattern, and returning
    //    safe does not fire everything at once.
    _fxReady=YES;
    _autoSkyEnabled=YES;_fxCelebrationEnabled=YES;_fxRainEnabled=YES;
    _fxMeteorEnabled=YES;_fxFireflyEnabled=YES;_fxHeartEnabled=NO;
    _autoSkyDue=300.;_fxCelebDue=300.;_fxRainDue=300.;_worldNextAt=300.;_worldCooldownUntil=0.;
    _autoSky=NO;_fxActive=NO;_fxKind=0;_worldEvent=0;_worldSerial=0;_skyTurn=0;
    _drag=YES;
    [self autoSkyAt:400. clear:YES];
    SKY(fabs(_autoSkyDue-405.)<1e-6&&fabs(_fxCelebDue-412.)<1e-6);
    SKY(fabs(_fxRainDue-419.)<1e-6&&fabs(_worldNextAt-426.)<1e-6);
    SKY(_worldCooldownUntil==0.&&!_fxActive&&!_autoSky&&!_worldEvent);
    [self autoSkyAt:400.5 clear:YES];
    SKY(fabs(_autoSkyDue-405.5)<1e-6&&fabs(_fxCelebDue-412.5)<1e-6);
    SKY(fabs(_fxRainDue-419.5)<1e-6&&fabs(_worldNextAt-426.5)<1e-6);
    _drag=NO;
    [self autoSkyAt:400.6 clear:YES];
    SKY(!_fxActive&&!_autoSky&&!_worldEvent);
    [self autoSkyAt:405.5 clear:YES];
    SKY(_fxActive&&_fxKind==1&&_worldEvent==1&&_autoSky);
    SKY(_fxCelebDue>=417.5-1e-6&&_fxRainDue>=419.5-1e-6&&_worldNextAt>=430.5-1e-6);
    SKY(_autoSkyDue>=495.5-1e-6&&_worldCooldownUntil>=417.5-1e-6);
    [self endFullEffect];
    [self autoSkyAt:417.4 clear:YES];SKY(!_fxActive&&!_worldEvent);
    [self autoSkyAt:417.5 clear:YES];
    SKY(_fxActive&&_fxKind==3&&_worldEvent==3&&!_autoSky);
    SKY(_fxRainDue>=429.5-1e-6&&_worldNextAt>=442.5-1e-6&&_fxCelebDue>=597.5-1e-6);
    [self endFullEffect];
    // 4) Heart request is retained while the switch is off and while prepare
    //    fails; it is consumed only on a real start and gated by cooldown/next.
    _autoSkyEnabled=_fxCelebrationEnabled=_fxRainEnabled=_fxMeteorEnabled=_fxFireflyEnabled=NO;
    _fxHeartEnabled=NO;_worldHeartRequest=YES;
    _autoSkyDue=1000.;_fxCelebDue=1000.;_fxRainDue=1000.;_worldNextAt=500.;_worldCooldownUntil=0.;
    _autoSky=NO;_fxActive=NO;_fxKind=0;_worldEvent=0;_worldSerial=0;_fxReady=YES;
    [self autoSkyAt:500. clear:YES];
    SKY(_worldHeartRequest&&!_fxActive&&!_worldEvent&&_worldNextAt>=525.-1e-6);
    _fxHeartEnabled=YES;_fxReady=NO;_worldHeartRequest=YES;
    _worldNextAt=500.;_worldCooldownUntil=0.;_worldSerial=0;_fxActive=NO;_worldEvent=0;
    [self autoSkyAt:501. clear:YES];
    SKY(_worldHeartRequest&&_worldSerial==0&&!_fxActive&&!_worldEvent&&_worldNextAt>=511.-1e-6&&_worldCooldownUntil==0.);
    _fxReady=YES;
    [self autoSkyAt:511. clear:YES];
    SKY(!_worldHeartRequest&&_worldSerial==1&&_fxActive&&_fxKind==6&&_worldEvent==6&&!_autoSky&&_fxArt.hidden);
    SKY(_worldCooldownUntil>=523.-1e-6&&_worldNextAt>=536.-1e-6);
    [self endFullEffect];
    // Pending bond heart waits for both cooldown (523) and world-next (536)
    // before retrying: one probe lands inside each gate.
    _worldHeartRequest=YES;
    [self autoSkyAt:512. clear:YES];
    SKY(_worldHeartRequest&&!_fxActive&&!_worldEvent);
    [self autoSkyAt:522.9 clear:YES];
    SKY(_worldHeartRequest&&!_fxActive&&!_worldEvent);
    [self autoSkyAt:535.9 clear:YES];
    SKY(_worldHeartRequest&&!_fxActive&&!_worldEvent);
    [self autoSkyAt:536.1 clear:YES];
    SKY(!_worldHeartRequest&&_fxActive&&_fxKind==6&&_worldSerial==2);
    [self endFullEffect];
    // 5) All switches off: no effect starts; world lane pushes itself; then a
    //    world event arms cooldown and moves the other lanes past the gate.
    _autoSkyEnabled=_fxCelebrationEnabled=_fxRainEnabled=_fxMeteorEnabled=_fxFireflyEnabled=_fxHeartEnabled=NO;
    _fxReady=YES;_worldHeartRequest=NO;
    _autoSkyDue=0.;_fxCelebDue=0.;_fxRainDue=0.;_worldNextAt=0.;_worldCooldownUntil=0.;
    _autoSky=NO;_fxActive=NO;_fxKind=0;_worldEvent=0;_worldSerial=0;
    [self autoSkyAt:600. clear:YES];
    SKY(!_fxActive&&!_autoSky&&!_worldEvent&&fabs(_autoSkyDue-603.)<1e-6);
    [self autoSkyAt:608. clear:YES];
    SKY(!_fxActive&&!_autoSky&&!_worldEvent&&_worldNextAt>=633.-1e-6);
    _fxMeteorEnabled=YES;_fxFireflyEnabled=YES;
    _autoSkyDue=610.;_fxCelebDue=610.;_fxRainDue=610.;_worldNextAt=618.;_worldCooldownUntil=0.;_worldSerial=0;
    [self autoSkyAt:618. clear:YES];
    SKY(_fxActive&&_worldEvent==4&&_worldSerial==1&&_fxKind==4&&!_autoSky);
    SKY(_worldCooldownUntil>=630.-1e-6&&_worldNextAt>=643.-1e-6);
    SKY(_autoSkyDue>=630.-1e-6&&_fxCelebDue>=630.-1e-6&&_fxRainDue>=630.-1e-6);
    [self endFullEffect];
    _worldNextAt=620.;_worldCooldownUntil=625.;
    [self autoSkyAt:624.9 clear:YES];
    SKY(!_fxActive&&!_worldEvent&&_worldSerial==1);
    [self autoSkyAt:625.1 clear:YES];
    SKY(_fxActive&&_worldSerial==2&&(_worldEvent==4||_worldEvent==5)&&_worldCooldownUntil>=637.1-1e-6);
    [self endFullEffect];
    // 6) Idle gate: input within the last 3 s blocks automatic effects and uses
    //    the same staggered recovery; once the quiet window has passed the star
    //    wish fires with the full 90 s cadence.
    _autoSkyEnabled=YES;_fxCelebrationEnabled=_fxRainEnabled=_fxMeteorEnabled=_fxFireflyEnabled=_fxHeartEnabled=NO;
    _fxReady=YES;_worldHeartRequest=NO;
    _autoSkyDue=700.;_fxCelebDue=700.;_fxRainDue=700.;_worldNextAt=700.;_worldCooldownUntil=0.;
    _autoSky=NO;_fxActive=NO;_fxKind=0;_worldEvent=0;_worldSerial=0;
    _typed=698.;
    [self autoSkyAt:700. clear:YES];
    SKY(!_fxActive&&!_autoSky&&!_worldEvent&&fabs(_autoSkyDue-705.)<1e-6&&fabs(_worldNextAt-726.)<1e-6);
    SKY(fabs(_fxCelebDue-712.)<1e-6&&fabs(_fxRainDue-719.)<1e-6);
    _typed=701.5;
    [self autoSkyAt:704. clear:YES];
    SKY(!_fxActive&&!_autoSky&&fabs(_autoSkyDue-709.)<1e-6&&fabs(_worldNextAt-730.)<1e-6);
    [self autoSkyAt:709.1 clear:YES];
    SKY(_fxActive&&_fxKind==1&&_worldEvent==1&&_autoSky&&_fxArt.hidden);
    SKY(_autoSkyDue>=799.1-1e-6&&_worldCooldownUntil>=721.1-1e-6&&_worldNextAt>=734.1-1e-6);
    [self endFullEffect];
    _typed=0.;
    puts("Auto sky OK: 25/12/90/180/60 duty cycle (51%->22.7%), refusal rollback, star->fireworks->rain gates, staggered unsafe hold, heart request retained, world cooldown, 3 s input idle gate, no window");
    return YES;
}
@end
// Automatic star-sky playback is a detached full-screen scheduler. The old
// MPSkyRun fixture above is kept only for historical comparison; the release
// test exercises the new scheduler policy without opening any window.
static BOOL mpAutoSkyTest(BOOL capture){
    (void)capture;return [[MPAutoSkyPolicyTest new] exercise];
}
#undef SKY
