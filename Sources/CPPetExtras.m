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

// Calendar arithmetic (not 24-hour jumps) also works across DST and year changes.
static NSString *CPDayKey(NSDate *now, NSInteger offset) {
    NSCalendar *cal = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    cal.timeZone = NSTimeZone.localTimeZone;
    NSDate *date = [cal dateByAddingUnit:NSCalendarUnitDay value:offset toDate:now options:0];
    NSDateComponents *c = [cal components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:date];
    return [NSString stringWithFormat:@"%04ld-%02ld-%02ld", (long)c.year, (long)c.month, (long)c.day];
}
static NSString *CPTodayKey(void) { return CPDayKey(NSDate.date, 0); }

// Old integer saves are valid doubles too. Only round when presenting a value.
static double CPStat(double value, double fallback, double change) {
    if (!isfinite(value)) value = fallback;
    return fmax(0, fmin(100, fmax(0, fmin(100, value)) + change));
}
static double CPElapsedHours(double last, double now) {
    return last > 0 && last < now ? (now - last) / 3600.0 : 0;
}
static BOOL CPRealNumber(id n) {
    return [n isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)n) != CFBooleanGetTypeID();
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

// Settle the elapsed interval before the interaction, using the same timestamp
// for all three values. Read-only queries do not repeatedly rewrite defaults.
- (NSDictionary *)stats:(NSString *)cid hunger:(NSInteger)dh mood:(NSInteger)dm energy:(NSInteger)de {
    @synchronized (self) {
        NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
        NSString *ts = [self statKey:cid field:@"ts"];
        double now = NSDate.date.timeIntervalSince1970;
        id stamp = [ud objectForKey:ts];
        double last = CPRealNumber(stamp) ? [stamp doubleValue] : 0;
        double hours = CPElapsedHours(last, now);
        BOOL save = dh || dm || de || !(last > 0 && last <= now);
        NSMutableDictionary *out = [NSMutableDictionary dictionary];
        void (^settle)(NSString *, double, double, NSInteger) = ^(NSString *field, double initial, double rate, NSInteger delta) {
            NSString *key = [self statKey:cid field:field];
            id old = [ud objectForKey:key];
            double value = CPStat(CPRealNumber(old) ? [old doubleValue] : initial, initial, hours * rate);
            value = CPStat(value, initial, delta);
            if (save) [ud setDouble:value forKey:key];
            out[field] = @(llround(value));
        };
        settle(@"hunger", 82, -4, dh);
        settle(@"mood",   88, -2, dm);
        settle(@"energy", 90,  3, de);
        if (save) [ud setDouble:now forKey:ts];
        return out;
    }
}

- (NSDictionary *)loadAndDecayStats:(NSString *)cid { return [self stats:cid hunger:0 mood:0 energy:0]; }
- (NSInteger)hungerForCharacter:(NSString *)cid { return [[self loadAndDecayStats:cid][@"hunger"] integerValue]; }
- (NSInteger)moodForCharacter:(NSString *)cid   { return [[self loadAndDecayStats:cid][@"mood"] integerValue]; }
- (NSInteger)energyForCharacter:(NSString *)cid { return [[self loadAndDecayStats:cid][@"energy"] integerValue]; }

- (void)applyFeedForCharacter:(NSString *)cid {
    [self stats:cid hunger:24 mood:6 energy:0];
    [self recordQuestProgress:@"feed" delta:1 forCharacter:cid];
    [self recordEvent:@"喂了点吃的" forCharacter:cid];
    [self recordDiaryEvent:@"被投喂了一顿" forCharacter:cid];
}

- (void)applyPlayForCharacter:(NSString *)cid {
    [self stats:cid hunger:0 mood:16 energy:-10];
    [self recordQuestProgress:@"play" delta:1 forCharacter:cid];
    [self recordEvent:@"一起玩了一会儿" forCharacter:cid];
    [self recordDiaryEvent:@"陪你玩了动作/小游戏" forCharacter:cid];
}

- (void)applyPatForCharacter:(NSString *)cid {
    [self stats:cid hunger:0 mood:6 energy:0];
    [self recordQuestProgress:@"pat" delta:1 forCharacter:cid];
    [self recordEvent:@"被摸了头" forCharacter:cid];
}

- (void)applyRestForCharacter:(NSString *)cid {
    [self stats:cid hunger:0 mood:0 energy:25];
    [self recordEvent:@"去打了个盹" forCharacter:cid];
}

- (NSString *)statusSummaryForCharacter:(NSString *)cid {
    NSDictionary *st = [self loadAndDecayStats:cid];
    return [NSString stringWithFormat:@"饱食 %@ · 心情 %@ · 精力 %@", st[@"hunger"], st[@"mood"], st[@"energy"]];
}

