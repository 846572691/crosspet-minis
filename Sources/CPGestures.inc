#pragma mark - Gestures

- (void)onPetTap:(UITapGestureRecognizer *)g {
    [self cancelCatch];
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    if (_readingPeek) { _avoidPause=CACurrentMediaTime()+3; _readUntil=0; [self restoreAvoidance:YES]; return; }
    if (_dockPeeked) { [self peekOut]; return; }      // 贴着边探头时：点一下探出来
    if (_state == CPPetStateSleeping) { _sleepMode = NO; [self wakeUp]; return; }
    // v1.14: 分部位点击——头 / 身体 / 脚三个区域反应不同（LingChat TouchAreas 思路）
    CGPoint loc = [g locationInView:_petView];
    CGFloat relY = loc.y / MAX(1.0, _petView.bounds.size.height);
    _tapRegion = (relY < 0.50) ? 0 : ((relY > 0.80) ? 2 : 1);
    // v1.20: 1 秒内连戳 >= 5 次 → 晕乎乎彩蛋
    NSTimeInterval cnow = CACurrentMediaTime();
    _tapCombo = (cnow - _lastComboTs < 0.85) ? (_tapCombo + 1) : 1;
    _lastComboTs = cnow;
    if (_tapCombo >= 5) {
        _tapCombo = 0;
        [self triggerDizzyEgg];
        return;
    }
    _tapCount += 1;
    [_tapTimer invalidate];
    _tapTimer = nil;
    if (_tapCount >= 4) {           // single-finger quadruple tap → cycle size
        _tapCount = 0;
        _tapCombo = 0;
        [self cycleScale];
        return;
    }
    __weak typeof(self) weakSelf = self;
    _tapTimer = [NSTimer scheduledTimerWithTimeInterval:0.42 repeats:NO block:^(NSTimer *t) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        NSInteger n = s->_tapCount;
        s->_tapCount = 0;
        if (n == 1) {
            if (s->_tapRegion == 0) [s doPat];
            else if (s->_tapRegion == 2) [s doFootPoke];
            else [s doBodyPoke];
        } else if (n == 2) {
            if ([s handleDoubleTapPromptOptimizer]) return;
            [s setTempPose:@"surprised" duration:0.9 bubble:nil];
        }
    }];
}

- (void)onPetLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    [self showMenu];
}

- (void)onPetPan:(UIPanGestureRecognizer *)g {
    // Absolute (anchor based) tracking + 0.65 damping: no translation accumulation,
    // and the pet trails the finger like a small weight instead of zooming across the screen.
    UIView *host = _petView.superview;
    if (host == nil) return;
    CGPoint p = [g locationInView:host];
    if (g.state == UIGestureRecognizerStateBegan) {
        _draggingPet=YES; _avoiding=_readingPeek=NO; _readUntil=0;
        _manualPlacement=_keyboardVisible;
        [self cancelCatch];
        [self cancelRoamIfNeeded];
        if ([self isDocked]) {
            [self clearDockRestoringVisible];
            if (_dockTimer != nil) { [_dockTimer invalidate]; _dockTimer = nil; }
        }
        _dragAnchor = p;
        _dragOrigin = _petView.frame.origin;
        [self pauseBreathing];   // avoid fighting the tilt / squash transforms
        if (!_menuPresented && arc4random_uniform(100) < 35) {   // Mate-Engine style drag reaction line
            NSString *l = [CPCharacterCatalog randomExtraLineForKey:@"drag"];
            if (l.length > 0) [self showBubble:l duration:1.6];
        }
    }
    if (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) {
        const CGFloat kDamp = 0.65;
        CGRect b = [self screenBounds];
        CGRect f = _petView.frame;
        f.origin.x = _dragOrigin.x + (p.x - _dragAnchor.x) * kDamp;
        f.origin.y = _dragOrigin.y + (p.y - _dragAnchor.y) * kDamp;
        f.origin.x = MAX(0, MIN(f.origin.x, b.size.width - f.size.width));
        f.origin.y = MAX(0, MIN(f.origin.y, b.size.height - f.size.height));
        _petView.frame = f;
        CGPoint pv = [g velocityInView:host];
        CGFloat tilt = MAX(-0.22, MIN(0.22, pv.x / 1800.0));
        _animContainer.transform = CGAffineTransformMakeRotation(tilt * (_facingX < 0 ? -1.0 : 1.0));
        [self followBubbleToPet];
    }
    if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled) {
        _draggingPet=NO; _avoidPause=CACurrentMediaTime()+3;
        CGPoint v = [g velocityInView:host];
        [self savePosition];
        if (g.state == UIGestureRecognizerStateEnded && hypot(v.x, v.y) > 380) {
            [self glideWithVelocity:v];   // throw → short glide + squash on landing
        } else {
            [self settleDragTransform];
            [self evaluateDockAfterDrag];
        }
    }
    _lastInteraction = CFAbsoluteTimeGetCurrent();
}

- (void)followBubbleToPet {
    if (_bubble.superview == nil || _bubble.alpha <= 0.05) return;
    CGPoint c = _petView.center;
    _bubble.center = CGPointMake(c.x, c.y - _petView.bounds.size.height / 2 - _bubble.bounds.size.height / 2 - 2);
}

- (void)glideWithVelocity:(CGPoint)v {
    CGRect b = [self screenBounds];
    CGRect f = _petView.frame;
    CGPoint target = CGPointMake(f.origin.x + v.x * 0.085, f.origin.y + v.y * 0.085);
    target.x = MAX(0, MIN(target.x, b.size.width - f.size.width));
    target.y = MAX(0, MIN(target.y, b.size.height - f.size.height));
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.28 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        CGRect nf = s->_petView.frame;
        nf.origin = target;
        s->_petView.frame = nf;
        s->_animContainer.transform = CGAffineTransformIdentity;
    } completion:^(BOOL finished) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        [s savePosition];
        [s playLandSquash];
        [s evaluateDockAfterDrag];
    }];
}

- (void)settleDragTransform {
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.16 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        typeof(self) s = weakSelf;
        if (s != nil) s->_animContainer.transform = CGAffineTransformIdentity;
    } completion:^(BOOL finished) {
        typeof(self) s = weakSelf;
        if (s != nil) [s addBreathing];
    }];
}

- (void)playLandSquash {
    __weak typeof(self) weakSelf = self;
    [self pauseBreathing];
    [UIView animateKeyframesWithDuration:0.34 delay:0 options:0 animations:^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        [UIView addKeyframeWithRelativeStartTime:0.0 relativeDuration:0.35 animations:^{
            s->_animContainer.transform = CGAffineTransformMakeScale(0.94, 0.94);
        }];
        [UIView addKeyframeWithRelativeStartTime:0.35 relativeDuration:0.35 animations:^{
            s->_animContainer.transform = CGAffineTransformMakeScale(1.04, 1.04);
        }];
        [UIView addKeyframeWithRelativeStartTime:0.70 relativeDuration:0.30 animations:^{
            s->_animContainer.transform = CGAffineTransformIdentity;
        }];
    } completion:^(BOOL finished) {
        typeof(self) s = weakSelf;
        if (s != nil) [s addBreathing];
    }];
}

