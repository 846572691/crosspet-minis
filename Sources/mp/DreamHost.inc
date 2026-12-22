// Reuse the projection view for the finale. No pre-render of an entire clip,
// and no catch-up loop if a display tick arrives late.
- (void)showFinale:(double)age reduced:(BOOL)still {
    if(age<3.||age>=6.||!_projection)return;
    int frame=still?10:MIN(35,(int)((age-3.)*12.));
    if(_filmFrame==frame)return;
    _filmFrame=frame;
    UIImage *pic=mpDreamStage(_filmPage,frame,_filmRainbow);
    if(pic)_projection.image=pic;
}
// The selected completed chart is the yarn charm. Browsing an unfinished page
// falls back to an earned design; before the first collection use tonight's sky.
- (int)charmPage {
    for(int k=0;k<MPAtlasCount;k++){
        int j=(_chartIndex+k)%MPAtlasCount;
        if(_chartBits[j]==mpChartFull(j))return j;
    }
    return _skyShow;
}
- (void)clearComet {
    [_comet removeFromSuperview];_comet=nil;_cometFrame=-1;_cometAt=0.;
}
- (void)cometAt:(double)now kick:(BOOL)kick {
    if(!_comet&&!kick)return;
    if(!_kittenView.superview||_panel||_projection||!_furniture||!_panorama.image||_actor.hidden){
        [self clearComet];return;
    }
    CGPoint ball=CGPointMake(_kittenState.ballX,_kittenState.ballY);
    if(kick){
        if(!_comet){
            _comet=mpFurnishing();_comet.accessibilityIdentifier=@"MinisPip.StarYarn";
            _comet.layer.zPosition=1.1;
            _comet.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        }
        _cometAt=now;_cometFrame=-1;_cometPage=[self charmPage];
        _cometRainbow=[self collectedCharts]==MPAtlasCount;
        _cometStill=UIAccessibilityIsReduceMotionEnabled();
        for(int j=0;j<6;j++)_cometTail[j]=ball;
    }
    double age=now-_cometAt;
    if(age<0.||age>=1.5){[self clearComet];return;}
    if(_comet.superview!=_furniture)[_furniture addSubview:_comet];
    if(!CGRectEqualToRect(_comet.frame,_furniture.bounds))_comet.frame=_furniture.bounds;
    int tick=_cometStill?0:(int)(age*12.);
    if(tick!=_cometFrame){
        for(int k=5;k>0;k--)_cometTail[k]=_cometTail[k-1];
        _cometTail[0]=ball;_cometFrame=tick;
        NSString *key=[NSString stringWithFormat:@"%d/%d/%d/%d,%d,%d,%d,%d,%d,%d,%d,%d,%d",_cometPage,tick,_cometRainbow,
                       (int)round(_cometTail[0].x),(int)round(_cometTail[0].y),
                       (int)round(_cometTail[1].x),(int)round(_cometTail[1].y),
                       (int)round(_cometTail[2].x),(int)round(_cometTail[2].y),
                       (int)round(_cometTail[3].x),(int)round(_cometTail[3].y),
                       (int)round(_cometTail[4].x),(int)round(_cometTail[4].y)];
        UIImage *cached=_cometFrames[key];
        if(!cached){
            cached=mpDreamToken(_cometPage,tick,_cometTail,_cometRainbow);
            if(cached){
                if(_cometFrames.count>=96)[_cometFrames removeAllObjects];
                _cometFrames[key]=cached;
            }
        }
        _comet.image=cached;
    }
    _comet.alpha=fmin(1.,(1.5-age)*3.);
}
