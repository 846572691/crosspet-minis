// Temporary placement never updates the user's saved origin. Manual drag wins.
- (void)moveForAvoidance:(CGRect)frame animated:(BOOL)animated {
    if (CGRectEqualToRect(frame,_petView.frame)) return;
    [UIView animateWithDuration:animated && !UIAccessibilityIsReduceMotionEnabled()?.22:0 delay:0
        options:UIViewAnimationOptionAllowUserInteraction|UIViewAnimationOptionBeginFromCurrentState animations:^{
        self->_petView.frame=frame; [self followBubbleToPet];
    } completion:nil];
}
- (void)restoreAvoidance:(BOOL)animated {
    if (!_avoiding) return;
    _avoiding=NO; _readingPeek=NO;
    CGRect f=_petView.frame; f.origin=_restOrigin;
    f.origin.y=MAX(0,MIN(f.origin.y,_window.bounds.size.height-f.size.height));
    [self moveForAvoidance:f animated:animated];
}
- (UIScrollView *)longReader:(UIView *)v depth:(int)depth budget:(int *)budget {
    if (!v || v.hidden || v.alpha<.05 || depth>32 || --*budget<0) return nil;
    if ([v isKindOfClass:UIScrollView.class] && ![v isKindOfClass:UITextView.class]) {
        UIScrollView *sv=(UIScrollView *)v;
        if (sv.bounds.size.height>_window.bounds.size.height*.4 && sv.contentSize.height>sv.bounds.size.height*1.35 && (sv.dragging||sv.decelerating)) return sv;
    }
    for (UIView *sub in v.subviews.reverseObjectEnumerator) {
        UIScrollView *s=[self longReader:sub depth:depth+1 budget:budget];
        if (s || *budget<=0) return s;
    }
    return nil;
}
- (void)avoidObstructions {
    if (_menuPresented || _draggingPet || _catchBall || !_petView || _window.hidden) return;
    if ([NSUserDefaults.standardUserDefaults boolForKey:@"crosspet.avoidDisabled"]) { [self restoreAvoidance:YES];return; }
    CFTimeInterval now=CACurrentMediaTime();
    if (_manualPlacement || now<_avoidPause) return;
    CGRect b=_window.bounds, f=_petView.frame;
    if (_avoiding) f.origin=_restOrigin;
    if (_keyboardVisible || (_activeInput.isFirstResponder && _typingUntil>CFAbsoluteTimeGetCurrent())) {
        _readUntil=0;
        CGFloat top=CGRectGetMaxY(b);
        if (_keyboardVisible && CGRectIntersectsRect(f,_keyboardRect)) top=CGRectGetMinY(_keyboardRect);
        if (_activeInput.window && _activeInput.isFirstResponder) {
            CGRect r=[_activeInput convertRect:_activeInput.bounds toView:_window];
            if (CGRectIntersectsRect(f,CGRectInset(r,-10,-12)) || (top<CGRectGetHeight(b) && CGRectGetMaxY(r)>top-64)) top=MIN(top,CGRectGetMinY(r));
        }
        if (top<CGRectGetHeight(b) && CGRectGetMaxY(f)>top-10) {
            [self cancelRoamIfNeeded];
            if (!_avoiding) _restOrigin=_petView.frame.origin;
            _avoiding=YES; _readingPeek=NO;
            CGFloat y=top-10-f.size.height;
            f.origin.y=CPAvoidY(top,f.size.height,_window.safeAreaInsets.top);
            if(y<0) f.origin.x=CGRectGetMidX(f)<CGRectGetMidX(b)?-.64*f.size.width:CGRectGetWidth(b)-.36*f.size.width;
            [self moveForAvoidance:f animated:YES];return;
        }
    } else if (!self.isDocked && !_roaming && !_focusEnd && !UIAccessibilityIsVoiceOverRunning()) {
        if (now>=_nextReadCheck) {
            _nextReadCheck=now+.45;
            UIWindow *key=_window.windowScene.keyWindow;
            if (key && key!=_window) {
                int budget=170;
                UIScrollView *s=[self longReader:key depth:0 budget:&budget];
                if (s && CGRectIntersectsRect([s convertRect:s.bounds toView:_window],f)) _readUntil=now+2;
            }
        }
        if (now<_readUntil) {
            if (!_avoiding) _restOrigin=f.origin;
            _avoiding=_readingPeek=YES;
            f.origin.x=CPReadingX(f.origin.x,f.size.width,b.size.width);
            [self moveForAvoidance:f animated:YES];return;
        }
    }
    [self restoreAvoidance:YES];
}
- (void)onKeyboardShow:(NSNotification *)n {
    if (_menuPresented || !_window) return;
    CGRect raw=[n.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    _keyboardRect=CGRectIntersection(_window.bounds,[_window convertRect:raw fromCoordinateSpace:_window.screen.coordinateSpace]);
    _keyboardVisible=!CGRectIsEmpty(_keyboardRect);
    _keyboardHeight=_keyboardVisible ? CGRectGetHeight(_keyboardRect) : 0;
    _lastInteraction=CFAbsoluteTimeGetCurrent();
    [self avoidObstructions];
}
- (void)onKeyboardHide:(NSNotification *)n {
    _keyboardHeight=0; _keyboardVisible=_manualPlacement=NO; _keyboardRect=CGRectZero;
    _lastInteraction=CFAbsoluteTimeGetCurrent(); _typingUntil=0;
    [self restoreAvoidance:YES];
}
