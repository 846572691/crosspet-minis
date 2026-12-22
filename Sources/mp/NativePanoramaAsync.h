// Uses the production worker and main-queue reply, not the synchronous pixel
// fixture. Drive the main run loop only where a completion should be possible.
@interface MPPanoramaAsyncFixture : MPPipHost
- (int)exercise;
@end
@implementation MPPanoramaAsyncFixture
- (void)record:(NSString *)event time:(double)now {}
- (void)save {}
- (void)tickCard:(UIView *)card host:(UIView *)host at:(double)now {
    CGRect box=[card convertRect:card.bounds toView:host];
    MPComposerSample s={box,box,box,card.bounds};
    [self followSample:s source:card viewport:host.bounds grid:3. safe:59. now:now];
}
- (BOOL)drainPicture {
    double deadline=CACurrentMediaTime()+2.;
    while(_panoramaBuildInFlight&&CACurrentMediaTime()<deadline)
        CFRunLoopRunInMode(kCFRunLoopDefaultMode,.01,true);
    return !_panoramaBuildInFlight;
}
#define ASYNC_PAN(test,code) do { if(!(test))return code; } while(0)
- (int)exercise {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,852)];
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(12,713,369,102)];[host addSubview:card];
    UITextView *editor=[[UITextView alloc]initWithFrame:CGRectMake(16,26,337,17)];
    editor.accessibilityIdentifier=@"composerTextView";[card addSubview:editor];_field=editor;
    _actor=[MPPipActor new];[host addSubview:_actor];_home=YES;_size=88;_homeX=.03;_homeName=MPHomeNameDefault;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];mpInit(&_pet,29);_pet.pos=_homeX;
    [self loadRoom:@{@"style":@0,@"lights":@NO,@"autoLife":@NO,@"inkKitten":@NO}];
    [self waitForEdge:1.];_panoramaTestAsync=YES;
    double t=1.;
    for(int i=0;i<70&&!_panoramaBuildInFlight;i++) {[self tickCard:card host:host at:t];t+=1./60.;}
    [self tickCard:card host:host at:t];t+=1./60.;
    ASYNC_PAN(_panoramaBuildInFlight&&_panoramaWantsPicture&&!_panorama.image&&!_panorama.superview&&!_decor,701);
    ASYNC_PAN(!_actor.hidden&&[host hitTest:[editor convertPoint:CGPointMake(120,8) toView:host] withEvent:nil]==editor,702);
    ASYNC_PAN([self drainPicture]&&_panoramaReady&&!_panorama.image&&!_decor,703);
    [self tickCard:card host:host at:t];
    ASYNC_PAN(_panorama.image&&_panorama.superview==card&&_decor.liveBunting&&!_panoramaReady,704);
    UIImage *a=_panorama.image;
    ASYNC_PAN([mpPanImageBytes(a) isEqualToData:mpPanImageBytes(mpPanoramaRender(_panoramaInstalled))],705);

    // Same-size A -> B -> A even if B was already dispatched. Test the old
    // failure case too: its reply must not add a retry delay for A.
    _panoramaTestAccept=^BOOL(MPPanoramaKey k){return k.theme!=1;};
    _style=1;[self tickCard:card host:host at:t+.20];[self tickCard:card host:host at:t+.34];
    ASYNC_PAN(_panoramaBuildInFlight&&_panorama.image==a,706);
    _style=0;[self tickCard:card host:host at:t+.35];
    ASYNC_PAN(_panoramaBuildInFlight&&_panorama.image==a&&_panoramaWanted.theme==0,707);
    ASYNC_PAN([self drainPicture]&&!_panoramaReady&&_panoramaRetryAt==0.&&_panorama.image==a,708);
    _panoramaTestAccept=nil;

    CGRect f=card.frame;f.size.height+=8.;card.frame=f;
    [self tickCard:card host:host at:t+.40];
    ASYNC_PAN(_panorama.image==a&&!_panoramaBuildInFlight,709);
    [self tickCard:card host:host at:t+.55];
    ASYNC_PAN(_panoramaBuildInFlight&&[self drainPicture]&&_panoramaReady&&_panorama.image==a,710);
    [self tickCard:card host:host at:t+.57];
    ASYNC_PAN(_panorama.image!=a&&_panoramaInstalled.size.height==110.&&_panoramaInstalled.size.width==369.,711);

    // Same-sized replacement card while a different-theme picture is in
    // flight. The old physical slot is released only after the queued reply.
    UIImage *old=_panorama.image;_style=2;
    [self tickCard:card host:host at:t+.70];[self tickCard:card host:host at:t+.84];
    ASYNC_PAN(_panoramaBuildInFlight,712);
    UIView *next=[[UIView alloc]initWithFrame:card.frame];[host addSubview:next];
    [next addSubview:editor];[card removeFromSuperview];
    [self tickCard:next host:host at:t+.85];[self tickCard:next host:host at:t+1.00];
    ASYNC_PAN(_panoramaBuildInFlight&&_panoramaBuildSurface==next&&!_panorama.superview,713);
    ASYNC_PAN([self drainPicture]&&!_panoramaReady&&_panorama.image==old&&!_panorama.superview,714);
    [self tickCard:next host:host at:t+1.02];
    ASYNC_PAN(_panoramaBuildInFlight,715);
    [self purgeFrames:nil];
    ASYNC_PAN(_panoramaBuildInFlight&&!_panoramaReady&&!_panorama.superview&&!_panorama.image,716);
    [self tickCard:next host:host at:t+1.04];
    ASYNC_PAN(_panoramaBuildInFlight&&[self drainPicture]&&!_panoramaReady&&!_panorama.image,717);
    [self tickCard:next host:host at:t+1.06];
    ASYNC_PAN(_panoramaBuildInFlight&&[self drainPicture]&&_panoramaReady&&!_panorama.image,718);
    [self tickCard:next host:host at:t+1.08];
    ASYNC_PAN(_panorama.superview==next&&_panorama.image&&_panoramaInstalled.theme==2,719);

    _style=1;[self tickCard:next host:host at:t+1.20];[self tickCard:next host:host at:t+1.34];
    ASYNC_PAN(_panoramaBuildInFlight,720);
    [self stop:nil];
    ASYNC_PAN(_panoramaBuildInFlight&&[self drainPicture]&&!_panoramaReady&&!_panorama.superview,721);
    return 0;
}
#undef ASYNC_PAN
@end
