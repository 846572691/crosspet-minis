// Real UIKit and CA layers on a detached tree; no host app/window or input is touched.
@interface MPFollowFixture : MPPipHost
- (int)runAtScale:(CGFloat)grid;
@end
@implementation MPFollowFixture
- (void)record:(NSString *)event time:(double)now {}
- (int)runAtScale:(CGFloat)grid {
    CGRect viewport=CGRectMake(0,0,393,852);
    UIView *host=[[UIView alloc]initWithFrame:viewport];
    UIView *page=[[UIView alloc]initWithFrame:viewport];
    page.clipsToBounds=YES;
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(12,711.25,369,96.75)];
    card.bounds=CGRectMake(4,-7,369,96.75); // non-zero layer bounds origin
    [host addSubview:page];[page addSubview:card];
    _actor=[MPPipActor new];[host addSubview:_actor];
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];
    _size=28;mpInit(&_pet,72);mpPlay(&_pet,MPIdle,30);[self waitForEdge:1.];
    CGRect k=[card convertRect:card.bounds toView:host];
    MPComposerSample s={k,k,k,card.bounds};
    for(int i=0;i<30;i++){
        if(![self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.+i/60.])return 202;
    }
    CALayer *ink=_actor.pictureLayer;
    if(_actor.hidden||ink.superlayer!=card.layer||_actor.superview!=host)return 203;
    CGFloat eps=.5/grid+.001;
    CGRect p=[ink convertRect:ink.bounds toLayer:host.layer];
    if(fabs(CGRectGetMaxY(p)-CGRectGetMinY(k))>eps)return 204;
    // Simulate movement in the compositor's parent tree with NO new pet tick.
    // The window-space hit proxy hasn't changed yet, but the picture must move.
    double proxyY=CGRectGetMaxY(_actor.frame);
    page.center=CGPointMake(page.center.x+11,page.center.y-302);
    k=[card convertRect:card.bounds toView:host];
    CGRect moved=[ink convertRect:ink.bounds toLayer:host.layer];
    if(fabs(CGRectGetMaxY(moved)-CGRectGetMinY(k))>eps||
       fabs(moved.origin.x-p.origin.x-11)>.001||CGRectGetMaxY(_actor.frame)!=proxyY)return 205;
    s=(MPComposerSample){k,k,k,card.bounds};
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.50];
    _grabStreak=2;
    // The visible sample is still on screen, even if the model endpoint is not.
    card.center=CGPointMake(card.center.x,card.center.y-19.5);
    k=[card convertRect:card.bounds toView:host];
    s=(MPComposerSample){k,CGRectOffset(k,0,-600),k,card.bounds};
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.52];
    if(_actor.hidden||_lastGood!=1.52||_grabStreak!=2||
       fabs(CGRectGetMaxY(_actor.frame)-CGRectGetMinY(k))>eps)return 206;
    // Missing geometry and a stale displaced sample must not park or reset play.
    [self followSample:(MPComposerSample){0} source:card viewport:viewport grid:grid safe:59 now:1.55];
    CGRect stale=CGRectOffset(k,0,302);
    [self followSample:(MPComposerSample){stale,k,stale,card.bounds} source:card viewport:viewport grid:grid safe:59 now:1.58];
    if(_actor.hidden||_lastGood!=1.52||_grabStreak!=2||ink.superlayer!=card.layer)return 207;
    s=(MPComposerSample){k,k,k,card.bounds};
    [self followSample:s source:nil viewport:viewport grid:grid safe:59 now:1.60];
    if(_actor.hidden||ink.superlayer!=_actor.layer||_grabStreak!=2)return 208;
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.62];
    if(ink.superlayer!=card.layer||_actor.hidden||_grabStreak!=2)return 209;
    card.clipsToBounds=YES;
    [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.64];
    if(ink.superlayer!=_actor.layer||!card.clipsToBounds||_actor.hidden)return 210;
    card.clipsToBounds=NO;
    _home=YES;
    for(int i=0;i<12;i++){
        CGRect frame=card.frame;frame.origin.y-=3.6;frame.size.height+=5.3;card.frame=frame;
        k=[card convertRect:card.bounds toView:host];s=(MPComposerSample){k,k,k,card.bounds};
        [self followSample:s source:card viewport:viewport grid:grid safe:59 now:1.67+i/60.];
        p=[ink convertRect:ink.bounds toLayer:host.layer];
        if(_actor.paintParent!=card.layer||_actor.footGuide.superview!=card||fabs(CGRectGetMaxY(p)-(CGRectGetMaxY(k)-6.))>eps||
           _decor.superview!=card||fabs(CGRectGetMinY(_decor.frame)+24.-card.bounds.origin.y)>eps)return 211;
    }
    [self followSample:(MPComposerSample){0} source:card viewport:viewport grid:grid safe:59 now:1.99];
    if(_actor.hidden||!ink.superlayer)return 212;
    [self followSample:(MPComposerSample){0} source:card viewport:viewport grid:grid safe:59 now:2.08];
    if(!_actor.hidden||ink.superlayer||_decor)return 213;
    if([self followSample:(MPComposerSample){0} source:card viewport:viewport grid:grid safe:59 now:2.71])return 214;
    [self stop:nil];
    if(_actor.superview||_perf.frames||_invalidSince||_dockSource)return 215;
    return 0;
}
@end

