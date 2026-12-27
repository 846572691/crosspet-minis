// CPPetProgress.h — v1.21 多角色养成：独立等级/经验/形态/成就/4维性格属性/阶段解锁
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface CPPetProgress : NSObject
+ (instancetype)shared;

#pragma mark - 等级 / 经验（按角色独立）
- (NSInteger)levelForCharacter:(NSString *)charId;
- (NSInteger)xpForCharacter:(NSString *)charId;
- (NSInteger)xpInLevelForCharacter:(NSString *)charId;
- (NSInteger)xpForNextLevelForCharacter:(NSString *)charId;
- (double)levelProgressForCharacter:(NSString *)charId;
- (NSString *)stageNameForCharacter:(NSString *)charId;   // 幼崽 / 伙伴 / 侦察 / 英雄 / 传说
- (UIColor *)stageColorForCharacter:(NSString *)charId;
// 返回本次升到的等级数组（可一次跨多级；空数组＝没升级）
- (NSArray<NSNumber *> *)addXP:(NSInteger)amount forCharacter:(NSString *)charId reason:(NSString *)reason;
- (NSArray<NSNumber *> *)addSessionXPForCharacter:(NSString *)charId;  // +25（Lv.20+ 享 +15%）
- (NSArray<NSNumber *> *)addMealXPForCharacter:(NSString *)charId;     // +10（Lv.20+ 享 +15%）
// 吃 token：每 5000 token = 1 XP，不足 5000 的余数滚动累计（不浪费）
- (NSArray<NSNumber *> *)feedTokens:(NSInteger)tokens forCharacter:(NSString *)charId;
- (NSInteger)totalTokensForCharacter:(NSString *)charId;
- (NSInteger)tokensTodayForCharacter:(NSString *)charId;

#pragma mark - v1.21 4维性格属性 & 阶段解锁（借鉴 fiorastudio/buddy）
// 返回 @{@"affinity":@N, @"vitality":@N, @"snark":@N, @"wisdom":@N}（0~100）
- (NSDictionary<NSString *, NSNumber *> *)traitsForCharacter:(NSString *)charId;
- (NSString *)traitsSummaryForCharacter:(NSString *)charId;
- (NSString *)levelUpRewardTextForLevels:(NSArray<NSNumber *> *)newLevels character:(NSString *)charId;
- (NSString *)attitudePromptForCharacter:(NSString *)charId;
- (BOOL)isFeatureUnlocked:(NSString *)feature forCharacter:(NSString *)charId;
- (NSInteger)requiredLevelForFeature:(NSString *)feature;

#pragma mark - 成就（按角色独立）
- (NSArray<NSString *> *)unlockedAchievementsForCharacter:(NSString *)charId;
- (NSArray<NSString *> *)checkAchievementsForCharacter:(NSString *)charId;
- (NSArray<NSDictionary *> *)achievementWallForCharacter:(NSString *)charId;   // @{key,title,unlocked}
- (void)recordMealForCharacter:(NSString *)charId;
- (NSArray<NSNumber *> *)recordSessionForCharacter:(NSString *)charId;

#pragma mark - 陪伴 / 连续天数（按角色独立）
- (void)touchTodayForCharacter:(NSString *)charId;
- (NSInteger)companionDaysForCharacter:(NSString *)charId;
- (NSInteger)streakDaysForCharacter:(NSString *)charId;
- (void)recordWaterForCharacter:(NSString *)charId;
- (NSInteger)waterStreakForCharacter:(NSString *)charId;

#pragma mark - 全局工具（不按角色）
- (NSString *)dailyFortune;
- (NSString *)redrawFortune;
- (NSString *)magic8BallAnswer;
@property (nonatomic, copy, readonly, nullable) NSString *last8BallAnswer;
@property (nonatomic, copy, nullable) NSString *nickname;
- (NSString *)applyNickname:(NSString *)text;

#pragma mark - 展示
- (NSString *)progressSummaryForCharacter:(NSString *)charId;
@end

NS_ASSUME_NONNULL_END
