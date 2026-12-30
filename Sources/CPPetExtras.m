// CPPetExtras.m — v1.21.0: 纯本地（NSUserDefaults）状态 / 记忆 / 昨日小记 / 打卡 / 委托 / 小游戏
#import "CPPetExtras.h"
#import "CPPetProgress.h"
#import "CPRules.h"

UIColor *CPThemeColorForChar(NSString * _Nullable charId) {
    static NSDictionary<NSString *, NSNumber *> *hexMap = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        hexMap = @{
            @"claude":   @(0xD97757),
            @"gpt":      @(0x10A37F),
            @"deepseek": @(0x3B6EF5),
            @"gemini":   @(0x7C6CF6),
            @"glm":      @(0x2563EB),
            @"qwen":     @(0x6D4AFF),
            @"kimi":     @(0x0EA5E9),
            @"grok":     @(0x64748B),
            @"doubao":   @(0x3B82F6),
            @"minimax":  @(0xEC4899),
        };
    });
    NSNumber *hex = charId.length ? hexMap[charId.lowercaseString] : nil;
    if (hex) {
        uint32_t v = hex.unsignedIntValue;
        return [UIColor colorWithRed:((v >> 16) & 0xFF) / 255.0
                               green:((v >> 8) & 0xFF) / 255.0
                                blue:(v & 0xFF) / 255.0
                               alpha:1.0];
    }
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return tc.userInterfaceStyle == UIUserInterfaceStyleDark
            ? [UIColor colorWithRed:0.329 green:0.565 blue:0.894 alpha:1.0]
            : [UIColor colorWithRed:0.212 green:0.525 blue:0.933 alpha:1.0];
    }];
}

static NSString *CPTodayKey(void) {
    static NSDateFormatter *df = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        df = [[NSDateFormatter alloc] init];
        df.dateFormat = @"yyyy-MM-dd";
        df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    });
    return [df stringFromDate:[NSDate date]];
}

static NSString *CPNowTimeKey(void) {
    static NSDateFormatter *tf = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        tf = [[NSDateFormatter alloc] init];
        tf.dateFormat = @"HH:mm";
        tf.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    });
    return [tf stringFromDate:[NSDate date]];
}

@implementation CPPetExtras

+ (instancetype)shared {
    static CPPetExtras *s = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [[CPPetExtras alloc] init]; });
    return s;
}

- (NSString *)statKey:(NSString *)cid field:(NSString *)field {
    NSString *c = cid.length ? cid : @"default";
    return [NSString stringWithFormat:@"crosspet.stat.%@.%@", c, field];
}

// 读取 + 按经过的小时数衰减/恢复
- (NSMutableDictionary *)loadAndDecayStats:(NSString *)cid {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *kH = [self statKey:cid field:@"hunger"];
    NSString *kM = [self statKey:cid field:@"mood"];
    NSString *kE = [self statKey:cid field:@"energy"];
    NSString *kT = [self statKey:cid field:@"ts"];

    double now = [[NSDate date] timeIntervalSince1970];
    double last = [ud doubleForKey:kT];
    double hours = (last > 0) ? MAX(0, (now - last) / 3600.0) : 0;

    NSInteger h = ([ud objectForKey:kH] != nil) ? [ud integerForKey:kH] : 82;
    NSInteger m = ([ud objectForKey:kM] != nil) ? [ud integerForKey:kM] : 88;
    NSInteger e = ([ud objectForKey:kE] != nil) ? [ud integerForKey:kE] : 90;

    if (hours >= 0.25) {
        h = MAX(0, MIN(100, (NSInteger)llround(h - hours * 4.0)));
        m = MAX(0, MIN(100, (NSInteger)llround(m - hours * 2.0)));
        e = MAX(0, MIN(100, (NSInteger)llround(e + hours * 3.0)));
        [ud setInteger:h forKey:kH];
        [ud setInteger:m forKey:kM];
        [ud setInteger:e forKey:kE];
        [ud setDouble:now forKey:kT];
    } else if (last <= 0) {
        [ud setDouble:now forKey:kT];
    }
    return [@{@"hunger": @(h), @"mood": @(m), @"energy": @(e)} mutableCopy];
}

