// The atlas has a separate local key. No editor access, identifiers, time
// stamps or traces are persisted; only six small bit masks and the page.
- (void)loadAtlas:(id)value {
    _chartIndex=0;memset(_chartBits,0,sizeof _chartBits);
    if(![value isKindOfClass:NSArray.class]||[value count]!=MPAtlasCount+1)return;
    for(int i=0;i<=MPAtlasCount;i++){
        id v=[value objectAtIndex:i];if(![v isKindOfClass:NSNumber.class])continue;
        long long n=[v longLongValue];if(n<0)continue;
        if(i==MPAtlasCount){if(n<MPAtlasCount)_chartIndex=(int)n;}
        else if(n<=mpChartFull(i))_chartBits[i]=(unsigned)n;
    }
}
- (NSArray *)atlasValues {
    NSMutableArray *a=[NSMutableArray array];
    for(int i=0;i<MPAtlasCount;i++)[a addObject:@(_chartBits[i])];
    [a addObject:@(_chartIndex)];return a;
}
- (void)saveAtlas {[NSUserDefaults.standardUserDefaults setObject:[self atlasValues] forKey:MPAtlasKey];}
- (int)collectedCharts {
    int n=0;for(int i=0;i<MPAtlasCount;i++)n+=_chartBits[i]==mpChartFull(i);return n;
}
- (void)endProjection {
    [_projection removeFromSuperview];_projection=nil;_projectAt=0.;_autoSky=NO;
}
- (void)projectAt:(double)now {
    if(!_projection)return;
    double age=now-_projectAt;
    if(age>=6.||_panel||_actor.hidden||_drag||_borrow||_stunt.stage!=MPGrounded||!_actor.superview){[self endProjection];return;}
    UIView *parent=_actor.superview;
    BOOL indoor=_furniture.superview&&_panorama.image&&_panorama.superview==_furniture.superview;
    // Never fall back to the message area on an automatic showing.
    if(_autoSky&&!indoor){[self endProjection];return;}
    if(indoor)parent=_furniture;
    CGFloat x,y,width;
    if(indoor){
        // On the safe furniture strip only, never on top of the editor or its controls.
        CGFloat w=parent.bounds.size.width,h=parent.bounds.size.height;
        width=MIN(w*.61,h*1.67);
        x=_actor.center.x<CGRectGetMidX(_composerRect)?w-width*.5:width*.5;
        y=h*.51;
    }else{
        CGRect stage=[self playZone:parent];
        if(CGRectIsEmpty(stage)){[_projection removeFromSuperview];return;}
        width=MIN(108.,MIN(stage.size.width,stage.size.height*1.7));
        x=mpClamp(_actor.center.x,CGRectGetMinX(stage)+width*.5,CGRectGetMaxX(stage)-width*.5);
        y=CGRectGetMaxY(stage)-width*.29;
    }
    if(width<32.){[_projection removeFromSuperview];return;}
    if(_projection.superview!=parent)[parent addSubview:_projection];
    BOOL reduced=UIAccessibilityIsReduceMotionEnabled();
    [self showFinale:age reduced:reduced];
    CGFloat f=reduced?1.:.75+.225*mpClamp(age/.38,0.,1.)+.022*sin(age*3.);
    CGFloat w=width*f,h=w*84./152.;
    _projection.frame=CGRectMake(x-w*.5,y-h*.5,w,h);
    _projection.alpha=mpClamp(MIN(age*4.,(6.-age)*2.),0.,1.);
}
- (void)launchChart:(UIButton *)sender {
    if(!_atlas||_retracing||_chartBits[_chartIndex]!=mpChartFull(_chartIndex)||_actor.hidden||_drag||_borrow||_stunt.stage!=MPGrounded)return;
    int i=_chartIndex;double now=CACurrentMediaTime();
    [self endProjection];[self closePanel];[self endToy];[self endSeat];[self hush];
    _typingUntil=0;_touch.end=0;_manualUntil=now+6.;_sofaAfter=_manualUntil;
    _typed=now;mpChatActivity(&_chat,now);_greetingDone=YES;
    mpPlay(&_pet,mpCharts[i].action,6.);
    _autoSkyDue=now+45.;
    [self endFullEffect];
    [self prepareProjection:i bits:mpChartFull(i) now:now];
    if([self collectedCharts]==MPAtlasCount)[self startCelebrationAt:now];
    [self projectAt:now];[self pulse];
}
- (void)prepareProjection:(int)i bits:(unsigned)bits now:(double)now {
    if(_comet)[self clearComet];
    _filmPage=i;_filmFrame=-1;_filmRainbow=[self collectedCharts]==MPAtlasCount;
    _projection=mpFurnishing();_projection.image=mpChartImage(i,bits,NO,_filmRainbow);
    _projection.accessibilityIdentifier=@"MinisPip.Projection";_projection.layer.zPosition=1.25;
    _projection.layer.cornerRadius=10.;_projection.clipsToBounds=YES;
    _projection.backgroundColor=[UIColor colorWithRed:.04 green:.045 blue:.17 alpha:.7];
    _projectAt=now;
}
- (void)atlasFrame:(double)now {
    if(!_atlas||!mpPaintDue(now,1./MPFPS,&_chartNext,NO))return;
    int page=_chartIndex;BOOL lit=!_retracing&&_chartBits[page]==mpChartFull(page);
    int a=lit?mpCharts[page].action:MPScope;
    double t=fmax(0.,now-_chartEpoch);
    int tick=(int)fmod(t*MPFPS,MPPeriod(a));
    BOOL still=UIAccessibilityIsReduceMotionEnabled();
    _skyPet.image=[self cachedPicture:a tick:still?0:tick dir:1 top:NULL];
    CGFloat w=_skyBoard.bounds.size.width,h=_skyBoard.bounds.size.height;
    double u=fmod(t,3.8)/1.8;
    _meteor.hidden=still||u>1.;
    if(!_meteor.hidden){
        _meteor.alpha=sin(u*M_PI);_meteor.center=CGPointMake(w*(1.-u),h*(.05+.39*u));
    }
}
- (void)refreshAtlas {
    if(!_atlas)return;
    int i=_chartIndex,n=[self collectedCharts];unsigned bits=_retracing?_skyBoard.lit:_chartBits[i];
    BOOL done=bits==mpChartFull(i);int stars=__builtin_popcount(bits);
    _skyBoard.page=i;_skyBoard.lit=bits;
    _skyBackdrop.image=mpChartImage(i,bits,YES,n==MPAtlasCount);
    _measure.text=[NSString stringWithFormat:@"星愿馆  %d / 6",n];
    _skyBoard.accessibilityLabel=mpChartName(i);
    _skyBoard.accessibilityValue=[NSString stringWithFormat:@"已点亮 %d 颗，共 %d 颗",stars,mpCharts[i].count];
    _skyBoard.accessibilityHint=done?@"已收藏，已用于毛线球，可放映":@"双击点亮下一颗星";
    _chartCaption.text=done?[NSString stringWithFormat:@"%@  ·  星尾已佩戴",mpWish(i)]:[NSString stringWithFormat:@"%@  ·  %d / %d    点按或划过星星",mpChartName(i),stars,mpCharts[i].count];
    [UIView performWithoutAnimation:^{[self->_projectButton setTitle:done?(n==MPAtlasCount?@"✦  彩虹放映  ✦":@"✦  让小橘放映"): @"点亮星图后放映" forState:UIControlStateNormal];
    self->_projectButton.enabled=done;[self->_projectButton layoutIfNeeded];}];
    _projectButton.alpha=done?1.:.78;
    _redrawButton.enabled=done||_retracing;
    _redrawButton.alpha=_redrawButton.enabled?1.:.5;
    [UIView performWithoutAnimation:^{
        [self->_redrawButton setTitle:self->_retracing?@"还原":@"重画" forState:UIControlStateNormal];
        [self->_redrawButton layoutIfNeeded];
    }];
    for(int j=0;j<MPAtlasCount;j++){
        UIButton *b=_chartButtons[j];BOOL found=_chartBits[j]==mpChartFull(j);
        b.backgroundColor=j==i?mpOrange():found?[UIColor colorWithRed:.10 green:.24 blue:.31 alpha:1.]:[UIColor colorWithRed:.16 green:.17 blue:.28 alpha:1.];
        b.tintColor=j==i?UIColor.blackColor:found?[UIColor colorWithRed:.51 green:.96 blue:.88 alpha:1.]:UIColor.whiteColor;
        [b setTitleColor:j==i?UIColor.blackColor:UIColor.labelColor forState:UIControlStateNormal];
        b.accessibilityLabel=[mpChartName(j) stringByAppendingString:found?@"，已收藏":@"，待点亮"];
        b.accessibilityTraits=UIAccessibilityTraitButton|(j==i?UIAccessibilityTraitSelected:0);
    }
    _chartNext=0.;[self atlasFrame:CACurrentMediaTime()];
}
- (void)redrawChart:(UIButton *)button {
    if(!_atlas||_chartBits[_chartIndex]!=mpChartFull(_chartIndex))return;
    _retracing=!_retracing;_skyBoard.lit=0;_skyBoard.insideBoard=NO;[self refreshAtlas];
}
- (void)lightChart:(MPStarBoard *)board {
    if(!_atlas||board!=_skyBoard||board.page!=_chartIndex)return;
    if(_retracing){
        if(board.lit==mpChartFull(_chartIndex)){_retracing=NO;[self pulse];}
        [self refreshAtlas];return;
    }
    unsigned old=_chartBits[_chartIndex];
    _chartBits[_chartIndex]|=board.lit&mpChartFull(_chartIndex);
    if(_chartBits[_chartIndex]==old)return;
    [self refreshAtlas];[self saveAtlas];
    if(_chartBits[_chartIndex]==mpChartFull(_chartIndex))[self pulse];
}
- (void)pickChart:(UIButton *)sender {
    if(!_atlas||sender.tag<0||sender.tag>=MPAtlasCount)return;
    _retracing=NO;_chartIndex=(int)sender.tag;_skyBoard.insideBoard=NO;
    [self refreshAtlas];[self saveAtlas];
}
- (void)discardAtlas {
    if(_skyBar){[_skyBar removeFromSuperview];_skyBar=nil;_measure.textColor=UIColor.labelColor;}
    [_atlas removeFromSuperview];_atlas=nil;_skyBoard=nil;_skyBackdrop=nil;_skyPet=nil;_meteor=nil;
    _retracing=NO;_redrawButton=nil;_chartCaption=nil;_projectButton=nil;_chartButtons=nil;
}
- (void)toggleAtlas:(UIButton *)sender {
    if(!_sheet)return;
    if(_atlas){
        [self discardAtlas];_sections.hidden=NO;_sheet.hidden=NO;
        _atlasButton.accessibilityLabel=@"星愿馆";
        [UIView performWithoutAnimation:^{[self->_atlasButton setTitle:@"✦ 星愿" forState:UIControlStateNormal];[self->_atlasButton layoutIfNeeded];}];[self refresh];return;
    }
    [self endProjection];UIView *base=_sheet.superview;CGFloat w=base.bounds.size.width,inner=w-24.;
    _sections.hidden=YES;_sheet.hidden=YES;
    _skyBar=[[UIView alloc]initWithFrame:base.bounds];
    _skyBar.backgroundColor=[UIColor colorWithRed:.07 green:.075 blue:.14 alpha:1.];
    _skyBar.userInteractionEnabled=NO;_skyBar.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    [base insertSubview:_skyBar atIndex:0];_measure.textColor=UIColor.whiteColor;
    _atlasButton.accessibilityLabel=@"返回动作菜单";
    [UIView performWithoutAnimation:^{[self->_atlasButton setTitle:@"返回" forState:UIControlStateNormal];[self->_atlasButton layoutIfNeeded];}];
    _atlas=[[UIScrollView alloc]initWithFrame:CGRectMake(0,44,w,base.bounds.size.height-44)];
    _atlas.accessibilityIdentifier=@"MinisPip.StarAtlas";_atlas.scrollsToTop=NO;
    _atlas.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    _atlas.autoresizingMask=UIViewAutoresizingFlexibleHeight;_atlas.delaysContentTouches=NO;
    [base addSubview:_atlas];
    CGFloat scale=inner/152.,h=round(84*scale);
    _skyBoard=[[MPStarBoard alloc]initWithFrame:CGRectMake(12,3,inner,h)];
    _skyBoard.isAccessibilityElement=YES;_skyBoard.accessibilityTraits=UIAccessibilityTraitButton;
    _skyBoard.accessibilityIdentifier=@"MinisPip.StarMap";
    _skyBoard.clipsToBounds=YES;_skyBoard.layer.cornerRadius=14.;
    __weak MPPipHost *weak=self;
    _skyBoard.changed=^(MPStarBoard *board){[weak lightChart:board];};
    [_atlas addSubview:_skyBoard];
    _skyBackdrop=mpFurnishing();_skyBackdrop.frame=_skyBoard.bounds;[_skyBoard addSubview:_skyBackdrop];
    _meteor=mpFurnishing();_meteor.frame=CGRectMake(0,0,152*scale,h);
    RoomCanvas comet={0};
    mpSkyLine(&comet,76,42,92,38,0xe5bdff,0);mpSkyLine(&comet,76,42,84,40,0xffeacb,0);
    mpNova(&comet,76,42,0xffd595,3);_meteor.image=mpRoomSlice(&comet,0);[_skyBoard addSubview:_meteor];
    _skyPet=mpFurnishing();_skyPet.frame=CGRectMake(1*scale,h-37*scale,40*scale,36*scale);[_skyBoard addSubview:_skyPet];
    _chartCaption=[[UILabel alloc]initWithFrame:CGRectMake(12,h+5,inner,33)];
    _chartCaption.textColor=UIColor.whiteColor;_chartCaption.textAlignment=NSTextAlignmentCenter;_chartCaption.font=[UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    _chartCaption.adjustsFontSizeToFitWidth=YES;_chartCaption.minimumScaleFactor=.75;[_atlas addSubview:_chartCaption];
    NSMutableArray *tabs=[NSMutableArray array];CGFloat cw=(inner-20.)/6.;
    NSArray *icons=@[@"heart.fill",@"pawprint.fill",@"paperplane.fill",@"drop.fill",@"star.fill",@"house.fill"];
    for(int j=0;j<MPAtlasCount;j++){
        UIButton *b=[self button:@"" rect:CGRectMake(12+j*(cw+4.),h+39,cw,40) action:@selector(pickChart:) in:_atlas];
        b.tag=j;UIImage *icon=[UIImage systemImageNamed:icons[j]];
        if(icon)[b setImage:icon forState:UIControlStateNormal];
        else [b setTitle:[NSString stringWithFormat:@"%d",j+1] forState:UIControlStateNormal];
        [tabs addObject:b];
    }
    _chartButtons=[tabs copy];
    _redrawButton=[self button:@"重画" rect:CGRectMake(12,h+86,58,42) action:@selector(redrawChart:) in:_atlas];
    _redrawButton.backgroundColor=[UIColor colorWithRed:.19 green:.18 blue:.39 alpha:1.];
    [_redrawButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    _projectButton=[self button:@"" rect:CGRectMake(76,h+86,inner-64.,42) action:@selector(launchChart:) in:_atlas];
    _projectButton.accessibilityIdentifier=@"MinisPip.Project";
    [_projectButton setTitleColor:UIColor.blackColor forState:UIControlStateDisabled];
    _projectButton.backgroundColor=mpOrange();[_projectButton setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    _atlas.contentSize=CGSizeMake(w,h+138);_chartEpoch=CACurrentMediaTime();[self refreshAtlas];
}
