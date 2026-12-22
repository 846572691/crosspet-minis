// CPPetAI.h — v1.15 桌宠专属 AI 接口：复用 Minis 已配置的模型 provider 生成一句台词
#import <Foundation/Foundation.h>
#import "CPPet.h"

NS_ASSUME_NONNULL_BEGIN

@interface CPPetAI : NSObject

/// 用当前会话绑定的模型 provider 发一句话给模型，返回模型生成的一句短文本。
/// 优先复用 Minis 已配置 provider 的 API key（Keychain）+ baseURL / providerType。
/// 注：回调在主线程。
+ (void)generateLineForModel:(nullable CPPetModelInfo *)model
                      system:(NSString *)systemPrompt
                        user:(NSString *)userPrompt
                  completion:(void (^)(NSString * _Nullable text, NSString * _Nullable error))completion;

/// 调试用：当前模型对应的 provider 是否取到了 key 与 baseURL
+ (NSString *)describeProviderForModel:(nullable CPPetModelInfo *)model;

@end

NS_ASSUME_NONNULL_END
