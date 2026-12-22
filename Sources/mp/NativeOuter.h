// Exercise the real render/visibility path with a detached composer, not a live keyboard.
@interface MPOuterFixture : MPPipHost
- (int)exerciseRoof:(CGFloat)grid;
@end
@implementation MPOuterFixture
- (void)record:(NSString *)event time:(double)now {}
- (void)save {}
- (BOOL)inkOnRoof:(CGRect)box scale:(CGFloat)grid parent:(CALayer *)parent {
    CALayer *ink=_actor.pictureLayer;
    if(_home||_actor.hidden||!ink||ink.hidden||ink.superlayer!=parent||!ink.contents||_decor||_furniture)return NO;
    CGRect picture=[ink convertRect:ink.bounds toLayer:_actor.superview.layer];
    CGFloat delta=CGRectGetMaxY(picture)-CGRectGetMinY(box);
    return delta>=(-.5/grid-.001)&&delta<.000001;
}
- (int)exerciseRoof:(CGFloat)grid {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    // Both roof and snapped feet print the same at 3 decimals; they are not equal.
    CGRect original=CGRectMake(12,713.+1./grid-.000125,369,290./3.);
    UIView *wrap=[[UIView alloc]initWithFrame:original],*card=[[UIView alloc]initWithFrame:wrap.bounds];
    [host addSubview:wrap];[wrap addSubview:card];card.clipsToBounds=YES;card.layer.cornerRadius=20.;
    MPPanTestEditor *edit=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,17)];
    edit.accessibilityIdentifier=@"composerTextView";[card addSubview:edit];_field=edit;
    _actor=[MPPipActor new];_actor.isAccessibilityElement=YES;[host addSubview:_actor];_home=NO;_size=28;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    mpInit(&_pet,72);mpPlay(&_pet,MPIdle,30);[self waitForEdge:1.];
    CGRect box=[card convertRect:card.bounds toView:host];
    MPComposerSample s={box,box,box,card.bounds};
    for(int i=0;i<36;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:1.+i/60.];
    CALayer *ink=_actor.pictureLayer;
    if(!ink||ink.superlayer!=wrap.layer||ink.hidden||!_actor.userInteractionEnabled||mpFloor(box.origin.y,0.,grid)<=box.origin.y)return 680;
    edit.simulatedFocus=YES;
    [self editingBegan:[NSNotification notificationWithName:UITextViewTextDidBeginEditingNotification object:edit]];
    if(ink.hidden||!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||_actor.accessibilityElementsHidden)return 681;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:1.62];
    if(![self inkOnRoof:box scale:grid parent:wrap.layer]){
        printf("roof reproduction: %.0fx, roof=%.9f, feet=%.9f, hidden=%d, eligible=%u\n",grid,box.origin.y,CGRectGetMaxY(_actor.frame),(int)ink.hidden,_perf.eligible);
        return 682;
    }
    if(!_measureContact||!_actor.userInteractionEnabled||_actor.onFloor)return 683;
    double now=1.63;
    // Render multiple fractional keyboard steps. First verify the already
    // attached layer moves with its wrapper before the app's next tick.
    for(int i=1;i<=48;i++){
        wrap.frame=CGRectOffset(original,0,-302.*mpEase(i/48.));
        box=[card convertRect:card.bounds toView:host];
        if(![self inkOnRoof:box scale:grid parent:wrap.layer])return 684;
        s=(MPComposerSample){box,box,box,card.bounds};now+=1./60.;
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:now];
        if(![self inkOnRoof:box scale:grid parent:wrap.layer]||!_measureContact)return 685;
    }
    if(fabs(box.origin.y-original.origin.y+302.)>.001)return 686;
    NSNotification *change=[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit];
    for(int ime=0;ime<=1;ime++){
        NSString *text=ime?@"pin":@"草稿不动";
        if(ime){edit.text=@"";[edit setMarkedText:text selectedRange:NSMakeRange(3,0)];edit.simulatedMarkedOnly=YES;if(!edit.markedTextRange)return 687;}
        else {edit.text=text;edit.selectedRange=NSMakeRange(1,2);}
        NSRange selection=edit.selectedRange;
        [self typing:change];
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=.02)];
        if(![self inkOnRoof:box scale:grid parent:wrap.layer]||![edit.text isEqualToString:text]||
           !NSEqualRanges(edit.selectedRange,selection)||(ime&&!edit.markedTextRange))return 688+ime;
    }
    // Dragging over text keeps the pet visible and interactive; overlap is not
    // allowed to corrupt the floor-contact measurement.
    _drag=YES;_fingerBase=CGRectGetMinY(box)+55.;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=.02)];
    if(ink.hidden||!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||_actor.accessibilityElementsHidden||_measureContact)return 690;
    _drag=NO;edit.simulatedMarkedOnly=NO;[edit unmarkText];edit.text=@"";[self typing:change];
    wrap.clipsToBounds=YES;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=.02)];
    if(![self inkOnRoof:box scale:grid parent:_actor.layer])return 691;
    edit.simulatedFocus=NO;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=.02)];
    if(![self inkOnRoof:box scale:grid parent:_actor.layer]||!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||_actor.accessibilityElementsHidden)return 692;
    [self stop:nil];
    if(ink.superlayer||_actor.superview||_home)return 693;
    return 0;
}
@end
