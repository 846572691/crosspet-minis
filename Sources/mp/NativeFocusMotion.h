// Real iOS image/geometry path, simulated focus, synthetic timestamps.
// In 1.7.6 visible ink and a busy display link could still be one frozen cel.
@interface MPFocusMotionFixture : MPOuterFixture {
    int _sideEffects;
}
- (int)runMotion:(CGFloat)grid hz:(int)hz;
@end
@implementation MPFocusMotionFixture
- (void)pulse {}
- (BOOL)beginVisit:(double)now direct:(BOOL)direct {++_sideEffects;return NO;}
- (void)cueWeather:(double)now {++_sideEffects;}
- (void)maybeMischiefAt:(double)now {++_sideEffects;}
- (void)sayFor:(int)act voice:(MPVoice)voice now:(double)now {++_sideEffects;}
- (int)runMotion:(CGFloat)grid hz:(int)hz {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    CGRect box=CGRectMake(12,411.+1./3.,369,290./3.);
    UIView *wrap=[[UIView alloc]initWithFrame:box],*card=[[UIView alloc]initWithFrame:wrap.bounds];
    [host addSubview:wrap];[wrap addSubview:card];card.clipsToBounds=YES;card.layer.cornerRadius=20.;
    MPPanTestEditor *edit=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,17)];
    edit.accessibilityIdentifier=@"composerTextView";[card addSubview:edit];_field=edit;
    _actor=[MPPipActor new];_actor.isAccessibilityElement=YES;[host addSubview:_actor];_home=NO;_size=28;_roam=YES;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    mpInit(&_pet,72);mpSetInterval(&_pet,30.);_autoVisit=YES;_rainPercent=100;_mischiefPercent=100;
    double now=CACurrentMediaTime(),dt=1./hz;[self waitForEdge:now];
    MPComposerSample s={box,box,box,card.bounds};
    for(int i=0;i<hz/2;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(_actor.hidden||!_actor.image||!_actor.userInteractionEnabled||_lastA!=MPWave)return 701;
    edit.simulatedFocus=YES;
    NSNotification *focus=[NSNotification notificationWithName:UITextViewTextDidBeginEditingNotification object:edit];
    [self editingBegan:focus];
    double before=_pet.elapsed,x0=_actor.center.x,travel=0.;int pixels=0,wavePixels=0;
    NSData *prev=mpPanImageBytes(_actor.image);_chat.boredAt=0.;_chat.ambientAfter=0.;
    // Keep the keyboard still after focus. Never infer motion from docking.
    for(int i=0;i<hz*4;i++){
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
        if(![self inkOnRoof:box scale:grid parent:wrap.layer]||!_actor.userInteractionEnabled||
           !_actor.isAccessibilityElement||_actor.accessibilityElementsHidden||_actor.pictureLayer.contents!=(__bridge id)_actor.image.CGImage)return 702;
        NSData *raw=mpPanImageBytes(_actor.image);
        if(![prev isEqualToData:raw]){pixels++;if(_lastA==MPWave)wavePixels++;prev=raw;}
        travel=fmax(travel,fabs(_actor.center.x-x0));
    }
    printf("Focus %.0fx/%dHz 4s: elapsed %.3f -> %.3f, changed bitmaps %d (wave %d), max X shift %.3f pt\n",grid,hz,before,_pet.elapsed,pixels,wavePixels,travel);fflush(stdout);
    if(_pet.elapsed<before+3.99||pixels<8||wavePixels<1)return 703;
    if(travel<40.||_pet.act!=MPWalk||!_pet.glide||_pet.limit!=30.||_sideEffects)return 704;
    // Cross the normal 30 s turn while focused. Nothing may be queued for blur.
    int changes=0;
    for(int i=0;i<hz*28;i++){
        int a=_pet.act;
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
        if(a!=_pet.act)changes++;
        if(_sideEffects||_turns||_borrow||_mischiefActive||_cueRainAt||_bubble.superview||_rain)return 705;
    }
    if(changes!=1||fabs(_pet.elapsed-(before+2.))>dt+.001)return 706;
    // Writable content without focus, then marked-only input. Match production
    // reaction timing but supply the same accelerated time as the frame loop.
    for(int ime=0;ime<=1;ime++){
        edit.simulatedFocus=ime;
        NSString *text=ime?@"pin":@"测试🌼文字";
        if(ime){
            edit.text=@"";[edit setMarkedText:text selectedRange:NSMakeRange(3,0)];
            edit.simulatedMarkedOnly=YES;if(edit.hasText||!edit.markedTextRange)return 707;
        }else{edit.text=text;edit.selectedRange=NSMakeRange(1,2);}
        NSRange selection=edit.selectedRange;
        [self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit]];
        [self typedAt:now];mpTravel(&_pet,MPWalk,_range);
        double x=_actor.center.x;int keyCels=0;
        for(int i=0;i<3*hz;i++){
            int last=_lastT;
            [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
            if(i<hz){if(_lastA!=MPKeys)return 708;if(_lastT!=last)keyCels++;}
            if(!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||_actor.accessibilityElementsHidden||
               _actor.pictureLayer.hidden||_sideEffects||_turns)return 709;
        }
        if(keyCels<4||_lastA!=MPWalk||fabs(_actor.center.x-x)<12.||_pet.elapsed<1.5)return 710;
        if(![edit.text isEqualToString:text]||!NSEqualRanges(selection,edit.selectedRange)||
           (ime&&(!edit.markedTextRange||![[edit textInRange:edit.markedTextRange] isEqualToString:text])))return 711;
        // Even the action boundary cannot stall while resizing in the editor.
        _pet.elapsed=_pet.limit-dt*.5;_quietUntil=now+.12;
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
        if(_sideEffects||_pet.elapsed>.01||_turns)return 712;
    }
    edit.simulatedMarkedOnly=NO;[edit unmarkText];edit.text=@"";
    [self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit]];
    // A focus or typing notification must not cancel a gesture already held.
    [_actor touchesBegan:[NSSet set] withEvent:nil];_holding=YES;
    if(!_actor.fingerDown)return 713;
    [self editingBegan:focus];
    if(!_actor.fingerDown||!_holding)return 714;
    [_actor touchesEnded:[NSSet set] withEvent:nil];_holding=NO;
    // A pinned pet animates but never changes X, including after blur.
    _roam=NO;mpPlay(&_pet,MPWave,30.);x0=_actor.center.x;
    for(int i=0;i<2*hz;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(fabs(_actor.center.x-x0)>.001||_pet.elapsed<1.99||_lastA!=MPWave||_sideEffects)return 715;
    edit.simulatedFocus=NO;_chat.boredAt=now+20.;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||_actor.accessibilityElementsHidden||_sideEffects||_cueRainAt)return 716;
    [self stop:nil];return 0;
}
@end
