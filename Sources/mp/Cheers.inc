// Reuse the original tap clock and render loop; never delay a tap.
- (void)clearCheers {
    for(int i=0;i<_cheerCount;i++)[_cheers[i] removeFromSuperlayer];
    [_chirp removeFromSuperview];_cheerCount=0;
}
- (void)paintCheers:(double)now {
    if(!_cheerCount)return;
    double u=MAX(0.,(now-_cheerAt)/.58);
    if(u>=1.||_actor.hidden||_chirp.superview!=_actor.superview){[self clearCheers];return;}
    [CATransaction begin];[CATransaction setDisableActions:YES];
    double r=(16.+_cheerCount*2.5)*(1.-(1.-u)*(1.-u)) + 12.;
    for(int i=0;i<_cheerCount;i++){
        double a=(i/(double)(_cheerCount-1)-.5)*2.95;
        CAShapeLayer *s=_cheers[i];
        s.position=CGPointMake(_cheerFrom.x+sin(a)*r,_cheerFrom.y-cos(a)*r-12*u);
        s.affineTransform=CGAffineTransformMakeRotation((i%2?1.:-1.)*u*.75);
        s.opacity=1.-u*u;
    }
    CGRect b=_actor.superview.bounds;
    _chirp.center=CGPointMake(mpClamp(_cheerFrom.x,CGRectGetMinX(b)+44,CGRectGetMaxX(b)-44),MAX(CGRectGetMinY(b)+14,_cheerFrom.y-17.-17.*u));
    _chirp.alpha=MIN(1.,(1.-u)*4.);
    [CATransaction commit];
}
- (void)cheerAt:(double)now {
    if(_touch.chain<2||!_actor.superview)return;
    int count=_touch.chain==2?4:_touch.chain==3?6:_touch.chain==4?8:10;
    _cheerAt=now;_cheerFrom=CGPointMake(_actor.center.x,CGRectGetMinY(_actor.frame));
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for(int i=count;i<_cheerCount;i++)[_cheers[i] removeFromSuperlayer];
    _cheerCount=count;
    for(int i=0;i<count;i++){
        CAShapeLayer *s=_cheers[i];
        if(!s){
            s=_cheers[i]=[CAShapeLayer layer];s.bounds=CGRectMake(0,0,14,14);
            UIBezierPath *p=[UIBezierPath bezierPath];
            if(i%2){
                [p moveToPoint:CGPointMake(7,13)];
                [p addCurveToPoint:CGPointMake(7,4) controlPoint1:CGPointMake(-6,4) controlPoint2:CGPointMake(4,-1)];
                [p addCurveToPoint:CGPointMake(7,13) controlPoint1:CGPointMake(10,-1) controlPoint2:CGPointMake(20,4)];
                s.fillColor=UIColor.systemPinkColor.CGColor;
            }else{
                [p moveToPoint:CGPointMake(7,0)];
                for(int j=1;j<10;j++){
                    double a=j*M_PI/5.,r=j%2?3.2:7.;
                    [p addLineToPoint:CGPointMake(7+r*sin(a),7-r*cos(a))];
                }
                s.fillColor=UIColor.systemYellowColor.CGColor;
            }
            [p closePath];s.path=p.CGPath;s.strokeColor=UIColor.whiteColor.CGColor;s.lineWidth=.8;
        }
        if(s.superlayer!=_actor.layer.superlayer)[_actor.layer.superlayer insertSublayer:s above:_actor.layer];
    }
    if(!_chirp){
        _chirp=[[UILabel alloc]initWithFrame:CGRectMake(0,0,86,21)];
        _chirp.userInteractionEnabled=NO;_chirp.isAccessibilityElement=NO;_chirp.accessibilityElementsHidden=YES;
        _chirp.font=[UIFont boldSystemFontOfSize:13];_chirp.textAlignment=NSTextAlignmentCenter;
        _chirp.textColor=UIColor.whiteColor;_chirp.backgroundColor=[UIColor colorWithRed:.7 green:.23 blue:.18 alpha:.92];
        _chirp.layer.cornerRadius=10.;_chirp.clipsToBounds=YES;
    }
    _chirp.text=count==4?@"喵呜！":count==6?@"呼噜噜～":count==8?@"蹭蹭你 ♥":_touch.chain%2?@"最喜欢你！":@"再来喵！";
    if(_chirp.superview!=_actor.superview)[_actor.superview addSubview:_chirp];
    [self paintCheers:now];[CATransaction commit];
}
