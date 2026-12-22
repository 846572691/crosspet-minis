#define GTEST(condition) do{if(!(condition)){printf("garden failure at line %d\n",__LINE__);return NO;}}while(0)
@interface MPFlowerFixture : MPPipHost
- (BOOL)exercise:(BOOL)capture sky:(int)key grid:(int)grid;
@end
@implementation MPFlowerFixture
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (BOOL)drainGarden {
    double deadline=CACurrentMediaTime()+2.;
    while(_gardenBuildInFlight&&CACurrentMediaTime()<deadline)
        CFRunLoopRunInMode(kCFRunLoopDefaultMode,.01,true);
    return !_gardenBuildInFlight;
}
- (BOOL)exercise:(BOOL)capture sky:(int)key grid:(int)grid {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,150)];host.backgroundColor=UIColor.blackColor;
    CGRect b=CGRectMake(12,43,369,97);
    UIView *card=[[UIView alloc]initWithFrame:b];[host addSubview:card];card.backgroundColor=[UIColor colorWithWhite:.12 alpha:1];card.clipsToBounds=YES;card.layer.cornerRadius=20;
    MPPanTestEditor *e=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,20)];
    e.accessibilityIdentifier=@"composerTextView";e.backgroundColor=UIColor.clearColor;e.textColor=UIColor.whiteColor;e.font=[UIFont systemFontOfSize:14];e.textContainerInset=UIEdgeInsetsZero;
    [card addSubview:e];_field=e;
    NSMutableArray<UIButton *> *buttons=[NSMutableArray array];
    for(int i=0;i<4;i++){
        UIButton *v=[UIButton buttonWithType:UIButtonTypeCustom];v.frame=CGRectMake((int[]){12,58,271,320}[i],50,34,34);
        v.layer.cornerRadius=17;v.backgroundColor=UIColor.darkGrayColor;v.tintColor=UIColor.whiteColor;
        [v setImage:[UIImage systemImageNamed:@[@"plus",@"paperclip",@"mic",@"arrow.up"][i]] forState:UIControlStateNormal];
        [buttons addObject:v];[card addSubview:v];
    }
    _actor=[MPPipActor new];[host addSubview:_actor];_size=28;_roam=YES;_home=YES;_homeX=.6;_homeName=MPHomeNameDefault;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];mpInit(&_pet,99);_pet.pos=.6;mpSetInterval(&_pet,30.);
    [self loadRoom:nil];[self waitForEdge:1.];MPComposerSample s={b,b,b,card.bounds};
    mpTestSky=(key+1)%16;
    double now=CACurrentMediaTime();
    for(int j=0;j<60;j++)[self followSample:s source:card viewport:host.bounds grid:grid safe:0 now:(now+=1./60.)];
    GTEST([self drainGarden]);
    UIImage *before=_panorama.image;GTEST(before);
    NSNotification *note=[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:e];
    [self typing:note];GTEST(!_bloom.count);e.simulatedFocus=YES;
    [self editingBegan:[NSNotification notificationWithName:UITextViewTextDidBeginEditingNotification object:e]];
    [self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:card]];GTEST(!_bloom.count);
    mpTestSky=key;NSMutableSet *flight=[NSMutableSet set];int changed=0;
    NSString *line=@"今天也想和小橘一起写字，种下一片花海。";
    for(int k=0;k<48;k++){@autoreleasepool{
        if(k>0&&k<=18){
            if(k==1){[e setMarkedText:@"jin" selectedRange:NSMakeRange(3,0)];e.simulatedMarkedOnly=YES;}
            else {if(k==2){e.simulatedMarkedOnly=NO;[e unmarkText];}e.text=[line substringToIndex:k-1];}
            NSRange prior=e.selectedRange;
            [self typing:note];GTEST(_bloom.count==k);_bloom.last=now;
            GTEST(NSEqualRanges(prior,e.selectedRange));
        }
        for(int j=0;j<12;j++)[self followSample:s source:card viewport:host.bounds grid:grid safe:0 now:(now+=1./60.)];
        GTEST([self drainGarden]);
        [host layoutIfNeeded];[card.layer displayIfNeeded];
        GTEST(_panorama.image&&_panorama.image!=before&&_panoramaSky==key&&mpPanActorHit(_actor,host));
        if(k==1)GTEST(e.markedTextRange&&[[e textInRange:e.markedTextRange] isEqualToString:@"jin"]);
        if(k>1)GTEST([e.text isEqualToString:[line substringToIndex:MIN(17,k-1)]]);
        if(k){
            GTEST(_garden.image&&_garden.superview==_furniture&&!_garden.userInteractionEnabled&&_garden.accessibilityElementsHidden);
            UIImage *on=mpPanTestSnapshot(card,grid);_garden.hidden=YES;
            UIImage *off=mpPanTestSnapshot(card,grid);_garden.hidden=NO;
            GTEST(mpPanCompare(on,off,e.frame,grid,YES,0));
            for(UIButton *v in buttons)GTEST(mpPanCompare(on,off,v.frame,grid,YES,0)&&[card hitTest:v.center withEvent:nil]==v);
            if(mpPanCompare(on,off,CGRectMake(110,65,149,30),grid,NO,0))changed++;
            if(k>=32)[flight addObject:[mpPanImageBytes(_garden.image) subdataWithRange:NSMakeRange(0,152*10*4)]];
        }
        if(capture){UIImage *pic=mpPanTestSnapshot(host,grid);
            GTEST(([UIImagePNGRepresentation(pic) writeToFile:[NSString stringWithFormat:@"garden-%02d-%02d.png",key,k] atomically:YES]));}
    }}
    GTEST(changed==47&&flight.count>=8);
    [self gardenAt:now+15];GTEST(!_garden&&!_bloom.count);
    [self stop:nil];return YES;
}
@end
static BOOL mpGardenTest(BOOL capture){
    int starts[]={5,9,17,20};NSMutableSet *skies=[NSMutableSet set];
    for(int m=1;m<=12;m++)for(int i=0;i<4;i++){
        int s=m<3||m==12?3:m<6?0:m<9?1:2;
        GTEST(mpAlmanac(m,starts[i])==4*s+i&&mpAlmanac(m,starts[i]-1)==4*s+(i+3)%4);
    }
    for(int key=0;key<16;key++){
        mpTestSky=key;[skies addObject:mpPanImageBytes(mpInlineRoomImage(0,YES,30))];
    }
    GTEST(skies.count==16);
    for(int i=0;i<4;i++){@autoreleasepool{
        GTEST([[MPFlowerFixture new] exercise:capture sky:5*i grid:capture?2:2+i%2]);
    }}
    mpTestSky=-1;puts("Garden OK: local boundaries, 16 skies, marked/input, 188 visible frames, visitors, hits, expiry");return YES;
}
#undef GTEST
