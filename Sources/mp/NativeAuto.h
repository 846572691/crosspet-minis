// Tests use a detached fixture with only synthetic input and no preferences.
@interface MPAutoRoomTest : MPPipHost @end
@implementation MPAutoRoomTest
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (int)exercise:(int)hz interval:(int)seconds {
    // Existing 1.7.1 users have no autoLife key. No setting migration required.
    [self loadRoom:@{@"visible":@YES,@"style":@2,@"lights":@YES}];
    if(!_lifeEnabled||_style!=2||!_lightsOn||!_furnished)return 501;
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(12,713,369,97)];[host addSubview:card];
    card.clipsToBounds=YES;card.layer.cornerRadius=20.;
    UITextView *e=[[UITextView alloc]initWithFrame:CGRectMake(16,16,337,17)];[card addSubview:e];_field=e;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];_actor=[MPPipActor new];[host addSubview:_actor];
    mpInit(&_pet,781);mpSetInterval(&_pet,seconds);mpTravel(&_pet,MPRun,308.);
    _size=28;_roam=YES;_home=YES;_homeX=.606;_homeName=MPHomeNameDefault;
    [self waitForEdge:1.];int mask=0,last=-1,arrivals=0,clock=0;double first=0.;BOOL read=NO,fetch=NO,carry=NO,tv=NO;
    CGRect b=card.frame;MPComposerSample s={b,b,b,card.bounds};
    for(int i=0;i<hz*100;i++){@autoreleasepool{
        double now=1.+i/(double)hz;int previous=_pet.act;
        [self followSample:s source:card viewport:host.bounds grid:3 safe:59 now:now];
        if(previous!=_pet.act)clock++;
        if(_sofaActive){
            if(_manualSeat||!_furniture.superview||_pet.pos<0.||_pet.pos>1.||!_actor.image)return 502;
            if(!first)first=now;
            if(last!=_lifeJob){arrivals++;last=_lifeJob;}
            if(_lastA!=MPWalk&&_lastA!=MPIdle)mask|=1<<_lifeJob;
            if(_lastA==RoomFetch)fetch=YES;
            if(_lastA==RoomCarry&&fetch)carry=YES;
            if(_lastA==RoomRead&&carry)read=YES;
            if(_lastA==RoomWatch&&_inlineScreen.image&&!_inlineScreen.hidden)tv=YES;
            if(_lastA>=RoomEnd)return 503;
            if(_lastA==RoomRead||_lastA==RoomNap||_lastA==RoomWatch){
                CGRect im=[_actor.pictureLayer convertRect:_actor.pictureLayer.bounds toLayer:host.layer];
                if(fabs(CGRectGetMidX(im)-(CGRectGetMidX(b)-10.*149./152.))>.51)return 504;
            }
        }
    }}
    printf("Life fixture %dHz / %ds: first=%.3f jobs=%d coverage=%02x clock=%d shelf>carry>read=%d tv=%d\n",hz,seconds,first-1.,arrivals,mask,clock,read,tv);fflush(stdout);
    if(!first||first-1.>2.3||arrivals<8||mask!=255||!read||!tv||clock!=99/seconds)return 505;
    if(_art.count>192||_lifeTurn>16)return 506;
    e.text=@"测试草稿";[self typedAt:101.1];
    [self followSample:s source:card viewport:host.bounds grid:3 safe:59 now:101.11];
    if(_sofaActive||_inlineScreen||_furniture||_lastSeatLift||![e.text isEqualToString:@"测试草稿"])return 507;
    e.text=@"";_roam=NO;
    for(int i=0;i<240;i++)[self followSample:s source:card viewport:host.bounds grid:3 safe:59 now:103.+i/30.];
    if(_sofaActive||!_furniture)return 508;
    _roam=YES;
    for(int i=0;i<90;i++)[self followSample:s source:card viewport:host.bounds grid:3 safe:59 now:111.+i/30.];
    if(!_sofaActive)return 509;
    [self respondAt:114.];[self followSample:s source:card viewport:host.bounds grid:3 safe:59 now:114.03];
    if(_sofaActive||_lastA>=MPCount||_touch.end<=114.)return 510;
    UIView *p=[[UIView alloc]initWithFrame:CGRectMake(0,0,324,354)];[self buildStageIn:p];_sections.selectedSegmentIndex=4;[self showSection:_sections];
    if(!_lifeButton||_activityPicker.selectedSegmentIndex!=UISegmentedControlNoSegment)return 511;
    double epoch=_sampleEpoch;for(int i=0;i<250;i++)[self previewSeat:epoch+i/12.];
    if(_sampleTurn<3)return 512;
    [self toggleLife:nil];NSDictionary *config=[self roomValues];[self loadRoom:config];
    if(_lifeEnabled||!_lightsOn||!_furnished||_style!=2)return 513;
    [self closePanel];
    for(int i=0;i<300;i++)[self followSample:s source:card viewport:host.bounds grid:3 safe:59 now:119.+i/30.];
    if(_sofaActive||_lifeTurn||_previewScreen||_lifeButton)return 514;
    [self stop:nil];if(_actor.superview||_inlineScreen||_furniture||_sofaActive||card.subviews.count!=1)return 515;
    return 0;
}
@end
static int autoRoomTest(void){
    for(int light=0;light<=1;light++){
        unsigned n=0;int prev=-1;
        for(int cycle=0;cycle<6;cycle++){
            int seen=0;
            for(int j=0;j<7+light;j++){
                int job=houseNext(&n,light);
                if(job==prev||(!light&&job==LifeWatch)||(seen&(1<<job)))return 516;
                seen|=1<<job;prev=job;
            }
            if(seen!=(light?255:254))return 517;
        }
    }
    for(int mode=3;mode<=6;mode++)for(int t=0;t<48;t++){
        MPImage left,right;MPHouseRender(&left,mode,t,-1);MPHouseRender(&right,mode,t,1);
        int count=0;
        for(int i=0;i<MPH;i++)for(int j=0;j<MPW;j++){
            if(memcmp(left.rgba[i][j],right.rgba[i][MPW-1-j],4))return 518;
            count+=left.rgba[i][j][3]!=0;
        }
        if(count<60||count>590)return 519;
    }
    for(int j=0;j<LifeCount;j++)for(int n=0;n<1800;n++){
        MPHomeFrame f=houseFrame(j,77.,n/120.);
        if(f.x<20||f.x>132||f.lift<0||f.lift>10||f.fit<0||f.fit>1||f.act<0||f.act>=RoomEnd||
            f.tick<0||f.tick>=(f.act>=MPCount?48:MPPeriod(f.act)))return 520;
    }
    for(int i=0;i<3;i++){
        int rc=[[MPAutoRoomTest new] exercise:30*(1<<i) interval:(int[]){5,30,120}[i]];
        if(rc)return rc;
    }
    return 0;
}
