// CPPetProgress.m — v1.21 多角色养成：独立等级/经验/形态/成就/4维性格属性/阶段解锁
#import "CPPetProgress.h"

@implementation CPPetProgress {
    NSUserDefaults *_ud;
}

+ (instancetype)shared {
    static CPPetProgress *p = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ p = [[CPPetProgress alloc] init]; });
    return p;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _ud = [NSUserDefaults standardUserDefaults];
    }
    return self;
}

#pragma mark - key 工具（按角色前缀）
- (NSString *)key:(NSString *)suffix forCharacter:(NSString *)cid {
    return [NSString stringWithFormat:@"crosspet.%@.%@", cid.length > 0 ? cid : @"unknown", suffix];
}
- (NSString *)str:(NSString *)suffix forCharacter:(NSString *)cid { return [_ud stringForKey:[self key:suffix forCharacter:cid]]; }
- (void)setStr:(NSString *)v suffix:(NSString *)s forCharacter:(NSString *)cid { [_ud setObject:v forKey:[self key:s forCharacter:cid]]; }
- (NSInteger)num:(NSString *)suffix forCharacter:(NSString *)cid { return [_ud integerForKey:[self key:suffix forCharacter:cid]]; }
- (void)setNum:(NSInteger)v suffix:(NSString *)s forCharacter:(NSString *)cid { [_ud setInteger:v forKey:[self key:s forCharacter:cid]]; }

#pragma mark - 日期工具
- (NSString *)dayKey:(NSDate *)date {
    static NSDateFormatter *fmt = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        fmt = [[NSDateFormatter alloc] init];
        fmt.dateFormat = @"yyyy-MM-dd";
        fmt.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    });
    return [fmt stringFromDate:date];
}
- (NSInteger)daysBetween:(NSString *)a and:(NSString *)b {
    static NSDateFormatter *fmt = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        fmt = [[NSDateFormatter alloc] init];
        fmt.dateFormat = @"yyyy-MM-dd";
        fmt.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    });
    NSDate *da = [fmt dateFromString:a];
    NSDate *db = [fmt dateFromString:b];
    if (!da || !db) return 0;
    return (NSInteger)round([db timeIntervalSinceDate:da] / 86400.0);
}

#pragma mark - 等级 / 经验
- (NSInteger)levelForCharacter:(NSString *)cid {
    NSInteger lv = [self num:@"level" forCharacter:cid];
    return lv < 1 ? 1 : lv;
}
- (NSInteger)xpForCharacter:(NSString *)cid { return [self num:@"xp" forCharacter:cid]; }
- (NSInteger)xpInLevelForCharacter:(NSString *)cid { return [self num:@"xpInLevel" forCharacter:cid]; }
- (NSInteger)xpForNextLevelForCharacter:(NSString *)cid { return 120 * [self levelForCharacter:cid]; }
- (double)levelProgressForCharacter:(NSString *)cid {
    NSInteger need = [self xpForNextLevelForCharacter:cid];
    return need > 0 ? (double)[self xpInLevelForCharacter:cid] / (double)need : 0.0;
}
- (NSString *)stageNameForCharacter:(NSString *)cid {
    NSInteger lv = [self levelForCharacter:cid];
    if (lv < 5) return @"幼崽";
    if (lv < 10) return @"伙伴";
    if (lv < 20) return @"侦察";
    if (lv < 35) return @"英雄";
    return @"传说";
}
- (UIColor *)stageColorForCharacter:(NSString *)cid {
    NSInteger lv = [self levelForCharacter:cid];
    if (lv < 5)  return [UIColor colorWithRed:0.62 green:0.78 blue:0.95 alpha:1];
    if (lv < 10) return [UIColor colorWithRed:0.36 green:0.75 blue:0.55 alpha:1];
    if (lv < 20) return [UIColor colorWithRed:0.35 green:0.55 blue:0.95 alpha:1];
    if (lv < 35) return [UIColor colorWithRed:0.72 green:0.45 blue:0.92 alpha:1];
    return [UIColor colorWithRed:0.98 green:0.72 blue:0.22 alpha:1];
}