// Shop effects are not meals, quest actions or physical interactions. The box
// always grants XP, even when all three care stats are already at the cap.
- (NSString *)redeemItem:(NSString *)item forCharacter:(NSString *)cid {
    if (!item.length || !cid.length) return @"请重新选择桌宠和物品。";
    NSArray *items = @[@"biscuit", @"tea", @"energy", @"box"];
    NSUInteger index = [items indexOfObject:item];
    if (index == NSNotFound) return @"没有这件物品。";
    NSString *name = @[@"小饼干", @"快乐奶茶", @"能量罐", @"幸运礼盒"][index];
    NSInteger cost = [@[@5, @10, @15, @30][index] integerValue];
    @synchronized (self) {
        NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
        NSNumber *balance = [ud objectForKey:@"crosspet.coins"] ?: @0;
        if (!CPRealNumber(balance) || balance.integerValue < 0 ||
            ![balance isEqualToNumber:@(balance.integerValue)]) return @"金币记录异常，未扣费。";
        if (balance.integerValue < cost) {
            return [NSString stringWithFormat:@"金币不足，还差 %ld 枚。", (long)(cost - balance.integerValue)];
        }
        NSDictionary *before = [self loadAndDecayStats:cid];
        NSString *field = @[@"hunger", @"mood", @"energy", @"xp"][index];
        BOOL box = index == 3;
        if (!box && [before[field] integerValue] >= 100) return @"这项状态已满，金币留着下次用吧！";
        NSInteger xp = box ? (30 + 10 * arc4random_uniform(5)) : 0;
        NSInteger oldXP = box ? [[CPPetProgress shared] xpForCharacter:cid] : 0;
        if (box && (oldXP < 0 || oldXP > NSIntegerMax - xp)) return @"经验已满或异常，未扣费。";
        NSInteger left = balance.integerValue - cost;
        [ud setInteger:left forKey:@"crosspet.coins"];
        NSString *effect;
        if (box) {
            [[CPPetProgress shared] addXP:xp forCharacter:cid reason:@"box"];
            if ([[CPPetProgress shared] xpForCharacter:cid] == oldXP) {
                [ud setInteger:balance.integerValue forKey:@"crosspet.coins"];
                return @"成长记录异常，金币已退还。";
            }
            effect = [NSString stringWithFormat:@"+%ld XP", (long)xp];
        } else {
            NSDictionary *after = [self stats:cid hunger:index == 0 ? 15 : 0
                                         mood:index == 1 ? 15 : 0 energy:index == 2 ? 30 : 0];
            effect = [NSString stringWithFormat:@"%@ +%ld", @[@"饱食", @"心情", @"精力"][index],
                      (long)([after[field] integerValue] - [before[field] integerValue])];
        }
        NSString *entry = [NSString stringWithFormat:@"兑换%@ · %@", name, effect];
        [self recordDiaryEvent:entry forCharacter:cid];
        return [NSString stringWithFormat:@"%@\n花费 %ld 金币，剩 %ld 枚", entry, (long)cost, (long)left];
    }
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
    NSDate *now = NSDate.date;
    NSString *today = CPDayKey(now, 0);
    NSString *savedDay = [ud stringForKey:[self diaryDayKey:cid]];
    if (![savedDay isEqualToString:today]) {
        NSArray *oldToday = [savedDay isEqualToString:CPDayKey(now, -1)]
            ? [ud arrayForKey:[self diaryTodayKey:cid]] : nil;
        [ud setObject:oldToday ?: @[] forKey:[self diaryYdayKey:cid]];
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

static NSArray *CPMoodIcons(void) { return @[@"😄", @"🙂", @"😮‍💨", @"😖", @"😔"]; }

// Preserve the legacy record shape. Rebuild the seven calendar slots instead
// of using the last seven check-ins. For duplicates the newest valid log wins.
- (NSArray *)moodHistoryAt:(NSDate *)now days:(NSInteger)days {
    NSArray *hist = [NSUserDefaults.standardUserDefaults arrayForKey:kMoodLogKey];
    NSMutableArray *slots = [NSMutableArray array];
    for (NSInteger i = 1 - MAX(1, MIN(7, days)); i <= 0; ++i) {
        NSString *day = CPDayKey(now, i);
        NSDictionary *match = nil;
        for (NSDictionary *d in hist.reverseObjectEnumerator) {
            if (![d isKindOfClass:NSDictionary.class] || ![day isEqual:d[@"day"]]) continue;
            NSNumber *level = d[@"level"];
            if (CPRealNumber(level) && [@[@0, @1, @2, @3, @4] containsObject:level]) {
                match = d;
                break;
            }
        }
        [slots addObject:match ?: @{}];
    }
    return slots;
}

- (BOOL)hasCheckedInMoodToday {
    return [self moodHistoryAt:NSDate.date days:1].lastObject[@"level"] != nil;
}

- (NSString *)moodTrendTextDays:(NSInteger)days {
    NSArray *slots = [self moodHistoryAt:NSDate.date days:days];
    NSArray *icons = CPMoodIcons();
    NSMutableArray *marks = [NSMutableArray array];
    for (NSDictionary *slot in slots) {
        NSNumber *level = slot[@"level"];
        [marks addObject:level ? icons[level.integerValue] : @"·"];
    }
    return [NSString stringWithFormat:@"近 %lu 天  %@  今天", (unsigned long)slots.count,
            [marks componentsJoinedByString:@" "]];
}

- (NSString *)recordMoodCheckIn:(CPPetMoodLevel)level forCharacter:(NSString *)cid {
    NSArray *emojis = CPMoodIcons();
    NSArray *labels = @[@"开心", @"平静", @"有点累", @"烦躁", @"低落"];
    NSArray *replies = @[
        @"今天状态真棒！保持这份好心情，需要帮忙随时叫我～",
        @"平平静静也很舒服呀，今天一步一步来。",
        @"辛苦啦，先喝口水喘口气，剩下的活我陪你盯着。",
        @"呼——深呼吸三次，把烦躁丢出窗外，我先帮你挡着。",
        @"抱抱你，不用强迫自己立刻开心，我就在角落陪着你。"
    ];
    NSInteger idx = MAX(0, MIN(4, level));
    NSDate *now = NSDate.date;
    NSString *today = CPDayKey(now, 0);
    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
    NSMutableArray *kept = [NSMutableArray array];
    for (NSDictionary *d in [self moodHistoryAt:now days:7]) {
        if (d.count && ![d[@"day"] isEqual:today]) [kept addObject:d];
    }
    [kept addObject:@{@"day": today, @"emoji": emojis[idx], @"label": labels[idx], @"level": @(idx)}];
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