- (void)saveStats:(NSDictionary *)st forCharacter:(NSString *)cid {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:[st[@"hunger"] integerValue] forKey:[self statKey:cid field:@"hunger"]];
    [ud setInteger:[st[@"mood"] integerValue] forKey:[self statKey:cid field:@"mood"]];
    [ud setInteger:[st[@"energy"] integerValue] forKey:[self statKey:cid field:@"energy"]];
    [ud setDouble:[[NSDate date] timeIntervalSince1970] forKey:[self statKey:cid field:@"ts"]];
}

- (NSInteger)hungerForCharacter:(NSString *)cid { return [[self loadAndDecayStats:cid][@"hunger"] integerValue]; }
- (NSInteger)moodForCharacter:(NSString *)cid   { return [[self loadAndDecayStats:cid][@"mood"] integerValue]; }
- (NSInteger)energyForCharacter:(NSString *)cid { return [[self loadAndDecayStats:cid][@"energy"] integerValue]; }

- (void)applyFeedForCharacter:(NSString *)cid {
    NSMutableDictionary *st = [self loadAndDecayStats:cid];
    st[@"hunger"] = @(MIN(100, [st[@"hunger"] integerValue] + 24));
    st[@"mood"]   = @(MIN(100, [st[@"mood"] integerValue] + 6));
    [self saveStats:st forCharacter:cid];
    [self recordQuestProgress:@"feed" delta:1 forCharacter:cid];
    [self recordEvent:@"喂了点吃的" forCharacter:cid];
    [self recordDiaryEvent:@"被投喂了一顿" forCharacter:cid];
}

- (void)applyPlayForCharacter:(NSString *)cid {
    NSMutableDictionary *st = [self loadAndDecayStats:cid];
    st[@"mood"]   = @(MIN(100, [st[@"mood"] integerValue] + 16));
    st[@"energy"] = @(MAX(0,   [st[@"energy"] integerValue] - 10));
    [self saveStats:st forCharacter:cid];
    [self recordQuestProgress:@"play" delta:1 forCharacter:cid];
    [self recordEvent:@"一起玩了一会儿" forCharacter:cid];
    [self recordDiaryEvent:@"陪你玩了动作/小游戏" forCharacter:cid];
}

- (void)applyPatForCharacter:(NSString *)cid {
    NSMutableDictionary *st = [self loadAndDecayStats:cid];
    st[@"mood"] = @(MIN(100, [st[@"mood"] integerValue] + 6));
    [self saveStats:st forCharacter:cid];
    [self recordQuestProgress:@"pat" delta:1 forCharacter:cid];
    [self recordEvent:@"被摸了头" forCharacter:cid];
}

- (void)applyRestForCharacter:(NSString *)cid {
    NSMutableDictionary *st = [self loadAndDecayStats:cid];
    st[@"energy"] = @(MIN(100, [st[@"energy"] integerValue] + 25));
    [self saveStats:st forCharacter:cid];
    [self recordEvent:@"去打了个盹" forCharacter:cid];
}

- (NSString *)statusSummaryForCharacter:(NSString *)cid {
    NSDictionary *st = [self loadAndDecayStats:cid];
    return [NSString stringWithFormat:@"饱食 %@ · 心情 %@ · 精力 %@", st[@"hunger"], st[@"mood"], st[@"energy"]];
}

#pragma mark - 短期共同记忆（借鉴 mochi-llm-pet，按角色独立）

- (NSString *)eventsKeyForCharacter:(NSString *)cid {
    NSString *c = cid.length ? cid : @"default";
    return [NSString stringWithFormat:@"crosspet.mem.%@.events", c];
}