#pragma mark - v1.21 4维性格属性 & 阶段解锁
- (NSArray<NSNumber *> *)baseTraitsForCharacter:(NSString *)cid {
    static NSDictionary<NSString *, NSArray<NSNumber *> *> *map = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // @[affinity亲密, vitality活力, snark毒舌, wisdom智慧]
        map = @{
            @"claude":   @[@20, @14, @12, @24],
            @"gpt":      @[@16, @16, @10, @24],
            @"deepseek": @[@15, @16, @18, @26],
            @"gemini":   @[@18, @24, @16, @20],
            @"glm":      @[@14, @14, @14, @25],
            @"qwen":     @[@22, @22, @10, @20],
            @"kimi":     @[@22, @14, @10, @23],
            @"grok":     @[@14, @20, @28, @18],
            @"doubao":   @[@24, @25, @12, @16],
            @"minimax":  @[@23, @19, @10, @20],
        };
    });
    NSArray<NSNumber *> *b = cid.length ? map[cid.lowercaseString] : nil;
    return b ?: @[@16, @16, @12, @18];
}

- (NSArray<NSNumber *> *)growthWeightsForCharacter:(NSString *)cid {
    static NSDictionary<NSString *, NSArray<NSNumber *> *> *map = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // 每次升级偏向（每 1 级基础 +1，偏向项额外 +1）
        map = @{
            @"claude":   @[@2, @1, @1, @2],
            @"gpt":      @[@1, @1, @1, @2],
            @"deepseek": @[@1, @1, @2, @2],
            @"gemini":   @[@1, @2, @1, @2],
            @"glm":      @[@1, @1, @1, @2],
            @"qwen":     @[@2, @2, @1, @1],
            @"kimi":     @[@2, @1, @1, @2],
            @"grok":     @[@1, @2, @3, @1],
            @"doubao":   @[@2, @2, @1, @1],
            @"minimax":  @[@2, @2, @1, @1],
        };
    });
    NSArray<NSNumber *> *w = cid.length ? map[cid.lowercaseString] : nil;
    return w ?: @[@1, @1, @1, @1];
}

- (NSDictionary<NSString *, NSNumber *> *)traitsForCharacter:(NSString *)cid {
    NSInteger lv = [self levelForCharacter:cid];
    NSInteger gained = MAX(0, lv - 1);
    NSArray<NSNumber *> *base = [self baseTraitsForCharacter:cid];
    NSArray<NSNumber *> *wt = [self growthWeightsForCharacter:cid];
    NSInteger a = MIN(100, base[0].integerValue + gained * wt[0].integerValue);
    NSInteger v = MIN(100, base[1].integerValue + gained * wt[1].integerValue);
    NSInteger s = MIN(100, base[2].integerValue + gained * wt[2].integerValue);
    NSInteger w = MIN(100, base[3].integerValue + gained * wt[3].integerValue);
    return @{@"affinity": @(a), @"vitality": @(v), @"snark": @(s), @"wisdom": @(w)};
}

- (NSString *)traitsSummaryForCharacter:(NSString *)cid {
    NSDictionary<NSString *, NSNumber *> *t = [self traitsForCharacter:cid];
    return [NSString stringWithFormat:@"亲密 %@ · 活力 %@ · 毒舌 %@ · 智慧 %@",
            t[@"affinity"], t[@"vitality"], t[@"snark"], t[@"wisdom"]];
}

- (NSInteger)requiredLevelForFeature:(NSString *)feature {
    if ([feature isEqualToString:@"roam"]) return 5;
    if ([feature isEqualToString:@"dice"]) return 5;
    if ([feature isEqualToString:@"dance"]) return 10;
    if ([feature isEqualToString:@"xp_boost"]) return 20;
    return 1;
}

- (BOOL)isFeatureUnlocked:(NSString *)feature forCharacter:(NSString *)cid {
    return [self levelForCharacter:cid] >= [self requiredLevelForFeature:feature];
}

