- (void)startActivityMotion:(NSString *)name duration:(NSTimeInterval)dur {
    if (_animContainer == nil) return;
    [self pauseBreathing];
    [_animContainer.layer removeAnimationForKey:@"cp.activity"];
    [_animContainer.layer removeAnimationForKey:@"cp.activity2"];
    _animContainer.transform = CGAffineTransformIdentity;
    CALayer *layer = _animContainer.layer;

    if ([name isEqualToString:@"rope"]) {           // 跳绳：上下蹦 + 落地压扁
        NSInteger hops = 12;
        NSMutableArray *vals = [NSMutableArray array];
        for (NSInteger i = 0; i < hops; i++) { [vals addObject:@0.0]; [vals addObject:@(-20.0)]; [vals addObject:@(-26.0)]; [vals addObject:@(-20.0)]; }
        [vals addObject:@0.0];
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        a.values = vals;
        a.duration = dur;
        a.calculationMode = kCAAnimationLinear;
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"dance"] || [name isEqualToString:@"lion"]) {   // 摇摆
        NSString *key = [name isEqualToString:@"lion"] ? @"transform.rotation.z" : @"transform.rotation.z";
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:key];
        a.values = @[@(-0.12), @(0.12), @(-0.12), @(0.12), @(0.0)];
        a.duration = 0.7;
        a.repeatCount = (float)(dur / 0.7);
        a.autoreverses = NO;
        [layer addAnimation:a forKey:@"cp.activity"];
        if ([name isEqualToString:@"lion"]) {
            CAKeyframeAnimation *b = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
            b.values = @[@0.0, @(-12.0), @0.0, @(-12.0), @0.0];
            b.duration = 0.55;
            b.repeatCount = (float)(dur / 0.55);
            [layer addAnimation:b forKey:@"cp.activity2"];
        }
    } else if ([name isEqualToString:@"sing"]) {     // 唱歌：轻轻点头
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        a.values = @[@0.0, @(-6.0), @0.0, @(-6.0), @0.0];
        a.duration = 0.8;
        a.repeatCount = (float)(dur / 0.8);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"roll"]) {     // v1.22 打滚：左右大幅度晃动，不再倒立
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
        a.values = @[@0.0, @(-0.28), @(0.28), @(-0.22), @(0.22), @0.0];
        a.duration = 0.85;
        a.repeatCount = MAX(1.0f, floorf((float)(dur / 0.85)));
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"eat"] || [name isEqualToString:@"snack"]) {      // 干饭/点心：等比微弹不压扁
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
        a.values = @[@1.0, @0.96, @1.03, @0.96, @1.0];
        a.duration = 0.5;
        a.repeatCount = (float)(dur / 0.5);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"jump"]) {     // 蹦蹦跳
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        a.values = @[@0.0, @(-26.0), @(-30.0), @(-26.0), @0.0, @(4.0), @0.0];
        a.duration = 0.64;
        a.repeatCount = (float)(dur / 0.64);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"spin"]) {     // v1.22 转圈圈：绕 Y 轴翻面，不倒立
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.y"];
        a.values = @[@0.0, @(M_PI), @(2 * M_PI)];
        a.duration = 0.75;
        a.repeatCount = MAX(1.0f, floorf((float)(dur / 0.75)));
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"wave"]) {     // 挥挥手
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
        a.values = @[@0.0, @(7.0), @(-7.0), @(7.0), @(-7.0), @0.0];
        a.duration = 0.6;
        a.repeatCount = (float)(dur / 0.6);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"proud"]) {    // 骄傲
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        a.values = @[@0.0, @(-8.0), @0.0];
        a.duration = 0.9;
        a.repeatCount = (float)(dur / 0.9);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"puffed"] || [name isEqualToString:@"sulk"]) {   // 气鼓鼓/委屈
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
        a.values = @[@0.0, @0.06, @-0.06, @0.06, @-0.06, @0.0];
        a.duration = 0.5;
        a.repeatCount = (float)(dur / 0.5);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"dizzy"]) {    // 头晕：晃
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
        a.values = @[@-0.18, @0.18, @-0.18, @0.18, @0.0];
        a.duration = 0.55;
        a.repeatCount = (float)(dur / 0.55);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"stroll"]) {   // 散步：来回走一段
        UIView *host = _petView.superview;
        if (host != nil) {
            CGRect b = [self screenBounds];
            CGRect f = _petView.frame;
            CGFloat leftTarget = MAX(0, MIN(f.origin.x - 110, b.size.width - f.size.width));
            CGFloat rightTarget = MAX(0, MIN(f.origin.x + 110, b.size.width - f.size.width));
            CGFloat target = (f.origin.x > b.size.width / 2) ? leftTarget : rightTarget;
            __weak typeof(self) weakSelf = self;
            [UIView animateKeyframesWithDuration:dur delay:0 options:0 animations:^{
                typeof(self) s = weakSelf; if (s == nil) return;
                [UIView addKeyframeWithRelativeStartTime:0.0 relativeDuration:0.5 animations:^{
                    CGRect nf = s->_petView.frame; nf.origin.x = target; s->_petView.frame = nf;
                }];
                [UIView addKeyframeWithRelativeStartTime:0.5 relativeDuration:0.5 animations:^{
                    CGRect nf = s->_petView.frame; nf.origin.x = f.origin.x; s->_petView.frame = nf;
                }];
            } completion:nil];
        }
    }
}

- (void)stopActivityMotion {
    [_animContainer.layer removeAnimationForKey:@"cp.activity"];
    [_animContainer.layer removeAnimationForKey:@"cp.activity2"];
    _animContainer.transform = CGAffineTransformIdentity;
    [self savePosition];
    [self addBreathing];
}

