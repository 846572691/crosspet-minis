// CPPetAI.m — v1.24 桌宠专属 AI 接口（加截断检测 / 重试 / maxTokens 可调）
// 复用 Minis 已配置的模型 provider：
//   - API key：Keychain service "com.openminis.app.provider.<instanceId>" / account "api-key"
//     （旧的 OAuth 手动 token 在 "manual-oauth-token"）
//   - providerType / baseURL / appendV1Suffix / customUserAgent / azureMode：
//     先读 ~/Library/MinisChat/provider-config.json，读不到再查 provider-config.db (SQLite v3)
//   - 支持协议：OpenAI 兼容 /chat/completions、OpenAI Responses /responses、
//              Anthropic /v1/messages、Gemini generateContent
#import "CPPetAI.h"
#import <Security/Security.h>
#import <sqlite3.h>

@interface CPReviewRequest ()
@property(atomic) BOOL cancelled;
@property(nonatomic,weak) NSURLSessionDataTask *task;
@end
@implementation CPReviewRequest
// Creation, retry admission, binding and cancellation are serial on main.
- (BOOL)canSend { return !self.cancelled && self.valid && self.valid(); }
- (void)cancel {
    self.cancelled = YES;
    [self.task cancel]; self.task = nil; self.valid = nil;
}
@end

@implementation CPPetAI

#pragma mark - helpers

static NSString *CPMinisChatDir2(void) {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/MinisChat"];
}

/// Minis Bot 1.17: provider-config.db is authoritative; JSON is a legacy mirror.
static NSDictionary *CPLoadInstance(NSString *instanceId) {
    if (instanceId.length == 0) return nil;
    NSDictionary *row = nil;
    @try {
        NSString *dbPath = [CPMinisChatDir2() stringByAppendingPathComponent:@"provider-config.db"];
        sqlite3 *db = NULL;
        if (sqlite3_open_v2(dbPath.UTF8String, &db, SQLITE_OPEN_READONLY, NULL) == SQLITE_OK && db != NULL) {
            const char *sql = "SELECT provider_type, custom_base_url, append_v1_suffix, custom_user_agent, azure_mode, credential_type FROM provider_instances WHERE id = ? LIMIT 1";
            sqlite3_stmt *st = NULL;
            if (sqlite3_prepare_v2(db, sql, -1, &st, NULL) == SQLITE_OK) {
                sqlite3_bind_text(st, 1, instanceId.UTF8String, -1, SQLITE_TRANSIENT);
                if (sqlite3_step(st) == SQLITE_ROW) {
                    const unsigned char *pt = sqlite3_column_text(st, 0);
                    const unsigned char *cb = sqlite3_column_text(st, 1);
                    int av = sqlite3_column_type(st, 2) == SQLITE_NULL ? 1 : sqlite3_column_int(st, 2) != 0;
                    const unsigned char *ua = sqlite3_column_text(st, 3);
                    int az = sqlite3_column_type(st, 4) == SQLITE_NULL ? 0 : sqlite3_column_int(st, 4) != 0;
                    const unsigned char *ct = sqlite3_column_text(st, 5);
                    NSMutableDictionary *out = [NSMutableDictionary dictionary];
                    out[@"providerType"] = pt ? [NSString stringWithUTF8String:(const char *)pt] : @"";
                    if (cb) out[@"customBaseURL"] = [NSString stringWithUTF8String:(const char *)cb];
                    out[@"appendV1Suffix"] = @(av != 0);
                    if (ua) out[@"customUserAgent"] = [NSString stringWithUTF8String:(const char *)ua];
                    out[@"azureMode"] = @(az != 0);
                    if (ct) out[@"credentialType"] = [NSString stringWithUTF8String:(const char *)ct];
                    row = [out copy];
                }
                sqlite3_finalize(st);
            }
            sqlite3_close(db);
        }
    } @catch (id ex) {
        row = nil;
    }
    if (row != nil) return row;

    NSString *path = [CPMinisChatDir2() stringByAppendingPathComponent:@"provider-config.json"];
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (data.length > 0) {
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        if ([obj isKindOfClass:[NSDictionary class]]) {
            NSArray *instances = ((NSDictionary *)obj)[@"instances"];
            if ([instances isKindOfClass:[NSArray class]]) {
                for (id it in instances) {
                    if (![it isKindOfClass:[NSDictionary class]]) continue;
                    NSDictionary *d = (NSDictionary *)it;
                    NSString *iid = d[@"id"];
                    if (![iid isKindOfClass:[NSString class]] || ![iid isEqualToString:instanceId]) continue;
                    NSMutableDictionary *out = [NSMutableDictionary dictionary];
                    out[@"providerType"] = [d[@"providerType"] isKindOfClass:[NSString class]] ? d[@"providerType"] : @"";
                    if ([d[@"customBaseURL"] isKindOfClass:[NSString class]]) out[@"customBaseURL"] = d[@"customBaseURL"];
                    id av = d[@"appendV1Suffix"];
                    out[@"appendV1Suffix"] = [av isKindOfClass:[NSNumber class]] ? av : @YES;
                    if ([d[@"customUserAgent"] isKindOfClass:[NSString class]]) out[@"customUserAgent"] = d[@"customUserAgent"];
                    id az = d[@"azureMode"];
                    out[@"azureMode"] = [az isKindOfClass:[NSNumber class]] ? az : @NO;
                    if ([d[@"credentialType"] isKindOfClass:[NSString class]]) out[@"credentialType"] = d[@"credentialType"];
                    return [out copy];
                }
            }
        }
    }

    return nil;
}

