// Native UIKit on the phone, without a real chat, keyboard or account.
@interface MPPanTestEditor : UITextView
@property(nonatomic) BOOL simulatedFocus,simulatedMarkedOnly;
@end
@implementation MPPanTestEditor
- (BOOL)isFirstResponder {return _simulatedFocus||[super isFirstResponder];}
- (BOOL)hasText {return !_simulatedMarkedOnly&&[super hasText];}
@end

static BOOL mpPanActorHit(MPPipActor *actor,UIView *host) {
    CGRect hit=CGRectIntersection(actor.bounds,actor.hitArea);
    return !CGRectIsEmpty(hit)&&[host hitTest:[actor convertPoint:CGPointMake(CGRectGetMidX(hit),CGRectGetMidY(hit)) toView:host] withEvent:nil]==actor;
}

static NSData *mpPanImageBytes(UIImage *im) {
    CGImageRef cg=im.CGImage;
    return cg?CFBridgingRelease(CGDataProviderCopyData(CGImageGetDataProvider(cg))):nil;
}
static UIImage *mpPanTestSnapshot(UIView *card,CGFloat scale) {
    UIGraphicsImageRendererFormat *f=[UIGraphicsImageRendererFormat defaultFormat];f.scale=scale;f.opaque=YES;
    return [[[UIGraphicsImageRenderer alloc]initWithSize:card.bounds.size format:f] imageWithActions:^(UIGraphicsImageRendererContext *c){[card.layer renderInContext:c.CGContext];}];
}
static BOOL mpPanCompare(UIImage *a,UIImage *b,CGRect region,CGFloat scale,BOOL same,CGFloat diskRadius) {
    NSData *da=mpPanImageBytes(a),*db=mpPanImageBytes(b);
    size_t w=CGImageGetWidth(a.CGImage),h=CGImageGetHeight(a.CGImage),stride=CGImageGetBytesPerRow(a.CGImage);
    if(!w||!h||CGImageGetBitsPerPixel(a.CGImage)!=32||CGImageGetBitsPerPixel(b.CGImage)!=32||
       CGImageGetWidth(b.CGImage)!=w||CGImageGetHeight(b.CGImage)!=h||CGImageGetBytesPerRow(b.CGImage)!=stride||
       da.length!=db.length||da.length<h*stride)return NO;
    int x=(int)floor(region.origin.x*scale),endX=(int)ceil(CGRectGetMaxX(region)*scale);
    int y=(int)floor(region.origin.y*scale),endY=(int)ceil(CGRectGetMaxY(region)*scale);
    if(x<0||y<0||endX>(int)w||endY>(int)h)return NO;
    const uint8_t *pa=da.bytes,*pb=db.bytes;
    for(int j=y;j<endY;j++){
        int from=x,to=endX;
        if(diskRadius>0.){
            CGFloat dy=(j+.5)/scale-CGRectGetMidY(region);
            CGFloat span=diskRadius*diskRadius-dy*dy;
            if(span<0.)continue;
            span=sqrt(span);
            from=MAX(x,(int)ceil((CGRectGetMidX(region)-span)*scale-.5));
            to=MIN(endX,1+(int)floor((CGRectGetMidX(region)+span)*scale-.5));
        }
        if(to>from&&memcmp(pa+(size_t)j*stride+from*4,pb+(size_t)j*stride+from*4,(to-from)*4))return !same;
    }
    return same;
}

