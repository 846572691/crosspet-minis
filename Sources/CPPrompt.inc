- (void)clearPromptContext {
    [_promptDebounceTimer invalidate]; _promptDebounceTimer=nil;
    _promptCheckGen++; _promptOptGen++; _promptOptimizing=NO;
    _savedOriginalPrompt=_lastOptimizedPrompt=_lastCheckedPrompt=nil; _undoInput=nil;
}
- (void)trackInput:(UIView *)v {
    if (_activeInput!=v) { [self clearPromptContext]; _manualPlacement=NO; _activeInput=v; }
}
- (void)onInputDidBegin:(NSNotification *)n {
    UIView *v = n.object;
    if (![v isKindOfClass:[UITextView class]] && ![v isKindOfClass:[UITextField class]]) return;
    if (v.window == _window) return;
    [self trackInput:v];
}

- (void)onTextChanged:(NSNotification *)n {
    _typingUntil = CFAbsoluteTimeGetCurrent() + 2.2;
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    // v1.25: 打字节奏小弹跳（BongoCat 式键击反应）
    NSTimeInterval tnow = CFAbsoluteTimeGetCurrent();
    if (_animContainer != nil && tnow - _lastTypeBounce > 0.18) {
        _lastTypeBounce = tnow;
        CABasicAnimation *b = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        b.fromValue = @1.0;
        b.toValue = @1.04;
        b.duration = 0.08;
        b.autoreverses = YES;
        b.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        [_animContainer.layer addAnimation:b forKey:@"cp.typeBounce"];
    }
    UIView *v = n.object;
    if (([v isKindOfClass:[UITextView class]] || [v isKindOfClass:[UITextField class]]) && v.window != _window) {
        [self trackInput:v];
    }
    else return;
    // v1.23: 默认开启（可在菜单关掉）
    BOOL autoTipOn = YES;
    id atv = [[NSUserDefaults standardUserDefaults] objectForKey:@"crosspet.promptAutoTip"];
    if (atv != nil) autoTipOn = [atv boolValue];
    if (!autoTipOn || _promptOptimizing) return;
    [_promptDebounceTimer invalidate];
    _promptCheckGen += 1;
    NSInteger gen = _promptCheckGen;
    __weak typeof(self) weakSelf = self;
    _promptDebounceTimer = [NSTimer scheduledTimerWithTimeInterval:2.2 repeats:NO block:^(NSTimer *t) {
        [weakSelf checkPromptQualityWithGen:gen];
    }];
}

- (NSString *)cp_readTextFromInput:(UIView *)input {
    if ([input isKindOfClass:[UITextView class]]) return ((UITextView *)input).text ?: @"";
    if ([input isKindOfClass:[UITextField class]]) return ((UITextField *)input).text ?: @"";
    return @"";
}

- (void)cp_clearUndoIfIdle:(NSUndoManager *)m attempts:(NSInteger)n {
    if (m == nil || n <= 0) return;
    if (m.groupingLevel == 0) { [m removeAllActions]; return; }
    __weak typeof(self) ws = self;
    dispatch_async(dispatch_get_main_queue(), ^{ [ws cp_clearUndoIfIdle:m attempts:n - 1]; });
}

- (void)cp_writeText:(NSString *)text toInput:(UIView *)input {
    @try {
        if ([input isKindOfClass:[UITextView class]]) {
            UITextView *tv = (UITextView *)input;
            if (tv.markedTextRange != nil) [tv unmarkText];   // 结束 IME 组合，避免写回被覆盖
            tv.text = text;
            tv.selectedRange = NSMakeRange(tv.text.length, 0);
            if ([tv.delegate respondsToSelector:@selector(textViewDidChange:)]) {
                [tv.delegate textViewDidChange:tv];
            }
            [[NSNotificationCenter defaultCenter] postNotificationName:UITextViewTextDidChangeNotification object:tv];
            // 清掉旧文本留下的 undo 记录，否则按撤销会用越界 range 导致 NSRangeException（同 OpenMinis applyProgrammaticText）
            [self cp_clearUndoIfIdle:tv.undoManager attempts:8];
        } else if ([input isKindOfClass:[UITextField class]]) {
            UITextField *tf = (UITextField *)input;
            tf.text = text;
            [tf sendActionsForControlEvents:UIControlEventEditingChanged];
            [[NSNotificationCenter defaultCenter] postNotificationName:UITextFieldTextDidChangeNotification object:tf];
        }
    } @catch (id ex) {
        // ignore – 写回失败不影响用户原文本
    }
}

- (BOOL)isPetOverActiveInput {
    UIView *input = _activeInput;
    if (input == nil || input.window == nil || _window == nil || _petView == nil) return NO;
    CGRect inputInPetWin = [input convertRect:input.bounds toView:_window];
    CGRect hitZone = CGRectInset(inputInPetWin, -12.0, -12.0);
    return CGRectIntersectsRect(_petView.frame, hitZone);
}

