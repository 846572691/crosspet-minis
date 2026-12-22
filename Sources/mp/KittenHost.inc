// 小墨 only inhabits the validated, transparent center strip. Never install
// recognizers on the composer: use the existing pet tap and explicit menu action.
- (void)removeKitten {
    if(_comet)[self clearComet];
    [_kittenView removeFromSuperview];_kittenView=nil;
    _kittenState=(MPKittenState){0};_kittenAt=0.;_kittenNext=0.;_kittenKicks=0;
    _yarnGrab=NO;_yarnHit=NO;
}
- (BOOL)kittenRoomAvailable {
    return _furnished&&_furniture.superview&&_panorama.image&&
           _furniture.superview==_panorama.superview&&!_actor.hidden;
}
- (void)kickYarn {
    if(!_kittenEnabled||![self kittenRoomAvailable])return;
    _kittenKicks=MIN(_kittenKicks+1,8);
    int before=mpKittenBondLevel(_kittenBond);
    _kittenBond=MIN(_kittenBond+1,9999);
    if(_kittenBond>=6&&_kittenBond%6==0&&_kittenBond!=_worldBondSeen){_worldHeartRequest=YES;_worldBondSeen=_kittenBond;}
    int after=mpKittenBondLevel(_kittenBond);
    if(after>before){
        // A new level of trust: a little hop, a heart and one short line.
        // Nothing is gated by it; every trick and the ball stay available.
        _kittenState.heart=1.;_kittenState.shy=fmax(_kittenState.shy,2.4);_kittenState.hop=fmax(_kittenState.hop,.30);
        [self say:[NSString stringWithFormat:@"默契升级！小墨和你「%@」啦。",[NSString stringWithUTF8String:mpKittenBondTitle(after)]] voice:MPStoryVoice now:CACurrentMediaTime()];
        [self refreshGuestButtons];[self save];
    }else if(_kittenBond%10==0)[self save];
}
// Swept paw: a fast drag may cross the yarn between display frames. Check
// the segment in furniture coordinates, not the moving keyboard's window.
- (BOOL)brushYarn:(CGPoint)point {
    BOOL kick=NO;
    if(_drag&&_yarnGrab&&_kittenView.image){
        double x=_kittenState.ballX-_yarnPaw.x,y=_kittenState.ballY-_yarnPaw.y;
        double dx=point.x-_yarnPaw.x,dy=point.y-_yarnPaw.y,dist2=dx*dx+dy*dy;
        if(!_yarnHit&&dist2>.04){
            double u=mpClamp((x*dx+y*dy)/dist2,0.,1.);
            if(hypot(x-u*dx,y-u*dy)<=12.)kick=YES;
        }
        if(hypot(x-dx,y-dy)>17.)_yarnHit=NO;
        else if(kick)_yarnHit=YES;
    }else _yarnHit=NO;
    _yarnGrab=_drag;_yarnPaw=point;
    return kick;
}
- (void)kittenAt:(double)now actorX:(double)cx feet:(double)feet band:(CGRect)band {
    if(!_kittenEnabled||CGRectIsEmpty(band)||![self kittenRoomAvailable]){
        if(_kittenView||_kittenKicks)[self removeKitten];
        return;
    }
    // cx and band use the same presentation sample, including keyboard motion.
    double pos=(cx-CGRectGetMinX(band))*152./band.size.width;
    CGPoint paw=CGPointMake(pos,78.+(feet-CGRectGetMaxY(band))*152./band.size.width);
    double dx=paw.x-_yarnPaw.x;
    BOOL struck=[self brushYarn:paw];
    if(struck)[self kickYarn];
    // A held pet is not a court boundary: a slow drag must reach the ball,
    // and passing over it high in the air must never move it remotely.
    if(!_home||_drag||_borrow||pos<0.||pos>152.)pos=-1.;
    double dt=_kittenAt?mpClamp(now-_kittenAt,0.,.15):0.;_kittenAt=now;
    int kicks=_kittenKicks;_kittenKicks=0;
    int previousTricks=_kittenState.tricks;
    if(struck){
        mpKittenTick(&_kittenState,0.,pos,kicks);
        if(fabs(dx)>.1){
            _kittenState.ballVX=copysign(82.+fmin(48.,fabs(dx)*2.),dx);
            _kittenState.thread=dx>0.?-1:1;
        }
    }
    mpKittenTick(&_kittenState,dt,pos,struck?0:kicks);
    if(!_kittenView){
        _kittenView=[[MPKittenPlane alloc] initWithFrame:_furniture.bounds];_kittenView.accessibilityIdentifier=@"MinisPip.InkKitten";
        _kittenView.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        _kittenView.layer.zPosition=1.; // only among furniture children, below the real actor
    }
    if(_kittenView.superview!=_furniture)[_furniture addSubview:_kittenView];
    if(!CGRectEqualToRect(_kittenView.frame,_furniture.bounds))_kittenView.frame=_furniture.bounds;
    BOOL trick=!_comet&&_kittenState.tricks!=previousTricks&&_lifeEnabled&&_home&&_roam&&!_panel&&!_drag&&
        !_borrow&&!_sofaActive&&!_toyActive&&!_mischiefActive&&_stunt.stage==MPGrounded&&
        now>=_manualUntil&&now>=_quietUntil&&![self roomBusy];
    if(kicks||trick||_comet)[self cometAt:now kick:kicks>0||trick];
    BOOL lively=_kittenState.swat>0.||_kittenState.hop>0.||_kittenState.trick>0||
                 fabs(_kittenState.ballVX)>.5||fabs(_kittenState.ballVY)>.5;
    double step=mpKittenStep((int)mpScreenHz(_kittenView),kicks>0||lively);
    if(!mpPaintDue(now,step,&_kittenNext,kicks||!_kittenView.image))return;
    UIImage *prev=_kittenView.image;
    UIImage *pic=mpKittenFrame(&_kittenState,&_kittenPixels,prev);
    if(pic==prev)return;
    _kittenView.image=pic;
    if(_kittenSample&&!_roomPane.hidden)_kittenSample.image=_kittenView.image;
}
- (void)refreshGuestButtons {
    if(_bondLabel){
        int level=mpKittenBondLevel(_kittenBond);
        NSMutableString *hearts=[NSMutableString string];
        for(int i=0;i<level;i++)[hearts appendString:@"♥"];
        _bondLabel.text=[NSString stringWithFormat:@"小墨默契 Lv.%d %@ · %@",level,[NSString stringWithUTF8String:mpKittenBondTitle(level)],hearts];
        _bondLabel.hidden=!_kittenEnabled||!_furnished;
    }
    [_kittenButton setTitle:_kittenEnabled?@"小墨 · 在家":@"邀请小墨" forState:UIControlStateNormal];
    _kittenButton.accessibilityLabel=_kittenEnabled?@"小墨已在家，点按送它回去":@"邀请小黑猫小墨";
    _kittenButton.backgroundColor=_kittenEnabled?[UIColor.systemTealColor colorWithAlphaComponent:.26]:UIColor.tertiarySystemFillColor;
    BOOL ready=[self kittenRoomAvailable];
    _yarnButton.enabled=ready&&_kittenEnabled;
    [_yarnButton setTitle:!_furnished?@"先摆家具":!ready?@"等待空间":!_kittenEnabled?@"等小墨来":@"抛毛线球" forState:UIControlStateNormal];
    _kittenSample.hidden=!_kittenEnabled||!_furnished;
    if(!_kittenSample.hidden){
        UIImage *image=_kittenView.image;
        if(!image){MPKittenState still={0};mpKittenTick(&still,0.,66.,0);image=mpKittenPicture(&still);}
        _kittenSample.image=image;
    }
}
- (void)toggleKitten:(UIButton *)sender {
    _kittenEnabled=!_kittenEnabled;
    if(!_kittenEnabled)[self removeKitten];
    [self refreshGuestButtons];[self save];
}
- (void)tossYarn:(UIButton *)sender {
    if(!_kittenEnabled||![self kittenRoomAvailable]){[self refreshGuestButtons];return;}
    [self kickYarn];[self closePanel];[self pulse];
}