- (NSString *)levelUpRewardTextForLevels:(NSArray<NSNumber *> *)newLevels character:(NSString *)cid {
    if (newLevels.count == 0) return @"";
    NSInteger newLv = newLevels.lastObject.integerValue;
    NSArray<NSNumber *> *wt = [self growthWeightsForCharacter:cid];
    NSInteger k = (NSInteger)newLevels.count;
    NSMutableArray<NSString *> *unlocks = [NSMutableArray array];
    for (NSNumber *lvNum in newLevels) {
        NSInteger lv = lvNum.integerValue;
        if (lv == 5)  [unlocks addObject:@"主题光环 · 自由漫步 · 投骰子"];
        if (lv == 10) [unlocks addObject:@"星点光环 · 一直跳舞"];
        if (lv == 20) [unlocks addObject:@"双层光晕 · 对话和投喂经验加成"];
        if (lv == 35) [unlocks addObject:@"金色传说环"];
    }
    NSMutableString *msg = [NSMutableString stringWithFormat:@"升级到 Lv.%ld %@！",
                            (long)newLv, [self stageNameForCharacter:cid]];
    if (unlocks.count > 0) {
        [msg appendFormat:@"\n解锁：%@", [unlocks componentsJoinedByString:@"、"]];
    }
    [msg appendFormat:@"\n亲密+%ld 活力+%ld 毒舌+%ld 智慧+%ld",
     (long)(k * wt[0].integerValue), (long)(k * wt[1].integerValue),
     (long)(k * wt[2].integerValue), (long)(k * wt[3].integerValue)];
    return msg;
}

- (NSString *)attitudePromptForCharacter:(NSString *)cid {
    NSInteger lv = [self levelForCharacter:cid];
    NSDictionary<NSString *, NSNumber *> *t = [self traitsForCharacter:cid];
    NSString *rel = nil;
    if (lv < 5) rel = @"你们刚认识不久（幼崽阶段），语气略微客气好奇，偶尔试探。";
    else if (lv < 10) rel = @"你们已经是熟络的伙伴，语气自然放松，会主动关心对方累不累。";
    else if (lv < 20) rel = @"你们默契十足（侦察阶段），会护短、会拿最近发生的小事打趣。";
    else if (lv < 35) rel = @"你们是并肩很久的铁搭档（英雄阶段），语气坦率放得开，该哄就哄该怼就怼。";
    else rel = @"你们已是传说级羁绊，说话像最懂彼此的老友，温柔与锋芒并存。";
    return [NSString stringWithFormat:@"关系与成长：%@ 当前性格数值：亲密 %@/100、活力 %@/100、毒舌 %@/100、智慧 %@/100。",
            rel, t[@"affinity"], t[@"vitality"], t[@"snark"], t[@"wisdom"]];
}

- (void)notifyInteraction:(NSString *)cid levels:(NSArray *)levels reward:(NSInteger)reward achievements:(NSArray *)fresh {
    [NSNotificationCenter.defaultCenter postNotificationName:@"CPInteractionXP" object:cid
        userInfo:@{@"levels":levels, @"reward":@(reward), @"achievements":fresh}];
}

- (NSArray<NSNumber *> *)addXP:(NSInteger)amount forCharacter:(NSString *)cid reason:(NSString *)reason {
    if (amount <= 0) return @[];
    NSInteger previous = [self xpForCharacter:cid];
    NSInteger inLevel = [self xpInLevelForCharacter:cid];
    NSInteger level = [self levelForCharacter:cid];
    // Reject corrupt carry and unbounded level arrays before changing defaults.
    if (amount > 600006000000LL || previous < 0 || previous > NSIntegerMax - amount ||
        level > NSIntegerMax / 120 - 1 || inLevel < 0 || inLevel >= 120 * level ||
        inLevel > NSIntegerMax - amount) return @[];
    [self setNum:previous + amount suffix:@"xp" forCharacter:cid];
    inLevel += amount;
    NSMutableArray<NSNumber *> *levels = [NSMutableArray array];
    NSInteger need = 120 * level;
    while (inLevel >= need && need > 0) {
        inLevel -= need;
        level += 1;
        [levels addObject:@(level)];
        need = 120 * level;
    }
    [self setNum:inLevel suffix:@"xpInLevel" forCharacter:cid];
    [self setNum:level suffix:@"level" forCharacter:cid];
    if ([reason isEqual:@"meal"] || [reason isEqual:@"quest"] ||
        [reason isEqual:@"focus"] || [reason isEqual:@"box"]) {
        NSArray *fresh = [self checkAchievementsForCharacter:cid];
        [self notifyInteraction:cid levels:levels reward:([reason isEqual:@"quest"] ? amount : 0) achievements:fresh];
    }
    return levels;
}
- (NSArray<NSNumber *> *)addSessionXPForCharacter:(NSString *)cid {
    NSInteger amt = [self isFeatureUnlocked:@"xp_boost" forCharacter:cid] ? 29 : 25;
    return [self addXP:amt forCharacter:cid reason:@"session"];
}
- (NSArray<NSNumber *> *)addMealXPForCharacter:(NSString *)cid {
    NSInteger amt = [self isFeatureUnlocked:@"xp_boost" forCharacter:cid] ? 12 : 10;
    return [self addXP:amt forCharacter:cid reason:@"meal"];
}

