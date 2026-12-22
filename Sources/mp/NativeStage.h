// Isolated test tree. No scene, UIApplication, preference writes or user input.
@interface MPStageFixture : MPPipHost
- (int)checkStage;
- (int)checkFloor:(int)grid;
@end
@implementation MPStageFixture
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (void)setup:(UIView *)root {
    _actor=[MPPipActor new];[root addSubview:_actor];_size=28;_home=YES;_homeX=.5;
    _homeName=MPHomeNameDefault;_roam=YES;_autoVisit=NO;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    mpInit(&_pet,170);_pet.pos=.5;mpPlay(&_pet,MPIdle,30);[self waitForEdge:1];
}
- (int)checkFloor:(int)grid {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    [self setup:host];
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(12,713.+1./3.,369,96.+2./3.)];
    [host insertSubview:card belowSubview:_actor];card.clipsToBounds=YES;card.layer.cornerRadius=20.;
    CGRect r=card.frame;MPComposerSample s={r,r,r,card.bounds};
    for(int j=0;j<35;j++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:1.+j/60.];
    if(!_actor.footGuide||_actor.footGuide.userInteractionEnabled||_actor.footGuide.superview!=card||!_perf.guided)return 301;
    int i=0;
    for(NSNumber *delta in @[@78,@(-78),@94,@(-94),@16,@(-16)]){
        double climb=i==2?-302.:i==3?302.:0.;
        r.origin.y+=climb-delta.doubleValue;r.size.height+=delta.doubleValue;card.frame=r;
        // Measure before any follow/paint call: the 1.6.9 test only measured after it.
        CALayer *im=_actor.pictureLayer;
        double y=CGRectGetMaxY([im convertRect:im.bounds toLayer:host.layer]);
        if(fabs(y-CGRectGetMaxY(r)+6.)>.5/grid+.001){printf("pre-tick y=%.3f ground=%.3f\n",y,CGRectGetMaxY(r)-6.);return 302;}
        s=(MPComposerSample){r,r,r,card.bounds};
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.+i*.06];++i;
        if(_actor.paintParent!=card.layer||fabs(CGRectGetMaxY(_actor.frame)-CGRectGetMaxY(r)+6.)>.5/grid+.001)return 303;
    }
    // Simulate a presentation half way to a taller endpoint. Never snap to it.
    CGRect target=r;target.size.height+=78;target.origin.y-=78;card.frame=target;
    s=(MPComposerSample){r,target,r,(CGRect){CGPointZero,r.size}};
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.48];
    if(_actor.paintParent!=_actor.layer||_actor.footGuide.superview||_perf.resizing!=1)return 304;
    s=(MPComposerSample){target,target,target,card.bounds};
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.5];
    if(_actor.paintParent!=card.layer||_actor.footGuide.superview!=card)return 305;
    card.autoresizesSubviews=NO;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.56];
    if(_actor.footGuide.superview||_actor.pictureLayer.superlayer!=card.layer)return 306;
    card.autoresizesSubviews=YES;card.clipsToBounds=NO;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.6];
    CGRect grow=target;grow.origin.y-=78;grow.size.height+=78;card.frame=grow;
    if(_decor.superview!=card||fabs(CGRectGetMaxY(_decor.frame)-CGRectGetMaxY(card.bounds))>.5)return 307;
    [self stop:nil];if(_actor.footGuide||card.subviews.count||_actor.pictureLayer.superlayer)return 308;
    return 0;
}
- (int)checkStage {
    UIView *root=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];[self setup:root];
    CGRect k=CGRectMake(12,411.+1./3.,369,96.+2./3.);
    for(int i=0;i<30;i++)[self drawEdge:k target:k grid:3 safe:59 now:1+i/60.];
    BOOL used[MPCount]={0};int checked=0;
    for(NSNumber *width in @[@324,@240]){
        UIView *page=[[UIView alloc]initWithFrame:CGRectMake(0,0,width.doubleValue,width.intValue==240?150:354)];
        [self buildStageIn:page];NSArray *buttons=_cells;
        if(_cells.count!=16||_sections.numberOfSegments!=5||_prefs.hidden==NO)return 310;
        for(int j=0;j<=3;j++){
            _sections.selectedSegmentIndex=j;[self showSection:_sections];
            if(buttons!=_cells||_prefs.hidden!=(j!=3)||_grid.hidden!=(j==3))return 311;
            if(j==3){
                if(!_walk||!_slider||!_speed||!_homeButton||!_rainButton||!_mischiefButton||!_autoButton||!_homeNameButton)return 312;
                for(UIView *v in _prefs.subviews)if(!CGRectContainsRect(_prefs.bounds,v.frame))return 313;
                break;
            }
            for(int i=0;i<16;i++){
                MPStageCell *b=_cells[i];[b layoutIfNeeded];int a=(int)b.tag;
                if(!mpManualAction(a)||!b.art.image||!b.accessibilityLabel.length||!CGRectContainsRect(_grid.bounds,b.frame))return 314;
                if(mpSceneCard(a)!=&mpPages[j][i]||mpPages[j][i].cover>=MPPeriod(a))return 315;
                if(width.intValue==324){if(used[a])return 316;used[a]=YES;++checked;}
                if(![[b actionsForTarget:self forControlEvent:UIControlEventTouchUpInside] containsObject:@"choose:"])return 317;
            }
        }
        [self closePanel];if(_cells||_sheet||_grid||_prefs||_sections)return 318;
    }
    if(checked!=48)return 319;
    for(int j=0;j<MPCount;j++){
        if(used[j]!=mpManualAction(j))return 320;
        if(!used[j])continue;
        UIButton *pick=[UIButton buttonWithType:UIButtonTypeCustom];pick.tag=j;[self choose:pick];
        if(_pet.act!=j||_pet.limit!=30.)return 321;
        for(int n=0;n<MPPeriod(j);n++){
            UIImage *im=[self picture:j tick:n dir:(n%2?-1:1)];
            if(!im||_art.count!=_topRows.count||_art.count>MPArtCapacity||_topRow<0||_topRow>=MPH)return 322;
        }
    }
    if(_art.count!=MPArtCapacity)return 323;
    [self purgeFrames:nil];if(_art.count||_topRows.count||_cacheNext||![self picture:MPKite tick:1 dir:1])return 324;
    [self respondAt:1200.];if(_touch.left!=MPBagSize-1)return 325;
    [self respondAt:1200.2];if(_touch.left!=MPBagSize-1)return 326;
    [self stop:nil];return 0;
}
@end
static int mpCheckStage(void){
    int rc=[[MPStageFixture new] checkStage];
    if(rc)return rc;
    for(int g=2;g<=3;g++){rc=[[MPStageFixture new] checkFloor:g];if(rc)return rc;}
    return 0;
}
