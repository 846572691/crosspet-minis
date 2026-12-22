// Included by native-test.m only. No app injection or user data: synthetic
// UIView tree, real TextKit 1, real layer compositing on the phone.
@interface MPTestAssistantBlockCellV3 : UICollectionViewCell @end
@implementation MPTestAssistantBlockCellV3 @end
@interface MPTestWholeMessageCellV3 : UICollectionViewCell @end
@implementation MPTestWholeMessageCellV3 @end
@interface MPTestSelectableMarkdownTextView : UITextView @end
@implementation MPTestSelectableMarkdownTextView @end
@interface MPTestNoAnimationCollectionView : UICollectionView
@property(nonatomic,weak) UICollectionViewCell *shown;
@property(nonatomic) NSInteger item;
@end
@implementation MPTestNoAnimationCollectionView
- (NSArray<UICollectionViewCell *> *)visibleCells {return self.shown?@[self.shown]:@[];}
- (NSIndexPath *)indexPathForCell:(UICollectionViewCell *)cell {
    return cell==self.shown?[NSIndexPath indexPathForItem:self.item inSection:0]:nil;
}
@end
@interface MPExcursionTest : MPPipHost @end
@implementation MPExcursionTest
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)name time:(double)now {}
- (int)run {
    CGRect bounds=CGRectMake(0,0,393,852), edge=CGRectMake(12,713+1./3.,369,96+2./3.);
    UIView *host=[[UIView alloc]initWithFrame:bounds];
    MPTestNoAnimationCollectionView *list=[[MPTestNoAnimationCollectionView alloc]initWithFrame:bounds collectionViewLayout:[UICollectionViewFlowLayout new]];
    [host addSubview:list];
    MPTestAssistantBlockCellV3 *cell=[[MPTestAssistantBlockCellV3 alloc]initWithFrame:CGRectMake(0,260,393,90)];
    [list addSubview:cell];list.shown=cell;
    NSTextStorage *storage=[NSTextStorage new];NSLayoutManager *layout=[NSLayoutManager new];
    NSTextContainer *container=[[NSTextContainer alloc]initWithSize:CGSizeMake(361,200)];
    [storage addLayoutManager:layout];[layout addTextContainer:container];
    UITextView *text=[[MPTestSelectableMarkdownTextView alloc]initWithFrame:CGRectMake(16,0,361,90) textContainer:container];
    [cell.contentView addSubview:text];text.editable=NO;text.scrollEnabled=NO;
    text.textContainerInset=UIEdgeInsetsMake(4,0,4,0);text.textContainer.lineFragmentPadding=0;
    text.font=[UIFont systemFontOfSize:17];text.text=@"今天的小橘又跑去吃字啦。";
    text.selectedRange=NSMakeRange(0,0);
    [text layoutIfNeeded];[layout ensureLayoutForTextContainer:container];
    NSAttributedString *baseline=[text.attributedText copy];
    _actor=[MPPipActor new];[host addSubview:_actor];_size=28;_roam=YES;_autoVisit=YES;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];mpInit(&_pet,1234);
    [self waitForEdge:1];
    for(int i=0;i<30;i++)[self drawEdge:edge target:edge grid:3 safe:59 now:1+i/60.];
    if(_actor.hidden||_pet.interval!=30)return 60;
    // 3 native tap events -> spin on 2, visit on 3.
    for(int i=0;i<3;i++){
        double now=2.+.19*i;
        [self respondAt:now];[self drawEdge:edge target:edge grid:3 safe:59 now:now+.01];
        if(!_spark.superview||_spark.userInteractionEnabled||_touch.taps!=(unsigned)(i+1))return 61;
        if(i==1&&_lastA!=MPSpin&&_lastA!=MPSwish)return 62;
    }
    if(!_borrow||_borrow.fromUser||_lastA!=MPClimb)return 63;
    BOOL mask=NO,chew=NO,putBack=NO;
    for(int i=1;i<600;i++){
        [self drawEdge:edge target:edge grid:3 safe:59 now:2.4+i/60.];
        if(![text.attributedText isEqualToAttributedString:baseline]||text.selectedRange.length)return 64;
        if(_borrow.covering)mask=YES;
        if(_lastA==MPChew&&_borrow.covering)chew=YES;
        if(mask&&_lastA==MPClimb&&!_borrow.covering)putBack=YES;
        if(!_borrow)break;
    }
    if(!mask||!chew||!putBack||_borrow||fabs(CGRectGetMaxY(_actor.frame)-edge.origin.y)>.001)return 65;
    printf("TextKit trip OK: single -> double -> triple, actual text never altered, cover -> chew -> restore -> home\n");fflush(stdout);
    // With the input box as home, the pet sits inside the box: a trip starts
    // there and comes back down inside instead of landing on the rim again.
    _home=YES;_homeX=_pet.pos;_stunt=(MPStunt){0};_gap=0;
    [self drawEdge:edge target:edge grid:3 safe:59 now:8.0];
    CGFloat homeFeet=CGRectGetMaxY(edge)-6.;
    if(fabs(CGRectGetMaxY(_actor.frame)-homeFeet)>.01)return 87;
    if(![self beginVisit:8.2 direct:YES]||fabs(_route.start.y-homeFeet)>.01)return 88;
    for(int i=1;i<600;i++){[self drawEdge:edge target:edge grid:3 safe:59 now:8.2+i/60.];if(!_borrow)break;}
    if(_borrow||fabs(CGRectGetMaxY(_actor.frame)-homeFeet)>.01)return 89;
    _home=NO;[self drawEdge:edge target:edge grid:3 safe:59 now:18.0];
    if(_decor||fabs(CGRectGetMaxY(_actor.frame)-edge.origin.y)>.01)return 90;
    printf("Home trip OK: starts inside the input box and returns down inside it\n");fflush(stdout);
    for(int mode=0;mode<5;mode++){
        double start=20+mode*10.;
        if(![self beginVisit:start direct:YES])return 66;
        [self drawEdge:edge target:edge grid:3 safe:59 now:start+_route.up+2.5];
        if(!_borrow.covering)return 67;
        double midY=CGRectGetMidY(_borrow.slot),letY=_route.letter.y,perchY=_route.perch.y;
        if(mode==0)list.item++;
        if(mode==1)list.contentOffset=CGPointMake(0,40);
        if(mode==2)[self respondAt:start+5];
        if(mode==3)text.selectedRange=NSMakeRange(1,1);
        if(mode==4)[storage appendAttributedString:[[NSAttributedString alloc] initWithString:@"换"]];
        [self drawEdge:edge target:edge grid:3 safe:59 now:start+5.2];
        if(mode==1){
            // A programmatic scroll (a streaming reply auto-scrolling) must not
            // cancel: glyph anchor, cover and route follow the text upward.
            if(!_borrow)return 71;
            if(fabs(CGRectGetMidY(_borrow.slot)-(midY-40.))>.5)return 73;
            if(fabs(_route.letter.y-(letY-40.))>.01||fabs(_route.perch.y-(perchY-40.))>.01)return 74;
            if(fabs(CGRectGetMidY(_borrow.slot)-_route.letter.y)>.01)return 75;
            list.contentOffset=CGPointZero;
            [self drawEdge:edge target:edge grid:3 safe:59 now:start+5.3];
            if(!_borrow||fabs(CGRectGetMidY(_borrow.slot)-midY)>.5)return 76;
            [self endVisit:start+5.4 completed:NO];
        }else if(mode==4){
            // Appending text BELOW the borrowed glyph is normal streaming: the
            // chosen glyph and its box did not move, so the trip must continue.
            if(!_borrow)return 72;
            [self endVisit:start+5.2 completed:NO];
        }else if(_borrow)return 68+mode;
        list.contentOffset=CGPointZero;text.selectedRange=NSMakeRange(0,0);
        for(double t=start+5.5;t<start+9.8;t+=1./60.)[self drawEdge:edge target:edge grid:3 safe:59 now:t];
        if(_stunt.stage!=MPGrounded)return 77;
    }
    // Typing in the composer while a glyph is borrowed must not end the trip.
    [storage replaceCharactersInRange:NSMakeRange(storage.length,0) withString:@"。"];
    [layout ensureLayoutForTextContainer:container];
    double keepAt=70.;
    if(![self beginVisit:keepAt direct:YES])return 83;
    [self drawEdge:edge target:edge grid:3 safe:59 now:keepAt+_route.up*.6];
    [self typedAt:keepAt+_route.up*.6+.01];
    [self drawEdge:edge target:edge grid:3 safe:59 now:keepAt+_route.up*.6+.02];
    if(!_borrow)return 84;
    [self endVisit:keepAt+4 completed:NO];
    // But a genuine change of that target's text/layout still stops it.
    if(![self beginVisit:76 direct:YES])return 85;
    [self drawEdge:edge target:edge grid:3 safe:59 now:76+_route.up*.6];
    text.text=@"截然不同的文字";
    [layout ensureLayoutForTextContainer:container];
    [self drawEdge:edge target:edge grid:3 safe:59 now:76+_route.up*.6+.02];
    if(_borrow)return 86;
    text.text=@"今天的小橘又跑去吃字啦。";[layout ensureLayoutForTextContainer:container];text.selectedRange=NSMakeRange(0,0);
    for(double t=76.5;t<86.;t+=1./60.)[self drawEdge:edge target:edge grid:3 safe:59 now:t];
    if(_stunt.stage!=MPGrounded)return 97;
    printf("Return on reused index, tap, selection and target change OK; auto-scroll, streaming append + typing keep\n");fflush(stdout);
    // Boundaries at actual elapsed times; no unsolicited earlier change.
    [layout ensureLayoutForTextContainer:container];
    _touch.end=0;_typingUntil=0;_turns=0;_lastTime=66.;
    mpPlay(&_pet,MPWalk,30);mpSetInterval(&_pet,30);
    for(int i=1;i<=1800;i++){
        [self drawEdge:edge target:edge grid:3 safe:59 now:66.+i/60.];
        if(i<1800&&(_borrow||_lastA!=MPWalk))return 78;
    }
    if(!_borrow||_lastA!=MPClimb)return 79;
    [self endVisit:96.2 completed:NO];[self toggleVisits:nil];
    if(_autoVisit)return 80;
    UISlider *slider=[UISlider new];slider.maximumValue=120;slider.minimumValue=5;slider.value=9;
    [self changePace:slider];if(_pet.interval!=10||_pet.limit!=10)return 81;
    [self drawEdge:edge target:edge grid:3 safe:59 now:106.3];
    if(_borrow||_pet.act==MPWalk)return 82;
    printf("Host clock: no switch before 30s; auto climb; switch off + slider 9->10 OK\n");fflush(stdout);
    [cell removeFromSuperview];
    MPTestWholeMessageCellV3 *u=[[MPTestWholeMessageCellV3 alloc]initWithFrame:CGRectMake(0,280,393,56)];
    [list addSubview:u];list.shown=u;
    // Rasterized, right-aligned user bubble. No storage or AX label to copy.
    UIView *surface=[[UIView alloc]initWithFrame:CGRectMake(132,4,245,48)];
    surface.backgroundColor=[UIColor colorWithWhite:.18 alpha:1];
    [u.contentView addSubview:surface];
    UILabel *label=[[UILabel alloc]initWithFrame:CGRectMake(12,5,220,38)];
    label.textColor=UIColor.whiteColor;label.font=[UIFont systemFontOfSize:17];
    label.text=@"田田田中日目田回口田田田";[surface addSubview:label];
    [label.layer displayIfNeeded];
    if(![self beginVisit:110 direct:YES]||!_borrow.fromUser)return 74;
    CGRect slot=_borrow.slot;
    if(!CGRectContainsRect([surface convertRect:surface.bounds toView:host],slot))return 75;
    [self drawEdge:edge target:edge grid:3 safe:59 now:110+_route.up+2.45];
    if(!_borrow.covering||_lastA!=MPChew)return 76;
    [self stop:nil];
    if(_borrow||[host.subviews count]!=1||![label.text isEqualToString:@"田田田中日目田回口田田田"])return 77;
    printf("Local ink extraction on synthetic user bubble + background cleanup OK\n");
    return 0;
}
@end
