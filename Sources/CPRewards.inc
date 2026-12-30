- (void)onLoopEnded:(NSNotification *)n {
    CPPetModelInfo *info=n.object;
    if (![info isKindOfClass:CPPetModelInfo.class]) return;
    BOOL active=[n.userInfo[@"active"] boolValue] && [info.sessionId isEqual:self.currentModel.sessionId];
    BOOL failed=[n.userInfo[@"failed"] boolValue];
    BOOL credit=[n.userInfo[@"credit"] boolValue] && !failed;
    if (active) { _busyUntil=0; _phasePose=nil; }
    CPPetProgress *prog=CPPetProgress.shared;
    NSString *cid=[self charIdForInfo:info];
    long long deltaTokens=MAX(0,[n.userInfo[@"tokens"] longLongValue]);
    if (credit) [prog touchTodayForCharacter:cid];
    NSArray *levelUps=credit ? [prog recordSessionForCharacter:cid] : @[];
    if (deltaTokens>0) levelUps=[levelUps arrayByAddingObjectsFromArray:[prog feedTokens:(NSInteger)deltaTokens forCharacter:cid]];
    NSArray *fresh=(credit || deltaTokens) ? [prog checkAchievementsForCharacter:cid] : @[];
    if (!active || ![cid isEqual:[self charIdForInfo:self.currentModel]] || _focusEnd) return;
    if (failed) { if (!_menuPresented && !_sleepMode) [self setTempPose:@"sulk" duration:2 bubble:@"这次请求没完成。"] ;return; }
    if (!credit && !levelUps.count && !fresh.count) return;
    NSUInteger generation=_sessionGeneration;

    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil || s->_sessionGeneration!=generation || s->_focusEnd || s->_state == CPPetStateSleeping || s->_window.hidden || s->_menuPresented) return;
        NSString *l = [s lineForPose:@"happy" extraKey:arc4random_uniform(2) ? @"work" : nil];
        l = [[CPPetProgress shared] applyNickname:l];

        // v1.10: 按角色升级 / 解锁成就 / 吃 token，延迟到庆祝气泡之后逐个播报

        NSMutableArray<NSString *> *notes = [NSMutableArray array];
        if (deltaTokens >= 1000) {
            [notes addObject:[NSString stringWithFormat:@"吃掉 %lld token ～", deltaTokens]];
        }
        if (levelUps.count > 0) {
            NSString *reward = [[CPPetProgress shared] levelUpRewardTextForLevels:levelUps character:cid];
            [notes addObject:reward];
            [[CPPetExtras shared] recordDiaryEvent:[NSString stringWithFormat:@"升到 Lv.%@", levelUps.lastObject] forCharacter:cid];
            [s refreshAuraForCurrentCharacter];
        }
        if (fresh.count > 3) {
            [notes addObject:[NSString stringWithFormat:@"解锁 %lu 项成就 🏆", (unsigned long)fresh.count]];
        } else {
            for (NSString *a in fresh) [notes addObject:[NSString stringWithFormat:@"成就解锁：%@", a]];
        }
        [s setTempPose:@"happy" duration:2.2 bubble:l];
        [s refreshLevelBadge];
        if (notes.count > 0) {
            [s playFireworks];
            __weak typeof(self) weakS = s;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                typeof(self) pet=weakS; if (pet && pet->_sessionGeneration==generation) [pet announceNotes:notes fromIndex:0];
            });
        }
    });
}

- (void)announceNotes:(NSArray<NSString *> *)notes fromIndex:(NSInteger)idx {
    if (_focusEnd) return; NSUInteger generation=_sessionGeneration;
    if (idx >= (NSInteger)notes.count || _window.hidden || _menuPresented) {
        _lastInteraction = CFAbsoluteTimeGetCurrent();
        return;
    }
    [self showBubble:notes[idx] duration:2.4];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.7 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) pet=weakSelf; if(pet && generation==pet->_sessionGeneration) [pet announceNotes:notes fromIndex:idx+1];
    });
}