@interface MPPanFixture : MPPipHost {unsigned _measurements;}
- (int)exercise:(CGFloat)grid;
@end
@implementation MPPanFixture
- (CGRect)wallWritingRectIn:(UIView *)surface {
    ++_measurements;return [super wallWritingRectIn:surface];
}
- (void)save {}
- (void)record:(NSString *)event time:(double)now {}
- (int)exercise:(CGFloat)grid {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    CGRect box=CGRectMake(12,713.+1./3.,369,290./3.);
    UIView *outer=[[UIView alloc]initWithFrame:box],*card=[[UIView alloc]initWithFrame:outer.bounds];
    [host addSubview:outer];[outer addSubview:card];card.clipsToBounds=YES;card.layer.cornerRadius=20.;
    card.backgroundColor=[UIColor colorWithWhite:.13 alpha:1];
    MPPanTestEditor *edit=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,17)];
    edit.accessibilityIdentifier=@"composerTextView";edit.clipsToBounds=NO;edit.backgroundColor=UIColor.clearColor;
    [card addSubview:edit];_field=edit;
    UILabel *hint=[[UILabel alloc]initWithFrame:CGRectMake(0,0,337,19)];hint.tag=999;hint.text=@"Placeholder — 留给你写字";
    hint.textColor=[UIColor colorWithWhite:.62 alpha:1];[edit addSubview:hint];
    NSMutableArray<UIButton *> *buttons=[NSMutableArray array];
    for(int i=0;i<4;i++){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.frame=CGRectMake((int[]){12,58,271,321}[i],50,34,34);
        b.backgroundColor=[UIColor colorWithWhite:.45 alpha:.33];b.layer.cornerRadius=17.;
        [b setTitle:@[@"+",@"/",@"🎙",@"↑"][i] forState:UIControlStateNormal];[card addSubview:b];[buttons addObject:b];
    }
    _actor=[MPPipActor new];_actor.isAccessibilityElement=YES;[host addSubview:_actor];_home=YES;_size=88;_homeX=.03;_homeName=MPHomeNameDefault;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];mpInit(&_pet,29);_pet.pos=_homeX;
    [self loadRoom:@{@"style":@2,@"lights":@NO}];[self waitForEdge:1.];
    MPComposerSample s={box,box,box,card.bounds};
    for(int i=0;i<70;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:1.+i/60.];
    if(_panorama.superview!=card||!_panorama.image||!CGRectEqualToRect(_panorama.frame,card.bounds)||!_decor||!_furniture)return 631;
    if(_panorama.userInteractionEnabled||_panorama.isAccessibilityElement||!_panorama.accessibilityElementsHidden||
       _panorama.layer.zPosition>=0.||_furniture.layer.zPosition>=0.||card.subviews.firstObject!=_panorama)return 632;
    if(_wallRows<44||_furniture.image.size.height!=44||!_actor.userInteractionEnabled||_actor.pictureLayer.hidden)return 633;
    CGRect visual=[_actor.pictureLayer convertRect:_actor.pictureLayer.bounds toLayer:card.layer];
    if(CGRectGetMinX(visual)<102.-.01||CGRectGetMaxX(visual)>259.+.01||CGRectIntersectsRect(visual,edit.frame))return 634;
    for(UIButton *b in buttons)if([host hitTest:[b convertPoint:CGPointMake(17,17) toView:host] withEvent:nil]!=b)return 635;
    if([host hitTest:[edit convertPoint:CGPointMake(100,10) toView:host] withEvent:nil]!=edit)return 636;
    // A real composer card carries far more than the 64-node scan budget.
    // Off-lane nodes must not spend it, and a deep intersecting chain of plain
    // containers must not be reported as a blocking control.
    UIView *nested=card;
    for(int i=0;i<8;i++){
        UIView *node=[[UIView alloc]initWithFrame:i>0?CGRectMake(0,0,140,20):CGRectMake(110,45,140,20)];
        [nested addSubview:node];nested=node;
    }
    for(int i=0;i<80;i++){
        UIView *node=[[UIView alloc]initWithFrame:CGRectMake(100.+i*3.,2.,2.,8.)];
        [card addSubview:node];
    }
    for(int i=0;i<6;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.16+i*.005];
    if(_panorama.superview!=card||!_panorama.image)return 642;
    UIImage *cached=_panorama.image;_measurements=0;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.2];
    // A cached lane skips the measurement entirely; it must never re-measure twice.
    if(_panorama.image!=cached||_measurements>1)return 637;
    [host layoutIfNeeded];[card.layer displayIfNeeded];
    UIImage *on=mpPanTestSnapshot(card,grid);_panorama.hidden=YES;
    UIImage *off=mpPanTestSnapshot(card,grid);_panorama.hidden=NO;
    if(!mpPanCompare(on,off,CGRectMake(24,5,39,4),grid,NO,0)||!mpPanCompare(on,off,CGRectMake(327,40,17,3),grid,NO,0)||
       !mpPanCompare(on,off,CGRectMake(25,90,51,3),grid,NO,0)||!mpPanCompare(on,off,CGRectMake(290,90,48,3),grid,NO,0))return 638;
    for(UIButton *b in buttons)if(!mpPanCompare(on,off,CGRectInset(b.frame,-1.,-1.),grid,YES,18.))return 639;
    if(!mpPanCompare(on,off,CGRectMake(16,16,337,19),grid,NO,0))return 640;
    MPPanoramaView *wall=_panorama;UIImageView *furniture=_furniture;UIImage *fitted=furniture.image;
    MPComposerDecor *decor=_decor;MPPipActor *actor=_actor;
    NSArray<UIGestureRecognizer *> *gestures=@[
        [[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(tap:)],
        [[UILongPressGestureRecognizer alloc]initWithTarget:self action:@selector(hold:)],
        [[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(pan:)]];
    for(UIGestureRecognizer *g in gestures)[actor addGestureRecognizer:g];
    if(!mpPanActorHit(actor,host)||!actor.isAccessibilityElement||actor.accessibilityElementsHidden)return 654;
    BOOL (^sameInterior)(void)=^BOOL{
        return self->_panorama==wall&&wall.superview==card&&!wall.hidden&&wall.image==cached&&
               self->_furniture==furniture&&furniture.superview==card&&!furniture.hidden&&furniture.image==fitted;
    };
    BOOL (^safeWriting)(void)=^BOOL{
        CALayer *ink=actor.pictureLayer;
        UIView *hit=[host hitTest:[edit convertPoint:CGPointMake(100,10) toView:host] withEvent:nil];
        return self->_decor==decor&&mpVisible(decor)&&[decor isDescendantOfView:host]&&self->_actor==actor&&actor.superview==host&&
               !actor.hidden&&ink.superlayer&&ink.contents&&!ink.hidden&&
               !CGRectIntersectsRect([ink convertRect:ink.bounds toLayer:edit.layer],edit.bounds)&&
               actor.userInteractionEnabled&&actor.isAccessibilityElement&&!actor.accessibilityElementsHidden&&
               mpPanActorHit(actor,host)&&(hit==edit||[hit isDescendantOfView:edit]);
    };
    _card=card;CATransform3D resting=card.layer.transform;
    CATransform3D actorRest=actor.layer.transform,editorRest=edit.layer.transform;
    _mischiefPercent=100;[self maybeMischiefAt:2.205];[self applyFieldPull:5.];
    // Advance the animation clock without moving the keyboard fixture's timeline.
    _mischiefStart=2.21-.15;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.21];
    CGRect actualInk=[actor.pictureLayer convertRect:actor.pictureLayer.bounds toLayer:host.layer];
    if(fabs(CGRectGetMidX(actualInk)-actor.center.x)>.51||!mpPanActorHit(actor,host))return 655;
    _mischiefStart=2.22-.37;
    [self mischiefTick:2.22];
    if(!_mischiefActive||!_mischiefAutomatic||_mischiefView||_mischiefRolled||_bubble.superview||
       !CATransform3DEqualToTransform(card.layer.transform,resting)||
       !CATransform3DEqualToTransform(actor.layer.transform,actorRest)||
       !CATransform3DEqualToTransform(edit.layer.transform,editorRest)||!mpPanActorHit(actor,host))return 655;
    edit.simulatedFocus=YES;
    [self editingBegan:[NSNotification notificationWithName:UITextViewTextDidBeginEditingNotification object:edit]];
    // Still the old views/images before the first keyboard frame or pet tick.
    if(!sameInterior())return 647;
    if(!safeWriting()||_mischiefActive||!CATransform3DEqualToTransform(card.layer.transform,resting))return 656;
    CGRect moved=CGRectOffset(box,0,-302.);outer.frame=moved;
    if(!sameInterior()||fabs([wall convertRect:wall.bounds toView:host].origin.y-moved.origin.y)>.01)return 641;
    s=(MPComposerSample){moved,moved,moved,card.bounds};
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.24];
    if(_lastGood!=2.24||!sameInterior()||!safeWriting())return 657;
    [self maybeMischiefAt:2.25];if(_mischiefActive)return 648;

    _roam=YES; // Clearing must beat any typing-pose cooldown.
    NSNotification *change=[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit];
    for(int ime=0;ime<2;ime++){
        // Start each transition with the interior attached. In the IME case,
        // report no committed text so the marked-range guard is tested on its own.
        NSString *text=ime?@"pin":@"原样保留👨‍👩‍👧‍👦";
        if(ime){
            [edit setMarkedText:text selectedRange:NSMakeRange(3,0)];edit.simulatedMarkedOnly=YES;
            if(!edit.markedTextRange||edit.hasText)return 650;
        }else {edit.text=text;edit.selectedRange=NSMakeRange(1,2);}
        NSAttributedString *glyphs=[edit.attributedText copy];NSRange selection=edit.selectedRange;
        MPPanoramaView *oldWall=_panorama;UIImageView *oldFurniture=_furniture;
        double now=2.26+ime*.05;int fail=660+ime*5;
        [self typing:change];
        for(int tick=0;tick<2;tick++){
            if(tick)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:now];
            if(oldWall!=_panorama||oldFurniture!=_furniture||!sameInterior()||!safeWriting()||
               _mischiefActive||![edit.text isEqualToString:text]||![edit.attributedText isEqualToAttributedString:glyphs]||
               !NSEqualRanges(edit.selectedRange,selection)||
               (ime&&(!edit.markedTextRange||![[edit textInRange:edit.markedTextRange] isEqualToString:text])))return fail+tick;
        }
        [self maybeMischiefAt:now+.005];if(_mischiefActive)return fail+2;
        if(ime){edit.simulatedMarkedOnly=NO;[edit unmarkText];}edit.text=@"";
        [self typing:change];
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:now+.02];
        if(!edit.isFirstResponder||edit.hasText||edit.markedTextRange||_panorama.superview!=card||!_panorama.image||
           _furniture.superview!=card||!_furniture.image||!safeWriting()||_mischiefActive)return fail+3;
    }
    edit.simulatedFocus=NO;_mischiefPercent=0;
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.36];
    if(_panorama.superview!=card||!_furniture||_decor!=decor||actor.pictureLayer.hidden||!actor.userInteractionEnabled||
       !actor.isAccessibilityElement||actor.accessibilityElementsHidden||!mpPanActorHit(actor,host))return 652;
    for(UIGestureRecognizer *g in gestures)if(g.view!=actor||!g.enabled)return 659;

    // 642: a size-only change must never present the previous cutouts
    // stretched or rebuilt into the new bounds. The old bitmap may stay at its
    // own size (97 rows for the 96.67 pt card) until a sample arrives.
    UIImage *settled=_panorama.image;
    card.frame=CGRectMake(0,0,369,174.+2./3.);
    if(_panorama.superview&&_panorama.image){
        if(!settled||_panorama.image!=settled||CGImageGetHeight(_panorama.image.CGImage)!=97||
           fabs(CGRectGetHeight(_panorama.frame)-96.-2./3.)>.5)return 642;
    }
    CGRect newBox=[card convertRect:card.bounds toView:host];s=(MPComposerSample){newBox,newBox,newBox,card.bounds};
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.38];
    if(_panorama.superview||_furniture)return 643;
    card.frame=outer.bounds;s=(MPComposerSample){moved,moved,moved,card.bounds};
    for(int i=0;i<18;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:2.4+i/60.];
    if(!_panorama.superview)return 644;
    UIButton *extra=[UIButton buttonWithType:UIButtonTypeSystem];extra.frame=CGRectMake(118,53,77,28);[card addSubview:extra];
    // The cached lane is rescanned at most 4 calls later, so a new control can
    // take up to four frames to be found.
    double t=2.72;
    for(int i=0;i<4&&(_panorama.superview||_furniture);i++)
        [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(t+=.005)];
    if(_panorama.superview||_furniture||[host hitTest:[extra convertPoint:CGPointMake(25,14) toView:host] withEvent:nil]!=extra)return 645;
    [extra removeFromSuperview];[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(t+=.005)];
    if(!_panorama.superview)return 646;
    // Height-only resize on a valid lane: the previous bitmap keeps its own
    // 97 rows (never stretched) through the 120 ms window, then a fresh
    // bitmap is rasterized at the new height.
    UIImage *before=_panorama.image;
    card.frame=CGRectMake(0,0,369,102.);
    CGRect grown=[card convertRect:card.bounds toView:host];
    s=(MPComposerSample){grown,grown,grown,card.bounds};
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(t+=.02)];
    if(!_panorama.image||_panorama.image!=before||CGImageGetHeight(_panorama.image.CGImage)!=97||
       !CGRectEqualToRect(_panorama.frame,card.bounds)||_panorama.superview!=card)return 642;
    for(int i=0;i<7;i++)[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(t+=.02)];
    NSData *grownBytes=mpPanImageBytes(_panorama.image);
    if(_panorama.image==before||grownBytes.length!=369*102*4||CGImageGetHeight(_panorama.image.CGImage)!=102||
       !CGRectEqualToRect(_panorama.frame,card.bounds)||_panorama.superview!=card)return 642;
    card.frame=outer.bounds;s=(MPComposerSample){moved,moved,moved,card.bounds};
    [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(t+=.02)];
    if(!_panorama.superview)return 643;
    [self stop:nil];if(_panorama.superview||_decor||_furniture||_actor.superview)return 653;
    return 0;
}
@end
