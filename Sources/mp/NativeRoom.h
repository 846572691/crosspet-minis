// Device-native, detached UIKit test suite. Never touches the live host or defaults.
@interface MPRoomFixture : MPPipHost
- (int)runRoom:(int)scale;
@end
@implementation MPRoomFixture
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (int)runRoom:(int)scale {
    [self loadRoom:nil];if(!_furnished||!_lightsOn||_style)return 401;
    [self loadRoom:@{@"style":@2,@"lights":@NO,@"visible":@NO}];
    if(_furnished||_lightsOn||_style!=2)return 402;
    NSDictionary *backup=[self roomValues];[self loadRoom:@{@"style":@(-8),@"lights":@"invalid"}];
    if(!_lightsOn||!_furnished||_style!=0)return 403;
    [self loadRoom:backup];if(_furnished||_lightsOn||_style!=2)return 404;
    [self loadRoom:nil];
    for(int w=210;w<=620;w++){
        CGRect gap=[self roomRectFor:CGRectMake(12,412,w,97)];
        if(w<316){if(!CGRectIsEmpty(gap))return 405;continue;}
        if(gap.origin.x<121.99||CGRectGetMaxX(gap)>w+12-109.99||gap.origin.y<462.99||CGRectGetMaxY(gap)>507.001)return 406;
    }
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(12,713,369,97)];[host addSubview:card];
    card.clipsToBounds=YES;card.layer.cornerRadius=20.;
    UITextView *editor=[[UITextView alloc]initWithFrame:CGRectMake(16,16,337,17)];[card addSubview:editor];_field=editor;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    _actor=[MPPipActor new];[host addSubview:_actor];mpInit(&_pet,483);_size=28;_home=YES;_homeX=.6;_pet.pos=.63;_roam=YES;_homeName=@"云朵小屋";
    [self waitForEdge:1.];CGRect b=card.frame;MPComposerSample s={b,b,b,card.bounds};
    for(int j=0;j<450;j++)[self followSample:s source:card viewport:host.bounds grid:scale safe:59 now:1.+j/60.];
    if(!_sofaActive||_manualSeat||_lastA!=MPCount||_seatMode!=0||_lastSeatLift<6.||!_furniture.image)return 407;
    if(_furniture.superview!=card||_furniture.userInteractionEnabled||[_furniture hitTest:CGPointMake(15,20) withEvent:nil]||!_furniture.accessibilityElementsHidden)return 408;
    if([card.subviews indexOfObject:_furniture]>=[card.subviews indexOfObject:_actor.footGuide])return 409;
    CALayer *ink=_actor.pictureLayer;
    for(NSNumber *h in @[@78,@(-78),@94,@(-94),@16,@(-16)]){
        b.size.height+=h.doubleValue;b.origin.y-=h.doubleValue+(h.intValue==94?302.:h.intValue==-94?-302.:0.);card.frame=b;
        // Check BEFORE a new display link: furniture and foot guide share translation and flexible top margins.
        CGRect room=[_furniture convertRect:_furniture.bounds toView:host];
        CGRect guest=[ink convertRect:ink.bounds toLayer:host.layer];
        if(fabs(CGRectGetMaxY(room)-CGRectGetMaxY(b)+2.)>.51)return 410;
        if(fabs(CGRectGetMaxY(guest)-(CGRectGetMaxY(room)-room.size.width*13./152.))>.51)return 411;
        if(fabs(CGRectGetMidX(guest)-(room.origin.x+room.size.width*66./152.))>.51)return 412;
    }
    s=(MPComposerSample){b,b,b,card.bounds};
    [self respondAt:8.55];[self followSample:s source:card viewport:host.bounds grid:scale safe:59 now:8.57];
    if(_sofaActive||!_furniture||_lastSeatLift!=0||_lastA>=MPCount)return 413;
    editor.text=@"留着我的草稿";[self typedAt:8.6];
    [self followSample:s source:card viewport:host.bounds grid:scale safe:59 now:8.65];if(_furniture||_sofaActive)return 414;
    [self followSample:s source:card viewport:host.bounds grid:scale safe:59 now:12.];if(_furniture||![editor.text isEqualToString:@"留着我的草稿"])return 415;
    editor.text=@"";[editor setMarkedText:@"ni" selectedRange:NSMakeRange(1,0)];if(![self roomBusy])return 416;
    [editor unmarkText];editor.text=@"";[self followSample:s source:card viewport:host.bounds grid:scale safe:59 now:12.05];
    if(!_furniture)return 417;
    _roam=NO;double at=CACurrentMediaTime();_lastTime=at;
    for(int mode=0;mode<3;mode++){
        UIView *panel=[[UIView alloc]initWithFrame:CGRectMake(0,0,mode?324:240,354)];
        [self buildStageIn:panel];_sections.selectedSegmentIndex=4;[self showSection:_sections];
        if(!_roomPane||_roomPane.hidden||!_prefs.hidden||!_grid.hidden||_stylePicker.numberOfSegments!=3||!_sitButton.enabled)return 418;
        for(UIView *part in _roomPane.subviews)if(!CGRectContainsRect(CGRectInset(_roomPane.bounds,-.01,-.01),part.frame))return 419;
        _stylePicker.selectedSegmentIndex=mode;[self chooseRoomStyle:_stylePicker];
        _activityPicker.selectedSegmentIndex=mode;[self previewActivity:_activityPicker];
        [self previewSeat:_sampleEpoch+1.02];if(_sampleTick!=12||!_samplePet.image||_style!=mode||_sampleMode!=mode)return 420;
        UIImage *before=_diorama.image;[self toggleLamp:nil];if(!before||before==_diorama.image)return 421;
        [self toggleLamp:nil];[self toggleFurniture:nil];if(_furnished||_furniture)return 422;
        [self toggleFurniture:nil];[self sitNow:nil];
        if(!_manualSeat||!_sofaActive||_roomPane||_roam)return 423;
        [self followSample:s source:card viewport:host.bounds grid:scale safe:59 now:_seatAt+_seatWalk+1.2];
        if(_lastA!=MPCount+mode||_actor.paintParent!=card.layer||!_furniture)return 424;
        [self followSample:s source:card viewport:host.bounds grid:scale safe:59 now:_seatAt+_seatWalk+9.];
        if(_sofaActive||_lastSeatLift||_lastA>=MPCount)return 425;
    }
    at=_lastTime+.1;
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:at];
    [self drawEdge:b target:b grid:scale safe:59 now:at+.02];
    [self track:UIGestureRecognizerStateEnded delta:CGPointZero safe:59 now:at+.04];
    if(!_sofaActive||!_manualSeat)return 426;
    [self toggleHome:nil];if(_home||_furniture||_sofaActive||_decor)return 427;
    [self stop:nil];if(card.subviews.count!=1||_roomPane||_samplePet||_actor.footGuide)return 428;
    return 0;
}
@end
static int roomTest(void){
    for(int style=0;style<3;style++)for(int lamp=0;lamp<2;lamp++){
        RoomCanvas c={0};roomFurniture(&c,style,lamp);int n=0;
        for(int y=0;y<84;y++)for(int x=0;x<152;x++)if(c.rgba[y][x][3]){if(y<40)return 430;++n;}
        if(n!=3828)return 431;
        UIImage *full=mpRoomImage(style,lamp,YES),*tiny=mpRoomImage(style,lamp,NO);
        if(!tiny||!full||tiny.size.width!=152||tiny.size.height!=44||full.size.height!=84||full!=mpRoomImage(style,lamp,YES))return 432;
    }
    for(int mode=0;mode<3;mode++){
        MPImage previous[48];int unique=0;
        for(int t=0;t<48;t++){
            MPImage a;MPLoungeRender(&a,mode,t);int low=-1,opaque=0;
            for(int y=0;y<MPH;y++)for(int x=0;x<MPW;x++)if(a.rgba[y][x][3]){low=y;opaque++;}
            if(low!=35||opaque<=60||opaque>=600)return 433;
            int i=0;while(i<unique&&memcmp(&a,&previous[i],sizeof a))i++;
            if(i==unique)previous[unique++]=a;
        }
        if(unique<20)return 434;
    }
    for(int grid=2;grid<=3;grid++){int rc=[[MPRoomFixture new] runRoom:grid];if(rc)return rc;}
    return 0;
}
