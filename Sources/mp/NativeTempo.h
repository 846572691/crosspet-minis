// UIKit-only fixtures. The three aligned 369 pt wrappers are based on the
// build-16 layout log. Masks and layer animations are simulated, not sampled.
@interface MPTempoFixture : MPPipHost
- (int)runGeometry:(CGFloat)grid;
- (int)runWeather;
@end
@implementation MPTempoFixture
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (void)prepare:(UIView *)host {
    _actor=[MPPipActor new];[host addSubview:_actor];
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    _size=28.;mpInit(&_pet,771);_pet.pos=.5;_homeX=.85;mpPlay(&_pet,MPIdle,30.);
    [self waitForEdge:1.];
}
- (int)runGeometry:(CGFloat)grid {
    CGRect viewport=CGRectMake(0,0,393,852),k=CGRectMake(12,713.+1./3.,369,96.+2./3.);
    UIView *host=[[UIView alloc]initWithFrame:viewport],*page=[[UIView alloc]initWithFrame:viewport];
    [host addSubview:page];page.clipsToBounds=YES;
    UIView *outer=[[UIView alloc]initWithFrame:k],*mid=[[UIView alloc]initWithFrame:outer.bounds];
    UIView *card=[[UIView alloc]initWithFrame:mid.bounds];
    [page addSubview:outer];[outer addSubview:mid];[mid addSubview:card];
    card.layer.cornerRadius=20.;card.clipsToBounds=YES;
    [self prepare:host];_home=YES;
    MPComposerSample s={k,k,k,card.bounds};
    for(int i=0;i<32;i++)[self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.+i/60.];
    CALayer *ink=_actor.pictureLayer;
    if(!ink||_actor.paintParent!=card.layer||_actor.footGuide.superview!=card||_decor.superview!=mid)return 220;
    // Reject the bottom-left corner, but not all points near the bottom.
    if(mpClearOfCorners(card.layer,CGRectMake(1,1,26,26)))return 221;
    if(!mpClearOfCorners(card.layer,CGRectMake(123,60,45,32)))return 222;
    CALayer *mask=[CALayer layer];mask.frame=card.bounds;mask.backgroundColor=UIColor.blackColor.CGColor;
    card.layer.mask=mask;mid.clipsToBounds=YES;mid.layer.cornerRadius=20.;
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.6];
    if(_actor.paintParent!=mid.layer||_actor.footGuide.superview!=mid||_decor.superview!=outer||!_perf.wrapped||card.layer.mask!=mask)return 223;
    _home=NO;
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.65];
    if(ink.superlayer!=outer.layer||_decor||_actor.superview!=host)return 224;
    // No display-link callback during the next 302 pt shift.
    outer.center=CGPointMake(outer.center.x,outer.center.y-302.);
    k=[card convertRect:card.bounds toView:host];
    CGRect live=[ink convertRect:ink.bounds toLayer:host.layer];
    if(fabs(CGRectGetMaxY(live)-k.origin.y)>.5/grid+.001)return 225;
    s=(MPComposerSample){k,k,k,card.bounds};
    outer.clipsToBounds=YES;
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.68];
    if(ink.superlayer!=_actor.layer||!_perf.clip||!outer.clipsToBounds)return 226;
    outer.clipsToBounds=NO;mid.frame=CGRectOffset(mid.frame,0,20.);
    k=[card convertRect:card.bounds toView:host];s=(MPComposerSample){k,k,k,card.bounds};
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.71];
    if(ink.superlayer!=_actor.layer)return 227; // not an equivalent wrapper
    mid.frame=outer.bounds;card.layer.mask=nil;mid.clipsToBounds=NO;card.clipsToBounds=NO;
    k=[card convertRect:card.bounds toView:host];s=(MPComposerSample){k,k,k,card.bounds};
    page.transform=CGAffineTransformMakeScale(.95,.95);
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.74];
    if(ink.superlayer!=_actor.layer||!_perf.scale)return 228;
    page.transform=CGAffineTransformIdentity;
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.77];
    if(ink.superlayer!=card.layer||!_perf.docked||_perf.docked>_perf.eligible)return 229;
    [self stop:nil];if(ink.superlayer||_actor.superview)return 230;
    return 0;
}
- (int)runWeather {
    CGRect v=CGRectMake(0,0,393,852),edge=CGRectMake(12,411.+1./3.,369,96.+2./3.);
    UIView *host=[[UIView alloc]initWithFrame:v];[self prepare:host];
    UITextView *tv=[[UITextView alloc]initWithFrame:CGRectMake(28,427,337,17)];[host addSubview:tv];_field=tv;
    _roam=YES;_autoVisit=NO;_rainPercent=100;_mischiefPercent=0;
    for(int i=0;i<36;i++)[self drawEdge:edge target:edge grid:3 safe:59 now:1.+i/60.];
    _lastTime=2.;mpPlay(&_pet,MPTea,30.);
    for(int i=1;i<1800;i++)[self drawEdge:edge target:edge grid:3 safe:59 now:2.+i/60.];
    if(_cueRainAt||_rain||_pet.act!=MPTea)return 231;
    [self drawEdge:edge target:edge grid:3 safe:59 now:32.];
    if(_pet.act==MPTea||_rain||fabs(_cueRainAt-32.38)>.0001)return 232;
    [self drawEdge:edge target:edge grid:3 safe:59 now:32.21];if(_rain)return 233;
    [self drawEdge:edge target:edge grid:3 safe:59 now:32.40];
    if(!_rain||_rain.dropCount!=64||_cueRainAt)return 234;
    MPGlyphRainView *rain=_rain;
    for(int i=1;i<=45;i++){
        NSUInteger layers=rain.layer.sublayers.count;
        [self drawEdge:edge target:edge grid:3 safe:59 now:32.40+i/30.];
        if(rain.layer.sublayers.count>layers+4)return 235;
    }
    if(rain.layer.sublayers.count!=64)return 236;
    [self finishRain];_rainNextAt=0;
    // Move the editor as an action becomes due. A tug must wait for quiet.
    mpPlay(&_pet,MPTea,30.);_pet.elapsed=29.999;_lastTime=40.;
    _mischiefPercent=100;tv.text=@"";_turns=2;
    edge.origin.y+=6.;MPComposerSample s={edge,edge,edge,edge};
    [self followSample:s source:nil viewport:v grid:3 safe:59 now:40.02];
    if(_rain||_mischiefActive||_cueRainAt||_pet.act!=MPTea)return 237;
    [self followSample:s source:nil viewport:v grid:3 safe:59 now:40.16];
    if(_rain||!_mischiefActive||!_cueRainAt||_turns!=2)return 238;
    int firstRain=-1;
    for(int i=1;i<=120;i++){
        [self drawEdge:edge target:edge grid:3 safe:59 now:40.16+i/60.];
        if(_rain){if(_mischiefActive)return 239;firstRain=i;break;}
    }
    if(_mischiefActive||tv.hasText||_mischiefDeleted)return 240;
    if(firstRain<60||!_rain||_cueRainAt)return 241;
    [self finishRain];_rainNextAt=0;
    [self cueWeather:43.];[self stepWeather:47.];if(_cueRainAt||_rain)return 242;
    [self cueWeather:48.];[self typedAt:48.2];[self stepWeather:48.5];if(_cueRainAt||_rain)return 243;
    [self cueWeather:50.];[self stop:nil];if(_cueRainAt||_rain||_quietUntil)return 244;
    if(mpPullAt(0,28)!=0||mpPullAt(.15,28)>-5||fabs(mpPullAt(.30,28))>.001||
       mpPullAt(.38,28)<=0||mpPullAt(1.,28)!=0)return 245;
    return 0;
}
@end
