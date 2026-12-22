// CPPetProgress.m — v1.9 多角色养成（每个角色独立存档，全存 NSUserDefaults）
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
- (NSArray<NSNumber *> *)addXP:(NSInteger)amount forCharacter:(NSString *)cid reason:(NSString *)reason {
    if (amount <= 0) return @[];
    [self setNum:[self xpForCharacter:cid] + amount suffix:@"xp" forCharacter:cid];
    NSInteger inLevel = [self xpInLevelForCharacter:cid] + amount;
    NSInteger level = [self levelForCharacter:cid];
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
    return levels;
}
- (NSArray<NSNumber *> *)addSessionXPForCharacter:(NSString *)cid { return [self addXP:25 forCharacter:cid reason:@"session"]; }
- (NSArray<NSNumber *> *)addMealXPForCharacter:(NSString *)cid { return [self addXP:10 forCharacter:cid reason:@"meal"]; }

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
    NSDate *d = [NSDate date];
    for (NSInteger i = 0; i < 60; i++) {
        NSString *k = [self dayKey:d];
        if ([arr containsObject:k]) streak++;
        else if (i > 0) break;
        d = [d dateByAddingTimeInterval:-86400];
    }
    [self setNum:streak suffix:@"waterStreak" forCharacter:cid];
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
    return @[@"大吉 · 今天做什么都顺手", @"中吉 · 有一份小惊喜在等你", @"小吉 · 慢慢来，节奏正好",
             @"吉 · 适合开口说出心里话", @"半吉 · 先做完手头那件事", @"末吉 · 早点休息，明天更好",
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
- (NSString *)redrawFortune {
    NSArray *pool = [self fortunePool];
    return [self applyNickname:pool[arc4random_uniform((uint32_t)pool.count)]];
}
- (NSString *)magic8BallAnswer {
    NSArray *answers = @[@"当然可以～", @"看样子是是的", @"现在别问，再等等", @"办不到，换一个吧",
                         @"十有八九会成", @"我的直觉说：不行", @"问得含糊，答得也含糊", @"去试试就知道啦",
                         @"大概率会顺利", @"别急，时机还没到"];
    NSString *a = answers[arc4random_uniform((uint32_t)answers.count)];
    [_ud setObject:a forKey:@"crosspet.8ball.last"];
    return [self applyNickname:a];
}
- (NSString *)last8BallAnswer { return [_ud stringForKey:@"crosspet.8ball.last"]; }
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
    return [NSString stringWithFormat:@"Lv.%ld %@ · 陪伴 %ld 天 · 连续 %ld 天\n经验 %ld/%ld · 成就 %ld 项\n吃掉 token %ld · 今日 %ld",
            (long)[self levelForCharacter:cid], [self stageNameForCharacter:cid],
            (long)[self companionDaysForCharacter:cid], (long)[self streakDaysForCharacter:cid],
            (long)[self xpInLevelForCharacter:cid], (long)[self xpForNextLevelForCharacter:cid],
            (long)[self unlockedAchievementsForCharacter:cid].count,
            (long)[self totalTokensForCharacter:cid], (long)[self tokensTodayForCharacter:cid]];
}
@end