- (void)recordEvent:(NSString *)event forCharacter:(NSString *)cid {
    if (event.length == 0) return;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *k = [self eventsKeyForCharacter:cid];
    NSMutableArray<NSString *> *arr = [[ud arrayForKey:k] mutableCopy] ?: [NSMutableArray array];
    NSString *entry = [NSString stringWithFormat:@"%@ %@", CPNowTimeKey(), event];
    [arr addObject:entry];
    if (arr.count > 10) [arr removeObjectsInRange:NSMakeRange(0, arr.count - 10)];
    [ud setObject:[arr copy] forKey:k];
}

- (NSArray<NSString *> *)recentEventsForCharacter:(NSString *)cid limit:(NSInteger)limit {
    NSArray *arr = [[NSUserDefaults standardUserDefaults] arrayForKey:[self eventsKeyForCharacter:cid]] ?: @[];
    if (limit <= 0 || arr.count <= (NSUInteger)limit) return arr;
    return [arr subarrayWithRange:NSMakeRange(arr.count - (NSUInteger)limit, (NSUInteger)limit)];
}

- (NSString *)recentEventsPromptForCharacter:(NSString *)cid {
    NSArray<NSString *> *evs = [self recentEventsForCharacter:cid limit:6];
    if (evs.count == 0) return @"暂无最近互动记录。";
    return [NSString stringWithFormat:@"最近共同经历：%@。", [evs componentsJoinedByString:@"；"]];
}

#pragma mark - 昨日小记（借鉴 vibe-ai-partner-entity，按角色独立）

- (NSString *)diaryDayKey:(NSString *)cid {
    return [NSString stringWithFormat:@"crosspet.diary.%@.day", cid.length ? cid : @"default"];
}
- (NSString *)diaryTodayKey:(NSString *)cid {
    return [NSString stringWithFormat:@"crosspet.diary.%@.today", cid.length ? cid : @"default"];
}
- (NSString *)diaryYdayKey:(NSString *)cid {
    return [NSString stringWithFormat:@"crosspet.diary.%@.yesterday", cid.length ? cid : @"default"];
}

- (void)rolloverDiaryForCharacter:(NSString *)cid {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *today = CPTodayKey();
    NSString *savedDay = [ud stringForKey:[self diaryDayKey:cid]];
    if (![savedDay isEqualToString:today]) {
        NSArray *oldToday = [ud arrayForKey:[self diaryTodayKey:cid]];
        if (oldToday.count > 0) {
            [ud setObject:oldToday forKey:[self diaryYdayKey:cid]];
        }
        [ud setObject:@[] forKey:[self diaryTodayKey:cid]];
        [ud setObject:today forKey:[self diaryDayKey:cid]];
    }
}

- (void)recordDiaryEvent:(NSString *)event forCharacter:(NSString *)cid {
    if (event.length == 0) return;
    [self rolloverDiaryForCharacter:cid];
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *k = [self diaryTodayKey:cid];
    NSMutableArray *arr = [[ud arrayForKey:k] mutableCopy] ?: [NSMutableArray array];
    NSString *entry = [NSString stringWithFormat:@"%@ %@", CPNowTimeKey(), event];
    [arr addObject:entry];
    if (arr.count > 8) [arr removeObjectsInRange:NSMakeRange(0, arr.count - 8)];
    [ud setObject:[arr copy] forKey:k];
}

- (NSString *)diarySummaryForCharacter:(NSString *)cid {
    [self rolloverDiaryForCharacter:cid];
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSArray<NSString *> *yday = [ud arrayForKey:[self diaryYdayKey:cid]] ?: @[];
    NSArray<NSString *> *today = [ud arrayForKey:[self diaryTodayKey:cid]] ?: @[];
    if (yday.count == 0 && today.count == 0) {
        return @"📓 小记还是空白的～多喂我、陪我玩、聊聊天，就会记下来啦。";
    }
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    if (yday.count > 0) {
        NSArray *slice = yday.count > 3 ? [yday subarrayWithRange:NSMakeRange(yday.count - 3, 3)] : yday;
        [lines addObject:[NSString stringWithFormat:@"昨日小记：%@", [slice componentsJoinedByString:@"，"]]];
    }
    if (today.count > 0) {
        NSArray *slice = today.count > 3 ? [today subarrayWithRange:NSMakeRange(today.count - 3, 3)] : today;
        [lines addObject:[NSString stringWithFormat:@"今日记事：%@", [slice componentsJoinedByString:@"，"]]];
    }
    return [lines componentsJoinedByString:@"\n"];
}

