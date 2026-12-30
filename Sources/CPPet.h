// CrossPet Minis — shared umbrella header
#ifndef CPPet_h
#define CPPet_h

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Posted on the main thread by CPModelMonitor.
//   object   = nil
//   userInfo = @{ @"info": CPPetModelInfo }
extern NSString * const CPModelDidChangeNotification;

// Posted by CPModelMonitor when a session shows agent-loop activity (streaming chunks)
//   object   = sessionId (NSString)
extern NSString * const CPModelBusyNotification;

// Posted by CPModelMonitor when a session's agent loop ended normally.
//   object   = sessionId (NSString)
extern NSString * const CPModelLoopEndedNotification;

// Posted on the main thread after committed message state is observed.
//   CPWorkPhase:   object = @"thinking" / @"writing" / @"running" / @"searching" / @"asking" / @"error" / @""
//                  userInfo = @{ @"sessionId": NSString }
//   CPUserPrompt:  object = coarse tone cue (never the transcript)
//                  userInfo = @{ @"sessionId": NSString, @"promptId": NSString }
//   CPSettledTurn: object = CPPetModelInfo (serving provider/model of this group)
//                  userInfo = @{ @"active": NSNumber, @"failed": NSNumber, @"credit": NSNumber,
//                                @"tokens": NSNumber, @"sessionId": NSString }
extern NSString * const CPWorkPhaseNotification;
extern NSString * const CPUserPromptNotification;
extern NSString * const CPSettledTurnNotification;

// ---------------------------------------------------------------------------
// Assets (linked into the dylib via -sectcreate __DATA __cpassets)
// ---------------------------------------------------------------------------
NSData * _Nullable CPAssetData(NSString *name);
UIImage * _Nullable CPAssetImage(NSString *name);

// ---------------------------------------------------------------------------
// Character catalog  (meta/characters.json packed from the crosspet pack)
// ---------------------------------------------------------------------------
@interface CPCharacterInfo : NSObject
@property (nonatomic, copy, readonly) NSString *charId;
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, copy, readonly) NSString *greeting;
@property (nonatomic, strong, readonly) UIColor *accent;
@property (nonatomic, copy, readonly) NSDictionary<NSString *, NSArray<NSString *> *> *lines;
@property (nonatomic, assign, readonly) CGFloat canvasScale;   // v1.23: 归一化画布高度 / 360
- (NSString *)randomLineForPose:(NSString *)pose;
@end

@interface CPCharacterCatalog : NSObject
+ (NSArray<NSString *> *)allCharacterIds;                       // ordered, e.g. claude, gpt, ...
+ (nullable CPCharacterInfo *)infoForId:(NSString *)charId;
+ (NSArray<UIImage *> *)framesForCharacter:(NSString *)charId pose:(NSString *)pose;
+ (BOOL)hasCharacter:(NSString *)charId;
+ (BOOL)hasFrame:(NSString *)name forCharacter:(NSString *)charId;
+ (nullable NSString *)randomExtraLineForKey:(NSString *)key;   // 通用台词（peek/work/idle/sleep/wake/switch/size）
+ (NSArray<NSDictionary<NSString *, NSString *> *> *)skinsForCharacter:(NSString *)charId;   // v1.25 换装：@{id,name}
@end

// ---------------------------------------------------------------------------
// Model info + model-name -> character mapping
// ---------------------------------------------------------------------------
@interface CPPetModelInfo : NSObject
@property (nonatomic, copy, nullable) NSString *sessionId;
@property (nonatomic, copy, nullable) NSString *entryKey;      // compositeKey / entry uuid
@property (nonatomic, copy, nullable) NSString *modelId;
@property (nonatomic, copy, nullable) NSString *displayName;
@property (nonatomic, copy, nullable) NSString *provider;
@property (nonatomic, copy, nullable) NSString *instanceId;
@property (nonatomic, copy, nullable) NSString *instanceLabel;
@property (nonatomic, copy, nullable) NSString *providerType;
@property (nonatomic, copy, nullable) NSString *characterId;   // nil = model not recognised
@property (nonatomic, copy, nullable) NSString *source;        // binding / group / db / fallback
- (NSString *)shortLabel;                                     // displayName ?: modelId ?: @"未知模型"
- (BOOL)isSameSelectionAs:(nullable CPPetModelInfo *)other;    // same modelId+entryKey+displayName+char
@end

// crosspet's model -> mascot matcher (model name first, then provider / providerType).
NSString * _Nullable CPCharacterForModel(NSString * _Nullable modelId,
                                         NSString * _Nullable displayName,
                                         NSString * _Nullable provider,
                                         NSString * _Nullable providerType);

// ---------------------------------------------------------------------------
// Monitor: reads Minis' own state files (Library/MinisChat/*) + app notifications
// ---------------------------------------------------------------------------
@interface CPModelMonitor : NSObject
@property (nonatomic, strong, readonly, nullable) CPPetModelInfo *current;
@property (nonatomic, assign, readonly) BOOL hasConfig;
+ (instancetype)shared;
- (void)start;
- (void)refreshNow;
- (void)setActiveSession:(nullable NSString *)sessionId;
- (long long)tokenUsageForSession:(nullable NSString *)sessionId;
// v1.27: 该会话最新一条用户消息的文本（语气感知用）；outId 返回消息 id
- (nullable NSString *)latestUserMessageForSession:(nullable NSString *)sessionId outId:(NSString * _Nullable * _Nullable)outId;
- (NSString *)diagnostics;
- (NSString *)titleDiagnostics;
@end

// ---------------------------------------------------------------------------
// Desk pet UI controller (floating passthrough window + sprite + bubble + menu)
// ---------------------------------------------------------------------------
@interface CPPetController : NSObject
@property (nonatomic, strong, readonly, nullable) CPPetModelInfo *currentModel;
+ (instancetype)shared;
- (void)start;
@end

NS_ASSUME_NONNULL_END

#endif /* CPPet_h */
