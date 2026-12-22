// CPPetAI.m — v1.15 桌宠专属 AI 接口
// 复用 Minis 已配置的模型 provider：
//   - API key：Keychain service "com.openminis.app.provider.<instanceId>" / account "api-key"
//   - providerType / baseURL / appendV1Suffix：~/Library/MinisChat/provider-config.json
//   - 支持的协议：OpenAI 兼容（/chat/completions）、Anthropic（/v1/messages）、Gemini（generateContent）
#import "CPPetAI.h"
#import <Security/Security.h>

@implementation CPPetAI

#pragma mark - helpers

static NSString *CPMinisChatDir2(void) {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/MinisChat"];
}

static NSDictionary *CPLoadInstanceForId(NSString *instanceId) {
    if (instanceId.length == 0) return nil;
    NSString *path = [CPMinisChatDir2() stringByAppendingPathComponent:@"provider-config.json"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (data.length == 0) return nil;
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![obj isKindOfClass:[NSDictionary class]]) return nil;
    NSArray *instances = ((NSDictionary *)obj)[@"instances"];
    if (![instances isKindOfClass:[NSArray class]]) return nil;
    for (id it in instances) {
        if (![it isKindOfClass:[NSDictionary class]]) continue;
        NSString *iid = ((NSDictionary *)it)[@"id"];
        if ([iid isKindOfClass:[NSString class]] && [iid isEqualToString:instanceId]) return (NSDictionary *)it;
    }
    return nil;
}

/// 与 OpenMinis ProviderKeychainHelper.loadAPIKey 一致：
/// service = "com.openminis.app.provider.<instanceId>", account = "api-key"，
/// 先试 synchronizable=true，再试旧的非同步条目。
static NSString *CPLoadAPIKey(NSString *instanceId) {
    if (instanceId.length == 0) return nil;
    @try {
        NSString *service = [NSString stringWithFormat:@"com.openminis.app.provider.%@", instanceId];
        for (NSUInteger i = 0; i < 2; i++) {
            id syncVal = (i == 0) ? (__bridge id)kCFBooleanTrue : (__bridge id)kCFBooleanFalse;
            NSDictionary *q = @{
                (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
                (__bridge id)kSecAttrService: service,
                (__bridge id)kSecAttrAccount: @"api-key",
                (__bridge id)kSecAttrSynchronizable: syncVal,
                (__bridge id)kSecReturnData: (__bridge id)kCFBooleanTrue,
                (__bridge id)kSecMatchLimit: (__bridge id)kSecMatchLimitOne,
            };
            CFTypeRef result = NULL;
            OSStatus st = SecItemCopyMatching((__bridge CFDictionaryRef)q, &result);
            if (st == errSecSuccess && result != NULL) {
                if (CFGetTypeID(result) == CFDataGetTypeID()) {
                    NSData *d = (__bridge_transfer NSData *)result;
                    NSString *s = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
                    if (s.length > 0) return s;
                } else {
                    CFRelease(result);
                }
            } else if (result != NULL) {
                CFRelease(result);
            }
        }
    } @catch (id ex) {
        return nil;
    }
    return nil;
}

/// 按 providerType / customBaseURL 决定 endpoint
static NSString *CPEndpointForType(NSString *ptype, NSString *customBase, NSString *model, NSString *key, NSString **outKind) {
    NSString *kind = @"openai";
    NSString *base = customBase.length > 0 ? customBase : nil;
    NSString *t = ptype.lowercaseString ?: @"";

    if ([t containsString:@"anthropic"]) {
        kind = @"anthropic";
        if (base == nil) base = @"https://api.anthropic.com";
        *outKind = kind;
        return [base stringByAppendingPathComponent:@"v1/messages"];
    }
    if ([t containsString:@"gemini"] || [t containsString:@"google"]) {
        kind = @"gemini";
        if (base == nil) base = @"https://generativelanguage.googleapis.com";
        *outKind = kind;
        return [NSString stringWithFormat:@"%@/v1beta/models/%@:generateContent?key=%@", base, model, key];
    }
    // OpenAI 兼容系
    if (base == nil) {
        if ([t containsString:@"openrouter"]) base = @"https://openrouter.ai/api/v1";
        else if ([t containsString:@"xai"]) base = @"https://api.x.ai/v1";
        else if ([t containsString:@"deepseek"]) base = @"https://api.deepseek.com/v1";
        else if ([t containsString:@"moon"] || [t containsString:@"kimi"]) base = @"https://api.moonshot.cn/v1";
        else if ([t containsString:@"qwen"] || [t containsString:@"dashscope"]) base = @"https://dashscope.aliyuncs.com/compatible-mode/v1";
        else if ([t containsString:@"glm"]) base = @"https://open.bigmodel.cn/api/paas/v4";
        else if ([t containsString:@"minimax"]) base = @"https://api.minimaxi.com/v1";
        else if ([t containsString:@"doubao"] || [t containsString:@"volc"]) base = @"https://ark.cn-beijing.volces.com/api/v3";
        else base = @"https://api.openai.com/v1";
    }
    // base 是否已含 /v1
    NSString *b = base;
    while ([b hasSuffix:@"/"]) b = [b substringToIndex:b.length - 1];
    if (![b hasSuffix:@"/v1"]) b = [b stringByAppendingString:@"/v1"];
    *outKind = kind;
    return [b stringByAppendingString:@"/chat/completions"];
}

static void CPSetAIStep(NSString *step) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setObject:(step ?: @"") forKey:@"crosspet.ai.lastStep"];
    [ud synchronize];
}