#pragma mark - 成就
- (NSArray<NSString *> *)unlockedAchievementsForCharacter:(NSString *)cid {
    return [_ud arrayForKey:[self key:@"achievements" forCharacter:cid]] ?: @[];
}
- (NSArray<NSString *> *)checkAchievementsForCharacter:(NSString *)cid {
    NSMutableArray<NSString *> *have = [[self unlockedAchievementsForCharacter:cid] mutableCopy];
    NSMutableArray<NSString *> *fresh = [NSMutableArray array];
    void (^unlock)(NSString *, NSString *) = ^(NSString *k, NSString *label) {
        if (![have containsObject:k]) { [have addObject:k]; [fresh addObject:label]; }
    };
    NSInteger meals = [self num:@"meals" forCharacter:cid];
    NSInteger sessions = [self num:@"sessions" forCharacter:cid];
    NSInteger level = [self levelForCharacter:cid];
    NSInteger streak = [self streakDaysForCharacter:cid];
    NSInteger water = [self waterStreakForCharacter:cid];
    if (meals >= 1) unlock(@"firstMeal", @"第一口饭");
    if (sessions >= 1) unlock(@"sessions1", @"第一次合作");
    if (sessions >= 100) unlock(@"sessions100", @"百次搭档");
    if (sessions >= 500) unlock(@"sessions500", @"五百次搭档");
    if (level >= 5) unlock(@"level5", @"进化·伙伴");
    if (level >= 10) unlock(@"level10", @"进化·侦察");
    if (level >= 20) unlock(@"level20", @"进化·英雄");
    if (level >= 35) unlock(@"level35", @"进化·传说");
    if (streak >= 7) unlock(@"streak7", @"连续 7 天");
    if (streak >= 14) unlock(@"streak14", @"连续 14 天");
    if (streak >= 30) unlock(@"streak30", @"连续 30 天");
    if (water >= 7) unlock(@"water7", @"喝水一周");
    NSDateComponents *c = [[NSCalendar currentCalendar] components:NSCalendarUnitHour fromDate:[NSDate date]];
    if (c.hour >= 23 || c.hour < 5) unlock(@"nightOwl", @"夜猫子");
    if (fresh.count > 0) [_ud setObject:have forKey:[self key:@"achievements" forCharacter:cid]];
    return fresh;
}
- (NSArray<NSDictionary *> *)achievementWallForCharacter:(NSString *)cid {
    NSArray *defs = @[
        @[@"firstMeal", @"第一口饭"], @[@"sessions1", @"第一次合作"], @[@"sessions100", @"百次搭档"],
        @[@"sessions500", @"五百次搭档"], @[@"level5", @"进化·伙伴"], @[@"level10", @"进化·侦察"],
        @[@"level20", @"进化·英雄"], @[@"level35", @"进化·传说"], @[@"streak7", @"连续 7 天"],
        @[@"streak14", @"连续 14 天"], @[@"streak30", @"连续 30 天"], @[@"water7", @"喝水一周"],
        @[@"nightOwl", @"夜猫子"]
    ];
    NSArray<NSString *> *have = [self unlockedAchievementsForCharacter:cid];
    NSMutableArray<NSDictionary *> *out = [NSMutableArray array];
    for (NSArray *d in defs) {
        [out addObject:@{@"key": d[0], @"title": d[1], @"unlocked": @([have containsObject:d[0]])}];
    }
    return [out copy];
}

