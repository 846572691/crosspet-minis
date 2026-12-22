// Full-screen automatic easter eggs use one transparent noninteractive UIWindow.
// The event scheduler below is local, bounded, and driven by the host display link.
// Duty-cycle budget (2.0.6 fix 3). Every automatic effect repaints a 196x426
// frame pair at 12 fps above the app for 3.6-6 s. The previous schedule
// (world next 10 s, cooldown 7 s, star wish 45 s, fireworks 90 s, star rain
// 30 s) measured a 51 % steady-state occupancy, i.e. an overlay was on screen
// half of the time. The constants below keep all six toggles enabled and
// bound the same offline simulation to ~22.7 % (no overlap between lanes):
// world 4.2 s / 25 s, rain 4.2 s / 60 s, fireworks 3.6 s / 180 s, wish 6 s / 90 s.
static const double mpFxWorldGap=25.;   // world lane (kinds 4/5/6), was 10
static const double mpFxCooldown=12.;   // shared gate after any start, was 7; > longest 6 s effect
static const double mpFxSkyGap=90.;     // star wish (kind 1), was 45
static const double mpFxCelebGap=180.;  // fireworks (kind 3), was 90
static const double mpFxRainGap=60.;    // star rain (kind 2), was 30
static const double mpFxRetry=10.;      // lane retry when nothing can start (unchanged)
// Idle gate: an automatic effect never starts within 3 s of real input (one
// ping is 50 ms, so 3 s is the smallest window that covers a whole typing
// burst and the send/keyboard settle) and never while VoiceOver runs, because
// the overlay is deliberately outside the accessibility tree.
static const double mpFxTypedGate=3.;
static inline BOOL mpAutoEffectBlocked(double now,double typed,BOOL voiceOver){
    return voiceOver||now-typed<mpFxTypedGate;
}
- (BOOL)worldEffectEnabled:(int)kind {
    switch(kind){case 1:return _autoSkyEnabled;case 2:return _fxRainEnabled;case 3:return _fxCelebrationEnabled;case 4:return _fxMeteorEnabled;case 5:return _fxFireflyEnabled;case 6:return _fxHeartEnabled;default:return NO;}
}
// Single commit point after any full-screen effect really starts: arm the
// shared cooldown, push the world lane to at least +mpFxWorldGap, and move
// every other due time past the same gate so two kinds never run back-to-back.
- (void)commitWorldEffect:(int)kind now:(double)now {
    double gate=now+mpFxCooldown;
    _worldCooldownUntil=fmax(_worldCooldownUntil,gate);
    _worldNextAt=fmax(_worldNextAt,now+mpFxWorldGap);
    if(kind!=1)_autoSkyDue=fmax(_autoSkyDue,gate);
    if(kind!=2)_fxRainDue=fmax(_fxRainDue,gate);
    if(kind!=3)_fxCelebDue=fmax(_fxCelebDue,gate);
    // The pet's star-wish animation reads _projectAt as its local zero.
    if(kind==1)_projectAt=now;
}
- (void)endFullEffect {
    if(!_fxActive&&!_fxKind&&!_autoSky&&!_worldEvent&&(!_fxWindow||_fxWindow.hidden)&&
       (!_fxRoot||_fxRoot.view.hidden)&&!_fxBack.image&&!_fxArt.image)return;
    // The overlay window is ordered in once, when it is created, and is never
    // reordered per effect; stopping only hides its root view so the render
    // server keeps its window list stable and no image survives.
    _fxRoot.view.hidden=YES;
    _fxActive=NO;_fxKind=0;_fxFrame=-1;_autoSky=NO;_worldEvent=0;
    _fxBack.image=nil;_fxArt.image=nil;_fxArt.hidden=YES;_fxBack.alpha=0.;_fxArt.alpha=0.;
    // Keep the bounded per-kind frame banks for the next round. The host's
    // memory warning handler (purgeFrames) still clears them through
    // mpFullClearFrameCache() / mpCelebrationClearCache().
}
// Scene lookup is side-effect free: a cold effect may prewarm, but must not
// allocate or order in its overlay until its frame bank is ready.
- (UIWindowScene *)fullEffectScene {
    UIWindowScene *scene=_actor.window.windowScene;
    if(scene)return scene.activationState==UISceneActivationStateForegroundActive?scene:nil;
    for(UIScene *s in UIApplication.sharedApplication.connectedScenes)
        if(s.activationState==UISceneActivationStateForegroundActive&&[s isKindOfClass:UIWindowScene.class])return (UIWindowScene *)s;
    return nil;
}
- (BOOL)prepareFullEffectInScene:(UIWindowScene *)scene {
    if(_fxWindow&&_fxBack&&_fxArt&&_fxWindow.windowScene==scene)return YES;
    UIWindow *w=[[UIWindow alloc]initWithWindowScene:scene];if(!w)return NO;
    if(_fxWindow){_fxWindow.hidden=YES;_fxWindow=nil;_fxBack=nil;_fxArt=nil;_fxRoot=nil;}
    w.windowLevel=UIWindowLevelAlert-1.;w.backgroundColor=UIColor.clearColor;w.opaque=NO;
    w.userInteractionEnabled=NO;w.accessibilityElementsHidden=YES;w.hidden=YES;
    UIViewController *vc=[UIViewController new];vc.view.backgroundColor=UIColor.clearColor;vc.view.userInteractionEnabled=NO;vc.view.accessibilityElementsHidden=YES;vc.view.opaque=NO;w.rootViewController=vc;
    _fxBack=mpFurnishing();_fxBack.accessibilityIdentifier=@"MinisPip.FullScreenBack";_fxBack.contentMode=UIViewContentModeScaleToFill;_fxBack.userInteractionEnabled=NO;
    _fxBack.layer.magnificationFilter=kCAFilterNearest;_fxBack.layer.minificationFilter=kCAFilterNearest;
    _fxArt=mpFurnishing();_fxArt.accessibilityIdentifier=@"MinisPip.FullScreenArt";_fxArt.contentMode=UIViewContentModeScaleToFill;_fxArt.userInteractionEnabled=NO;_fxArt.hidden=YES;
    _fxArt.layer.magnificationFilter=kCAFilterNearest;_fxArt.layer.minificationFilter=kCAFilterNearest;
    [vc.view addSubview:_fxBack];[vc.view addSubview:_fxArt];_fxWindow=w;_fxRoot=vc;
    // Order the overlay in exactly once, with an empty hidden root view. Every
    // later start/stop only toggles vc.view.hidden, so the window list (and the
    // render server's per-window state) never churns per effect. The window is
    // non-interactive and outside the accessibility tree while idle as well.
    vc.view.hidden=YES;w.hidden=NO;return YES;
}
- (void)layoutFullEffect {
    if(!_fxWindow)return;CGRect b=_fxWindow.bounds;if(CGRectIsEmpty(b))return;
    if(!CGRectEqualToRect(_fxBack.frame,b))_fxBack.frame=b;
    if(!CGRectEqualToRect(_fxArt.frame,b))_fxArt.frame=b;
}
- (BOOL)showFullEffectKind:(int)kind page:(int)page now:(double)now {
    // `page` stays in the selector for older callers; full-screen playback
    // uses the kind's own art bank and never reads the atlas page.
    (void)page;
    if(![self worldEffectEnabled:kind]){_worldNextAt=fmax(_worldNextAt,now+mpFxRetry);return NO;}
    if(_fxActive)return NO;
    UIWindowScene *scene=[self fullEffectScene];
    BOOL reduced=UIAccessibilityIsReduceMotionEnabled();
    if(scene&&!mpFullKindReady(kind,reduced)){
        mpFullWarm(kind,reduced);
        double retry=now+.25;
        if(kind==1)_autoSkyDue=fmax(_autoSkyDue,retry);
        else if(kind==2)_fxRainDue=fmax(_fxRainDue,retry);
        else if(kind==3)_fxCelebDue=fmax(_fxCelebDue,retry);
        else _worldNextAt=fmax(_worldNextAt,retry);
        return NO;
    }
    if(!scene||![self prepareFullEffectInScene:scene]){
        // No scene or a failed prepare leaves no active state; retry later.
        if(kind==1){_autoSky=NO;_autoSkyDue=fmax(_autoSkyDue,now+mpFxRetry);}
        else if(kind==2)_fxRainDue=fmax(_fxRainDue,now+mpFxRetry);
        else if(kind==3)_fxCelebDue=fmax(_fxCelebDue,now+mpFxRetry);
        else _worldNextAt=fmax(_worldNextAt,now+mpFxRetry);
        return NO;
    }
    _fxActive=YES;_fxKind=kind;_fxAt=now;_fxFrame=-1;_fxStill=reduced;_worldEvent=kind;
    if(kind==1)_autoSky=YES;
    // _fxArt is a retained transparent layer that always stays hidden; all
    // playback paints the backdrop below it only.
    _fxArt.hidden=YES;_fxArt.image=nil;_fxArt.alpha=0.;_fxBack.alpha=0.;_fxBack.image=nil;
    // Start = show the overlay's root view. The window itself stays ordered in
    // (prepareFullEffectInScene: orders it in), so this is a view-level change.
    if(_fxWindow.hidden)_fxWindow.hidden=NO;
    _fxRoot.view.hidden=NO;_fxWindow.userInteractionEnabled=NO;[self layoutFullEffect];
    [self commitWorldEffect:kind now:now];
    return YES;
}
- (void)fullEffectAt:(double)now {
    if(!_fxActive)return;
    if(!_fxWindow||_fxWindow.hidden||!_fxRoot||_fxRoot.view.hidden||_drag||_holding||_actor.fingerDown||_panel||_atlas||_borrow||_mischiefActive||_actor.hidden||now<_typingUntil||now<_touch.end||_stunt.stage!=MPGrounded){[self endFullEffect];return;}
    double age=now-_fxAt;double duration=(_fxKind==1?6.:(_fxKind==3?3.6:4.2));
    if(age<0.||age>=duration){[self endFullEffect];return;}
    [self layoutFullEffect];int tick=_fxStill?0:(int)(age*12.);
    if(tick!=_fxFrame){
        _fxFrame=tick;
        UIImage *__strong *slot=mpFullFrameSlot(_fxKind,_fxStill,tick);
        if(!slot||!*slot){[self endFullEffect];return;}
        _fxBack.image=*slot;
    }
    double fade=MIN(age*.9,(duration-age)*1.2);float alpha=(float)mpClamp(fade,0.,1.);
    if(fabsf((float)_fxBack.alpha-alpha)>=.004)_fxBack.alpha=alpha;
}
- (void)startWorldEvent:(int)kind now:(double)now reason:(NSString *)reason {
    if(![self worldEffectEnabled:kind]||_fxActive||now<_worldCooldownUntil)return;
    if(![self showFullEffectKind:kind page:0 now:now])return;
    _worldSerial++;
    [self record:[NSString stringWithFormat:@"worldEvent=%d reason=%@ serial=%u",kind,reason?:@"idle",_worldSerial] time:now];
}
- (void)autoSkyAt:(double)now clear:(BOOL)clear {
    // Legacy carriage (home lane / room rect presence): full-screen effects no
    // longer depend on the inline lane, so the flag stays intentionally unused.
    (void)clear;
    // The idle gate also covers recent input (_typed) and VoiceOver, so an
    // automatic effect never starts while the user is interacting or while
    // the overlay would be invisible to the accessibility tree.
    BOOL idle=!mpAutoEffectBlocked(now,_typed,UIAccessibilityIsVoiceOverRunning());
    BOOL safe=_actor.superview&&!_panel&&!_atlas&&!_drag&&!_holding&&!_actor.fingerDown&&!_actor.hidden&&!_borrow&&!_mischiefActive&&_stunt.stage==MPGrounded&&now>=_touch.end&&now>=_typingUntil&&now>=_manualUntil&&now>=_quietUntil&&idle;
    if(!safe){
        if(_fxActive||_autoSky)[self endFullEffect];
        // Freeze every lane with a single staggered recovery: star wish first,
        // then fireworks, rain and world events 7 s apart. A menu close or
        // keyboard dismissal therefore cannot queue four effects back-to-back.
        _autoSkyDue=fmax(_autoSkyDue,now+5.);
        _fxCelebDue=fmax(_fxCelebDue,now+12.);
        _fxRainDue=fmax(_fxRainDue,now+19.);
        _worldNextAt=fmax(_worldNextAt,now+26.);
        return;
    }
    if(_fxActive)return;
    if(!_autoSkyDue)_autoSkyDue=now+3.;if(!_fxRainDue)_fxRainDue=now+10.;if(!_fxCelebDue)_fxCelebDue=now+35.;if(!_worldNextAt)_worldNextAt=now+8.;
    if(_projection||_comet||_celebration||_toyActive||_sofaActive||_rain)return;
    // Star wish remains available, but its old central art is always hidden.
    if(_autoSkyEnabled&&now>=_autoSkyDue&&now>=_worldCooldownUntil){
        int page=(int)(_skyTurn%MPAtlasCount);
        if([self showFullEffectKind:1 page:page now:now]){
            _skyShow=page;_skyTurn++;
            _autoSkyDue=now+mpFxSkyGap;
            [self record:[NSString stringWithFormat:@"skyAuto=%d",page] time:now];
        }
        return;
    }
    if(_fxCelebrationEnabled&&now>=_fxCelebDue&&now>=_worldCooldownUntil){
        if([self showFullEffectKind:3 page:0 now:now]){
            _fxCelebDue=now+mpFxCelebGap;
            [self record:@"fullCelebration" time:now];
        }
        return;
    }
    if(_fxRainEnabled&&now>=_fxRainDue&&now>=_worldCooldownUntil){
        if([self showFullEffectKind:2 page:0 now:now]){
            _fxRainDue=now+mpFxRainGap;
            [self record:@"fullStarRain" time:now];
        }
        return;
    }
    if(_worldHeartRequest&&_fxHeartEnabled&&now>=_worldCooldownUntil&&now>=_worldNextAt){
        unsigned before=_worldSerial;
        [self startWorldEvent:6 now:now reason:@"bond6"];
        if(_worldSerial!=before)_worldHeartRequest=NO;
        return;
    }
    if(now>=_worldNextAt&&now>=_worldCooldownUntil){
        int kind=0;NSString *reason=@"idle";NSInteger hour=[NSCalendar.currentCalendar component:NSCalendarUnitHour fromDate:NSDate.date];
        if(_lightsOn&&_fxFireflyEnabled){kind=5;reason=@"roomLight";}
        else if((hour>=20||hour<6)&&_fxMeteorEnabled){kind=4;reason=@"localNight";}
        else {int choices[3],count=0;if(_fxMeteorEnabled)choices[count++]=4;if(_fxFireflyEnabled)choices[count++]=5;if(_fxHeartEnabled)choices[count++]=6;if(count)kind=choices[_worldSerial%count];reason=kind==4?@"meteor":(kind==5?@"stardust":@"rainbowHeart");}
        if(kind)[self startWorldEvent:kind now:now reason:reason];else _worldNextAt=now+mpFxWorldGap;
    }
}
