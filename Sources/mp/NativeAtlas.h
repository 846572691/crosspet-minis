#define ATCHECK(x) do{if(!(x)){printf("atlas FAILED %d: %s\n",__LINE__,#x);fflush(stdout);return NO;}}while(0)
@interface MPAtlasFixture : MPPipHost {int _writes,_pulses;}
- (BOOL)exerciseAtlas:(int)width capture:(BOOL)capture;
@end
@implementation MPAtlasFixture
- (void)save {}
- (void)pulse {++_pulses;}
- (void)saveAtlas {++_writes;}
- (void)record:(NSString *)event time:(double)now {}
- (BOOL)exerciseAtlas:(int)width capture:(BOOL)capture {
    UIView *root=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    _actor=[MPPipActor new];[root addSubview:_actor];_actor.frame=CGRectMake(168,729,46,48);
    _size=28;_home=YES;_homeX=.5;_homeName=MPHomeNameDefault;_roam=YES;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    mpInit(&_pet,2);_roof=713;_range=125;_composerRect=CGRectMake(12,713,369,97);
    UIView *card=[[UIView alloc]initWithFrame:_composerRect];[root addSubview:card];
    UITextView *edit=[[UITextView alloc]initWithFrame:CGRectMake(16,15,337,20)];[card addSubview:edit];
    edit.text=@"正在打字";edit.selectedRange=NSMakeRange(1,2);_field=edit;
    CGRect r=[self roomRectFor:card.bounds];_furniture=mpFurnishing();_furniture.frame=r;[card addSubview:_furniture];
    _panorama=[[MPPanoramaView alloc]initWithFrame:card.bounds];_panorama.image=mpRoomImage(0,YES,YES);[card insertSubview:_panorama atIndex:0];
    [self loadAtlas:@[@(-1),@65535,NSNull.null,@"test",@0,@0,@10]];
    ATCHECK(!_chartIndex&&![self collectedCharts]&&!_chartBits[0]&&!_chartBits[1]);
    UIView *menu=[[UIView alloc]initWithFrame:CGRectMake(0,0,width,width==240?176:354)];
    menu.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;
    menu.backgroundColor=[UIColor colorWithRed:.07 green:.075 blue:.14 alpha:1.];
    [self buildStageIn:menu];ATCHECK(_atlasButton&&!_atlas&&!CGRectIntersectsRect(_measure.frame,_atlasButton.frame));
    [self toggleAtlas:nil];ATCHECK(_atlas&&_sheet.hidden&&_sections.hidden&&_chartButtons.count==6&&!_projectButton.enabled);
    ATCHECK([_skyBoard hitTest:CGPointMake(40,20) withEvent:nil]==_skyBoard);
    ATCHECK(CGRectGetMaxX(_chartButtons.lastObject.frame)<=width-11&&CGRectGetMaxY(_projectButton.frame)<=_atlas.contentSize.height);
    ATCHECK(_skyPet.image&&_skyBackdrop.image);
    [self launchChart:nil];ATCHECK(!_projection&&_atlas);
    [_skyBoard trace:CGPointMake(1,1) begin:YES];ATCHECK(!_writes);
    double now=CACurrentMediaTime();
    for(int j=0;j<6;j++){
        [self pickChart:_chartButtons[j]];MPChart q=mpCharts[j];
        ATCHECK(!_projectButton.enabled&&_skyBoard.page==j&&_chartIndex==j);
        int n=q.count;int start=_writes;
        for(int i=0;i<n;i++){@autoreleasepool{
            CGPoint p=q.stars[i];p.x*=_skyBoard.bounds.size.width/152.;p.y*=_skyBoard.bounds.size.height/84.;
            [_skyBoard trace:p begin:YES];
            ATCHECK(_chartBits[j]&(1u<<i));int mark=_writes;
            [_skyBoard trace:p begin:YES];ATCHECK(_writes==mark);
            if(j==0&&i==1){[self toggleAtlas:nil];ATCHECK(!_atlas&&!_sections.hidden&&!_sheet.hidden);[self toggleAtlas:nil];ATCHECK(_skyBoard.lit==3);}
        }}
        ATCHECK(_writes==start+n&&[self collectedCharts]==j+1&&_projectButton.enabled);
        ATCHECK(![_skyBoard accessibilityActivate]);
        NSArray *saved=[self atlasValues];[self loadAtlas:nil];ATCHECK(![self collectedCharts]);
        [self loadAtlas:saved];ATCHECK(_chartIndex==j&&[self collectedCharts]==j+1);
        if(capture){
            [menu layoutIfNeeded];_chartEpoch=now;_chartNext=0;[self atlasFrame:now+.4];
            ATCHECK(([UIImagePNGRepresentation(mpPanTestSnapshot(menu,2)) writeToFile:[NSString stringWithFormat:@"atlas-card-%d.png",j] atomically:YES]));
        }
    }
    ATCHECK(_pulses==6);
    NSArray *all=[self atlasValues];int checkpoint=_writes;
    [self redrawChart:nil];ATCHECK(_retracing&&!_projectButton.enabled&&!_skyBoard.lit);
    [_skyBoard accessibilityActivate];ATCHECK(_skyBoard.lit==1);
    [self redrawChart:nil];ATCHECK(!_retracing&&_projectButton.enabled&&_skyBoard.lit==mpChartFull(5));
    [self redrawChart:nil];for(int j=0;j<mpCharts[5].count;j++)[_skyBoard accessibilityActivate];
    ATCHECK(_pulses==7&&!_retracing&&[[self atlasValues] isEqualToArray:all]&&_writes==checkpoint);
    [self pickChart:_chartButtons[1]];
    if(capture){
        _chartEpoch=now;
        for(int frame=0;frame<84;frame++){@autoreleasepool{
            if(frame%42==0){[self pickChart:_chartButtons[frame?1:0]];[self redrawChart:nil];}
            int k=frame%42;
            if(k>=4&&k<=28&&k%3==1){[_skyBoard accessibilityActivate];}
            _chartNext=0;[self atlasFrame:now+frame/12.];[menu layoutIfNeeded];
            ATCHECK(([UIImagePNGRepresentation(mpPanTestSnapshot(menu,2)) writeToFile:[NSString stringWithFormat:@"atlas-seq-%03d.png",frame] atomically:YES]));
        }}
    }
    [self launchChart:nil];ATCHECK(!_atlas&&!_sheet&&_projection&&_pet.act==MPFirefly);
    [self projectAt:_projectAt+.8];ATCHECK(_projection.superview==_furniture&&!_projection.userInteractionEnabled);
    ATCHECK(CGRectContainsRect(CGRectInset(_furniture.bounds,-.01,-.01),_projection.frame));
    ATCHECK(!CGRectIntersectsRect([_projection convertRect:_projection.bounds toView:card],edit.frame));
    [_furniture removeFromSuperview];[self projectAt:_projectAt+1.8];
    ATCHECK(_projection.superview==root&&CGRectGetMaxY(_projection.frame)<_roof);
    [self projectAt:_projectAt+6.1];ATCHECK(!_projection);
    ATCHECK([edit.text isEqualToString:@"正在打字"]&&NSEqualRanges(edit.selectedRange,NSMakeRange(1,2)));
    MPStarBoard *probe=[[MPStarBoard alloc]initWithFrame:CGRectMake(0,0,304,168)];
    [probe trace:CGPointMake(55,40) begin:YES];[probe trace:CGPointMake(240,40) begin:NO];ATCHECK(probe.lit&1);
    probe.lit=0;[probe trace:CGPointMake(-10,40) begin:NO];[probe trace:CGPointMake(240,40) begin:NO];ATCHECK(!(probe.lit&1));
    [self buildStageIn:menu];[self toggleAtlas:nil];[self launchChart:nil];ATCHECK(_projection);
    _drag=YES;[self projectAt:_projectAt+.1];ATCHECK(!_projection);_drag=NO;
    [self buildStageIn:menu];[self toggleAtlas:nil];[self stop:nil];ATCHECK(!_atlas&&!_skyBoard&&!_projection&&!_atlasButton);
    printf("Atlas %dpt OK: all 6 charts, sweep, boundary, resume, projection, typing, release & detach\n",width);
    return YES;
}
@end
static BOOL mpAtlasCheck(BOOL capture){
    if(!capture&&![[MPAtlasFixture new] exerciseAtlas:240 capture:NO])return NO;
    return [[MPAtlasFixture new] exerciseAtlas:324 capture:capture];
}
#undef ATCHECK
