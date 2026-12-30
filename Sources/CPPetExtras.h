// CPPetExtras.h — v1.21.0: 角色主题色 / 三维状态 / 情绪打卡 / 每日小委托 / 小游戏 / 短期记忆 / 昨日小记
#ifndef CPPetExtras_h
#define CPPetExtras_h

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// 角色主题色（10 个角色 + 默认 Minis 蓝）
UIColor *CPThemeColorForChar(NSString * _Nullable charId);

typedef NS_ENUM(NSInteger, CPPetMoodLevel) {
    CPPetMoodLevelHappy = 0,
    CPPetMoodLevelGood,
    CPPetMoodLevelTired,
    CPPetMoodLevelAnxious,
    CPPetMoodLevelDown,
};

@interface CPPetExtras : NSObject

+ (instancetype)shared;

#pragma mark - 三维状态（0~100，随时间缓慢衰减）
- (NSInteger)hungerForCharacter:(NSString *)cid;
- (NSInteger)moodForCharacter:(NSString *)cid;
- (NSInteger)energyForCharacter:(NSString *)cid;
- (void)applyFeedForCharacter:(NSString *)cid;
- (void)applyPlayForCharacter:(NSString *)cid;
- (void)applyPatForCharacter:(NSString *)cid;
- (void)applyRestForCharacter:(NSString *)cid;
- (NSString *)statusSummaryForCharacter:(NSString *)cid;
// biscuit / tea / energy / box；返回可直接展示的结果，内含扣费和日记逻辑。
- (NSString *)redeemItem:(NSString *)item forCharacter:(NSString *)cid;

#pragma mark - 短期共同记忆（借鉴 mochi-llm-pet，按角色独立）
- (void)recordEvent:(NSString *)event forCharacter:(NSString *)cid;
- (NSArray<NSString *> *)recentEventsForCharacter:(NSString *)cid limit:(NSInteger)limit;
- (NSString *)recentEventsPromptForCharacter:(NSString *)cid;

#pragma mark - 昨日小记（借鉴 vibe-ai-partner-entity，按角色独立）
- (void)recordDiaryEvent:(NSString *)event forCharacter:(NSString *)cid;
- (NSString *)diarySummaryForCharacter:(NSString *)cid;

#pragma mark - 情绪打卡（7 天记录）
- (BOOL)hasCheckedInMoodToday;
// 最近 1–7 个本地自然日，从左到右，最右为今天，空白日用 · 表示。
- (NSString *)moodTrendTextDays:(NSInteger)days;
- (NSString *)recordMoodCheckIn:(CPPetMoodLevel)level forCharacter:(NSString *)cid;

#pragma mark - 每日 3 个小委托
- (void)recordQuestProgress:(NSString *)actionKey delta:(NSInteger)delta forCharacter:(NSString *)cid;
- (NSArray<NSDictionary *> *)dailyQuestsStatus;
- (NSString *)dailyQuestsSummaryText;

#pragma mark - 零素材小游戏
- (NSString *)playRPS:(NSInteger)playerChoice;
- (NSString *)rollDice;
- (NSString *)flipCoin;

@end

NS_ASSUME_NONNULL_END
#endif /* CPPetExtras_h */
