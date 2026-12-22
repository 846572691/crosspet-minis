// Focused editor with draft and IME: the pet must accept actual hit tests,
// tap reactions and direct drags instead of being disabled by input guards.
@interface MPInputPlayFixture : MPPipHost
- (int)exercise:(CGFloat)grid hz:(int)hz;
@end
@implementation MPInputPlayFixture
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (int)exercise:(CGFloat)grid hz:(int)hz {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    CGRect box=CGRectMake(12,411.+1./3.,369,290./3.);
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(0,0,369,290./3.)];
    [host addSubview:card];card.center=CGPointMake(CGRectGetMidX(box),CGRectGetMidY(box));
    card.clipsToBounds=YES;card.layer.cornerRadius=20.;
    MPPanTestEditor *edit=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,17)];
    edit.accessibilityIdentifier=@"composerTextView";[card addSubview:edit];_field=edit;
    _actor=[MPPipActor new];_actor.isAccessibilityElement=YES;[host addSubview:_actor];
    [_actor addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tap:)]];
    [_actor addGestureRecognizer:[[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(hold:)]];
    [_actor addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(pan:)]];
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    _home=NO;_size=28.;_roam=YES;_autoVisit=NO;_rainPercent=0;_mischiefPercent=0;
    mpInit(&_pet,72);mpSetInterval(&_pet,30.);_pet.pos=.5;
    [self waitForEdge:1.];
    MPComposerSample s={box,box,box,card.bounds};
    double now=1.,dt=1./hz;
    for(int i=0;i<hz;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(_actor.hidden||_actor.pictureLayer.hidden||!_actor.userInteractionEnabled)return 801;
    edit.simulatedFocus=YES;
    NSNotification *focus=[NSNotification notificationWithName:UITextViewTextDidBeginEditingNotification object:edit];
    [self editingBegan:focus];
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(!edit.isFirstResponder||_actor.hidden||_actor.pictureLayer.hidden||
       !_actor.userInteractionEnabled||!_actor.isAccessibilityElement||_actor.accessibilityElementsHidden)return 802;
    if(!mpPanActorHit(_actor,host))return 803;
    // The non-pet portion of the text field still receives the touch.
    UIView *under=[host hitTest:[edit convertPoint:CGPointMake(2,10) toView:host] withEvent:nil];
    if(under!=edit&&![under isDescendantOfView:edit])return 804;
    if(_actor.gestureRecognizers.count!=3)return 805;
    for(UIGestureRecognizer *g in _actor.gestureRecognizers)if(g.view!=_actor||!g.enabled)return 805;
    int taps=_touch.taps;
    [self respondAt:now];
    if(_touch.taps!=(unsigned)(taps+1)||_typingUntil!=0.||!_spark.superview)return 806;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(_actor.pictureLayer.hidden||!_actor.userInteractionEnabled||_touch.end<=now)return 807;
    // Direct pan while focused, while the drop lands across the editor text.
    double x0=_actor.center.x,y0=_actor.center.y,finger= CGRectGetMaxY(_actor.frame);
    CGPoint centre=[edit convertPoint:CGPointMake(CGRectGetMidX(edit.bounds),CGRectGetMidY(edit.bounds)) toView:host];
    CGFloat aimY=centre.y+_actor.bounds.size.height*.5+2.;
    CGPoint delta=CGPointMake(centre.x+(x0>centre.x+5?35:-35)-x0,aimY-finger);
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:(now+=dt)];
    if(!_drag)return 810;
    [self track:UIGestureRecognizerStateChanged delta:delta safe:59 now:now];
    edit.text=@"输入中";edit.selectedRange=NSMakeRange(1,1);NSRange selection=edit.selectedRange;
    [self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit]];
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(!_drag||_actor.pictureLayer.hidden||_actor.hidden||!_actor.userInteractionEnabled||
       !_actor.isAccessibilityElement||_actor.accessibilityElementsHidden)return 811;
    if(fabs(_actor.center.x-x0)<15.||fabs(_actor.center.y-y0)<15.)return 812;
    if(!edit.isFirstResponder||!NSEqualRanges(selection,edit.selectedRange)||![edit.text isEqualToString:@"输入中"])return 813;
    if(!_pawLive||_paws[0].superlayer!=host.layer||!_paws[0].path||_paws[0].opacity<.7)return 823;
    if(!mpPanActorHit(_actor,host))return 814;
    _actor.userInteractionEnabled=NO;
    UIView *covered=[host hitTest:[_actor convertPoint:CGPointMake(CGRectGetMidX(_actor.bounds),CGRectGetMidY(_actor.bounds)) toView:host] withEvent:nil];
    _actor.userInteractionEnabled=YES;
    if(covered!=edit&&![covered isDescendantOfView:edit])return 815;
    [self track:UIGestureRecognizerStateEnded delta:delta safe:59 now:now];
    if(_drag||!_home)return 816;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(_actor.hidden||_actor.pictureLayer.hidden||!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||
       ![edit.text isEqualToString:@"输入中"]||!NSEqualRanges(selection,edit.selectedRange))return 817;
    // Marked text while composing: tapping returns to animation without
    // cancelling composition; a second drag crosses the marked text intact.
    edit.text=@"";[edit setMarkedText:@"pin" selectedRange:NSMakeRange(3,0)];edit.simulatedMarkedOnly=YES;
    if(!edit.markedTextRange||edit.hasText)return 818;
    [self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit]];
    taps=_touch.taps;
    [self respondAt:now];
    if(_touch.taps!=(unsigned)(taps+1)||_typingUntil!=0.||!_spark.superview)return 819;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(!edit.markedTextRange||![[edit textInRange:edit.markedTextRange] isEqualToString:@"pin"])return 820;
    if(_cheerCount||_touch.chain!=1||_touch.end<=now)return 829;
    CAShapeLayer *firstHeart=nil;
    for(int beat=2;beat<=20;beat++){
        [self respondAt:(now+=.08)];
        if(_touch.taps!=(unsigned)(taps+beat)||_touch.chain!=beat||_cheerCount!=MIN(10,beat*2))return 830;
        if(beat==2){
            if(_touch.reaction!=MPSpin&&_touch.reaction!=MPSwish)return 831;
            firstHeart=_cheers[1];
        }
        if(firstHeart!=_cheers[1]||!_chirp.text.length||_chirp.superview!=host||_chirp.userInteractionEnabled)return 832;
        for(int i=0;i<_cheerCount;i++)if(!_cheers[i].path||_cheers[i].superlayer!=host.layer)return 833;
        [self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit]];
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
        if(!_cheerCount||!mpPanActorHit(_actor,host)||!edit.markedTextRange||![[edit textInRange:edit.markedTextRange] isEqualToString:@"pin"])return 834;
    }
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=.61)];
    if(_cheerCount||_chirp.superview||firstHeart.superlayer)return 835;
    [self respondAt:now];
    if(_touch.chain!=1||_cheerCount||_touch.end<=now)return 836;
    [self respondAt:(now+=.03)];
    if(_cheerCount!=4||firstHeart!=_cheers[1])return 837;
    printf("Cheers OK: %.0fx/%dHz, 20 taps with IME, 4/6/8/10 particles, immediate restart and reuse\n",(double)grid,hz);
    centre=[edit convertPoint:CGPointMake(CGRectGetMidX(edit.bounds),CGRectGetMidY(edit.bounds)) toView:host];
    CGFloat aim=centre.x+(_actor.center.x>centre.x+5?-35:35);
    delta=CGPointMake(aim-_actor.center.x,aimY-CGRectGetMaxY(_actor.frame));
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:(now+=dt)];
    [self track:UIGestureRecognizerStateChanged delta:delta safe:59 now:now];
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(!_drag||_actor.pictureLayer.hidden||!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||
       !edit.markedTextRange||![[edit textInRange:edit.markedTextRange] isEqualToString:@"pin"])return 821;
    [self track:UIGestureRecognizerStateEnded delta:delta safe:59 now:now];
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(_drag||_actor.pictureLayer.hidden||!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||
       !edit.markedTextRange||![[edit textInRange:edit.markedTextRange] isEqualToString:@"pin"])return 822;
    if(!_pawLive||_paws[1].superlayer!=host.layer)return 824;
    [self paintPaws:now+.5];
    if(_pawLive||_paws[0].superlayer||_paws[1].superlayer)return 825;
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:(now+=.6)];
    for(int i=0;i<15;i++){
        _actor.center=CGPointMake(i%2?80:300,400);
        [self paintPaws:(now+=.01)];
    }
    for(int i=0;i<6;i++)if(_paws[i].superlayer!=host.layer)return 826;
    [self track:UIGestureRecognizerStateCancelled delta:CGPointZero safe:59 now:now];
    if(_drag||_pawLive||!edit.markedTextRange||![[edit textInRange:edit.markedTextRange] isEqualToString:@"pin"])return 827;
    for(int i=0;i<6;i++)if(_paws[i].superlayer)return 828;
    edit.simulatedMarkedOnly=NO;[edit unmarkText];edit.text=@"";
    [self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit]];
    [self stop:nil];return 0;
}
@end