- (void)recordMealForCharacter:(NSString *)cid {
    [self setNum:[self num:@"meals" forCharacter:cid] + 1 suffix:@"meals" forCharacter:cid];
    [self addMealXPForCharacter:cid];
}
- (NSArray<NSNumber *> *)recordSessionForCharacter:(NSString *)cid {
    [self setNum:[self num:@"sessions" forCharacter:cid] + 1 suffix:@"sessions" forCharacter:cid];
    return [self addSessionXPForCharacter:cid];
}

#pragma mark - 陪伴 / 连续天数
- (void)touchTodayForCharacter:(NSString *)cid {
    NSString *today = [self dayKey:[NSDate date]];
    NSString *last = [self str:@"lastActive" forCharacter:cid];
    if ([last isEqualToString:today]) return;
    if (last.length == 0) {
        [self setStr:today suffix:@"lastActive" forCharacter:cid];
        [self setNum:1 suffix:@"companionDays" forCharacter:cid];
        [self setNum:1 suffix:@"streak" forCharacter:cid];
        return;
    }
    NSInteger gap = [self daysBetween:last and:today];
    if (gap <= 0) { [self setStr:today suffix:@"lastActive" forCharacter:cid]; return; }
    [self setNum:[self num:@"companionDays" forCharacter:cid] + gap suffix:@"companionDays" forCharacter:cid];
    NSInteger streak = (gap == 1) ? [self num:@"streak" forCharacter:cid] + 1 : 1;
    [self setNum:streak suffix:@"streak" forCharacter:cid];
    [self setStr:today suffix:@"lastActive" forCharacter:cid];
}
- (NSInteger)companionDaysForCharacter:(NSString *)cid { [self touchTodayForCharacter:cid]; return [self num:@"companionDays" forCharacter:cid]; }
- (NSInteger)streakDaysForCharacter:(NSString *)cid { [self touchTodayForCharacter:cid]; return [self num:@"streak" forCharacter:cid]; }
- (void)recordWaterForCharacter:(NSString *)cid {
    NSString *today = [self dayKey:[NSDate date]];
    NSString *last = [self str:@"waterLast" forCharacter:cid];
    if ([last isEqualToString:today]) return;
    [self setStr:today suffix:@"waterLast" forCharacter:cid];
    NSMutableArray *arr = [[_ud arrayForKey:[self key:@"waterHistory" forCharacter:cid]] mutableCopy] ?: [NSMutableArray array];
    [arr addObject:today];
    if (arr.count > 60) arr = [[arr subarrayWithRange:NSMakeRange(arr.count - 60, 60)] mutableCopy];
    [_ud setObject:arr forKey:[self key:@"waterHistory" forCharacter:cid]];
    NSInteger streak = 0;
    NSCalendar *calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    NSDate *d = [NSDate date];
    for (NSInteger i = 0; i < 60; i++) {
        NSString *k = [self dayKey:d];
        if ([arr containsObject:k]) streak++;
        else break;
        d = [calendar dateByAddingUnit:NSCalendarUnitDay value:-1 toDate:d options:0];
    }
    [self setNum:streak suffix:@"waterStreak" forCharacter:cid];
    NSArray *fresh = [self checkAchievementsForCharacter:cid];
    if (fresh.count) [self notifyInteraction:cid levels:@[] reward:0 achievements:fresh];
}
- (NSInteger)waterStreakForCharacter:(NSString *)cid { return [self num:@"waterStreak" forCharacter:cid]; }