// The presented-sample state machine (Pip.m). One synchronous render-server
// read per frame becomes one read per stationary period, but a model change, a
// cold attach, a scale change, a refused sample or a different editor must
// always read again instead of reusing the cached value.
static BOOL mpCheckPresentedCache(void){
    MPPresentedCache c={0};
    CGRect t=CGRectMake(12,411.+1./3.,369,96.+2./3.);
    UIView *other=[[UIView alloc] initWithFrame:CGRectMake(0,0,8,8)];
    double now=1.;
    if(!mpPresentedDue(&c,nil,t,now,NO,NO))return NO;        // first read samples
    // Steady state: the hold after a change has already elapsed.
    c.source=nil;c.at=now;c.gap=0;c.hold=now;
    for(int i=0;i<MPPresentedEvery-1;i++){
        now+=1./120.;
        if(mpPresentedDue(&c,nil,t,now,NO,NO))return NO;     // stationary: reuse
    }
    now+=1./120.;
    if(!mpPresentedDue(&c,nil,t,now,NO,NO))return NO;        // 12th frame corrects
    c.at=now;c.gap=0;
    // A model change reads this very frame and keeps reading through the hold.
    CGRect moved=CGRectOffset(t,0,-302.);
    if(!mpPresentedDue(&c,nil,moved,now+1./120.,NO,NO))return NO;
    c.at=now+1./120.;c.gap=0;
    for(int i=2;i<6;i++)if(!mpPresentedDue(&c,nil,moved,now+i/120.,NO,NO))return NO;
    // Cold attach and scale change read again even after the hold expired.
    c.hold=0.;
    if(!mpPresentedDue(&c,nil,moved,now+7./120.,YES,NO))return NO;
    if(!mpPresentedDue(&c,nil,moved,now+8./120.,NO,YES))return NO;
    // No fresh stamp (a refused sample) or a clock that went backwards re-reads.
    c.hold=0.;c.gap=0;c.at=0.;
    if(!mpPresentedDue(&c,nil,moved,now+.5,NO,NO))return NO;
    c.at=now+.6;
    if(!mpPresentedDue(&c,nil,moved,now-.1,NO,NO))return NO;
    // A different editor is a different session.
    if(!mpPresentedDue(&c,other,moved,now+.7,NO,NO))return NO;
    return YES;
}
// Test without swizzling UIKit: count both successful and refused reads on a
// private model layer, and prove the next callback takes a new snapshot.
@interface MPPresentationFixtureLayer : CALayer
@property(nonatomic) unsigned requests;
@property(nonatomic,strong) MPPresentationFixtureLayer *stub;
@end
@implementation MPPresentationFixtureLayer
- (instancetype)presentationLayer { ++_requests;return _stub; }
@end
static BOOL mpCheckPresentationReads(void){
    MPPresentationFixtureLayer *editor=[MPPresentationFixtureLayer layer];
    MPPresentationFixtureLayer *window=[MPPresentationFixtureLayer layer];
    MPPresentationFixtureLayer *first=[MPPresentationFixtureLayer layer];editor.stub=first;
    MPPresentationFrame before={0};
    for(int i=0;i<9;i++){
        if(mpReadPresentation(&before,editor)!=first||mpReadPresentation(&before,window))return NO;
    }
    if(editor.requests!=1||window.requests!=1||before.count!=2)return NO;
    editor.stub=[MPPresentationFixtureLayer layer];window.stub=[MPPresentationFixtureLayer layer];
    MPPresentationFrame after={0};
    if(mpReadPresentation(&after,editor)!=editor.stub||mpReadPresentation(&after,window)!=window.stub)return NO;
    return editor.requests==2&&window.requests==2&&after.count==2;
}
static BOOL mpCheckFrameStats(void){
    MPFrameStats p={0};
    for(int hz=30;hz<=60;hz+=30){
        for(int i=0;i<hz;i++){
            double stamp=1.+i/(double)hz;
            mpFrameSample(&p,stamp+.001,stamp+.003,stamp,stamp+1./hz);
        }
        if(p.late||p.frames!=(unsigned)hz||fabs(p.gap-1./hz)>.0001||fabs(p.work-.002)>.0001)return NO;
        mpFrameSample(&p,3.026,3.031,3.,3.+1./hz);
        if(p.late!=(unsigned)(hz==60)||p.gap<1.||fabs(p.work-.005)>.0001)return NO;
        p=(MPFrameStats){0};
    }
    return mpCheckPresentedCache()&&mpCheckPresentationReads();
}