+ (NSString *)describeProviderForModel:(CPPetModelInfo *)model {
    if (model == nil) return @"无当前模型";
    NSDictionary *inst = CPLoadInstanceForId(model.instanceId);
    NSString *key = CPLoadAPIKey(model.instanceId);
    NSString *base = nil;
    if (inst != nil) {
        id cb = inst[@"customBaseURL"];
        if ([cb isKindOfClass:[NSString class]] && ((NSString *)cb).length > 0) base = cb;
    }
    return [NSString stringWithFormat:@"type=%@ model=%@ key=%@ base=%@",
            model.providerType.length > 0 ? model.providerType : @"-",
            model.modelId.length > 0 ? model.modelId : @"-",
            key.length > 0 ? @"有" : @"无",
            base.length > 0 ? base : @"默认"];
}

#pragma mark - request

+ (void)generateLineForModel:(CPPetModelInfo *)model
                      system:(NSString *)systemPrompt
                        user:(NSString *)userPrompt
                  completion:(void (^)(NSString *, NSString *))completion {
    void (^done)(NSString *, NSString *) = ^(NSString *text, NSString *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion != nil) completion(text, err);
        });
    };
    CPSetAIStep(@"enter");
    if (model == nil || model.modelId.length == 0) { CPSetAIStep(@"no-model"); done(nil, @"没有当前模型"); return; }
    NSString *key = nil;
    @try { key = CPLoadAPIKey(model.instanceId); } @catch (id ex) { key = nil; }
    CPSetAIStep(@"key-read");
    if (key.length == 0) { CPSetAIStep(@"no-key"); done(nil, @"provider 还没配置 API key"); return; }

    NSString *kind = nil;
    NSMutableURLRequest *req = nil;
    @try {
    NSDictionary *inst = CPLoadInstanceForId(model.instanceId);
    NSString *customBase = nil;
    if (inst != nil) {
        id cb = inst[@"customBaseURL"];
        if ([cb isKindOfClass:[NSString class]] && ((NSString *)cb).length > 0) customBase = cb;
    }
    NSString *ptype = model.providerType.length > 0 ? model.providerType : @"openai";
    NSString *endpoint = CPEndpointForType(ptype, customBase, model.modelId, key, &kind);
    NSURL *url = [NSURL URLWithString:endpoint];
    if (url == nil) { done(nil, @"URL 无效"); return; }

    req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = @"POST";
    req.timeoutInterval = 25;
    [req setValue:@"application/json" forKey:@"Content-Type"];

    NSDictionary *body = nil;
    if ([kind isEqualToString:@"anthropic"]) {
        [req setValue:key forKey:@"x-api-key"];
        [req setValue:@"2023-06-01" forKey:@"anthropic-version"];
        body = @{
            @"model": model.modelId,
            @"max_tokens": @160,
            @"system": systemPrompt ?: @"",
            @"messages": @[@{@"role": @"user", @"content": userPrompt ?: @""}],
        };
    } else if ([kind isEqualToString:@"gemini"]) {
        body = @{
            @"system_instruction": @{@"parts": @[@{@"text": systemPrompt ?: @""}]},
            @"contents": @[@{@"role": @"user", @"parts": @[@{@"text": userPrompt ?: @""}]}],
            @"generationConfig": @{@"maxOutputTokens": @160},
        };
    } else {
        [req setValue:[NSString stringWithFormat:@"Bearer %@", key] forKey:@"Authorization"];
        body = @{
            @"model": model.modelId,
            @"max_tokens": @160,
            @"messages": @[
                @{@"role": @"system", @"content": systemPrompt ?: @""},
                @{@"role": @"user", @"content": userPrompt ?: @""},
            ],
        };
    }
    NSError *jsonErr = nil;
    req.HTTPBody = [NSJSONSerialization dataWithJSONObject:body options:0 error:&jsonErr];
    if (req.HTTPBody == nil) { done(nil, @"请求序列化失败"); return; }
    CPSetAIStep(@"sending");
    } @catch (id ex) {
        CPSetAIStep(@"build-exception");
        done(nil, @"请求构造失败");
        return;
    }

    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
            if (err != nil) { done(nil, [NSString stringWithFormat:@"网络错误 %ld", (long)err.code]); return; }
            NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)resp).statusCode : 0;
            id obj = data.length > 0 ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
            CPSetAIStep([NSString stringWithFormat:@"resp-%ld", (long)code]);
            if (code < 200 || code >= 300) {
                NSString *msg = nil;
                if ([obj isKindOfClass:[NSDictionary class]]) {
                    id e = ((NSDictionary *)obj)[@"error"];
                    if ([e isKindOfClass:[NSDictionary class]]) msg = ((NSDictionary *)e)[@"message"];
                    else if ([e isKindOfClass:[NSString class]]) msg = e;
                }
                done(nil, msg.length > 0 ? msg : [NSString stringWithFormat:@"HTTP %ld", (long)code]);
                return;
            }
            if (![obj isKindOfClass:[NSDictionary class]]) { done(nil, @"返回不是 JSON"); return; }
            NSDictionary *d = (NSDictionary *)obj;
            NSString *text = nil;
            if ([kind isEqualToString:@"anthropic"]) {
                id content = d[@"content"];
                if ([content isKindOfClass:[NSArray class]]) {
                    for (id blk in (NSArray *)content) {
                        if ([blk isKindOfClass:[NSDictionary class]] && [((NSDictionary *)blk)[@"type"] isEqual:@"text"]) {
                            text = ((NSDictionary *)blk)[@"text"];
                            break;
                        }
                    }
                }
            } else if ([kind isEqualToString:@"gemini"]) {
                id cands = d[@"candidates"];
                if ([cands isKindOfClass:[NSArray class]] && [(NSArray *)cands count] > 0) {
                    id c0 = ((NSArray *)cands)[0];
                    id content = [c0 isKindOfClass:[NSDictionary class]] ? ((NSDictionary *)c0)[@"content"] : nil;
                    id parts = [content isKindOfClass:[NSDictionary class]] ? ((NSDictionary *)content)[@"parts"] : nil;
                    if ([parts isKindOfClass:[NSArray class]] && [(NSArray *)parts count] > 0) {
                        id p0 = ((NSArray *)parts)[0];
                        if ([p0 isKindOfClass:[NSDictionary class]]) text = ((NSDictionary *)p0)[@"text"];
                    }
                }
            } else {
                id choices = d[@"choices"];
                if ([choices isKindOfClass:[NSArray class]] && [(NSArray *)choices count] > 0) {
                    id c0 = ((NSArray *)choices)[0];
                    id msg = [c0 isKindOfClass:[NSDictionary class]] ? ((NSDictionary *)c0)[@"message"] : nil;
                    if ([msg isKindOfClass:[NSDictionary class]]) text = ((NSDictionary *)msg)[@"content"];
                }
            }
            if (![text isKindOfClass:[NSString class]] || ((NSString *)text).length == 0) {
                done(nil, @"模型没有返回文本");
                return;
            }
            // 清理首尾空白/引号
            NSString *t = [(NSString *)text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (t.length > 2) {
                unichar first = [t characterAtIndex:0];
                unichar last = [t characterAtIndex:t.length - 1];
                if (first == '"' && last == '"') t = [t substringWithRange:NSMakeRange(1, t.length - 2)];
            }
            done(t, nil);
        }];
    [task resume];
}

@end
