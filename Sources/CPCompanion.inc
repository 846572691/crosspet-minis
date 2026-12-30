// Included in CPPetController. All transitions run on the main queue.
- (void)resetModes {
    _roamMode = _danceMode = _sleepMode = NO;
    [_animContainer.layer removeAnimationForKey:@"cp.danceMode"];
    [self cancelRoamIfNeeded];
}
- (void)startFocus:(NSInteger)minutes {
    if (minutes < 1 || minutes > 180 || _focusEnd) return;
    [self resetModes];
    _focusEnd = [NSDate dateWithTimeIntervalSinceNow:minutes*60];
    NSString *cid=[self charIdForInfo:self.currentModel];
    [NSUserDefaults.standardUserDefaults setObject:@{@"end":_focusEnd,@"minutes":@(minutes),@"cid":cid} forKey:@"crosspet.focus.active"];
    _tempPose=nil; [self enterState:CPPetStateIdle at:CFAbsoluteTimeGetCurrent()];
    [self showBubble:[NSString stringWithFormat:@"专注 %ld 分钟，安静陪你。",(long)minutes] duration:2.5];
}
- (void)checkFocus {
    if (!_focusEnd || !CPFocusDue(_focusEnd.timeIntervalSinceNow,!_window.hidden,UIApplication.sharedApplication.applicationState==UIApplicationStateActive,_menuPresented)) return;
    NSDictionary *timer=[NSUserDefaults.standardUserDefaults dictionaryForKey:@"crosspet.focus.active"];
    _focusEnd=nil;
    [NSUserDefaults.standardUserDefaults removeObjectForKey:@"crosspet.focus.active"];
    NSString *cid=timer[@"cid"];
    if (![cid isKindOfClass:NSString.class] || !cid.length) return;
    NSInteger xp=CPFocusXP([timer[@"minutes"] integerValue]); if (!xp) return;
    [[CPPetProgress shared] addXP:xp forCharacter:cid reason:@"focus"];
    [[CPPetExtras shared] recordDiaryEvent:[NSString stringWithFormat:@"专注 %@ 分钟",timer[@"minutes"]] forCharacter:cid];
    [self showBubble:[NSString stringWithFormat:@"专注完成 +%ld XP，休息一下吧。",(long)xp] duration:4];
    _lastInteraction=CFAbsoluteTimeGetCurrent();
}
- (void)focusDialog:(BOOL)stop {
    UIViewController *root=_window.rootViewController;
    if (!root || root.presentedViewController) return;
    UIWindow *old=_window.windowScene.keyWindow;
    _window.modalActive=_menuPresented=YES; [_window makeKeyWindow];
    UIAlertController *a=[UIAlertController alertControllerWithTitle:stop?@"结束本次专注？":@"专注时长" message:stop?@"提前结束不发放经验。":@"输入 1–180 的整数分钟。" preferredStyle:UIAlertControllerStyleAlert];
    if (!stop) [a addTextFieldWithConfigurationHandler:^(UITextField *t){t.keyboardType=UIKeyboardTypeNumberPad;t.text=@"30";}];
    UITextField *field=a.textFields.firstObject;
    void (^done)(void)=^{self->_menuPresented=self->_window.modalActive=NO;[old makeKeyWindow];};
    [a addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action){done();}]];
    [a addAction:[UIAlertAction actionWithTitle:stop?@"结束":@"开始" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){
        done();
        if (stop) {
            if (self->_focusEnd.timeIntervalSinceNow<=0) { [self checkFocus]; return; }
            self->_focusEnd=nil; [NSUserDefaults.standardUserDefaults removeObjectForKey:@"crosspet.focus.active"];
            [self showBubble:@"本次专注已结束" duration:2]; return;
        }
        NSString *s=field.text;
        if (!s.length || s.length>3 || s.integerValue<1 || s.integerValue>180 || [s rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789"].invertedSet].location!=NSNotFound) {
            [self showBubble:@"请输入 1–180 的整数分钟" duration:3];return;
        }
        [self startFocus:s.integerValue];
    }]];
    [root presentViewController:a animated:YES completion:nil];
}
- (void)archiveAction:(BOOL)importing {
    if (_menuPresented || _window.rootViewController.presentedViewController) return;
    if (importing && _focusEnd) { [self showBubble:@"请结束专注再导入存档" duration:3]; return; }
    _window.modalActive=_menuPresented=YES;
    CPArchivePresent(_window,importing,^(NSString *message,BOOL restored){
        self->_window.modalActive=self->_menuPresented=NO;
        if (restored) {
            [self resetModes]; [self clearPromptContext]; [self restoreAvoidance:NO];
            self->_sessionGeneration++; self->_dockEdge=nil; self->_dockPeeked=NO; [self->_dockTimer invalidate];
            self->_manualChar=[NSUserDefaults.standardUserDefaults stringForKey:kManualCharKey];
            [self applyScale]; [self loadPosition]; [self applyPassthroughState];
            [self applyModel:self.currentModel announce:NO];
        }
        if (message.length) [self showBubble:message duration:4];
    });
}
- (void)quotaWarning:(NSNotification *)note {
    if (![note.object isKindOfClass:NSString.class]) return;
    if (!_quotaAlerts) _quotaAlerts=[NSMutableArray array];
    if (_quotaAlerts.count<12) [_quotaAlerts addObject:[note.object copy]];
}
- (void)workPhase:(NSNotification *)n {
    NSString *sid=n.userInfo[@"sessionId"];
    if (sid.length && ![sid isEqual:self.currentModel.sessionId]) return;
    if (![n.object isKindOfClass:NSString.class] || [(NSString *)n.object length] == 0) {
        _phasePose = nil; _busyUntil = 0; return;
    }
    NSString *pose=@{@"thinking":@"thinking",@"writing":@"writing",@"running":@"running",@"searching":@"searching",@"asking":@"surprised",@"error":@"sulk"}[n.object];
    if (!pose || _sleepMode || _menuPresented || _focusEnd) return;
    BOOL error=[n.object isEqual:@"error"], ask=[n.object isEqual:@"asking"];
    _phasePose=(error||ask)?nil:pose;
    _busyUntil=error?0:CFAbsoluteTimeGetCurrent()+600;
    if (error||ask) [self setTempPose:pose duration:3 bubble:ask?@"有一项操作等你确认。":@"这次请求没完成。"];
    else if (!_tempPose && ![_currentPose isEqual:pose]) [self setPose:pose];
}
