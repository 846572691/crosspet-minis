// CPPetPersona.h — v1.16 每个桌宠的身份与性格（社区人设：AI 娘化二创）
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 给 AI 提示词用的完整人设（身份 + 性格 + 说话风格 + 口头禅）
NSString *CPPersonaForCharacter(NSString * _Nullable charId);

/// 一句自我介绍（气泡用）
NSString *CPPersonaSelfIntro(NSString * _Nullable charId);

NS_ASSUME_NONNULL_END
