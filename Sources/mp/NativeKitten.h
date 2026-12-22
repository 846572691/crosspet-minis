// Detached UIKit harness. Simulate only the clock, gestures and text input.
#define KTC(c) do{if(!(c)){printf("kitten failed line=%d check=%s\n",__LINE__,#c);return NO;}}while(0)
@interface MPKittenFixture : MPPipHost
- (BOOL)exercisePair:(int)scale capture:(BOOL)capture;
@end
@implementation MPKittenFixture
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (BOOL)drainGarden {
    double deadline=CACurrentMediaTime()+2.;
    while(_gardenBuildInFlight&&CACurrentMediaTime()<deadline)
        CFRunLoopRunInMode(kCFRunLoopDefaultMode,.01,true);
    return !_gardenBuildInFlight;
}
- (BOOL)exercisePair:(int)scale capture:(BOOL)capture {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,154)];host.backgroundColor=UIColor.blackColor;
    CGRect b=CGRectMake(12,45,369,97);
    UIView *card=[[UIView alloc]initWithFrame:b];[host addSubview:card];card.backgroundColor=[UIColor colorWithWhite:.12 alpha:1];card.clipsToBounds=YES;card.layer.cornerRadius=20;
    MPPanTestEditor *e=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,20)];
    e.accessibilityIdentifier=@"composerTextView";e.backgroundColor=UIColor.clearColor;e.textColor=UIColor.whiteColor;e.font=[UIFont systemFontOfSize:14];e.textContainerInset=UIEdgeInsetsZero;
    [card addSubview:e];_field=e;
    NSMutableArray<UIButton *> *buttons=[NSMutableArray array];
    for(int i=0;i<4;i++){
        UIButton *v=[UIButton buttonWithType:UIButtonTypeCustom];v.frame=CGRectMake((int[]){12,58,271,320}[i],50,34,34);
        v.layer.cornerRadius=17;v.backgroundColor=UIColor.darkGrayColor;v.tintColor=UIColor.whiteColor;
        [v setImage:[UIImage systemImageNamed:@[@"plus",@"slash.circle",@"mic",@"arrow.up"][i]] forState:UIControlStateNormal];
        [buttons addObject:v];[card addSubview:v];
    }
    _actor=[MPPipActor new];[host addSubview:_actor];_size=28;_roam=YES;_home=YES;_homeX=.6;_homeName=MPHomeNameDefault;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];mpInit(&_pet,99);_pet.pos=.6;mpSetInterval(&_pet,30.);
    [self loadRoom:@{@"style":@2,@"lights":@NO}]; KTC(_kittenEnabled);
    [self waitForEdge:1.];MPComposerSample s={b,b,b,card.bounds};
    mpTestSky=15;double now=CACurrentMediaTime();int hz=scale==2?60:30;
    for(int j=0;j<hz;j++)[self followSample:s source:card viewport:host.bounds grid:scale safe:0 now:(now+=1./hz)];
    KTC([self drainGarden]);
    KTC([self kittenRoomAvailable]&&_kittenView.image&&_kittenView.superview==_furniture);
    KTC(!_kittenView.userInteractionEnabled&&_kittenView.accessibilityElementsHidden);
    KTC(_kittenView.layer.contents==(__bridge id)_kittenView.image.CGImage);
    KTC([_kittenView.layer.magnificationFilter isEqual:kCAFilterNearest]);
    MPKittenPlane *first=_kittenView;
    e.simulatedFocus=YES;
    [self editingBegan:[NSNotification notificationWithName:UITextViewTextDidBeginEditingNotification object:e]];
    NSNotification *note=[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:e];
    int visible=0,moving=0;CGFloat oldX=_kittenState.x;int n=capture?144:72;
    for(int frame=0;frame<n;frame++){@autoreleasepool{
        if(frame==10){[e setMarkedText:@"xiao" selectedRange:NSMakeRange(4,0)];e.simulatedMarkedOnly=YES;[self typing:note];_bloom.last=now;}
        if(frame==24){e.simulatedMarkedOnly=NO;[e unmarkText];e.text=@"小墨，接球！";e.selectedRange=NSMakeRange(2,1);[self typing:note];_bloom.last=now;}
        NSRange selected=e.selectedRange;
        if(frame==14||frame==28||frame==30||frame==55||frame==83||frame==113){
            [self respondAt:now]; KTC(_kittenKicks>0);
        }
        for(int j=0;j<(hz==60?5:3);j++)[self followSample:s source:card viewport:host.bounds grid:scale safe:0 now:(now+=1./hz)];
        KTC([self drainGarden]);
        KTC(_kittenView==first&&_kittenView.image&&_kittenKicks==0&&_kittenView.superview==_furniture);
        KTC(CGRectEqualToRect(_kittenView.frame,_furniture.bounds));
        KTC(NSEqualRanges(selected,e.selectedRange));
        if(frame>=10&&frame<24)KTC(e.markedTextRange&&[[e textInRange:e.markedTextRange] isEqualToString:@"xiao"]);
        if(frame>=24)KTC([e.text isEqualToString:@"小墨，接球！"]&&_garden.image);
        if(fabs(_kittenState.x-oldX)>.05)moving++;oldX=_kittenState.x;
        [host layoutIfNeeded];[card.layer displayIfNeeded];
        if(frame%4==0){
            KTC(mpPanActorHit(_actor,host));
            UIImage *on=mpPanTestSnapshot(card,scale);_kittenView.hidden=YES;
            UIImage *off=mpPanTestSnapshot(card,scale);_kittenView.hidden=NO;
            KTC(mpPanCompare(on,off,e.frame,scale,YES,0));
            for(UIButton *v in buttons)KTC(mpPanCompare(on,off,v.frame,scale,YES,0)&&[card hitTest:v.center withEvent:nil]==v);
            if(mpPanCompare(on,off,CGRectMake(110,51,149,44),scale,NO,0))visible++;
        }
        if(capture){UIImage *pic=mpPanTestSnapshot(host,scale);
            KTC(([UIImagePNGRepresentation(pic) writeToFile:[NSString stringWithFormat:@"purr-%03d.png",frame] atomically:YES]));}
    }}
    printf("Pair %dx/%dHz: %d/%d distinct positions, %d/%d visible composite probes\n",scale,hz,moving,n,visible,n/4);
    KTC(visible>=n/5&&moving>=n/5);
    // Enter the contact circle, stay in contact, release and sweep across.
    _drag=YES;_yarnGrab=NO;
    CGPoint ball=CGPointMake(_kittenState.ballX,_kittenState.ballY);
    KTC(![self brushYarn:CGPointMake(ball.x-30,ball.y)]);
    KTC([self brushYarn:ball]);KTC(![self brushYarn:CGPointMake(ball.x+1,ball.y)]);
    KTC(![self brushYarn:CGPointMake(ball.x+24,ball.y)]);
    KTC([self brushYarn:CGPointMake(ball.x-24,ball.y)]);_drag=NO;
    CGRect band=[self roomRectFor:b];double unit=band.size.width/152.;
    for(int pass=0;pass<3;pass++){
        _drag=YES;_yarnGrab=NO;
        _kittenState=(MPKittenState){.x=125,.ballX=68,.ballY=74,.face=-1,.rest=2.,.thread=-1};
        int direction=pass==1?-1:1;
        for(int t=-30;t<=-9;t++){
            [self kittenAt:(now+=1./60.) actorX:band.origin.x+unit*(68.+direction*t)
                   feet:CGRectGetMaxY(band)-unit*(pass==2?34.:4.) band:band];
        }
        if(pass==2){KTC(!_kittenState.ballVX&&_kittenState.ballY==74.);}
        else KTC(direction*_kittenState.ballVX>65.&&_kittenState.ballVY<0.&&_comet.superview==_furniture&&_comet.image);
        _drag=NO;
    }
    UIView *pane=[[UIView alloc]initWithFrame:CGRectMake(0,0,324,354)];
    [self buildStageIn:pane];_sections.selectedSegmentIndex=4;[self showSection:_sections];
    KTC(_kittenButton&&_yarnButton.enabled&&_kittenSample.image);
    KTC(CGRectGetMaxY(_sitButton.frame)<=_sheet.bounds.size.height);
    KTC(_bondLabel&&!_bondLabel.hidden&&[_bondLabel.text rangeOfString:@"Lv.1"].location!=NSNotFound);
    // The three tricks draw different pictures from the resting pose.
    MPKittenState base={0};mpKittenTick(&base,0.,40.,0);
    if(scale==2){
        MPKittenPixels pixels={0};MPKittenState sim=base;UIImage *prior=nil;int reused=0;
        for(int i=0;i<480;i++){@autoreleasepool{
            mpKittenTick(&sim,1./120.,40.,i==240);
            UIImage *frame=mpKittenFrame(&sim,&pixels,prior);
            KTC(frame&&[UIImagePNGRepresentation(frame) isEqualToData:UIImagePNGRepresentation(mpKittenPicture(&sim))]);
            if(frame==prior)reused++;
            prior=frame;
        }}
        KTC(reused>0&&reused<479);
        printf("Pixel cache OK: 480 identical PNG comparisons, %d exact reuses\n",reused);
    }
    NSData *still=UIImagePNGRepresentation(mpKittenPicture(&base));
    for(int k=1;k<=3;k++){
        MPKittenState t=base;t.trick=k;t.trickT=.7;
        NSData *pic=UIImagePNGRepresentation(mpKittenPicture(&t));
        KTC(pic&&![pic isEqualToData:still]);
    }
    if(capture){pane.backgroundColor=[UIColor colorWithWhite:.83 alpha:1];[pane layoutIfNeeded];
        KTC([UIImagePNGRepresentation(mpPanTestSnapshot(pane,scale)) writeToFile:@"purr-menu.png" atomically:YES]);}
    // Bond grows with every throw and is kept in the room preferences.
    _kittenBond=99;[self kickYarn];
    KTC(_kittenBond==100&&[ _bondLabel.text rangeOfString:@"Lv.3"].location!=NSNotFound);
    NSDictionary *bondPrefs=[self roomValues];KTC([bondPrefs[@"inkBond"] intValue]==100);
    [self loadRoom:bondPrefs];KTC(_kittenBond==100&&[self roomValues][@"inkBond"]!=nil);
    [self toggleKitten:nil];KTC(!_kittenView&&!_kittenEnabled&&!_yarnButton.enabled);
    NSDictionary *prefs=[self roomValues];[self loadRoom:prefs];KTC(!_kittenEnabled&&_style==2&&!_lightsOn);
    [self toggleKitten:nil];KTC(_kittenEnabled&&_yarnButton.enabled);
    [self tossYarn:nil];KTC(!_roomPane&&!_kittenSample&&!_yarnButton&&_kittenKicks==1&&_kittenBond==101);
    [self followSample:s source:card viewport:host.bounds grid:scale safe:0 now:(now+=.05)];
    KTC(_kittenView.image&&_kittenKicks==0);
    first=_kittenView;double beforeExit=_kittenState.clock;
    [self toggleHome:nil];KTC(!_home&&_kittenView==first&&_kittenState.clock==beforeExit);
    for(int j=0;j<12;j++)[self followSample:s source:card viewport:host.bounds grid:scale safe:0 now:(now+=.03)];
    KTC(_kittenView==first&&_kittenState.clock>beforeExit&&_kittenView.superview==_furniture&&_kittenView.image);
    [self toggleFurniture:nil];KTC(!_kittenView&&!_kittenKicks);
    [self stop:nil];KTC(!_actor.superview&&!_kittenView&&!_furniture);mpTestSky=-1;
    return YES;
}
@end
static BOOL mpKittenTest(BOOL capture){
    for(int grid=2;grid<=(capture?2:3);grid++){
        if(![[MPKittenFixture new] exercisePair:grid capture:capture])return NO;
    }
    puts("Pair OK: kitten, auto play, tap, swept paw, garden, IME, original hits, menu, toggle, leave and cleanup");return YES;
}
#undef KTC
