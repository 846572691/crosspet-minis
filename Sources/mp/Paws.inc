// Window coordinates, sampled from the drawn actor, never the editor.
- (void)clearPaws {
    for(int i=0;i<6;i++)[_paws[i] removeFromSuperlayer];
    _pawLive=NO;_pawNext=0;
}
- (void)paintPaws:(double)now {
    if(!_drag&&!_pawLive)return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    CGPoint p=_actor.center;
    double dx=p.x-_pawOrigin.x,dy=p.y-_pawOrigin.y,len=hypot(dx,dy);
    if(_drag&&len>=18.&&_actor.layer.superlayer){
        int i=_pawNext;_pawNext=(i+1)%6;
        CAShapeLayer *paw=_paws[i];
        if(!paw){
            paw=_paws[i]=[CAShapeLayer layer];
            paw.bounds=CGRectMake(0,0,12,12);
            UIBezierPath *path=[UIBezierPath bezierPathWithRoundedRect:CGRectMake(2,6,8,5) cornerRadius:2];
            for(int j=0;j<3;j++)[path appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(.5+4*j,j==1?0:2,3,3)]];
            paw.path=path.CGPath;paw.fillColor=(i%2?UIColor.systemOrangeColor:mpOrange()).CGColor;
            paw.strokeColor=UIColor.whiteColor.CGColor;paw.lineWidth=.7;
        }
        double side=(i%2?4.:-4.)/len;
        paw.position=CGPointMake(_pawOrigin.x-dy*side,_pawOrigin.y+dx*side);
        paw.affineTransform=CGAffineTransformMakeRotation(atan2(dy,dx)+M_PI_2);
        [_actor.layer.superlayer insertSublayer:paw below:_actor.layer];
        _pawBorn[i]=now;_pawOrigin=p;
    }
    _pawLive=NO;
    for(int i=0;i<6;i++)if(_paws[i].superlayer){
        double age=now-_pawBorn[i];
        if(age>=.42||_paws[i].superlayer!=_actor.layer.superlayer)[_paws[i] removeFromSuperlayer];
        else {_paws[i].opacity=.84*(1.-age/.42);_pawLive=YES;}
    }
    [CATransaction commit];
}
