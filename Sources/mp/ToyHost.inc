// Match the four physical slots in the supported composer, including wrapped
// controls. No title queries, target changes, synthetic touches or actions.
static void mpToyScan(UIView *node,UIView *card,UIView *edit,MPPanToolDisk *slots,CGRect *found,int depth,int *budget){
    if(node==edit||!mpVisible(node)||depth>7||--*budget<0)return;
    if(node!=card){
        CGFloat w=node.bounds.size.width,h=node.bounds.size.height;
        if(w>=23&&w<=49&&h>=23&&h<=49&&([node isKindOfClass:UIControl.class]||node.gestureRecognizers.count||[node isKindOfClass:UIImageView.class])){
            // convertRect:toView:card is already in card space; the slot table
            // is in the card's bounds space (frame space), so add the origin.
            CGRect f=[node convertRect:node.bounds toView:card];
            for(int i=0;i<4;i++)if(fabs(CGRectGetMidX(f)+card.bounds.origin.x-slots[i].x)<12.&&fabs(CGRectGetMidY(f)+card.bounds.origin.y-slots[i].y)<13.){
                found[i]=CGRectUnion(found[i],f);return;
            }
        }
    }
    for(UIView *v in node.subviews){if(*budget<=0)break;mpToyScan(v,card,edit,slots,found,depth+1,budget);}
}
- (void)endToy {
    if(_toyActive&&_pet.glide&&_range>0)mpLeg(&_pet,_pet.act,_range);
    _toyActive=NO;[_toyArt removeFromSuperview];[_toyLamp removeFromSuperview];
    // stop:/waitForEdge both land here, so a detached or re-attached card can
    // never reuse the previous scan: the weak source pointers are dropped and
    // the next visit scans once (budget 80).
    _toyScanValid=NO;_toyScanSource=nil;_toyScanEditor=nil;
}
- (void)toyStatus:(int)status mask:(int)mask now:(double)now {
    if(_toyStatus==status&&now-_toyLogged<30.)return;
    if(_toyLogged&&now-_toyLogged<.35)return;
    _toyStatus=status;_toyLogged=now;
    if(![NSBundle.mainBundle.bundleIdentifier isEqualToString:@"com.openminis.app"])return;
    mpDiagFile([NSString stringWithFormat:MP_RELEASE @" pid=%d t=%.2f state=%d slots=%d kind=%d card=%.1fx%.1f home=%d room=%d auto=%d roam=%d",
        (int)getpid(),now,status,mask,_toyKind,_composerRect.size.width,_composerRect.size.height,_home,_furnished,_lifeEnabled,_roam],YES);
}
- (void)toyAt:(double)now lane:(CGRect)lane {
    int blocked=(!_home||!_furnished||!_lifeEnabled||!_roam)?1:
        (CGRectIsEmpty(lane)||_range<=0.)?2:
        (_actor.hidden||_panel||_drag||_holding||_actor.fingerDown||now<_touch.end||now<_manualUntil)?3:
        (_borrow||_mischiefActive||_sofaActive||_stunt.stage!=MPGrounded)?4:0;
    if(blocked){
        if(_toyActive)[self endToy];
        [self toyStatus:blocked mask:-1 now:now];return;
    }
    if(!_toyDue)_toyDue=now+.18;
    if(!_toyActive&&now<_toyDue)return;
    UIView *card=_dockSource;
    MPPanToolDisk slots[4];mpPanToolZones(card.bounds.size,slots);
    CGRect found[4]={CGRectNull,CGRectNull,CGRectNull,CGRectNull};
    BOOL rescan=!_toyScanValid||_toyScanSource!=card||_toyScanEditor!=_field||
        !CGRectEqualToRect(_toyScanBounds,card.bounds)||
        (unsigned)(_perf.frames-_toyScanFrame)>=4;
    if(rescan){
        int budget=80;mpToyScan(card,card,_field,slots,found,0,&budget);
        for(int i=0;i<4;i++)_toyFoundCache[i]=found[i];
        _toyScanSource=card;_toyScanEditor=_field;_toyScanBounds=card.bounds;
        _toyScanFrame=(unsigned)_perf.frames;_toyScanValid=YES;
    }else{
        for(int i=0;i<4;i++)found[i]=_toyFoundCache[i];
    }
    // The scan (and its cache) hold card-space rects. The band below, the
    // overlap test and the lamp frame are frame-space, so shift once here.
    for(int i=0;i<4;i++)if(!CGRectIsNull(found[i]))
        found[i]=CGRectOffset(found[i],card.bounds.origin.x,card.bounds.origin.y);
    CGRect band=[self roomRectFor:card.bounds];
    int mask=0;BOOL overlap=NO;
    for(int i=0;i<4;i++)if(!CGRectIsNull(found[i])){
        mask|=1<<i;if(CGRectIntersectsRect(found[i],band))overlap=YES;
    }
    if(overlap||CGRectIsEmpty(band)||!CGRectContainsRect(CGRectInset(lane,-.01,-.01),[self roomRectFor:_composerRect])){
        [self endToy];[self toyStatus:5 mask:mask now:now];return;
    }
    if(!_toyActive){
        // The measured central stage is sufficient. Never infer a button frame.
        static const int order[]={0,2,1,3};
        _toyKind=order[_toyTurn++%4];_toyActive=YES;
        _toyAt=now;_toyFrom=mpClamp((_actor.center.x-_composerRect.origin.x+card.bounds.origin.x-band.origin.x)*152./band.size.width,22,130);
        _toyGoal=(double[]){41,49,111,112}[_toyKind];
        _toyWalk=fmax(.28,fabs(_toyFrom-_toyGoal)/54.);
        [self hush];
    }
    CGRect button=found[_toyKind];
    double local=now-_toyAt-_toyWalk;
    if(local>=3.6){
        [self endToy];_toyDue=now+([self roomBusy]?1.4:7.);_sofaAfter=now+.6;return;
    }
    [self toyStatus:CGRectIsNull(button)?6:7 mask:mask now:now];
    double scale=band.size.width/152.;
    double x=_toyFrom+(_toyGoal-_toyFrom)*mpEase((now-_toyAt)/_toyWalk);
    _toyPose=local<0?MPWalk:(int[]){MPPat,MPSkate,MPBeats,MPPluck}[_toyKind];
    _toyFace=local<0?(_toyGoal<_toyFrom?-1:1):(_toyKind<2?-1:1);
    _toyTick=(int)(fmax(0.,local<0?now-_toyAt:local)*MPFPS)%MPPeriod(_toyPose);
    if(local>=0&&_toyKind==1){
        // Climb to the lip, coast down the diagonal and roll back to the ladder.
        x-=15.*mpEase(local/.75)+15.*mpEase((local-.85)/.9)-30.*mpEase((local-2.2)/1.35);
        if(local>2.2)_toyFace=1;
    }
    _pet.pos=mpClamp((_composerRect.origin.x+band.origin.x-card.bounds.origin.x+x*scale-_anchorLeft)/_range,0,1);
    if(!_toyArt){
        _toyArt=mpFurnishing();_toyArt.layer.zPosition=1.65;
        _toyLamp=mpFurnishing();_toyLamp.layer.zPosition=1.65;_toyLamp.layer.cornerRadius=1.;
    }
    [CATransaction begin];[CATransaction setDisableActions:YES];
    if(_toyArt.superview!=card){
        _toyArt.autoresizingMask=_toyLamp.autoresizingMask=UIViewAutoresizingFlexibleTopMargin;
        if(_actor.footGuide.superview==card)[card insertSubview:_toyArt belowSubview:_actor.footGuide];
        else [card addSubview:_toyArt];
        [card addSubview:_toyLamp];
    }
    // These two views live inside the SwiftUI-hosted composer card, so every
    // unconditional write dirties the host's layout/display path. Write only
    // what actually changed.
    if(!CGRectEqualToRect(_toyArt.frame,band))_toyArt.frame=band;
    int phase=(int)((now-_toyAt)*9.)%12;
    UIImage *frame=mpToyImage(_toyKind,phase);if(_toyArt.image!=frame)_toyArt.image=frame;
    // Small illuminated key below the real control, never on its face. One
    // computed frame/visibility per refresh instead of three blind writes.
    CGRect lamp;BOOL show;
    if(CGRectIsNull(button)){
        // Flattened SwiftUI: highlight the plinth, not a guessed tap target.
        lamp=CGRectMake(card.bounds.origin.x+slots[_toyKind].x-9.,CGRectGetMaxY(card.bounds)-6.,18.,3.);
        show=YES;
    }else{
    CGFloat y=MAX(CGRectGetMaxY(button)+1.,CGRectGetMaxY(card.bounds)-6.);
    show=!(y+3.>CGRectGetMaxY(card.bounds)-1.);
    lamp=CGRectMake(CGRectGetMidX(button)-10,y,20,3);
    }
    if(!CGRectEqualToRect(_toyLamp.frame,lamp))_toyLamp.frame=lamp;
    if(_toyLamp.hidden==show)_toyLamp.hidden=!show;
    // Both are shared dynamic colors: when UIKit hands back its cached
    // instance the pointer test is exact and the tint is rewritten only when
    // the phase flips (every ~0.67 s). A fresh instance per call merely
    // degrades to the old unconditional write, never to a wrong color.
    UIColor *tint=phase<6?UIColor.systemYellowColor:UIColor.systemTealColor;
    if(_toyLamp.backgroundColor!=tint)_toyLamp.backgroundColor=tint;
    [CATransaction commit];
}