static NSString *CPLoadKeychain(NSString *instanceId, NSString *account) {
    if (instanceId.length == 0 || account.length == 0) return nil;
    @try {
        NSString *service = [NSString stringWithFormat:@"com.openminis.app.provider.%@", instanceId];
        for (NSUInteger i = 0; i < 2; i++) {
            id syncVal = (i == 0) ? (__bridge id)kCFBooleanTrue : (__bridge id)kCFBooleanFalse;
            NSDictionary *q = @{
                (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
                (__bridge id)kSecAttrService: service,
                (__bridge id)kSecAttrAccount: account,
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

static NSString *CPLoadAPIKey(NSString *instanceId) {
    NSString *k = CPLoadKeychain(instanceId, @"api-key");
    if (k.length > 0) return k;
    return CPLoadKeychain(instanceId, @"manual-oauth-token");
}

static NSString *CPTrimSlashes(NSString *s) {
    NSString *b = s ?: @"";
    while ([b hasSuffix:@"/"]) b = [b substringToIndex:b.length - 1];
    return b;
}

static NSString *CPJoinEndpoint(NSString *base, BOOL appendV1, NSString *path) {
    NSString *b = CPTrimSlashes(base);
    if (appendV1) {
        if (![b hasSuffix:@"/v1"]) b = [b stringByAppendingString:@"/v1"];
    }
    return [b stringByAppendingString:path];
}

static void CPSetAIStep(NSString *step) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setObject:(step ?: @"") forKey:@"crosspet.ai.lastStep"];
    [ud synchronize];
}

static void CPSetAIFinish(NSString *finish) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setObject:(finish ?: @"") forKey:@"crosspet.ai.lastFinish"];
    [ud synchronize];
}

+ (NSString *)describeProviderForModel:(CPPetModelInfo *)model {
    if (model == nil) return @"无当前模型";
    NSDictionary *inst = CPLoadInstance(model.instanceId);
    NSString *key = CPLoadAPIKey(model.instanceId);
    NSString *base = inst[@"customBaseURL"];
    return [NSString stringWithFormat:@"type=%@ model=%@ key=%@ base=%@",
            model.providerType.length > 0 ? model.providerType : (inst[@"providerType"] ?: @"-"),
            model.modelId.length > 0 ? model.modelId : @"-",
            key.length > 0 ? @"有" : @"无",
            base.length > 0 ? base : @"默认"];
}

#pragma mark - public

+ (void)generateLineForModel:(CPPetModelInfo *)model
                      system:(NSString *)systemPrompt
                        user:(NSString *)userPrompt
                  completion:(void (^)(NSString *, NSString *))completion {
    [self generateTextForModel:model system:systemPrompt user:userPrompt maxTokens:512 completion:completion];
}

+ (void)generateTextForModel:(CPPetModelInfo *)model
                      system:(NSString *)systemPrompt
                        user:(NSString *)userPrompt
                   maxTokens:(NSInteger)maxTokens
                  completion:(void (^)(NSString *, NSString *))completion {
    if (maxTokens < 128) maxTokens = 128;
    [self cp_sendForModel:model
                   system:systemPrompt
                     user:userPrompt
                maxTokens:maxTokens
                  attempt:0
             origMaxTokens:maxTokens review:nil
               completion:completion];
}

+ (void)reviewForModel:(CPPetModelInfo *)model system:(NSString *)systemPrompt
                  user:(NSString *)userPrompt request:(CPReviewRequest *)request
            completion:(void (^)(NSString *, NSString *))completion {
    [self cp_sendForModel:model system:systemPrompt user:userPrompt maxTokens:512
                 attempt:0 origMaxTokens:512 review:request completion:completion];
}

#pragma mark - request (with retry)

+ (void)cp_sendForModel:(CPPetModelInfo *)model
                 system:(NSString *)systemPrompt
                   user:(NSString *)userPrompt
              maxTokens:(NSInteger)maxTokens
                attempt:(NSInteger)attempt
           origMaxTokens:(NSInteger)origMaxTokens
                 review:(CPReviewRequest *)review
             completion:(void (^)(NSString *, NSString *))completion {
    if (review && ![review canSend]) return;
    void (^done)(NSString *, NSString *) = ^(NSString *text, NSString *err) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!review.cancelled && completion != nil) completion(text, err);
        });
    };
    CPSetAIStep(@"enter");
    if (model == nil || model.modelId.length == 0) { CPSetAIStep(@"no-model"); done(nil, @"没有当前模型"); return; }
    NSString *key = nil;
    @try { key = CPLoadAPIKey(model.instanceId); } @catch (id ex) { key = nil; }
    CPSetAIStep(@"key-read");
    if (key.length == 0) { CPSetAIStep(@"no-key"); done(nil, @"provider 还没有配置 API key"); return; }

    NSString *kind = nil;
    NSMutableURLRequest *req = nil;
    @try {
    NSDictionary *inst = CPLoadInstance(model.instanceId);
    NSString *customBase = [inst[@"customBaseURL"] isKindOfClass:[NSString class]] ? inst[@"customBaseURL"] : nil;
    BOOL appendV1 = [inst[@"appendV1Suffix"] boolValue];
    NSString *ua = [inst[@"customUserAgent"] isKindOfClass:[NSString class]] ? inst[@"customUserAgent"] : nil;
    BOOL azure = [inst[@"azureMode"] boolValue];

    NSString *ptype = model.providerType.length > 0 ? model.providerType : (inst[@"providerType"] ?: @"");
    NSString *t = ptype.lowercaseString ?: @"";
    if ([t containsString:@"anthropic"]) kind = @"anthropic";
    else if ([t containsString:@"gemini"] || [t containsString:@"google"]) kind = @"gemini";
    else if ([t containsString:@"responses"]) kind = @"responses";
    else kind = @"openai";

    NSString *modelId = model.modelId;
    NSString *endpoint = nil;
    if ([kind isEqualToString:@"anthropic"]) {
        NSString *base = customBase.length > 0 ? customBase : @"https://api.anthropic.com";
        NSString *b = CPTrimSlashes(base);
        if (![b hasSuffix:@"/v1"]) {
            if ([b hasSuffix:@"/messages"]) b = [b stringByDeletingLastPathComponent];
            else b = CPJoinEndpoint(b, YES, @"");
        }
        endpoint = [b hasSuffix:@"/messages"] ? b : [b stringByAppendingString:@"/messages"];
    } else if ([kind isEqualToString:@"gemini"]) {
        NSString *base = customBase.length > 0 ? customBase : @"https://generativelanguage.googleapis.com";
        NSString *b = CPTrimSlashes(base);
        if ([b hasSuffix:@"/v1beta"] || [b hasSuffix:@"/v1"]) {
            endpoint = [NSString stringWithFormat:@"%@/models/%@:generateContent?key=%@", b, modelId, key];
        } else {
            endpoint = [NSString stringWithFormat:@"%@/v1beta/models/%@:generateContent?key=%@", b, modelId, key];
        }
    } else if ([kind isEqualToString:@"responses"]) {
        NSString *base = customBase.length > 0 ? customBase : @"https://api.openai.com";
        endpoint = CPJoinEndpoint(base, appendV1, @"/responses");
    } else {
        NSString *base = customBase;
        if (base.length == 0) {
            if ([t containsString:@"openrouter"]) base = @"https://openrouter.ai/api";
            else if ([t containsString:@"xai"]) base = @"https://api.x.ai";
            else if ([t containsString:@"deepseek"]) base = @"https://api.deepseek.com";
            else if ([t containsString:@"moon"] || [t containsString:@"kimi"]) base = @"https://api.moonshot.cn";
            else if ([t containsString:@"qwen"] || [t containsString:@"dashscope"]) base = @"https://dashscope.aliyuncs.com/compatible-mode";
            else if ([t containsString:@"glm"]) base = @"https://open.bigmodel.cn/api/paas/v4";
            else if ([t containsString:@"minimax"]) base = @"https://api.minimaxi.com";
            else if ([t containsString:@"doubao"] || [t containsString:@"volc"]) base = @"https://ark.cn-beijing.volces.com/api/v3";
            else base = @"https://api.openai.com";
            appendV1 = YES;
        }
        endpoint = CPJoinEndpoint(base, appendV1, @"/chat/completions");
    }

    NSURL *url = [NSURL URLWithString:endpoint];
    if (url == nil) { done(nil, @"URL 无效"); return; }

    req = [NSMutableURLRequest requestWithURL:url];
    req.HTTPMethod = @"POST";
    req.timeoutInterval = 60;
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [req setValue:(ua.length > 0 ? ua : @"Minis-iOS-CrossPet/1.0") forHTTPHeaderField:@"User-Agent"];

    NSDictionary *body = nil;
    if ([kind isEqualToString:@"anthropic"]) {
        [req setValue:key forHTTPHeaderField:@"x-api-key"];
        [req setValue:@"2023-06-01" forHTTPHeaderField:@"anthropic-version"];
        body = @{
            @"model": modelId,
            @"max_tokens": @(maxTokens),
            @"system": systemPrompt ?: @"",
            @"messages": @[@{@"role": @"user", @"content": userPrompt ?: @""}],
        };
    } else if ([kind isEqualToString:@"gemini"]) {
        body = @{
            @"system_instruction": @{@"parts": @[@{@"text": systemPrompt ?: @""}]},
            @"contents": @[@{@"role": @"user", @"parts": @[@{@"text": userPrompt ?: @""}]}],
            @"generationConfig": @{@"maxOutputTokens": @(maxTokens)},
        };
    } else if ([kind isEqualToString:@"responses"]) {
        [req setValue:[NSString stringWithFormat:@"Bearer %@", key] forHTTPHeaderField:@"Authorization"];
        body = @{
            @"model": modelId,
            @"instructions": systemPrompt ?: @"",
            @"input": userPrompt ?: @"",
            @"max_output_tokens": @(maxTokens),
        };
    } else {
        if (azure) [req setValue:key forHTTPHeaderField:@"api-key"];
        else [req setValue:[NSString stringWithFormat:@"Bearer %@", key] forHTTPHeaderField:@"Authorization"];
        body = @{
            @"model": modelId,
            @"max_tokens": @(maxTokens),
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

    __weak typeof(self) wself = self;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req
        completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
            @try {
            if (review.cancelled) return;
            if (err != nil) {
                NSString *m = [NSString stringWithFormat:@"网络错误 %ld", (long)err.code];
                if (err.code == NSURLErrorTimedOut) m = @"请求超时";
                CPSetAIStep(@"neterr");
                if (attempt < 2) {
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((0.8 * (attempt + 1)) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                        [wself cp_sendForModel:model system:systemPrompt user:userPrompt
                                     maxTokens:maxTokens attempt:attempt + 1
                                 origMaxTokens:origMaxTokens review:review completion:completion];
                    });
                    return;
                }
                done(nil, m);
                return;
            }
            NSInteger code = [resp isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)resp).statusCode : 0;
            id obj = data.length > 0 ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
            CPSetAIStep([NSString stringWithFormat:@"resp-%ld", (long)code]);
            if (code == 429 || (code >= 500 && code < 600)) {
                if (attempt < 2) {
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((0.8 * (attempt + 1)) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                        [wself cp_sendForModel:model system:systemPrompt user:userPrompt
                                     maxTokens:maxTokens attempt:attempt + 1
                                 origMaxTokens:origMaxTokens review:review completion:completion];
                    });
                    return;
                }
            }
            if (code < 200 || code >= 300) {
                NSString *msg = nil;
                if ([obj isKindOfClass:[NSDictionary class]]) {
                    id e = ((NSDictionary *)obj)[@"error"];
                    if ([e isKindOfClass:[NSDictionary class]]) msg = ((NSDictionary *)e)[@"message"];
                    else if ([e isKindOfClass:[NSString class]]) msg = e;
                }
                if (msg.length > 0) done(nil, [NSString stringWithFormat:@"HTTP %ld · %@", (long)code, msg]);
                else done(nil, [NSString stringWithFormat:@"HTTP %ld", (long)code]);
                return;
            }
            if (![obj isKindOfClass:[NSDictionary class]]) { done(nil, @"返回不是 JSON"); return; }
            NSDictionary *d = (NSDictionary *)obj;
            NSString *text = nil;
            NSString *finish = nil;
            if ([kind isEqualToString:@"anthropic"]) {
                if ([d[@"stop_reason"] isKindOfClass:[NSString class]]) finish = d[@"stop_reason"];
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
                    if ([c0 isKindOfClass:[NSDictionary class]] && [((NSDictionary *)c0)[@"finishReason"] isKindOfClass:[NSString class]]) {
                        finish = ((NSDictionary *)c0)[@"finishReason"];
                    }
                    id content = [c0 isKindOfClass:[NSDictionary class]] ? ((NSDictionary *)c0)[@"content"] : nil;
                    id parts = [content isKindOfClass:[NSDictionary class]] ? ((NSDictionary *)content)[@"parts"] : nil;
                    if ([parts isKindOfClass:[NSArray class]] && [(NSArray *)parts count] > 0) {
                        id p0 = ((NSArray *)parts)[0];
                        if ([p0 isKindOfClass:[NSDictionary class]]) text = ((NSDictionary *)p0)[@"text"];
                    }
                }
            } else if ([kind isEqualToString:@"responses"]) {
                if ([d[@"status"] isKindOfClass:[NSString class]]) finish = d[@"status"];
                id inc = d[@"incomplete_details"];
                if ([inc isKindOfClass:[NSDictionary class]] && [inc[@"reason"] isKindOfClass:[NSString class]]) {
                    finish = inc[@"reason"];
                }
                text = [CPPetAI extractResponsesText:d];
            } else {
                id choices = d[@"choices"];
                if ([choices isKindOfClass:[NSArray class]] && [(NSArray *)choices count] > 0) {
                    id c0 = ((NSArray *)choices)[0];
                    if ([c0 isKindOfClass:[NSDictionary class]] && [((NSDictionary *)c0)[@"finish_reason"] isKindOfClass:[NSString class]]) {
                        finish = ((NSDictionary *)c0)[@"finish_reason"];
                    }
                    id msg = [c0 isKindOfClass:[NSDictionary class]] ? ((NSDictionary *)c0)[@"message"] : nil;
                    if ([msg isKindOfClass:[NSDictionary class]]) {
                        id content = ((NSDictionary *)msg)[@"content"];
                        text = [CPPetAI extractTextFromContent:content];
                    }
                }
            }
            CPSetAIFinish(finish);

            NSString *fl = finish.lowercaseString ?: @"";
            BOOL truncated = ([fl isEqualToString:@"length"] || [fl isEqualToString:@"max_tokens"]
                              || [fl isEqualToString:@"max_output_tokens"] || [fl isEqualToString:@"incomplete"]
                              || [fl isEqualToString:@"max_tokens_reached"]);

            if (truncated) {
                // 被截断了：加大 maxTokens 重试一次，仍然截断就报错（绝不把半截文本当成功返回）
                if (maxTokens < 8192 && attempt < 2) {
                    NSInteger next = maxTokens * 2;
                    if (next > 8192) next = 8192;
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                        [wself cp_sendForModel:model system:systemPrompt user:userPrompt
                                     maxTokens:next attempt:attempt + 1
                                 origMaxTokens:origMaxTokens review:review completion:completion];
                    });
                    return;
                }
                done(nil, @"输出被截断（达到 max_tokens 上限）");
                return;
            }

            if (![text isKindOfClass:[NSString class]] || ((NSString *)text).length == 0) {
                done(nil, @"模型没有返回文本");
                return;
            }
            NSString *t2 = [(NSString *)text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (t2.length > 2) {
                unichar first = [t2 characterAtIndex:0];
                unichar last = [t2 characterAtIndex:t2.length - 1];
                if ((first == '"' && last == '"') || (first == 0x201C && last == 0x201D)) {
                    t2 = [t2 substringWithRange:NSMakeRange(1, t2.length - 2)];
                }
            }
            done(t2, nil);
            } @catch (id ex) {
                CPSetAIStep(@"parse-exception");
                done(nil, @"响应解析失败");
            }
        }];
    if (review && ![review canSend]) { [task cancel]; return; }
    review.task = task;
    [task resume];
}