- (void)checkPromptQualityWithGen:(NSInteger)gen {
    if (gen != _promptCheckGen || _promptOptimizing || _menuPresented) return;
    if ([[NSUserDefaults.standardUserDefaults objectForKey:@"crosspet.promptAutoTip"] isEqual:@NO]) return;
    __weak UIView *source=_activeInput;
    if (!source.window) return;
    NSString *text = [[self cp_readTextFromInput:_activeInput] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (text.length < 8 || [text isEqualToString:_lastCheckedPrompt]) return;
    _lastCheckedPrompt = [text copy];
    NSString *snapshot = [text copy];
    NSString *sys = @"你是提示词评审助手。只针对用户输入里的原稿，用一句不超过28字的中文指出最值得补充的一点（目标 / 背景 / 约束 / 输出格式）。不要提出和原稿无关的新话题，不要评价、不要寒暄、不要举例。若已经很清晰，只回复：清晰。不要引号，不要 markdown。";
    __weak typeof(self) weakSelf = self;
    [CPPetAI generateLineForModel:self.currentModel system:sys user:text completion:^(NSString *tip, NSString *err) {
        typeof(self) s = weakSelf;
        if (s == nil || gen != s->_promptCheckGen || tip.length == 0) return;
        if (source!=s->_activeInput || !source.window || [[NSUserDefaults.standardUserDefaults objectForKey:@"crosspet.promptAutoTip"] isEqual:@NO]) return;
        // 文字已经改了就丢弃过期建议
        NSString *nowText = [[s cp_readTextFromInput:s->_activeInput] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (![nowText isEqualToString:snapshot]) return;
        NSString *clean = [tip stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if ([clean isEqualToString:@"清晰"] || clean.length < 2) return;
        if (clean.length > 60) clean = [[clean substringToIndex:60] stringByAppendingString:@"…"];
        [s showBubble:[NSString stringWithFormat:@"小建议：%@", clean] duration:5.0 force:NO];
    }];
}

- (NSString *)cp_cleanOptimizerOutput:(NSString *)raw {
    NSString *t = [(raw ?: @"") stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    // 去掉 ``` 代码围栏
    if ([t hasPrefix:@"```"]) {
        NSRange nl = [t rangeOfString:@"\n"];
        if (nl.location != NSNotFound) t = [t substringFromIndex:nl.location + 1];
        t = [t stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if ([t hasSuffix:@"```"]) {
            t = [[t substringToIndex:t.length - 3] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        }
    }
    // 去掉「以下是优化后的提示词：」这类前言（只看第一行）
    static NSArray<NSString *> *prefixes = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        prefixes = @[@"以下是优化后的提示词", @"以下是优化后的", @"以下是优化过的提示词", @"以下是改写后的提示词",
                     @"这是优化后的提示词", @"优化后的提示词", @"优化后的prompt", @"优化后：", @"优化后:",
                     @"here is the optimized prompt", @"optimized prompt:", @"optimized prompt："];
    });
    NSString *firstTrim = t;
    NSString *rest = @"";
    NSRange nl = [t rangeOfString:@"\n"];
    if (nl.location != NSNotFound) {
        firstTrim = [t substringToIndex:nl.location];
        rest = [t substringFromIndex:nl.location + 1];
    }
    firstTrim = [firstTrim stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSCharacterSet *junk = [NSCharacterSet characterSetWithCharactersInString:@"：:。，, \t"];
    for (NSString *p in prefixes) {
        if (firstTrim.length < p.length) continue;
        NSRange r = [[firstTrim lowercaseString] rangeOfString:[p lowercaseString]];
        if (r.location != 0) continue;
        NSString *tail = [[firstTrim substringFromIndex:p.length] stringByTrimmingCharactersInSet:junk];
        NSString *restTrim = [rest stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (tail.length > 0 && restTrim.length > 0) t = [NSString stringWithFormat:@"%@\n%@", tail, restTrim];
        else if (tail.length > 0) t = tail;
        else t = restTrim;
        break;
    }
    // v1.26.1: 【待补充】最多保留 1 行，多余丢掉（防「优化完变成待补充清单」）
    NSMutableArray<NSString *> *keptLines = [NSMutableArray array];
    NSInteger phCount = 0;
    for (NSString *ln in [t componentsSeparatedByString:@"\n"]) {
        if ([ln rangeOfString:@"【待补充"].location != NSNotFound) {
            phCount += 1;
            if (phCount > 1) continue;
        }
        [keptLines addObject:ln];
    }
    return [[keptLines componentsJoinedByString:@"\n"] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

- (NSString *)cp_stripPlaceholderLines:(NSString *)text {
    NSMutableArray<NSString *> *kept = [NSMutableArray array];
    for (NSString *ln in [text componentsSeparatedByString:@"\n"]) {
        if ([ln rangeOfString:@"【待补充"].location != NSNotFound) continue;
        [kept addObject:ln];
    }
    return [[kept componentsJoinedByString:@"\n"] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

- (BOOL)handleDoubleTapPromptOptimizer {
    if (![self isPetOverActiveInput]) {
        if (_activeInput != nil) {
            [self showBubble:@"把我拖到输入框上再双击，就能帮你优化提示词～" duration:3.2 force:YES];
            return YES;
        }
        return NO;
    }
    if (_promptOptimizing) return YES;
    UIView *input = _activeInput;
    NSString *current = [self cp_readTextFromInput:input];
    if (_undoInput==input && _savedOriginalPrompt.length > 0 && _lastOptimizedPrompt.length > 0 && [current isEqualToString:_lastOptimizedPrompt]) {
        NSString *orig = _savedOriginalPrompt;
        _savedOriginalPrompt = nil;
        _lastOptimizedPrompt = nil;
        [self cp_writeText:orig toInput:input];
        [self showBubble:@"已还原成你写的原文啦" duration:3.2 force:YES];
        return YES;
    }
    NSString *trimmed = [current stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (trimmed.length < 2) {
        [self showBubble:@"输入框还是空的，先写点内容吧～" duration:2.8 force:YES];
        return YES;
    }
    _promptOptimizing = YES;
    _promptOptGen += 1;
    NSInteger ogen = _promptOptGen;
    _savedOriginalPrompt = [current copy];
    _undoInput=input; _lastOptimizedPrompt=nil;
    NSString *origSnapshot = [current copy];
    [self showBubble:@"正在帮你优化提示词…" duration:4.0 force:YES];
    NSString *sys = @"你是提示词优化器：把用户草稿改写成一份更清晰、可直接发送的提示词。\n"
        @"规则：\n"
        @"1. 只增不删：原稿里的目标、对象、数量、字段名、文件名、格式、约束、示例、先后顺序全部保留，不得删改、不得合并、不得用「等」概括。\n"
        @"2. 原稿里的步骤/清单按原顺序逐条编号保留，禁止合并、禁止减少步骤数。\n"
        @"3. 优化做法：把原稿没明说、但正常执行时本就该交代的东西，补成具体的一句话（例如：先定位原因再动手、给出修改后的完整文件、说明改了哪里），最多补 2–3 句，必须和原稿目标直接相关、具体可执行。\n"
        @"4. 严禁添加原稿没有涉及的内容：背景介绍、角色设定、客套话、示例答案、虚构数据/数字/库名/版本号/技术选型、注意事项、风险提示、免责声明、总结。\n"
        @"5. 禁止输出【待补充】清单：原稿虽然短但意思明确时，直接写成一句通顺的增强版就行；只有原稿完全没说做什么（例如只写了「帮我弄一下」）才写 1 个「【待补充：…】」，最多 1 个。\n"
        @"6. 语言、人称、口气跟随原稿（中文→中文，英文→英文）。\n"
        @"7. 长度贴着原稿走：原稿一句话，输出 1–3 句；通常不超过原稿的 2–3 倍，不要写成模板或长文。\n"
        @"8. 原稿是寒暄/闲聊/没有可执行任务时，原样输出，不要扩写。\n"
        @"9. 只输出最终提示词正文：不要「以下是优化后的提示词」之类的说明，不要 markdown 标题、代码块、引用；不得用省略号代替内容。";
    // v1.24: 输出上限按原文长度自适应（最低 1024，最高 4096），截断由 CPPetAI 自动加倍重试
    NSInteger optMaxTokens = (NSInteger)trimmed.length * 2 + 512;
    if (optMaxTokens < 1024) optMaxTokens = 1024;
    if (optMaxTokens > 4096) optMaxTokens = 4096;
    __weak typeof(self) weakSelf = self;
    [CPPetAI generateTextForModel:self.currentModel system:sys user:trimmed maxTokens:optMaxTokens completion:^(NSString *opt, NSString *err) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        if (ogen != s->_promptOptGen) return;   // 过期回调，丢弃
        s->_promptOptimizing = NO;
        if (!input.window || s->_activeInput!=input) { [s clearPromptContext]; return; }
        NSString *clean = [s cp_cleanOptimizerOutput:opt];
        if (clean.length == 0) {
            s->_savedOriginalPrompt = nil;
            NSString *why = err.length > 0 ? err : @"模型没有返回内容";
            if (why.length > 40) why = [[why substringToIndex:40] stringByAppendingString:@"…"];
            [s showBubble:[NSString stringWithFormat:@"优化失败：%@", why] duration:4.0 force:YES];
            return;
        }
        if (![[s cp_readTextFromInput:input] isEqualToString:origSnapshot]) {
            s->_savedOriginalPrompt = nil;
            [s showBubble:@"你刚改了内容，先保留你的版本" duration:3.0 force:YES];
            return;
        }
        // v1.26.1: 去掉【待补充】占位后和原稿一模一样 → 等于没优化，别写回
        NSString *origTrim = [origSnapshot stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if ([[s cp_stripPlaceholderLines:clean] isEqualToString:origTrim]) {
            s->_savedOriginalPrompt = nil;
            s->_promptOptimizing = NO;
            [s showBubble:@"这句已经够清晰啦，先不动～" duration:3.4 force:YES];
            return;
        }
        s->_lastOptimizedPrompt = [clean copy];
        s->_lastCheckedPrompt = [clean copy];
        [s cp_writeText:clean toInput:input];
        [s showBubble:@"已优化 ✨ 不满意再双击我变回原文" duration:4.5 force:YES];
    }];
    return YES;
}

