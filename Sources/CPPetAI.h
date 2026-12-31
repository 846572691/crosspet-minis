// CPPetAI.h — v1.15 桌宠专属 AI 接口：复用 Minis 已配置的模型 provider 生成一句台词
#import <Foundation/Foundation.h>
#import "CPPet.h"

NS_ASSUME_NONNULL_BEGIN

// A lifetime is owned by one automatic review, never by manual calls.
@interface CPReviewRequest : NSObject
@property(nonatomic,copy,nullable) BOOL (^valid)(void);
- (void)cancel;
@end

@interface CPPetAI : NSObject
+ (void)reviewForModel:(nullable CPPetModelInfo *)model system:(NSString *)systemPrompt
                  user:(NSString *)userPrompt request:(CPReviewRequest *)request
            completion:(void (^)(NSString * _Nullable, NSString * _Nullable))completion;


/// 用当前会话绑定的模型 provider 发一句话给模型，返回模型生成的一句短文本。
/// 优先复用 Minis 已配置 provider 的 API key（Keychain）+ baseURL / providerType。
/// 注：回调在主线程。
+ (void)generateLineForModel:(nullable CPPetModelInfo *)model
                      system:(NSString *)systemPrompt
                        user:(NSString *)userPrompt
                  completion:(void (^)(NSString * _Nullable text, NSString * _Nullable error))completion;

/// v1.24: 可指定输出上限的版本。
/// - 自动识别 finish_reason / stop_reason / finishReason 的截断标记；
/// - 被截断时自动加大 maxTokens 重试一次，仍截断则返回错误（不把半截文本当成功）；
/// - 网络错误 / 超时 / 429 / 5xx 自动重试最多 2 次（指数退避）。
+ (void)generateTextForModel:(nullable CPPetModelInfo *)model
                      system:(NSString *)systemPrompt
                        user:(NSString *)userPrompt
                   maxTokens:(NSInteger)maxTokens
                  completion:(void (^)(NSString * _Nullable text, NSString * _Nullable error))completion;

/// 调试用：当前模型对应的 provider 是否取到了 key 与 baseURL
+ (NSString *)describeProviderForModel:(nullable CPPetModelInfo *)model;

@end

NS_ASSUME_NONNULL_END
