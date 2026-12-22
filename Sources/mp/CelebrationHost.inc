// Full celebration stays inside the existing furniture safe strip.
- (void)endCelebration {
    [_celebration removeFromSuperview];_celebration=nil;_celebrationAt=0.;_celebrationFrame=-1;
}
- (void)startCelebrationAt:(double)now {
    [self endFullEffect];
    if([self collectedCharts]!=MPAtlasCount||_panel||_atlas||_drag||_holding||_actor.fingerDown||_borrow||_mischiefActive||_actor.hidden||_stunt.stage!=MPGrounded)return;
    UIView *parent=_furniture.superview?:_actor.superview;
    CGRect safe=_furniture.superview?_furniture.bounds:[self roomRectFor:_composerRect];
    if(!parent||CGRectIsEmpty(safe))return;
    if(!_celebration){
        _celebration=mpFurnishing();_celebration.accessibilityIdentifier=@"MinisPip.Celebration";
        _celebration.layer.zPosition=1.05;
    }
    if(_celebration.superview!=parent)[parent addSubview:_celebration];
    _celebration.frame=safe;_celebrationAt=now;_celebrationFrame=-1;
    _celebrationStill=UIAccessibilityIsReduceMotionEnabled();
    [self celebrationAt:now];
}
- (void)celebrationAt:(double)now {
    if(!_celebration)return;
    if(_drag||_holding||_actor.fingerDown||_panel||_atlas||_borrow||_mischiefActive||!_celebration.superview){[self endCelebration];return;}
    double age=now-_celebrationAt;
    if(age<0.||age>=3.6){[self endCelebration];return;}
    int frame=_celebrationStill?0:MIN(23,(int)(age*12.));
    if(frame!=_celebrationFrame){_celebrationFrame=frame;_celebration.image=mpCelebrationFrame(frame,_celebrationStill);}
    CGRect safe=_furniture.superview?_furniture.bounds:[self roomRectFor:_composerRect];
    if(!CGRectEqualToRect(_celebration.frame,safe))_celebration.frame=safe;
    _celebration.alpha=mpClamp(MIN(age*8.,(3.6-age)*2.),0.,1.);
}
