// Only mounts on a measured, ordinary text composer. No full-window path.
// YES only for a control/scroll view that really overlaps the lane. Off-lane
// nodes cost nothing: a real composer card carries far more than the 64-node
// scan budget, and charging them hid the whole wallpaper. Only overlapping
// nodes spend the budget; the depth cap and an exhausted budget stop the walk
// (flagged through cut) instead of being reported as opaque obstacles.
static BOOL mpPanBlockingView(UIView *node,UIView *editor,UIView *card,CGRect center,int depth,int *budget,BOOL *cut) {
    if(node==editor||!mpVisible(node)||!node.userInteractionEnabled)return NO;
    if(node!=card){
        CGRect r=[node convertRect:node.bounds toView:card];
        if(!isfinite(r.origin.x)||!isfinite(r.origin.y)||!isfinite(r.size.width)||!isfinite(r.size.height)||
           !CGRectIntersectsRect(r,center))return NO;
        if([node isKindOfClass:UIControl.class]||[node isKindOfClass:UIScrollView.class])return YES;
        if(depth>6||--*budget<0){*cut=YES;return NO;}
    }
    for(UIView *child in node.subviews)if(mpPanBlockingView(child,editor,card,center,depth+1,budget,cut))return YES;
    return NO;
}
// Footprint of the wrapped placeholder label (tag 999) in surface bounds
// space; a sentinel when it is absent, detached or not finite.
static CGRect mpWallHintRect(UIView *hint,UIView *editor,UIView *surface) {
    if(!hint||hint.superview!=editor||!mpVisible(hint))return CGRectMake(-1.,-1.,-1.,-1.);
    CGRect r=[hint convertRect:hint.bounds toView:surface];
    return mpFiniteRect(r)?r:CGRectMake(-1.,-1.,-1.,-1.);
}
- (void)resetPanoramaRequest {
    if(_panoramaWantsPicture||_panoramaReady)++_panoramaBuildSerial;
    _panoramaWantsPicture=NO;_panoramaReady=NO;_panoramaReadyPicture=nil;
    _panoramaBuildSurface=nil;_panoramaBuildEditor=nil;
    _panoramaRetryAt=0.;_panoramaStableSince=0.;
    // The only outstanding job still owns its slot until its reply arrives.
}
- (void)unmountPanorama {
    if(_panorama.superview)[_panorama removeFromSuperview];
}
- (void)suspendPanorama {
    [self resetPanoramaRequest];[self unmountPanorama];
}
- (CGRect)wallWritingRectIn:(UIView *)surface {
    UIView *editor=_field;
    if(!surface||!editor||editor==surface||![editor isDescendantOfView:surface])return CGRectZero;
    CGRect field=[editor convertRect:editor.bounds toView:surface];
    if(!mpFiniteRect(field))return CGRectZero;
    if(_wallEditor!=editor||_wallHint.superview!=editor){
        _wallEditor=editor;_wallHint=nil;
        for(UIView *v in editor.subviews)if(v.tag==999&&[v isKindOfClass:UILabel.class]){_wallHint=v;break;}
    }
    if(mpVisible(_wallHint)){
        CGRect hint=[_wallHint convertRect:_wallHint.bounds toView:surface];
        if(mpFiniteRect(hint))field=CGRectUnion(field,hint);
    }
    return field;
}
- (CGRect)panoramaLane:(CGRect)room writingY:(CGFloat *)writingY verifiedEditor:(UITextView *)editor {
    ++_panoramaLaneTick;
    UIView *surface=_dockSource,*host=_actor.superview;
    if(!editor||editor!=_field||!surface||surface==host||!host||CGRectIsEmpty(room)||
       ![surface isDescendantOfView:host]||UIAccessibilityIsVoiceOverRunning()){_panoramaLaneFrame=0;return CGRectZero;}
    CGRect b=surface.bounds;
    // Cache key covers every input the lane depends on: the sampled composer
    // rect (it moves while surface.bounds stays put during keyboard motion),
    // the dock bounds, the editor visibility, the reserved band height and the
    // placeholder label whose footprint widens the writing rect.
    UIView *hint=_wallHint;
    CGRect hintRect=mpWallHintRect(hint,editor,surface);
    // _panoramaLaneFrame stamps this call counter, not _perf.frames (zero in
    // tests and restarted every 10 s on device, which reopened the cache).
    // At most 4 calls reuse a lane, so a new control is seen within 4 frames.
    if(_panoramaLaneFrame&&_panoramaLaneSource==surface&&_panoramaLaneEditor==editor&&
       _panoramaLaneHint==hint&&CGRectEqualToRect(_panoramaLaneHintRect,hintRect)&&
       CGSizeEqualToSize(_panoramaLaneRoom,room.size)&&
       CGRectEqualToRect(_panoramaLaneBounds,b)&&CGRectEqualToRect(_panoramaLaneComposer,_composerRect)&&
       CGRectEqualToRect(_panoramaLaneDock,_dockBounds)&&mpVisible(editor)&&
       (unsigned)_panoramaLaneTick-_panoramaLaneFrame<4){
        if(writingY)*writingY=_panoramaWritingYCache;
        return _panoramaLaneCache;
    }
    _panoramaLaneFrame=0;
    if(!mpFiniteRect(b)||!mpFiniteRect(_dockBounds)||
       fabs(b.origin.x-_dockBounds.origin.x)>.5||fabs(b.origin.y-_dockBounds.origin.y)>.5||
       fabs(b.size.width-_composerRect.size.width)>.5||fabs(b.size.width-_dockBounds.size.width)>.5)return CGRectZero;
    // The placeholder may be removed by UIKit. Validate the actual editor.
    if(!mpVisible(editor))return CGRectZero;
    if(b.size.width<MPPanMinWidth||b.size.width>MPPanMaxWidth||
       b.size.height<MPPanMinHeight||b.size.height>MPPanMaxHeight)return CGRectZero;
    for(CALayer *l=surface.layer;l&&l!=host.layer;l=l.superlayer){
        if(!mpTranslation(l.transform)||!mpTranslation(l.sublayerTransform))return CGRectZero;
    }
    CGRect text=[self wallWritingRectIn:surface];
    if(CGRectIsEmpty(text)||CGRectGetMaxY(b)-CGRectGetMaxY(text)>68.)return CGRectZero;
    // The editor shifts down by 8 + gridHeight (70,142,160 capped).
    // Keep the entire upper stack out of the stage, even for mixed chips.
    CGFloat x=CGRectGetMinX(text)-CGRectGetMinX(b),y=CGRectGetMinY(text)-CGRectGetMinY(b);
    if(x<11.||x>21.||y<13.||y>=320.||fabs(CGRectGetMaxX(b)-CGRectGetMaxX(text)-16.)>5.)return CGRectZero;
    CGFloat bottom=CGRectGetMaxY(text)-CGRectGetMinY(b)+3.;
    if(bottom>CGRectGetHeight(b)-2.-room.size.height)return CGRectZero;
    CGRect lane=CGRectMake(CGRectGetMinX(b)+MPPanLead+2.,CGRectGetMinY(b)+bottom,
        CGRectGetWidth(b)-MPPanLead-MPPanTrail-4.,CGRectGetHeight(b)-bottom-2.);
    if(lane.size.width<80.||lane.size.height<room.size.height)return CGRectZero;
    int budget=64;BOOL cut=NO;
    if(mpPanBlockingView(surface,editor,surface,lane,0,&budget,&cut))return CGRectZero;
    if(cut){
        double t=CACurrentMediaTime();
        if(t-_panoramaCutAt>=5.){
            _panoramaCutAt=t;
            [self record:[NSString stringWithFormat:@"panBlock budget=%d lane=%.0fx%.0f",budget,lane.size.width,lane.size.height] time:t];
        }
    }
    // Return in window/actor-parent coordinates, from the same visible card
    // sample as the pet, not the model endpoint of a keyboard animation.
    *writingY=fmax(0.,y-3.);
    _panoramaLaneCache=CGRectOffset(lane,_composerRect.origin.x-b.origin.x,_composerRect.origin.y-b.origin.y);
    _panoramaWritingYCache=*writingY;_panoramaLaneBounds=b;_panoramaLaneSource=surface;_panoramaLaneEditor=editor;
    // wallWritingRectIn: may have relinked the placeholder; key on the result.
    hint=_wallHint;hintRect=mpWallHintRect(hint,editor,surface);
    _panoramaLaneHint=hint;_panoramaLaneHintRect=hintRect;_panoramaLaneRoom=room.size;
    _panoramaLaneComposer=_composerRect;_panoramaLaneDock=_dockBounds;
    _panoramaLaneFrame=(unsigned)_panoramaLaneTick;
    return _panoramaLaneCache;
}
static dispatch_queue_t mpPanoramaBuildQueue;
static UIImage *mpPanoramaRender(MPPanoramaKey key){
    return mpPanoramaPicture(key.size,key.writing,key.floor,key.cut,key.theme,key.light,key.dark,key.sky);
}
- (void)requestPanoramaPicture:(MPPanoramaKey)key {
    if(_panoramaBuildInFlight)return;
#ifdef MP_SEASON_TEST
    // Legacy pixel fixtures tick simulated time without driving the run loop.
    // The async fixture opts into the exact queue/completion path below.
    if(!_panoramaTestAsync){_panoramaReadyPicture=mpPanoramaRender(key);_panoramaReady=YES;return;}
    BOOL (^accept)(MPPanoramaKey)=_panoramaTestAccept;
#endif
    if(!mpPanoramaBuildQueue)mpPanoramaBuildQueue=dispatch_queue_create("local.minispip.panorama-build",DISPATCH_QUEUE_SERIAL);
    _panoramaBuildInFlight=YES;
    uint32_t serial=_panoramaBuildSerial;
    __weak MPPipHost *weakSelf=self;
    dispatch_async(mpPanoramaBuildQueue,^{@autoreleasepool{
#ifdef MP_SEASON_TEST
        UIImage *picture=(!accept||accept(key))?mpPanoramaRender(key):nil;
#else
        UIImage *picture=mpPanoramaRender(key);
#endif
        dispatch_async(dispatch_get_main_queue(),^{
            MPPipHost *me=weakSelf;
            if(!me)return;
            me->_panoramaBuildInFlight=NO;
            if(!me->_panoramaWantsPicture||me->_panoramaBuildSerial!=serial)return;
            // Do not touch the view here. The next valid display tick must
            // validate current card/editor identities and all mask geometry.
            me->_panoramaReadyPicture=picture;me->_panoramaReady=YES;
        });
    }});
}
- (MPPanoramaDisplay)presentPanoramaForBand:(CGRect)room lane:(CGRect)lane writingY:(CGFloat)writingY time:(double)now {
    UIView *surface=_dockSource,*editor=_field;
    if(CGRectIsEmpty(lane)||!surface||!editor){[self suspendPanorama];return MPPanUnavailable;}
    CGRect b=surface.bounds;
    if(!mpFiniteRect(b)){[self suspendPanorama];return MPPanUnavailable;}
    // Keep a resizing bitmap 1:1 at the bottom-left, but never keep or
    // rescale it across a different width. (The pixels mask toolbar hits.)
    CGFloat bitmapWidth=ceil(b.size.width);
    if(_panorama.image&&fabs(_panorama.image.size.width-bitmapWidth)>.5)[self unmountPanorama];
    CGRect writing=CGRectMake(11.,writingY,
        b.size.width-22.,0.);
    writing.size.height=CGRectGetMinY(lane)-_composerRect.origin.y-writing.origin.y;
    // Quantize towards more protection, to reuse the bitmap across sub-pixel
    // label layout changes. Background sizes are only accepted on stable cards.
    CGFloat end=ceil(CGRectGetMaxY(writing));writing.origin.y=floor(writing.origin.y);writing.size.height=end-writing.origin.y;
    // The band is sampled in host coordinates and the wall is drawn in the
    // card's bounds space, which starts at bounds.origin, not at (0,0).
    CGRect floor=CGRectOffset(room,b.origin.x-_composerRect.origin.x,b.origin.y-_composerRect.origin.y);
    int cut=mpInlineWallCut(floor,MAX(33.,end));
    MPPanoramaKey key={.size=b.size,.writing=writing,.floor=floor,.cut=cut,.theme=_style,
                      .sky=mpSky(),.light=_lightsOn,.dark=surface.traitCollection.userInterfaceStyle!=UIUserInterfaceStyleLight};
    BOOL replaced=_panoramaBuildSurface!=surface||_panoramaBuildEditor!=editor;
    if(!_panoramaWantsPicture||replaced||!mpPanoramaEqual(_panoramaWanted,key)){
        if(replaced)[self unmountPanorama];
        [self resetPanoramaRequest];
        _panoramaWantsPicture=YES;_panoramaWanted=key;_panoramaStableSince=now;
        _panoramaBuildSurface=surface;_panoramaBuildEditor=editor;
    }
    BOOL exact=_panorama.image&&mpPanoramaEqual(_panoramaInstalled,key);
    // Initial bitmap requests are immediate. Changing existing artwork waits
    // for 120 ms of stable geometry, including height and the floor position.
    if(!exact&&!_panoramaReady&&!_panoramaBuildInFlight&&now>=_panoramaRetryAt&&
       (!_panorama.image||now-_panoramaStableSince>=.12)){
        [self requestPanoramaPicture:key];
    }
    if(_panoramaReady){
        UIImage *picture=_panoramaReadyPicture;
        _panoramaReady=NO;_panoramaReadyPicture=nil;
        if(picture){
            if(!_panorama)_panorama=[[MPPanoramaView alloc]initWithFrame:b];
            _panorama.image=picture;_panoramaInstalled=key;
            _panoramaSky=key.sky;_panoramaCut=key.cut;_panoramaRetryAt=0.;exact=YES;
        }else _panoramaRetryAt=now+2.;
    }
    // Keep mismatching artwork only on its current card while settling.
    // Never remount it on a replacement card, even at equal width.
    if(!exact&&(!_panorama.image||_panorama.superview!=surface))
        return now<_panoramaRetryAt?MPPanUnavailable:MPPanWaiting;
    if(!CGRectEqualToRect(_panorama.frame,b))_panorama.frame=b;
    // Keep the bulbs alive while typing instead of freezing with the editor.
    [_panorama shine:now writing:writing floor:floor cut:cut lit:_lightsOn stage:_toyActive];
    if(_panorama.superview!=surface)[surface insertSubview:_panorama atIndex:0];
    return MPPanShown;
}
