// MPPipHost lifecycle fragment (Objective-C, included once inside
// @implementation MPPipHost in Pip.m, before MPPipHostPreferences.inc).
// Contract: owns start/wake/stop/detach/dealloc, the finder timer, the
// display link, the ping source and the notification observers. Every entry
// point is main-thread only and idempotent; stop/detach/dealloc tolerate any
// prior teardown, and start is a no-op while already attached. Cold-start
// defaults come from MPHostConstants.h (rain/mischief from their model
// headers), so they stay identical to Pip.m reset:.
// A pending re-attach probe after detach is cancelled by any later stop.
static unsigned mpDetachSerial;
// Finder polling: 0.65 s while an editor is expected, then one 1.8 s gap per
// fire once five consecutive scans came up empty. Only the fire date of the
// existing timer moves, so no timer is created or destroyed by the backoff;
// wake/stop and a successful scan reset the counter.
static int mpFinderMisses;
static const double mpFinderFast=.65;
static const double mpFinderSlow=1.8;
static const int mpFinderMissLimit=5;
- (void)start {
    if(_actor)return;
    mpInit(&_pet,arc4random());_touch.random=arc4random();mpDailyMomentReset(&_dailyMoment);
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    [self loadWorldEffectPreferences];
    _rainPercent=mpRainClamp([d objectForKey:MPRainKey]?(int)[d integerForKey:MPRainKey]:MPRainDefaultPercent);
    _mischiefPercent=mpMischiefClamp([d objectForKey:MPMischiefKey]?(int)[d integerForKey:MPMischiefKey]:MPMischiefDefault);
    _rainNextAt=0;_grabStreak=-1;_grabLastTime=0;_trickForce=-1;
    _home=[d objectForKey:MPHomeKey]?[d boolForKey:MPHomeKey]:MPHomeDefault;
    [self loadRoom:[d dictionaryForKey:MPRoomKey]];
    [self loadAtlas:[d objectForKey:MPAtlasKey]];
    _homeX=mpClamp([d objectForKey:MPHomeXKey]?[d doubleForKey:MPHomeXKey]:MPHomeXDefault,0,1);
    _homeName=[self cleanHomeName:[d stringForKey:MPHomeNameKey]];
    mpSetInterval(&_pet,[d objectForKey:MPSecondsKey]?[d doubleForKey:MPSecondsKey]:MPIntervalDefault);
    _autoVisit=[d objectForKey:MPVisitsKey]?[d boolForKey:MPVisitsKey]:MPAutoVisitDefault;
    _roam=[d objectForKey:MPRoamKey]?[d boolForKey:MPRoamKey]:MPRoamDefault;
    _size=mpClamp([d objectForKey:MPSizeKey]?(double)[d doubleForKey:MPSizeKey]:MPSizeDefault,MPSizeMin,MPSizeMax);
    // 1.0/1.1 stored the lift. Do not read or write those keys, even in fixed mode.
    _gap=0;_stunt=(MPStunt){0};
    if(_home)_pet.pos=_homeX;
    else if(!_roam&&[d objectForKey:MPPlaceKey])_pet.pos=mpClamp([d doubleForKey:MPPlaceKey],0,1);
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    _cometFrames=[NSMutableDictionary dictionary];
    _actor=[MPPipActor new];
    _actor.userInteractionEnabled=YES;
    _actor.backgroundColor=UIColor.clearColor;_actor.opaque=NO;
    _actor.layer.magnificationFilter=kCAFilterNearest;
    _actor.layer.minificationFilter=kCAFilterNearest;
    _actor.isAccessibilityElement=YES;
    _actor.accessibilityLabel=@"小橘，像素伙伴";
    _actor.accessibilityIdentifier=@"MinisPip.Actor";
    _actor.accessibilityTraits=UIAccessibilityTraitButton;
    _actor.accessibilityHint=@"点一下招呼，拖动可提起，停着长按后松手可打开动作菜单";
    __weak MPPipHost *weak=self;
    _actor.press=^(BOOL settings){if(settings)[weak togglePanel];else [weak greet];};
    [_actor addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap:)]];
    UILongPressGestureRecognizer *hold=[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(hold:)];
    hold.minimumPressDuration=.45;hold.delegate=self;[_actor addGestureRecognizer:hold];
    UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(pan:)];
    pan.maximumNumberOfTouches=1;pan.delegate=self;[_actor addGestureRecognizer:pan];
    NSNotificationCenter *n=NSNotificationCenter.defaultCenter;
    [n addObserver:self selector:@selector(wake:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [n addObserver:self selector:@selector(stop:) name:UIApplicationWillResignActiveNotification object:nil];
    [n addObserver:self selector:@selector(stop:) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [n addObserver:self selector:@selector(purgeFrames:) name:UIApplicationDidReceiveMemoryWarningNotification object:nil];
    [n addObserver:self selector:@selector(editingBegan:) name:UITextViewTextDidBeginEditingNotification object:nil];
    [n addObserver:self selector:@selector(typing:) name:UITextViewTextDidChangeNotification object:nil];
    [self wake:nil];
}



- (void)wake:(NSNotification *)note {
    if(UIApplication.sharedApplication.applicationState!=UIApplicationStateActive)return;
    if(!_finder && !_screen){
        mpFinderMisses=0;
        _finder=[NSTimer scheduledTimerWithTimeInterval:mpFinderFast target:self selector:@selector(search:) userInfo:nil repeats:YES];
        _finder.tolerance=.1;[self search:nil];
    }
}

- (void)stop:(NSNotification *)note {
    ++mpDetachSerial;
    mpFinderMisses=0;
    [_finder invalidate];_finder=nil;[_screen invalidate];_screen=nil;
    _field=nil;_card=nil;_lastSource=nil;_typed=0;_lastScan=0;_lastProbe=0;_lastRect=CGRectZero;
    [self clearGarden];
    mpQuietRequestAt=0.;mpPresented=(MPPresentedCache){0};
    _invalidSince=0;_perf=(MPFrameStats){0};_stalls=0;_sysStalls=0;
    _stallCap=0;_cleanWindows=0;
    [self stopPing];_lastStamp=0.;_unknownStalls=0;mpFullCancelWarm();
    [self finishRain];_rainNextAt=0;[self finishSpit];[self hush];
    mpDailyMomentReset(&_dailyMoment);
    [self waitForEdge:CACurrentMediaTime()];[_actor removeFromSuperview];
}

- (void)startPing {
    if(_pingTimer)return;
    dispatch_queue_t q=dispatch_queue_create("local.minispip.ping",DISPATCH_QUEUE_SERIAL);
    dispatch_semaphore_t gate=dispatch_semaphore_create(1);
    _pingGate=gate;
    _pingTimer=dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER,0,0,q);
    dispatch_source_set_timer(_pingTimer,dispatch_time(DISPATCH_TIME_NOW,0),
                              (uint64_t)(50*NSEC_PER_MSEC),5*NSEC_PER_MSEC);
    __weak MPPipHost *weak=self;
    dispatch_source_set_event_handler(_pingTimer,^{
        if(dispatch_semaphore_wait(gate,DISPATCH_TIME_NOW)!=0)return;
        double sent=CACurrentMediaTime();
        dispatch_async(dispatch_get_main_queue(),^{
            MPPipHost *me=weak;
            if(me&&me->_pingGate==gate){
                double done=CACurrentMediaTime();
                me->_pingMax=fmax(me->_pingMax,done-sent);
                mpBeat(&me->_beatSample,me->_perf.last,sent,done);
            }
            dispatch_semaphore_signal(gate);
        });
    });
    dispatch_resume(_pingTimer);
}

- (void)stopPing {
    _pingGate=nil;_beatSample=(MPHeartbeat){0};_pingMax=0.;
    if(_pingTimer){dispatch_source_cancel(_pingTimer);_pingTimer=nil;}
}

- (void)search:(NSTimer *)timer {
    if(_screen||UIApplication.sharedApplication.applicationState!=UIApplicationStateActive)return;
    for(UIScene *scene in UIApplication.sharedApplication.connectedScenes){
        if(scene.activationState!=UISceneActivationStateForegroundActive||![scene isKindOfClass:UIWindowScene.class])continue;
        for(UIWindow *w in ((UIWindowScene *)scene).windows){
            if(!w.isKeyWindow||w.windowLevel!=UIWindowLevelNormal||!mpVisible(w))continue;
            UIView *f=mpFind(w,w,0);if(!mpUncovered(f,w))continue;
            _field=f;_card=mpCard(f,w);_lastSource=_card?:f;_lastRect=CGRectZero;_lastScan=0;
            _lastProbe=CACurrentMediaTime();[self waitForEdge:_lastProbe];
            [w addSubview:_actor];mpFinderMisses=0;[_finder invalidate];_finder=nil;
            _refreshHz=w.screen.maximumFramesPerSecond;
            _screen=[CADisplayLink displayLinkWithTarget:self selector:@selector(update:)];
            mpApplyRefresh(_screen,_refreshHz,0);
            [self startPing];
            [_screen addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];return;
        }
    }
    // Nothing found: keep the same timer, but after mpFinderMissLimit empty
    // scans push its next fire date out to mpFinderSlow. A host with no
    // composer (or a closed session) therefore stops scanning at 1.8 s instead
    // of 0.65 s; a hit, wake or stop brings the fast cadence straight back.
    if(!timer)return;
    if(mpFinderMisses<mpFinderMissLimit)++mpFinderMisses;
    if(mpFinderMisses>=mpFinderMissLimit)[timer setFireDate:[NSDate dateWithTimeIntervalSinceNow:mpFinderSlow]];
}

- (void)purgeFrames:(NSNotification *)note {
    if(!NSThread.isMainThread)return;
    [_art removeAllObjects];[_topRows removeAllObjects];[_cometFrames removeAllObjects];
    mpFullClearFrameCache();mpCelebrationClearCache();mpRoomArtClearCaches();
    [self endFullEffect];_worldNextAt=0.;_worldCooldownUntil=0.;
    [self suspendPanorama];_panorama.image=nil;
    [self invalidateGardenPicture];
    // The room bitmaps are also retained by the views: the strip and the
    // meadow are re-laid every frame from the caches above, the viewer is not.
    _furniture.image=nil;_diorama.image=nil;_garden.image=nil;
    // Leave the viewer empty after a purge. The normal room-pane path will
    // repopulate it on the next display-link callback, keeping memory-warning
    // handling free of synchronous full-size rasterization.
    for(NSUInteger i=0;i<MPArtCapacity;i++)_cacheRing[i]=nil;
    _cacheNext=0;
}

- (void)tickPerf:(CADisplayLink *)link from:(double)now {
    double stamp=link.timestamp;
    MPHeartbeat beat=_beatSample;_beatSample=(MPHeartbeat){0};
    if(_perf.last>0.){
        double dt=now-_perf.last;
        if(dt>=.10){
            ++_stalls;
            MPGapKind kind=mpGapKind(beat,dt,now,now-stamp,stamp-_lastStamp);
            if(kind==MPGapLink)++_sysStalls;
            else if(kind==MPGapUnknown)++_unknownStalls;
            if(_stalls<=32){
                CAFrameRateRange r=link.preferredFrameRateRange;
                [self record:[NSString stringWithFormat:@"stall=%.1fms vsync=%.1fms delay=%.1fms ping=%.1fms dur=%.2fms range=%.0f/%.0f/%.0f paused=%d state=%ld kind=%s replies=%u prevWork=%.2fms",dt*1000.,(stamp-_lastStamp)*1000.,(now-stamp)*1000.,beat.peak*1000.,link.duration*1000.,r.minimum,r.preferred,r.maximum,(int)link.isPaused,(long)UIApplication.sharedApplication.applicationState,kind==MPGapMain?"main":kind==MPGapLink?"sys":"unknown",beat.count,_perf.lastWork*1000.] time:now];
            }
        }
    }
    _lastStamp=stamp;
    mpFrameSample(&_perf,now,CACurrentMediaTime(),stamp,link.targetTimestamp);
    double span=now-_perf.from;
    if(span>=10.){
        _stallCap=mpNextCap(_stallCap,&_cleanWindows,_sysStalls);
        mpApplyRefresh(link,_refreshHz,_stallCap);
        [self record:[NSString stringWithFormat:@"fps=%.1f hz=%ld gap=%.1fms work=%.2fms late=%u hold=%u dock=%u/%u eligible=%u outer=%u clip=%u scale=%u lost=%u move=%u/%u pairs=%u avgPt=%.2f peakPt=%.2f stalls=%u sys=%u ping=%.1fms cap=%ld unknown=%u",
                      _perf.intervals/span,(long)_refreshHz,_perf.gap*1000.,_perf.work*1000.,_perf.late,_perf.held,_perf.docked,_perf.frames,
                      _perf.eligible,_perf.wrapped,_perf.clip,_perf.scale,_perf.detached,_perf.movingPaired,_perf.moving,_perf.paired,
                      _perf.paired?_perf.errSum/_perf.paired:-1.,_perf.paired?_perf.errMax:-1.,_stalls,_sysStalls,_pingMax*1000.,(long)_stallCap,_unknownStalls] time:now];
        _perf=mpNextWindow(now,_perf.lastWork);_stalls=0;_sysStalls=0;_unknownStalls=0;_pingMax=0;
    }
}

- (void)detach {
    [self stop:nil];
    // Back off ~0.9 s before probing again: a persistently invalid presented
    // rect must not attach/detach every frame. A later stop cancels the probe.
    unsigned serial=++mpDetachSerial;
    __weak MPPipHost *weak=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.9*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        MPPipHost *me=weak;
        if(!me||mpDetachSerial!=serial||me->_finder||me->_screen)return;
        if(UIApplication.sharedApplication.applicationState!=UIApplicationStateActive)return;
        [me wake:nil];
    });
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    if(NSThread.isMainThread){
        [_finder invalidate];
        if(_screen)[_screen invalidate];
    }
    if(_pingTimer)dispatch_source_cancel(_pingTimer);
}