+ (nullable NSString *)extractTextFromContent:(id)content {
    if ([content isKindOfClass:[NSString class]]) return (NSString *)content;
    if ([content isKindOfClass:[NSArray class]]) {
        NSMutableString *acc = [NSMutableString string];
        for (id part in (NSArray *)content) {
            if ([part isKindOfClass:[NSString class]]) { [acc appendString:(NSString *)part]; continue; }
            if (![part isKindOfClass:[NSDictionary class]]) continue;
            id txt = ((NSDictionary *)part)[@"text"];
            if ([txt isKindOfClass:[NSString class]]) [acc appendString:(NSString *)txt];
        }
        return acc.length > 0 ? acc : nil;
    }
    if ([content isKindOfClass:[NSDictionary class]]) {
        id txt = ((NSDictionary *)content)[@"text"];
        return [txt isKindOfClass:[NSString class]] ? (NSString *)txt : nil;
    }
    return nil;
}

+ (nullable NSString *)extractResponsesText:(NSDictionary *)d {
    id top = d[@"output_text"];
    if ([top isKindOfClass:[NSString class]] && ((NSString *)top).length > 0) return top;
    id output = d[@"output"];
    if (![output isKindOfClass:[NSArray class]]) return nil;
    NSMutableString *acc = [NSMutableString string];
    for (id item in (NSArray *)output) {
        if (![item isKindOfClass:[NSDictionary class]]) continue;
        id content = ((NSDictionary *)item)[@"content"];
        if ([content isKindOfClass:[NSArray class]]) {
            for (id part in (NSArray *)content) {
                if (![part isKindOfClass:[NSDictionary class]]) continue;
                id txt = ((NSDictionary *)part)[@"text"];
                if ([txt isKindOfClass:[NSString class]]) [acc appendString:(NSString *)txt];
            }
        } else if ([content isKindOfClass:[NSString class]]) {
            [acc appendString:(NSString *)content];
        }
    }
    return acc.length > 0 ? acc : nil;
}

@end
