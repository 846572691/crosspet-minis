// Included inside MPPipHost. Everything runs on its one existing display link.
- (void)loadRoom:(NSDictionary *)config {
    _furnished=YES;_lightsOn=YES;_style=0;_sampleMode=0;
    _lifeEnabled=YES;_lifeTurn=0;_pickedActivity=NO;_kittenEnabled=YES;_kittenBond=0;
    if(![config isKindOfClass:NSDictionary.class])return;
    if([config[@"inkKitten"] isKindOfClass:NSNumber.class])_kittenEnabled=[config[@"inkKitten"] boolValue];
    if([config[@"inkBond"] isKindOfClass:NSNumber.class])_kittenBond=(int)fmax(0.,fmin(9999.,[config[@"inkBond"] doubleValue]));
    if([config[@"autoLife"] isKindOfClass:NSNumber.class])_lifeEnabled=[config[@"autoLife"] boolValue];
    NSNumber *style=config[@"style"],*visible=config[@"visible"],*light=config[@"lights"];
    if([style isKindOfClass:NSNumber.class]&&style.integerValue>=0&&style.integerValue<3)_style=style.intValue;
    if([visible isKindOfClass:NSNumber.class])_furnished=visible.boolValue;
    if([light isKindOfClass:NSNumber.class])_lightsOn=light.boolValue;
}
- (NSDictionary *)roomValues {
    return @{@"style":@(_style),@"lights":@(_lightsOn),@"visible":@(_furnished),@"autoLife":@(_lifeEnabled),@"inkKitten":@(_kittenEnabled),@"inkBond":@(_kittenBond)};
}
- (void)endSeat {
    if(_lifeMoved&&_pet.glide&&_range>0.)mpLeg(&_pet,_pet.act,_range);
    _lifeMoved=NO;_sofaActive=NO;_manualSeat=NO;
    _inlineScreen.hidden=YES;
}
- (void)hideRoomKeepingPanoramaRequest:(BOOL)keep {
    [self endFullEffect];
    [self removeKitten];
    if(!keep)[self suspendPanorama];
    [self endSeat];[_inlineScreen removeFromSuperview];_inlineScreen=nil;
    // The meadow is a subview of the strip and must go before the strip itself.
    [self clearGarden];
    [_furniture removeFromSuperview];_furniture=nil;_wallRows=0;
}
- (void)hideRoom {
    [self hideRoomKeepingPanoramaRequest:NO];
}
- (BOOL)roomBusy {
    // Focus alone does not occupy the room. Only content, composition or
    // an absent editor (e.g. the voice waveform) needs the interior to yield.
    if(![_field isKindOfClass:UITextView.class])return YES;
    UITextView *tv=(UITextView *)_field;
    return tv.hasText||tv.markedTextRange!=nil||!mpVisible(tv);
}
- (CGRect)roomRectFor:(CGRect)frame {
    // Build 16: 12 pt inner pad on each end and two 34 pt controls +
    // 12 pt gaps on both sides. Reserve 110 pt each side, not just the glyphs.
    CGFloat free=frame.size.width-220.;
    if(free<96.||frame.size.height<80.)return CGRectZero;
    CGFloat ratio=fmin(1.,free/152.);
    return CGRectMake(CGRectGetMidX(frame)-76.*ratio,CGRectGetMaxY(frame)-2.-44.*ratio,152.*ratio,44.*ratio);
}
- (CGRect)inlineRoomAt:(double)now {
    if(!_home||!_furnished||_actor.hidden||now<_typingUntil||[self roomBusy])return CGRectZero;
    return [self roomRectFor:_composerRect];
}
- (int)wallCutForBand:(CGRect)band card:(UIView *)surface {
    UIView *editor=_field;
    if(!surface||!editor||editor==surface||![editor isDescendantOfView:surface]||
       fabs(surface.bounds.size.width-_composerRect.size.width)>.5||
       fabs(surface.bounds.size.height-_composerRect.size.height)>.5)return MPBareRoom;
    CGRect field=[editor convertRect:editor.bounds toView:surface];
    if(!mpFiniteRect(field))return MPBareRoom;
    // Build 16 tags its wrapped placeholder UILabel 999. Measure its visible
    // footprint (never the text); on other hosts the editor remains the floor.
    if(_wallEditor!=editor||(_wallHint==nil||_wallHint.superview!=editor)){
        _wallEditor=editor;_wallHint=nil;
        for(UIView *v in editor.subviews)if(v.tag==999&&[v isKindOfClass:UILabel.class]){_wallHint=v;break;}
    }
    CGFloat bottom=CGRectGetMaxY(field);UIView *hint=_wallHint;
    if(mpVisible(hint)){
        CGRect text=[hint convertRect:hint.bounds toView:surface];
        if(mpFiniteRect(text))bottom=MAX(bottom,CGRectGetMaxY(text));
    }
    CGFloat clear=MAX(33.,bottom-CGRectGetMinY(surface.bounds)+.75);
    return mpInlineWallCut(band,CGRectGetMaxY(band)+2.-surface.bounds.size.height+clear);
}
- (void)placeFurniture:(CGRect)r dock:(UIView *)dock {
    if(CGRectIsEmpty(r)){[self hideRoom];return;}
    UIView *host=_actor.superview;if(!host){[self hideRoom];return;}
    BOOL full=_panorama.superview!=nil&&_panorama.image!=nil;
    if(full)dock=_panorama.superview;
    if(!_furniture){_furniture=mpFurnishing();_furniture.accessibilityIdentifier=@"MinisPip.LivingRoom";}
    // If the pet is in the air the old card is no longer its parent.
    // Reacquire the strip's own mount; never move the real toolbar views.
    if(!dock&&_dockSource&&fabs(_dockSource.bounds.size.height-_dockBounds.size.height)<=.5){
        CGRect unused;mpDockFrame(_dockSource,host,_dockShown,_dockBounds,r,_mischiefActive&&!_mischiefAutomatic,_presentationFrame,&dock,&unused);
    }
    if(dock){
        r.origin.x=CGRectGetMidX(dock.bounds)-r.size.width*.5;
        r.origin.y=CGRectGetMaxY(dock.bounds)-2.-r.size.height;
    }
    UIView *parent=dock?:host;
    int cut=full?_panoramaCut:[self wallCutForBand:r card:dock?:_dockSource];
    if(!full)r=mpInlineRoomFrame(r,cut);
    UIImage *im=full?mpRoomImage(_style,_lightsOn,NO):mpInlineRoomImage(_style,_lightsOn,cut);
    _wallRows=im&&cut!=MPBareRoom?84-cut:0;
    CGFloat z=full?-.25:dock?1.5:0.;
    if(_furniture.superview==parent&&CGRectEqualToRect(_furniture.frame,r)&&_furniture.image==im&&_furniture.layer.zPosition==z)return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    if(_furniture.image!=im)_furniture.image=im;
    if(_furniture.layer.zPosition!=z)_furniture.layer.zPosition=z;
    if(_furniture.superview!=parent){
        _furniture.autoresizingMask=dock?UIViewAutoresizingFlexibleTopMargin:UIViewAutoresizingNone;
        if(dock&&_actor.footGuide.superview==dock)[dock insertSubview:_furniture belowSubview:_actor.footGuide];
        else if(dock)[dock addSubview:_furniture];
        else [host insertSubview:_furniture belowSubview:_actor];
    }
    if(!CGRectEqualToRect(_furniture.frame,r))_furniture.frame=r;
    [CATransaction commit];
}
- (void)startSeat:(int)mode room:(CGRect)r now:(double)now manual:(BOOL)manual {
    if(CGRectIsEmpty(r)||mode<0||mode>2||_range<=0.)return;
    _seatMode=mode;_manualSeat=manual;_sofaActive=YES;_seatAt=now;
    _seatFrom=_pet.pos;_seatDistance=(CGRectGetMinX(r)+r.size.width*66./152.-_anchorLeft)-_pet.pos*_range;
    _seatWalk=fmin(2.4,fabs(_seatDistance)/72.);
    _sofaAfter=now+_seatWalk+10.5;[self hush];
    [self record:[NSString stringWithFormat:@"sofa=%d direct=%d",mode,manual] time:now];
}
- (void)loungeAt:(double)now room:(CGRect)r {
    BOOL busy=_panel||_drag||_borrow||_mischiefActive||_stunt.stage!=MPGrounded||now<_touch.end||now<_typingUntil;
    if(busy||CGRectIsEmpty(r)){
        [self endSeat];_sofaAfter=now+1.65;return;
    }
    // Direct seating remains possible with the daily routine disabled/pinned.
    if(_sofaActive&&_manualSeat){
        if(_pet.glide||now-_seatAt>_seatWalk+8.55){[self endSeat];_sofaAfter=now+2.;return;}
        double u=mpEase((now-_seatAt)/fmax(.001,_seatWalk));
        double pos=(CGRectGetMinX(r)+r.size.width*66./152.-_anchorLeft)/fmax(1.,_range);
        _pet.pos=mpClamp(_seatFrom+(pos-_seatFrom)*u,0.,1.);return;
    }
    if(!_lifeEnabled||!_roam||_holding||_actor.fingerDown||now<_manualUntil){
        [self endSeat];_sofaAfter=now+1.65;return;
    }
    if(!_sofaAfter)_sofaAfter=now+1.65;
    if(!_sofaActive){
        if(now<_quietUntil||now<_sofaAfter||now-_typed<1.5)return;
        _lifeJob=houseNext(&_lifeTurn,_lightsOn);
        _lifeFrom=(_anchorLeft+_pet.pos*_range-r.origin.x)*152./r.size.width;
        _seatMode=_lifeJob==LifeNap?2:_lifeJob==LifeLibrary?1:0;
        _seatAt=now;_seatWalk=houseApproach(_lifeJob,_lifeFrom);
        _sofaActive=YES;_lifeMoved=YES;_manualSeat=NO;[self hush];
        [self record:[NSString stringWithFormat:@"life=%d auto=1",_lifeJob] time:now];
    }
    _lifeFrame=houseFrame(_lifeJob,_lifeFrom,now-_seatAt);
    if(_lifeFrame.done){
        [self endSeat];_sofaAfter=now+1.65+.35*(_lifeTurn%4);return;
    }
    _pet.pos=mpClamp((r.origin.x+_lifeFrame.x*r.size.width/152.-_anchorLeft)/fmax(1.,_range),0.,1.);
}
// Room viewer. Backdrop is immutable per style; only the little guest moves.
- (void)previewSeat:(double)now {
    if(!_roomPane||_roomPane.hidden)return;
    int t=(int)fmod(fmax(0.,now-_sampleEpoch)*12.,48.);
    if(_sampleTick==t&&_samplePet.image)return;
    _sampleTick=t;
    MPHomeFrame f={.x=66,.lift=7,.face=1,.act=MPCount+_sampleMode,.tick=t};
    if(_lifeEnabled&&!_pickedActivity){
        if(_sampleStart<=0.){
            _sampleStart=now;_sampleFrom=66.;_sampleJob=houseNext(&_sampleTurn,_lightsOn);
        }
        f=houseFrame(_sampleJob,_sampleFrom,fmax(0.,now-_sampleStart));
        if(f.done){
            _sampleFrom=f.x;_sampleStart=now;_sampleJob=houseNext(&_sampleTurn,_lightsOn);
            f=houseFrame(_sampleJob,_sampleFrom,0.);
        }
    }
    CGFloat scale=_diorama.bounds.size.width/152.;
    CGRect pose=CGRectMake((f.x-20.)*scale,(42.-f.lift)*scale,40.*scale,36.*scale);
    if(!CGRectEqualToRect(_samplePet.frame,pose))_samplePet.frame=pose;
    _samplePet.image=[self cachedPicture:f.act tick:f.tick dir:f.face top:NULL];
    if(_lightsOn&&f.act==RoomWatch)mpTVFrame(_previewScreen,f.tick);
    else _previewScreen.hidden=YES;
}
- (void)updateRoomPane {
    if(!_roomPane)return;
    UIImage *diorama=mpRoomImage(_style,_lightsOn,YES);
    if(_diorama.image!=diorama)_diorama.image=diorama;
    [self refreshGuestButtons];
    _stylePicker.selectedSegmentIndex=_style;
    _activityPicker.selectedSegmentIndex=(_lifeEnabled&&!_pickedActivity)?UISegmentedControlNoSegment:_sampleMode;
    [_lifeButton setTitle:_lifeEnabled?@"自动·开":@"自动·关" forState:UIControlStateNormal];
    _lifeButton.accessibilityLabel=_lifeEnabled?@"自动居家已开启":@"自动居家已关闭";
    _lifeButton.backgroundColor=_lifeEnabled?[UIColor.systemTealColor colorWithAlphaComponent:.26]:UIColor.tertiarySystemFillColor;
    [_lampButton setTitle:_lightsOn?@"关灯":@"开灯" forState:UIControlStateNormal];
    [_roomButton setTitle:_furnished?@"收家具":@"摆家具" forState:UIControlStateNormal];
    BOOL draft=[self roomBusy],fits=!CGRectIsEmpty([self roomRectFor:_composerRect]);
    _sitButton.enabled=!draft&&fits;
    NSString *title=draft?@"输入中":!fits?@"空间不足":_home?@"去沙发":@"回家坐坐";
    [_sitButton setTitle:title forState:UIControlStateNormal];
    _sampleTick=-1;_sampleEpoch=CACurrentMediaTime();[self previewSeat:_sampleEpoch];
}
- (void)chooseRoomStyle:(UISegmentedControl *)sender {
    if(sender.selectedSegmentIndex<0||sender.selectedSegmentIndex>2)return;
    _style=(int)sender.selectedSegmentIndex;[self updateRoomPane];[self save];
}
- (void)previewActivity:(UISegmentedControl *)sender {
    if(sender.selectedSegmentIndex<0||sender.selectedSegmentIndex>2)return;
    _sampleMode=(int)sender.selectedSegmentIndex;_pickedActivity=YES;[self updateRoomPane];
}
- (void)toggleLife:(UIButton *)sender {
    _lifeEnabled=!_lifeEnabled;_pickedActivity=NO;_sampleStart=0.;_sofaAfter=0.;_manualUntil=0.;
    if(!_manualSeat)[self endSeat];
    [self updateRoomPane];[self save];
}
- (void)toggleLamp:(UIButton *)sender {_lightsOn=!_lightsOn;_sampleStart=0.;[self updateRoomPane];[self save];}
- (void)toggleFurniture:(UIButton *)sender {
    _furnished=!_furnished;if(!_furnished)[self hideRoom];
    [self updateRoomPane];[self save];
}
// "去沙发" must seat the pet in the pose the viewer is actually previewing.
// With auto-life running and no pinned activity the preview chapter lives in
// _sampleJob (chapter picked by previewSeat), so the stale pinned _sampleMode
// must not be used. Pinned mode stays in _sampleMode when a chip is selected.
- (int)sofaSeatMode {
    if(_lifeEnabled&&!_pickedActivity){
        int job=_sampleStart>0.?_sampleJob:_lifeJob;
        return job==LifeNap?2:job==LifeLibrary?1:0;
    }
    return _sampleMode;
}
- (void)sitNow:(UIButton *)sender {
    CGRect r=[self roomRectFor:_composerRect];
    if([self roomBusy]||CGRectIsEmpty(r)||_actor.hidden||_drag||_stunt.stage!=MPGrounded||_range<=0.){
        [self updateRoomPane];return;
    }
    // Resolve the seat mode before closePanel clears the preview pin state.
    int seatMode=[self sofaSeatMode];
    double now=CACurrentMediaTime();[self closePanel];[self finishMischief:YES now:now];
    [self endVisit:now completed:NO];[self finishRain];[self finishSpit];
    if(!_home){_home=YES;_homeX=_pet.pos;}
    _furnished=YES;_touch.end=0;_touch.chain=0;_typingUntil=0;_gap=0;
    _typed=now;_lastTime=now;mpChatActivity(&_chat,now);mpPlay(&_pet,MPIdle,_pet.interval);
    [self startSeat:seatMode room:r now:now manual:YES];[self save];[self pulse];
}
- (void)makeRoomPane {
    CGFloat w=_sheet.bounds.size.width,inner=w-24.,scale=fmin(1.25,inner/152.);
    CGFloat x=(w-152.*scale)/2.,y=3.+84.*scale+6.;
    _roomPane=[[UIView alloc]initWithFrame:CGRectMake(0,0,w,y+208.)];[_sheet addSubview:_roomPane];
    _diorama=mpFurnishing();_diorama.frame=CGRectMake(x,3,152*scale,84*scale);
    _diorama.clipsToBounds=YES;_diorama.layer.cornerRadius=12.;[_roomPane addSubview:_diorama];
    _kittenSample=mpFurnishing();_kittenSample.frame=CGRectMake(0,40.*scale,152.*scale,44.*scale);
    [_diorama addSubview:_kittenSample];
    _bondLabel=[[UILabel alloc]initWithFrame:CGRectMake(x+6.,3.,156.,18.)];
    _bondLabel.font=[UIFont systemFontOfSize:11. weight:UIFontWeightSemibold];_bondLabel.textColor=UIColor.whiteColor;
    _bondLabel.backgroundColor=[UIColor colorWithWhite:0. alpha:.34];_bondLabel.layer.cornerRadius=9.;_bondLabel.clipsToBounds=YES;
    _bondLabel.textAlignment=NSTextAlignmentCenter;_bondLabel.adjustsFontSizeToFitWidth=YES;_bondLabel.minimumScaleFactor=.75;
    _bondLabel.accessibilityIdentifier=@"MinisPip.Bond";[_roomPane addSubview:_bondLabel];
    CGFloat half=(inner-6.)*.5;
    _kittenButton=[self button:@"" rect:CGRectMake(12,y,half,36) action:@selector(toggleKitten:) in:_roomPane];
    _yarnButton=[self button:@"" rect:CGRectMake(18+half,y,half,36) action:@selector(tossYarn:) in:_roomPane];
    _yarnButton.backgroundColor=[mpOrange() colorWithAlphaComponent:.26];
    _kittenButton.accessibilityIdentifier=@"MinisPip.Guest";
    _yarnButton.accessibilityIdentifier=@"MinisPip.Yarn";y+=40.;
    _samplePet=mpFurnishing();_samplePet.frame=CGRectMake(46*scale,35*scale,40*scale,36*scale);[_diorama addSubview:_samplePet];
    _stylePicker=[[UISegmentedControl alloc]initWithItems:@[@"蜂蜜木",@"樱花粉",@"星夜蓝"]];
    _activityPicker=[[UISegmentedControl alloc]initWithItems:@[@"看电视",@"翻书",@"午睡"]];
    _stylePicker.accessibilityLabel=@"客厅配色";_activityPicker.accessibilityLabel=@"沙发活动预览";
    for(UISegmentedControl *s in @[_stylePicker,_activityPicker]){
        s.frame=CGRectMake(12,y,inner,31);[_roomPane addSubview:s];y+=36.;
    }
    [_stylePicker addTarget:self action:@selector(chooseRoomStyle:) forControlEvents:UIControlEventValueChanged];
    [_activityPicker addTarget:self action:@selector(previewActivity:) forControlEvents:UIControlEventValueChanged];
    _previewScreen=mpFurnishing();_previewScreen.hidden=YES;[_diorama addSubview:_previewScreen];
    CGFloat fourth=(inner-15.)/4.;
    _lifeButton=[self button:@"" rect:CGRectMake(12,y,fourth,36) action:@selector(toggleLife:) in:_roomPane];
    _lampButton=[self button:@"" rect:CGRectMake(17+fourth,y,fourth,36) action:@selector(toggleLamp:) in:_roomPane];
    _roomButton=[self button:@"" rect:CGRectMake(22+2*fourth,y,fourth,36) action:@selector(toggleFurniture:) in:_roomPane];
    _sitButton=[self button:@"" rect:CGRectMake(27+3*fourth,y,fourth,36) action:@selector(sitNow:) in:_roomPane];
    UIButton *post=[self button:@"小橘邮局" rect:CGRectMake(12,y+44.,inner,44.) action:@selector(openPostOffice:) in:_roomPane];
    post.accessibilityIdentifier=@"MinisPip.OpenPostOffice";
    post.accessibilityHint=@"翻阅六封信和收藏邮册";
    [post setImage:[UIImage systemImageNamed:@"envelope"] forState:UIControlStateNormal];
    post.tintColor=UIColor.labelColor;
    _sitButton.backgroundColor=mpOrange();[_sitButton setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    for(UIButton *b in @[_lifeButton,_roomButton,_lampButton,_sitButton]){b.titleLabel.adjustsFontSizeToFitWidth=YES;b.titleLabel.minimumScaleFactor=.72;}
}
