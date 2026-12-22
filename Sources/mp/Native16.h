#import "Home.h"
// Included once from native-test.m. All state is synthetic and local.
@interface MP16Fixture : MPPipHost {
    NSMutableArray<NSString *> *_seen;
    int _saves;
}
- (int)run;
@end
@implementation MP16Fixture
- (void)save {++_saves;}
- (void)pulse {}
- (void)togglePanel {}
- (void)record:(NSString *)event time:(double)now {[_seen addObject:event];}
- (int)run {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    _actor=[MPPipActor new];[host addSubview:_actor];
    UITextView *tv=[[UITextView alloc]initWithFrame:CGRectMake(28,427,337,17)];
    [host addSubview:tv];
    _field=tv;_art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    _seen=[NSMutableArray array];_size=28;_roam=YES;_autoVisit=NO;_home=NO;
    _safeTop=59;_roof=411+1./3.;
    mpInit(&_pet,66);mpChatReset(&_chat,0,66);
    _actor.hidden=NO;_actor.frame=CGRectMake(100,_roof-42,47,42);
    _mischiefPercent=100;
    _homeName=MPHomeNameDefault;
    [self waitForEdge:1.];
    _composerRect=CGRectMake(12,_roof,369,96+2./3.);
    for(int i=0;i<30;i++)[self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:1+i/60.];
    if(_actor.hidden)return 100;
    tv.text=@"你好👨‍👩‍👧‍👦abc";[tv layoutIfNeeded];
    if(!mpVisible(tv))return 101;
    for(int g=0;g<3;g++){
        double t=3.+g*.38;
        _actor.frame=CGRectMake(100,_roof-42,47,42);
        [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:t];
        [self track:UIGestureRecognizerStateChanged delta:CGPointMake(1,0) safe:59 now:t+.04];
        [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:t+.05];
        [self track:UIGestureRecognizerStateEnded delta:CGPointMake(1,0) safe:59 now:t+.08];
        if(g<2&&_mischiefActive)return 102;
    }
    if(!_mischiefActive||_mischiefDeleted)return 103;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:3.95];
    if(!_mischiefActive||_mischiefDeleted)return 104;
    _trickForce=MPTrickMunch;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:4.25];
    if(!_mischiefDeleted||![tv.text isEqualToString:@"你好👨‍👩‍👧‍👦abc"])return 105;
    if(CATransform3DIsIdentity(tv.layer.transform))return 106;
    for(int i=0;i<15;i++)[self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:4.42+i*.1];
    if(_mischiefActive||!CATransform3DIsIdentity(tv.layer.transform))return 107;
    if(![tv.text isEqualToString:@"你好👨‍👩‍👧‍👦abc"])return 108;
    // Next tug: the last grapheme is an emoji compound; remove only it.
    tv.text=@"abc👨‍👩‍👧‍👦";
    _actor.frame=CGRectMake(100,_roof-42,47,42);
    _grabStreak=2;_grabLastTime=8.0;
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:8.1];
    [self track:UIGestureRecognizerStateEnded delta:CGPointZero safe:59 now:8.15];
    if(!_mischiefActive)return 109;
    _trickForce=MPTrickMunch;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:8.6];
    if(!_mischiefDeleted||![tv.text isEqualToString:@"abc👨‍👩‍👧‍👦"])return 111;
    [self finishMischief:YES now:8.7];
    // Removal notification grace keeps our own edit from aborting the chew.
    tv.text=@"多字";_grabStreak=2;_grabLastTime=9.0;_actor.frame=CGRectMake(100,_roof-42,47,42);
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:9.1];
    [self track:UIGestureRecognizerStateEnded delta:CGPointZero safe:59 now:9.15];
    _trickForce=MPTrickMunch;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:9.5];
    if(!_mischiefActive||!_mischiefDeleted||![tv.text isEqualToString:@"多字"])return 112;
    [self typedAt:9.52];
    if(_mischiefActive||![tv.text isEqualToString:@"多字"])return 113; // No self-edits: typing takes priority immediately.
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:9.76];
    [self typedAt:9.76];
    if(_mischiefActive||!CATransform3DIsIdentity(tv.layer.transform))return 114;
    // 0% never deletes; after 3 fast grabs it still does the harmless jiggle.
    _mischiefPercent=0;tv.text=@"保留内容";_grabStreak=2;_grabLastTime=10.;
    _actor.frame=CGRectMake(100,_roof-42,47,42);
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:10.1];
    [self track:UIGestureRecognizerStateEnded delta:CGPointZero safe:59 now:10.15];
    _trickForce=MPTrickMunch;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:10.5];
    if(!_mischiefActive||_mischiefDeleted||![tv.text isEqualToString:@"保留内容"])return 114;
    for(int i=0;i<14;i++)[self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:10.5+i*.1];
    if(_mischiefActive||!CATransform3DIsIdentity(tv.layer.transform))return 115;
    // Dropping inside the composer sets home + decor; dragging out restores it.
    _actor.frame=CGRectMake(100,_roof-42,47,42);_home=NO;_homeX=0;[_decor removeFromSuperview];_decor=nil;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:12.];
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:12.1];
    [self track:UIGestureRecognizerStateChanged delta:CGPointMake(0,60) safe:59 now:12.14];
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:12.15];
    [self track:UIGestureRecognizerStateEnded delta:CGPointMake(0,60) safe:59 now:12.2];
    if(!_home)return 120;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:12.25];
    if(_decor==nil||_decor.superview!=host||_decor.userInteractionEnabled||_decor.isAccessibilityElement)return 121;
    if(fabs(_decor.frame.origin.y-(_roof-24.))>.01||
       [host.subviews indexOfObject:_decor]>=[host.subviews indexOfObject:_actor])return 122;
    if(![tv.text isEqualToString:@"保留内容"])return 123;
    // Home means inside the input box: feet rest on its inner bottom, not the rim.
    CGFloat inside=CGRectGetMaxY(_composerRect)-6.;
    if(fabs([self homeFloor]-inside)>.001||fabs(CGRectGetMaxY(_actor.frame)-inside)>.01)return 127;
    if(CGRectGetMinY(_actor.frame)<=_roof)return 128; // body really overlaps the box interior
    // Rename the home plaque: sanitizer, default fallback, 12-cluster cap, live update.
    if(_decor.name==nil||![_decor.name isEqualToString:@"小橘的家"])return 132;
    if(![[self cleanHomeName:@"  暖暖的小窝  "] isEqualToString:@"暖暖的小窝"])return 133;
    if(![[self cleanHomeName:@"   "] isEqualToString:MPHomeNameDefault]||![[self cleanHomeName:nil] isEqualToString:MPHomeNameDefault])return 134;
    if([[self cleanHomeName:@"一二三四五六七八九十甲乙丙丁"] length]!=12)return 135;
    if(![[self cleanHomeName:@"👨‍👩‍👧‍👦小橘"] isEqualToString:@"👨‍👩‍👧‍👦小橘"])return 136;
    NSString *families=@"👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦👨‍👩‍👧‍👦";
    if(![[self cleanHomeName:families] isEqualToString:[families substringToIndex:132]])return 137; // 12 whole clusters, no broken emoji
    if(![[self cleanHomeName:@"第一行\n第二行"] isEqualToString:@"第一行 第二行"])return 138;
    [self setHomeName:@"暖暖的小窝"];
    if(![_homeName isEqualToString:@"暖暖的小窝"]||![_decor.name isEqualToString:@"暖暖的小窝"])return 139;
    [self setHomeName:@"   "];
    if(![_homeName isEqualToString:MPHomeNameDefault]||![_decor.name isEqualToString:@"小橘的家"])return 140;
    for(int i=0;i<10;i++)[self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:12.3+i/30.];
    if(fabs(CGRectGetMaxY(_actor.frame)-inside)>.01)return 129; // stays inside while walking
    _home=NO;[self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:12.9];
    if(fabs(CGRectGetMaxY(_actor.frame)-_roof)>.01)return 130; // outside home: back to the rim
    [self toggleHome:nil];[self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:13.0];
    if(!_home||fabs(CGRectGetMaxY(_actor.frame)-inside)>.01)return 131; // 送它进窝 -> goes inside
    _actor.frame=CGRectMake(100,_roof-42,47,42);
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:13.1];
    [self track:UIGestureRecognizerStateChanged delta:CGPointMake(0,-30) safe:59 now:13.14];
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:13.15];
    [self track:UIGestureRecognizerStateEnded delta:CGPointMake(0,-30) safe:59 now:13.2];
    if(_home||_decor!=nil||_stunt.stage!=MPFreefall)return 124;
    [self toggleHome:nil];[self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:13.25];
    if(!_home||_decor.superview!=host)return 125;
    // 1.6.4: IME composition, selection and bottom-edge drops.
    _mischiefPercent=100;
    [_decor removeFromSuperview];_decor=nil;_home=NO;
    tv.text=@"你好";[tv setMarkedText:@"nihao" selectedRange:NSMakeRange(5,0)];
    if(tv.markedTextRange==nil||tv.text.length!=7)return 141;
    _actor.frame=CGRectMake(100,_roof-42,47,42);_grabStreak=2;_grabLastTime=14.1;
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:14.2];
    [self track:UIGestureRecognizerStateEnded delta:CGPointZero safe:59 now:14.25];
    if(_mischiefActive)return 142;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:14.6];
    if(tv.text.length!=7||!tv.markedTextRange)return 143;
    [tv unmarkText];
    if(tv.markedTextRange)return 144;
    tv.text=@"abcdef";tv.selectedRange=NSMakeRange(1,2);
    _actor.frame=CGRectMake(100,_roof-42,47,42);_grabStreak=2;_grabLastTime=14.8;
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:14.9];
    [self track:UIGestureRecognizerStateEnded delta:CGPointZero safe:59 now:14.95];
    if(!_mischiefActive)return 145;
    _trickForce=MPTrickMunch;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:15.3];
    if(!_mischiefDeleted||![tv.text isEqualToString:@"abcdef"]||!NSEqualRanges(tv.selectedRange,NSMakeRange(1,2)))return 146;
    [self finishMischief:YES now:15.4];
    tv.selectedRange=NSMakeRange(0,0);tv.text=@"";
    _actor.frame=CGRectMake(100,_roof-42,47,42);
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:15.5];
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:15.6];
    [self track:UIGestureRecognizerStateChanged delta:CGPointMake(0,200) safe:59 now:15.65];
    [self track:UIGestureRecognizerStateEnded delta:CGPointMake(0,200) safe:59 now:15.7];
    if(!_home)return 147;
    // 1.6.5: extra mischief tricks (each applied deterministically).
    tv.text=@"一二三四五";tv.selectedRange=NSMakeRange(0,0);
    if(![self runTrick:MPTrickFeast now:16.0])return 148;
    if(![tv.text isEqualToString:@"一二三四五"])return 149;
    if(![_spit.text isEqualToString:@"三四五"])return 150;
    tv.text=@"甲乙丙";tv.selectedRange=NSMakeRange(0,0);[self finishSpit];
    if(![self runTrick:MPTrickSnatch now:16.1])return 151;
    if(![tv.text isEqualToString:@"甲乙丙"])return 152;
    if(!_spit||![_spit.text isEqualToString:@"丙"]||_spit.superview!=host)return 153;
    CGPoint sp0=_spit.center;
    [self stepSpit:16.35];
    if(!_spit||(fabs(_spit.center.x-sp0.x)<1.&&fabs(_spit.center.y-sp0.y)<1.))return 154;
    [self stepSpit:17.2];
    if(_spit)return 155;
    tv.text=@"abcd";tv.selectedRange=NSMakeRange(0,0);
    if(![self runTrick:MPTrickCarry now:16.2])return 156;
    if(![tv.text isEqualToString:@"abcd"]||![_spit.text isEqualToString:@"d"]||_spitVx>=0)return 157;
    tv.text=@"abcd";tv.selectedRange=NSMakeRange(0,0);
    if(![self runTrick:MPTrickShuffle now:16.3])return 158;
    if(![tv.text isEqualToString:@"abcd"]||![@[@"ba",@"cb",@"dc"] containsObject:_spit.text])return 159;
    tv.text=@"xyz";tv.selectedRange=NSMakeRange(0,0);
    if(![self runTrick:MPTrickMunch now:16.4])return 160;
    if(![tv.text isEqualToString:@"xyz"])return 161;
    // _trickForce drives the trick through the real 3-grab + 0.30s tick path.
    tv.text=@"wxyz";tv.selectedRange=NSMakeRange(0,0);
    _trickForce=MPTrickCarry;
    _actor.frame=CGRectMake(100,_roof-42,47,42);_grabStreak=2;_grabLastTime=17.3;
    [self track:UIGestureRecognizerStateBegan delta:CGPointZero safe:59 now:17.35];
    [self track:UIGestureRecognizerStateEnded delta:CGPointZero safe:59 now:17.4];
    if(!_mischiefActive)return 162;
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:17.75];
    if(!_mischiefDeleted||![tv.text isEqualToString:@"wxyz"])return 163;
    if(_trickForce!=-1)return 164;
    [self finishMischief:YES now:17.9];
    // 1.6.6: the 30 s rhythm auto-starts a tug by percent (0 = never).
    _mischiefPercent=0;
    [self maybeMischiefAt:18.2];
    if(_mischiefActive)return 165;
    _mischiefPercent=100;
    [self maybeMischiefAt:18.3];
    if(_mischiefActive||![tv.text isEqualToString:@"wxyz"])return 166;
    tv.text=@"";
    [self maybeMischiefAt:18.4];
    if(!_mischiefActive||!_mischiefAutomatic)return 167;
    tv.text=@"新草稿";
    [self drawEdge:_composerRect target:_composerRect grid:3 safe:59 now:18.75];
    if(_mischiefActive||_mischiefDeleted||![tv.text isEqualToString:@"新草稿"])return 168;
    [self finishMischief:YES now:18.8];
    [self stop:nil];
    if(_decor||_mischiefActive||_borrow||_drag)return 126;
    printf("Mischief/home OK: 3-grab roll, visual copies only, IME+selection intact, bottom-edge home, tricks (feast/snatch+spit/carry/shuffle), auto tug by percent, 0%% safe, typing guard, drop-in home & decor, leave & cleanup\n");fflush(stdout);
    return 0;
}
@end