#pragma mark - 吃 token（每 5000 = 1 XP，余数滚动）
- (void)rolloverTokensForCharacter:(NSString *)cid {
    NSString *today = [self dayKey:[NSDate date]];
    NSString *saved = [self str:@"tokensDay" forCharacter:cid];
    if (![saved isEqualToString:today]) {
        [self setStr:today suffix:@"tokensDay" forCharacter:cid];
        [self setNum:0 suffix:@"tokensToday" forCharacter:cid];
    }
}
- (NSArray<NSNumber *> *)feedTokens:(NSInteger)tokens forCharacter:(NSString *)cid {
    if (tokens <= 0) return @[];
    [self rolloverTokensForCharacter:cid];
    [self setNum:[self num:@"totalTokens" forCharacter:cid] + tokens suffix:@"totalTokens" forCharacter:cid];
    [self setNum:[self num:@"tokensToday" forCharacter:cid] + tokens suffix:@"tokensToday" forCharacter:cid];
    NSInteger pool = [self num:@"tokenCarry" forCharacter:cid] + tokens;
    NSInteger gained = pool / 5000;
    [self setNum:pool % 5000 suffix:@"tokenCarry" forCharacter:cid];
    if (gained <= 0) return @[];
    return [self addXP:gained forCharacter:cid reason:@"tokens"];
}
- (NSInteger)totalTokensForCharacter:(NSString *)cid { return [self num:@"totalTokens" forCharacter:cid]; }
- (NSInteger)tokensTodayForCharacter:(NSString *)cid {
    [self rolloverTokensForCharacter:cid];
    return [self num:@"tokensToday" forCharacter:cid];
}

#pragma mark - 全局工具
- (NSArray<NSString *> *)fortunePool {
    return @[@"大吉 · 今天做什么都顺手", @"中吉 · 有一份小惊喜在等你",
             @"小吉 · 慢慢来，节奏正好", @"吉 · 适合开口说出心里话",
             @"半吉 · 先做完手头那件事", @"末吉 · 早点休息，明天更好",
             @"凶 · 少说话，多做事，稳住", @"大凶 · 记得喝水，别硬扛"];
}
- (NSString *)dailyFortune {
    NSString *today = [self dayKey:[NSDate date]];
    NSString *savedDay = [_ud stringForKey:@"crosspet.fortune.daykey"];
    NSString *saved = [_ud stringForKey:@"crosspet.fortune.day"];
    if ([savedDay isEqualToString:today] && saved.length > 0) return [self applyNickname:saved];
    NSArray *pool = [self fortunePool];
    NSUInteger seed = [[today stringByReplacingOccurrencesOfString:@"-" withString:@""] integerValue];
    NSString *f = pool[seed % pool.count];
    [_ud setObject:f forKey:@"crosspet.fortune.day"];
    [_ud setObject:today forKey:@"crosspet.fortune.daykey"];
    return [self applyNickname:f];
}
- (NSString *)nickname {
    NSString *n = [_ud stringForKey:@"crosspet.nickname"];
    return n.length > 0 ? n : @"你";
}
- (void)setNickname:(NSString *)nickname {
    if (nickname.length > 0) [_ud setObject:nickname forKey:@"crosspet.nickname"];
    else [_ud removeObjectForKey:@"crosspet.nickname"];
}
- (NSString *)applyNickname:(NSString *)text {
    if (text.length == 0) return text;
    return [text stringByReplacingOccurrencesOfString:@"USERTAG" withString:[self nickname]];
}

#pragma mark - 展示
- (NSString *)progressSummaryForCharacter:(NSString *)cid {
    return [NSString stringWithFormat:@"Lv.%ld %@ · 陪伴 %ld 天 · 连续 %ld 天\n经验 %ld/%ld · 成就 %ld 项\n%@\n吃掉 token %ld · 今日 %ld",
            (long)[self levelForCharacter:cid], [self stageNameForCharacter:cid],
            (long)[self companionDaysForCharacter:cid], (long)[self streakDaysForCharacter:cid],
            (long)[self xpInLevelForCharacter:cid], (long)[self xpForNextLevelForCharacter:cid],
            (long)[self unlockedAchievementsForCharacter:cid].count,
            [self traitsSummaryForCharacter:cid],
            (long)[self totalTokensForCharacter:cid], (long)[self tokensTodayForCharacter:cid]];
}
@end