#pragma mark - 情绪打卡

static NSString * const kMoodLogKey = @"crosspet.mood.history";

- (BOOL)hasCheckedInMoodToday {
    NSArray *arr = [[NSUserDefaults standardUserDefaults] arrayForKey:kMoodLogKey];
    NSString *today = CPTodayKey();
    for (NSDictionary *d in arr) {
        if ([d[@"day"] isEqualToString:today]) return YES;
    }
    return NO;
}

- (NSString *)recordMoodCheckIn:(CPPetMoodLevel)level forCharacter:(NSString *)cid {
    NSArray *emojis = @[@"😄", @"🙂", @"😮‍💨", @"😖", @"😔"];
    NSArray *labels = @[@"开心", @"平静", @"有点累", @"烦躁", @"低落"];
    NSArray *replies = @[
        @"今天状态真棒！保持这份好心情，需要帮忙随时叫我～",
        @"平平静静也很舒服呀，今天一步一步来。",
        @"辛苦啦，先喝口水喘口气，剩下的活我陪你盯着。",
        @"呼——深呼吸三次，把烦躁丢出窗外，我先帮你挡着。",
        @"抱抱你，不用强迫自己立刻开心，我就在角落陪着你。"
    ];
    NSInteger idx = MAX(0, MIN(4, level));
    NSString *today = CPTodayKey();

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSMutableArray *hist = [[ud arrayForKey:kMoodLogKey] mutableCopy] ?: [NSMutableArray array];
    NSMutableArray *kept = [NSMutableArray array];
    for (NSDictionary *d in hist) {
        if (![d[@"day"] isEqualToString:today]) [kept addObject:d];
    }
    [kept addObject:@{@"day": today, @"emoji": emojis[idx], @"label": labels[idx], @"level": @(idx)}];
    if (kept.count > 14) [kept removeObjectsInRange:NSMakeRange(0, kept.count - 14)];
    [ud setObject:[kept copy] forKey:kMoodLogKey];

    // A mood log is not a physical head pat.
    [self recordEvent:[NSString stringWithFormat:@"情绪打卡：%@", labels[idx]] forCharacter:cid];
    [self recordDiaryEvent:[NSString stringWithFormat:@"今天心情「%@」", labels[idx]] forCharacter:cid];
    return replies[idx];
}



#pragma mark - 每日 3 个小委托

static NSString * const kQuestDayKey  = @"crosspet.quest.day";
static NSString * const kQuestDataKey = @"crosspet.quest.data";

- (NSMutableDictionary *)ensureQuestDict {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *today = CPTodayKey();
    if (![[ud stringForKey:kQuestDayKey] isEqualToString:today]) {
        [ud setObject:today forKey:kQuestDayKey];
        [ud setObject:@{} forKey:kQuestDataKey];
    }
    return [[ud dictionaryForKey:kQuestDataKey] mutableCopy] ?: [NSMutableDictionary dictionary];
}

- (NSArray<NSDictionary *> *)questSpecs {
    return @[
        @{@"id": @"feed",  @"title": @"投喂 1 次",   @"target": @1, @"rewardXP": @20},
        @{@"id": @"play",  @"title": @"陪我玩 2 次动作", @"target": @2, @"rewardXP": @25},
        @{@"id": @"pat",   @"title": @"摸摸头 3 次",       @"target": @3, @"rewardXP": @15},
    ];
}

