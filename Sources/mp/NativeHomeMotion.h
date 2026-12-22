// Full furnished home while the empty composer is focused. The atmosphere
// must stay and the pet must keep animating and accepting gestures directly.
@interface MPHomeMotionFixture : MPPipHost
- (int)exercise:(CGFloat)grid hz:(int)hz;
@end

@implementation MPHomeMotionFixture
- (void)save {}
- (void)record:(NSString *)event time:(double)now {}

- (int)exercise:(CGFloat)grid hz:(int)hz {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    CGRect box=CGRectMake(12,713.+1./3.,369,290./3.);
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(0,0,369,290./3.)];
    [host addSubview:card];card.center=CGPointMake(CGRectGetMidX(box),CGRectGetMidY(box));
    card.clipsToBounds=YES;card.layer.cornerRadius=20.;card.backgroundColor=[UIColor colorWithWhite:.13 alpha:1];
    MPPanTestEditor *edit=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,17)];
    edit.accessibilityIdentifier=@"composerTextView";edit.clipsToBounds=NO;edit.backgroundColor=UIColor.clearColor;
    [card addSubview:edit];_field=edit;
    UILabel *hint=[[UILabel alloc]initWithFrame:CGRectMake(0,0,337,19)];
    hint.tag=999;hint.text=@"留给你写字";[edit addSubview:hint];
    for(int i=0;i<4;i++){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
        b.frame=CGRectMake((int[]){12,58,271,321}[i],58,34,34);
        [b setTitle:@[@"+",@"/",@"🎙",@"↑"][i] forState:UIControlStateNormal];
        [card addSubview:b];
    }
    _actor=[MPPipActor new];_actor.isAccessibilityElement=YES;[host addSubview:_actor];
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    _home=YES;_homeX=.6;_homeName=MPHomeNameDefault;_size=56.;_roam=YES;
    _rainPercent=0;_mischiefPercent=0;_autoVisit=NO;
    mpInit(&_pet,17);mpSetInterval(&_pet,30.);_pet.pos=_homeX;
    [self loadRoom:@{@"visible":@YES,@"style":@0,@"lights":@NO,@"autoLife":@NO}];
    double now=1.;[self waitForEdge:now];
    MPComposerSample s={box,box,box,card.bounds};
    double dt=1./hz;
    for(int i=0;i<hz*2;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(_panorama.superview!=card||!_panorama.image||!_decor||!_furniture||_sofaActive)return 730;
    edit.simulatedFocus=YES;
    [self editingBegan:[NSNotification notificationWithName:UITextViewTextDidBeginEditingNotification object:edit]];
    // Warm up in-place, then walk across the lane while focused.
    for(int i=0;i<hz/2;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    mpTravel(&_pet,MPWalk,_range);
    double before=_pet.elapsed,x0=_actor.center.x,travel=0.;int changes=0;
    NSData *prev=mpPanImageBytes(_actor.image);
    for(int i=0;i<hz*2;i++){
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
        CALayer *ink=_actor.pictureLayer;
        if(ink.hidden||!ink.superlayer||_panorama.superview!=card||
           !_decor||!_furniture||!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||
           _actor.accessibilityElementsHidden||_sofaActive||_mischiefActive)return 731;
        NSData *raw=mpPanImageBytes(_actor.image);
        if(![prev isEqualToData:raw]){++changes;prev=raw;}
        travel=fmax(travel,fabs(_actor.center.x-x0));
    }
    if(_pet.elapsed<before+1.9||travel<15.||changes<4)return 732;
    edit.simulatedFocus=NO;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=dt)];
    if(!_actor.userInteractionEnabled||!_actor.isAccessibilityElement||_panorama.superview!=card||!_decor)return 733;
    [self stop:nil];return 0;
}
@end