// Keep the original shared daily checklist; pay the pet that finishes the task.
- (void)recordQuestProgress:(NSString *)actionKey delta:(NSInteger)delta forCharacter:(NSString *)cid {
    if (!cid.length || !actionKey.length || delta <= 0) return;
    @synchronized (self) {
        for (NSDictionary *spec in [self questSpecs]) {
            if (![spec[@"id"] isEqual:actionKey]) continue;
            NSMutableDictionary *d = [self ensureQuestDict];
            NSString *paidKey = [@"paid." stringByAppendingString:actionKey];
            CPQuestStep step = CPQuestAdvance([d[actionKey] integerValue], [spec[@"target"] integerValue],
                                              delta, [d[paidKey] boolValue]);
            if (!step.pay && step.count == [d[actionKey] integerValue]) return;
            d[actionKey] = @(step.count);
            if (step.pay) d[paidKey] = @YES;
            [NSUserDefaults.standardUserDefaults setObject:d forKey:kQuestDataKey];
            if (step.pay) {
                NSInteger reward = [spec[@"rewardXP"] integerValue];
                [[CPPetProgress shared] addXP:reward forCharacter:cid reason:@"quest"];
                [self recordDiaryEvent:[NSString stringWithFormat:@"%@ +%ld XP",spec[@"title"],(long)reward] forCharacter:cid];
            }
            return;
        }
    }
}

- (NSArray<NSDictionary *> *)dailyQuestsStatus {
    NSDictionary *d = [self ensureQuestDict];
    NSArray *specs = [self questSpecs];
    NSMutableArray *out = [NSMutableArray array];
    for (NSDictionary *s in specs) {
        NSInteger cur = MIN([s[@"target"] integerValue], [d[s[@"id"]] integerValue]);
        BOOL done = (cur >= [s[@"target"] integerValue]);
        [out addObject:@{
            @"id": s[@"id"],
            @"title": s[@"title"],
            @"cur": @(cur),
            @"target": s[@"target"],
            @"done": @(done),
            @"paid": @([d[[@"paid." stringByAppendingString:s[@"id"]]] boolValue]),
            @"rewardXP": s[@"rewardXP"],
        }];
    }
    return out;
}

- (NSString *)dailyQuestsSummaryText {
    NSMutableArray *lines = [NSMutableArray array];
    for (NSDictionary *q in [self dailyQuestsStatus]) {
        NSString *mark = [q[@"done"] boolValue] ? ([q[@"paid"] boolValue] ? @"已领" : @"再做一次领奖") : @"·";
        [lines addObject:[NSString stringWithFormat:@"%@ %@ (%@/%@) +%@XP",
                          mark, q[@"title"], q[@"cur"], q[@"target"], q[@"rewardXP"]]];
    }
    return [lines componentsJoinedByString:@"\n"];
}

#pragma mark - 零素材小游戏

- (NSString *)playRPS:(NSInteger)playerChoice {
    NSArray *names = @[@"石头", @"剪刀", @"布"];
    NSInteger p = MAX(0, MIN(2, playerChoice));
    NSInteger bot = arc4random_uniform(3);
    if (p == bot) {
        return [NSString stringWithFormat:@"我出%@！平局，再来一局？", names[bot]];
    } else if ((p == 0 && bot == 1) || (p == 1 && bot == 2) || (p == 2 && bot == 0)) {
        return [NSString stringWithFormat:@"我出%@…你赢啦！好耶给你点赞", names[bot]];
    }
    return [NSString stringWithFormat:@"嘿嘿我出%@，这局我赢～", names[bot]];
}

- (NSString *)rollDice {
    NSInteger n = 1 + arc4random_uniform(6);
    return [NSString stringWithFormat:@"🎲 骰子滚出了 %ld 点！", (long)n];
}

- (NSString *)flipCoin {
    BOOL heads = arc4random_uniform(2) == 0;
    return heads ? @"🪙 正面！就按你的直觉来～" : @"🪙 反面！再想想或者交给运气？";
}

@end
