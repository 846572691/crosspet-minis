// CPPetModel.m — CrossPet Minis
// Reads Minis' provider-config.json (+ minis.db as fallback), watches the
// notifications the app posts when a session model changes, and maps the
// active model to one of the CrossPet characters.

#import "CPPet.h"
#import <sqlite3.h>
#import "CPUsageLedger.h"
#import "CPRootQuery.h"
#import "CPProviderDB.h"

NSString * const CPModelDidChangeNotification = @"CPModelDidChangeNotification";
NSString * const CPModelBusyNotification = @"CPModelBusyNotification";
NSString * const CPModelLoopEndedNotification = @"CPModelLoopEndedNotification";
NSString * const CPWorkPhaseNotification = @"CPWorkPhase";
NSString * const CPUserPromptNotification = @"CPUserPrompt";
NSString * const CPSettledTurnNotification = @"CPSettledTurn";

#pragma mark - JSON helpers

static NSDictionary *CPDict(id obj) { return [obj isKindOfClass:[NSDictionary class]] ? (NSDictionary *)obj : nil; }
static NSArray *CPArray(id obj) { return [obj isKindOfClass:[NSArray class]] ? (NSArray *)obj : nil; }
static NSString *CPStr(id obj) { return [obj isKindOfClass:[NSString class]] ? (NSString *)obj : nil; }

// ModelEntry encodes its LLMModel under "model" (CodingKeys maps baseModel -> "model");
// "baseModel" is only a legacy/fallback spelling.
static NSDictionary *CPEntryModel(NSDictionary *entry) {
    NSDictionary *m = CPDict(entry[@"model"]);
    if (m == nil) m = CPDict(entry[@"baseModel"]);
    return m ?: @{};
}

static BOOL CPContains(NSString *haystack, NSString *needle) {
    if (haystack.length == 0 || needle.length == 0) return NO;
    return [haystack rangeOfString:needle].location != NSNotFound;
}

#pragma mark - CPPetModelInfo

@implementation CPPetModelInfo

- (NSString *)shortLabel {
    NSString *raw = self.displayName.length > 0 ? self.displayName : self.modelId;
    if (raw.length == 0) return @"未知模型";
    NSString *s = raw;
    // 1) 取最后一段（去掉 provider/ 前缀）
    NSRange slash = [s rangeOfString:@"/" options:NSBackwardsSearch];
    if (slash.location != NSNotFound && slash.location + 1 < s.length) s = [s substringFromIndex:slash.location + 1];
    // 2) 去掉括号里的备注：(Preview) (2024-08-06) 等
    NSRegularExpression *br = [NSRegularExpression regularExpressionWithPattern:@"[\\(（\\[【][^\\)）\\]】]*[\\)）\\]】]" options:0 error:nil];
    s = [br stringByReplacingMatchesInString:s options:0 range:NSMakeRange(0, s.length) withTemplate:@""];
    // 3) 按分隔符拆词，丢掉版本号 / 日期 / 状态词，只保留模型名本身
    NSCharacterSet *seps = [NSCharacterSet characterSetWithCharactersInString:@" -_·|:,"];
    NSArray *tokens = [s componentsSeparatedByCharactersInSet:seps];
    NSSet *noise = [NSSet setWithArray:@[@"preview", @"latest", @"exp", @"experimental", @"beta", @"alpha",
                                         @"thinking", @"instruct", @"reasoning", @"online", @"free",
                                         @"dev", @"stable", @"turbo"]];
    NSRegularExpression *ver = [NSRegularExpression regularExpressionWithPattern:@"^[vV]?[0-9]+(\\.[0-9]+)*([a-zA-Z]{1,2})?$" options:0 error:nil];
    NSMutableArray *kept = [NSMutableArray array];
    for (NSString *tk in tokens) {
        if (tk.length == 0) continue;
        if ([ver firstMatchInString:tk options:0 range:NSMakeRange(0, tk.length)] != nil) continue;
        if ([noise containsObject:tk.lowercaseString]) continue;
        [kept addObject:tk];
    }
    if (kept.count == 0) return raw;
    return [kept componentsJoinedByString:@" "];
}

- (BOOL)isSameSelectionAs:(CPPetModelInfo *)other {
    if (other == nil) return NO;
    if (!((self.modelId == other.modelId) || [self.modelId isEqualToString:other.modelId ?: @""])) return NO;
    if (![(self.instanceId ?: @"") isEqual:(other.instanceId ?: @"")]) return NO;
    if (!((self.entryKey == other.entryKey) || [self.entryKey isEqualToString:other.entryKey ?: @""])) return NO;
    if (!((self.displayName == other.displayName) || [self.displayName isEqualToString:other.displayName ?: @""])) return NO;
    if (!((self.characterId == other.characterId) || [self.characterId isEqualToString:other.characterId ?: @""])) return NO;
    return YES;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@ model=%@ display=%@ char=%@ provider=%@/%@ inst=%@ session=%@ source=%@>",
            NSStringFromClass(self.class), self.modelId, self.displayName, self.characterId,
            self.provider, self.providerType, self.instanceLabel, self.sessionId, self.source];
}

@end

#pragma mark - Model → character mapping (port of crosspet character_for_model)

NSString *CPCharacterForModel(NSString *modelId, NSString *displayName, NSString *provider, NSString *providerType) {
    NSString *rawModel = modelId.lowercaseString ?: @"";
    NSString *m = [NSString stringWithFormat:@"%@ %@", rawModel, displayName.lowercaseString ?: @""];

    // 1) model name (same precedence as crosspet's character_for_model())
    if (CPContains(m, @"glm") || CPContains(m, @"zhipu") || CPContains(m, @"chatglm") || CPContains(m, @"z.ai") || CPContains(m, @"zai-") || CPContains(m, @"bigmodel")) return @"glm";
    if (CPContains(m, @"qwen") || CPContains(m, @"dashscope") || CPContains(m, @"bailian") || CPContains(m, @"tongyi") || [rawModel isEqualToString:@"coder-model"]) return @"qwen";
    if (CPContains(m, @"kimi") || CPContains(m, @"moonshot")) return @"kimi";
    if (CPContains(m, @"doubao")) return @"doubao";
    if (CPContains(m, @"minimax") || [rawModel hasPrefix:@"abab"]) return @"minimax";
    if (CPContains(m, @"grok")) return @"grok";
    if (CPContains(m, @"deepseek")) return @"deepseek";
    if (CPContains(m, @"claude") || CPContains(m, @"anthropic") || CPContains(m, @"sonnet") || CPContains(m, @"opus") || CPContains(m, @"haiku")) return @"claude";
    if (CPContains(m, @"gemini")) return @"gemini";
    if ([rawModel hasPrefix:@"gpt"] || [rawModel hasPrefix:@"o1"] || [rawModel hasPrefix:@"o3"] || [rawModel hasPrefix:@"o4"] || [rawModel hasPrefix:@"o5"] || [rawModel hasPrefix:@"codex"] || [rawModel hasPrefix:@"chatgpt"] || CPContains(m, @"openai")) return @"gpt";

    // 2) LLMModel.provider (display string, e.g. "Anthropic", "Google", "xAI")
    NSString *p = provider.lowercaseString ?: @"";
    if (p.length > 0) {
        if (CPContains(p, @"anthropic")) return @"claude";
        if (CPContains(p, @"google") || CPContains(p, @"gemini")) return @"gemini";
        if (CPContains(p, @"xai") || CPContains(p, @"x.ai") || CPContains(p, @"grok")) return @"grok";
        if (CPContains(p, @"moonshot") || CPContains(p, @"kimi")) return @"kimi";
        if (CPContains(p, @"deepseek")) return @"deepseek";
        if (CPContains(p, @"zhipu") || CPContains(p, @"z.ai") || CPContains(p, @"glm")) return @"glm";
        if (CPContains(p, @"qwen") || CPContains(p, @"alibaba") || CPContains(p, @"dashscope")) return @"qwen";
        if (CPContains(p, @"minimax")) return @"minimax";
        if (CPContains(p, @"doubao") || CPContains(p, @"volcengine") || CPContains(p, @"bytedance")) return @"doubao";
        if (CPContains(p, @"openai")) return @"gpt";
    }

    // 3) ProviderType.rawValue
    NSString *t = [(providerType.lowercaseString ?: @"") stringByReplacingOccurrencesOfString:@"-" withString:@""];
    if (t.length > 0) {
        if ([t isEqualToString:@"anthropic"]) return @"claude";
        if ([t isEqualToString:@"gemini"] || [t isEqualToString:@"antigravity"]) return @"gemini";
        if ([t isEqualToString:@"xai"]) return @"grok";
        if ([t isEqualToString:@"kimicode"]) return @"kimi";
        if ([t isEqualToString:@"openai"] || [t isEqualToString:@"openairesponses"]) return @"gpt";
    }
    return nil;
}

#pragma mark - CPModelMonitor

@interface CPModelMonitor () {
    NSDictionary *_config;                                  // last parsed provider-config.json
    NSString *_activeSessionId;
    NSString *_titleModel;
    CPPetModelInfo *_current;
    BOOL _hasConfig;
    BOOL _started;
    BOOL _refreshScheduled;
    sqlite3 *_db;
    NSTimer *_pollTimer;
    NSArray *_lastTopProbe;
    int _observedVersion;
    NSMutableOrderedSet<NSString *> *_toRecheck;
    NSMutableSet<NSString *> *_reading, *_again;
    NSMutableDictionary<NSString *,NSNumber *> *_attempts;
    NSTimeInterval _latestPromptAt;
    NSTimeInterval _lastConfigMTime;
    NSTimeInterval _bootTime;
    int _lastProviderDBVersion;
    dispatch_queue_t _ledgerQueue;
    sqlite3 *_ledgerDB;
    NSMutableDictionary<NSString *, CPUsageLedger *> *_ledgers;
    NSMutableDictionary<NSString *, NSString *> *_lastPhases;
    NSMutableDictionary<NSString *, NSString *> *_lastPrompts;
    NSMutableSet<NSString *> *_observedSessions;
}
@property (nonatomic, strong, readwrite) CPPetModelInfo *current;
@end

#pragma mark Draft header model fallback (Bot keeps a draft pick in VM memory only)

static BOOL CPMatchesTitleText(NSString *t, NSString *c) {
    if (t.length == 0 || c.length < 4 || t.length < c.length || t.length > 64) return NO;
    NSRange r = [t rangeOfString:c options:NSCaseInsensitiveSearch];
    if (r.location == NSNotFound) return NO;
    NSUInteger prefix = r.location, suffix = t.length - (r.location + r.length);
    return prefix <= 3 && suffix <= 6;
}

static void CPGatherHeaderTexts(id node, NSMutableArray<NSString *> *out, CGFloat maxY, UIWindow *win, int depth, NSInteger *budget) {
    if (node == nil || depth > 14 || *budget <= 0) return;
    (*budget)--;
    if ([node isKindOfClass:UIView.class]) {
        UIView *v = (UIView *)node;
        if (v.hidden || v.alpha < 0.02) return;
        if ([v isKindOfClass:UIScrollView.class]) return; // never read the chat transcript
        NSString *t = nil;
        if ([v isKindOfClass:UILabel.class]) t = ((UILabel *)v).text;
        else if ([v isKindOfClass:UITextView.class]) t = ((UITextView *)v).text;
        if (t.length == 0) t = v.accessibilityLabel;
        if (t.length > 0 && t.length <= 64) {
            CGRect r = [v convertRect:v.bounds toView:win];
            if (r.origin.y < maxY) [out addObject:t];
        }
        for (UIView *sv in v.subviews) CPGatherHeaderTexts(sv, out, maxY, win, depth + 1, budget);
    }
    @try {
        if ([node respondsToSelector:@selector(accessibilityElements)]) {
            NSArray *els = [node accessibilityElements];
            for (id e in els) {
                NSString *lab = [e respondsToSelector:@selector(accessibilityLabel)] ? [e accessibilityLabel] : nil;
                if (lab.length > 0 && lab.length <= 64 && [e respondsToSelector:@selector(accessibilityFrame)]) {
                    CGRect f = [e accessibilityFrame];
                    if (f.size.width > 0 && f.origin.y < maxY) [out addObject:lab];
                }
                CPGatherHeaderTexts(e, out, maxY, win, depth + 1, budget);
            }
        }
    } @catch (id ex) { }
}

@implementation CPModelMonitor

+ (instancetype)shared {
    static CPModelMonitor *m = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ m = [[CPModelMonitor alloc] init]; });
    return m;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _bootTime = [NSDate date].timeIntervalSince1970;
        _ledgerQueue = dispatch_queue_create("com.crosspet.minis.ledger", DISPATCH_QUEUE_SERIAL);
        _observedVersion=-1;
        _toRecheck=[NSMutableOrderedSet orderedSet]; _attempts=[NSMutableDictionary dictionary];
        _reading=[NSMutableSet set]; _again=[NSMutableSet set];
        _ledgers = [NSMutableDictionary dictionary];
        _lastPhases = [NSMutableDictionary dictionary];
        _lastPrompts = [NSMutableDictionary dictionary];
        _observedSessions = [NSMutableSet set];
    }
    return self;
}

- (BOOL)hasConfig { return _hasConfig; }

#pragma mark Paths

static NSString *CPMinisChatDir(void) {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/MinisChat"];
}
static NSString *CPProviderConfigPath(void) {
    return [CPMinisChatDir() stringByAppendingPathComponent:@"provider-config.json"];
}
static NSString *CPMinisDBPath(void) {
    return [CPMinisChatDir() stringByAppendingPathComponent:@"minis.db"];
}

static void CPOnMain(dispatch_block_t block) {
    if ([NSThread isMainThread]) block();
    else dispatch_async(dispatch_get_main_queue(), block);
}

#pragma mark SQLite helpers

- (sqlite3 *)db {
    if (_db != NULL) return _db;
    NSString *path = CPMinisDBPath();
    if (![[NSFileManager defaultManager] fileExistsAtPath:path]) return NULL;
    sqlite3 *h = NULL;
    if (sqlite3_open_v2(path.fileSystemRepresentation, &h, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX, NULL) != SQLITE_OK) {
        if (h) sqlite3_close_v2(h);
        return NULL;
    }
    sqlite3_busy_timeout(h, 60);
    _db = h;
    return _db;
}

- (NSString *)dbSingleText:(NSString *)sql arg:(NSString *)arg {
    sqlite3 *db = [self db];
    if (db == NULL) return nil;
    sqlite3_stmt *st = NULL;
    NSString *out = nil;
    if (sqlite3_prepare_v2(db, sql.UTF8String, -1, &st, NULL) == SQLITE_OK) {
        if (arg) sqlite3_bind_text(st, 1, arg.UTF8String, -1, SQLITE_TRANSIENT);
        if (sqlite3_step(st) == SQLITE_ROW) {
            const unsigned char *t = sqlite3_column_text(st, 0);
            if (t != NULL) out = [NSString stringWithUTF8String:(const char *)t];
        }
        sqlite3_finalize(st);
    }
    return out;
}

- (NSString *)latestSessionIdFromDB {
    return [self topSessionProbe].firstObject;
}

- (NSString *)sessionModelIdFromDB:(NSString *)sid {
    return [self dbSingleText:@"SELECT model_id FROM sessions WHERE id = ?" arg:sid];
}

// v1.10 吃 token：把某会话所有消息的 token_usage 加起来（input + output + cache 写/读）。
// Minis 侧 StoredTokenUsage 的字段名是 inputTokens / outputTokens / cacheCreationTokens / cacheReadTokens，
// 也兼容老版本的 cacheReadInputTokens / cacheWriteInputTokens 别名。copied 行跳过（复制会话重复计）。
static long long CPUsageNum(NSDictionary *d, NSArray<NSString *> *keys) {
    for (NSString *k in keys) {
        id v = d[k];
        if ([v isKindOfClass:[NSNumber class]]) return [(NSNumber *)v longLongValue];
        if ([v isKindOfClass:[NSString class]]) return [(NSString *)v longLongValue];
    }
    return 0;
}

- (long long)tokenUsageForSession:(NSString *)sid {
    if (sid.length == 0) return 0;
    sqlite3 *db = [self db];
    if (db == NULL) return 0;
    sqlite3_stmt *st = NULL;
    long long total = 0;
    const char *sql = "SELECT token_usage FROM messages WHERE session_id = ? AND token_usage IS NOT NULL";
    if (sqlite3_prepare_v2(db, sql, -1, &st, NULL) == SQLITE_OK) {
        sqlite3_bind_text(st, 1, sid.UTF8String, -1, SQLITE_TRANSIENT);
        while (sqlite3_step(st) == SQLITE_ROW) {
            const unsigned char *t = sqlite3_column_text(st, 0);
            if (t == NULL) continue;
            NSData *data = [NSData dataWithBytes:t length:strlen((const char *)t)];
            id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
            if (![obj isKindOfClass:[NSDictionary class]]) continue;
            NSDictionary *u = (NSDictionary *)obj;
            id copied = u[@"copied"];
            if ([copied isKindOfClass:[NSNumber class]] && [copied boolValue]) continue;
            long long in_  = CPUsageNum(u, @[@"inputTokens", @"input"]);
            long long out  = CPUsageNum(u, @[@"outputTokens", @"output"]);
            long long cw   = CPUsageNum(u, @[@"cacheCreationTokens", @"cacheWrite", @"cacheWriteInputTokens"]);
            long long cr   = CPUsageNum(u, @[@"cacheReadTokens", @"cacheRead", @"cacheReadInputTokens"]);
            total += in_ + out + cw + cr;
        }
        sqlite3_finalize(st);
    }
    return total;
}

// v1.27: parts_json 里提取纯文本（{"type":"text","text":"..."} 数组，兼容嵌套）
static void CPCollectPartsText(id obj, NSMutableString *out) {
    if ([obj isKindOfClass:[NSArray class]]) {
        for (id x in (NSArray *)obj) CPCollectPartsText(x, out);
    } else if ([obj isKindOfClass:[NSDictionary class]]) {
        NSDictionary *d = (NSDictionary *)obj;
        NSString *type = [d[@"type"] isKindOfClass:[NSString class]] ? d[@"type"] : nil;
        id tx = d[@"text"];
        if ([tx isKindOfClass:[NSString class]] && (type == nil || [type isEqualToString:@"text"])) {
            if (out.length > 0) [out appendString:@"\n"];
            [out appendString:(NSString *)tx];
            return;
        }
        for (id k in d) {
            if ([k isEqual:@"text"]) continue;
            CPCollectPartsText(d[k], out);
        }
    }
}

- (NSString *)latestUserMessageForSession:(NSString *)sid outId:(NSString **)outId {
    if (sid.length == 0) return nil;
    sqlite3 *db = [self db];
    if (db == NULL) return nil;
    sqlite3_stmt *st = NULL;
    NSString *text = nil;
    const char *sql = "SELECT id, parts_json FROM messages WHERE session_id = ? AND role = 'user' ORDER BY sort_order DESC LIMIT 1";
    if (sqlite3_prepare_v2(db, sql, -1, &st, NULL) == SQLITE_OK) {
        sqlite3_bind_text(st, 1, sid.UTF8String, -1, SQLITE_TRANSIENT);
        if (sqlite3_step(st) == SQLITE_ROW) {
            const unsigned char *idc = sqlite3_column_text(st, 0);
            const unsigned char *pj  = sqlite3_column_text(st, 1);
            if (outId != NULL && idc != NULL) *outId = [NSString stringWithUTF8String:(const char *)idc];
            if (pj != NULL) {
                NSData *d = [NSData dataWithBytes:pj length:strlen((const char *)pj)];
                id obj = [NSJSONSerialization JSONObjectWithData:d options:0 error:NULL];
                NSMutableString *ms = [NSMutableString string];
                CPCollectPartsText(obj, ms);
                text = [ms copy];
            }
        }
        sqlite3_finalize(st);
    }
    return text;
}

- (NSDictionary *)bindingFromDB:(NSString *)sid {
    NSString *json = [self dbSingleText:@"SELECT model_binding FROM sessions WHERE id = ?" arg:sid];
    if (json.length == 0) return nil;
    id obj = [NSJSONSerialization JSONObjectWithData:[json dataUsingEncoding:NSUTF8StringEncoding] options:0 error:NULL];
    return CPDict(obj);
}

#pragma mark Config / entry resolution

- (NSArray<NSDictionary *> *)entries {
    NSArray *a = CPArray(_config[@"modelEntries"]);
    NSMutableArray *out = [NSMutableArray array];
    for (id e in a) if ([e isKindOfClass:[NSDictionary class]]) [out addObject:e];
    return out;
}

- (NSArray<NSDictionary *> *)instances {
    NSArray *a = CPArray(_config[@"instances"]);
    NSMutableArray *out = [NSMutableArray array];
    for (id e in a) if ([e isKindOfClass:[NSDictionary class]]) [out addObject:e];
    return out;
}

/// Bot 1.17 model ids may be stored with an instance prefix (e.g.
/// "minimax-code/MiniMax-M3.1-Flash"), while sessions.model_id may be bare.
static BOOL CPModelIdMatches(NSString *a, NSString *b) {
    if (a.length == 0 || b.length == 0) return NO;
    if ([a isEqualToString:b]) return YES;
    NSString *sa = [@"/" stringByAppendingString:a], *sb = [@"/" stringByAppendingString:b];
    return [b hasSuffix:sa] || [a hasSuffix:sb];
}

/// ref may be a compositeKey "instanceId/modelId", a legacy "instanceId:modelId", or a uuid.
- (NSDictionary *)entryByRef:(NSString *)ref {
    if (ref.length == 0) return nil;
    for (NSDictionary *e in [self entries]) {
        NSString *uuid = CPStr(e[@"uuid"]);
        NSString *inst = CPStr(e[@"providerInstanceId"]);
        NSString *bid = CPStr(CPEntryModel(e)[@"id"]);
        if (uuid.length > 0 && [ref isEqualToString:uuid]) return e;
        if (inst.length > 0 && bid.length > 0) {
            if ([ref isEqualToString:[NSString stringWithFormat:@"%@/%@", inst, bid]]) return e;
            if ([ref isEqualToString:[NSString stringWithFormat:@"%@:%@", inst, bid]]) return e;
            // Providers whose model id already includes an instance prefix can
            // produce "inst/inst/model" or "inst/model" styles in bindings.
            if (CPModelIdMatches(ref, bid)) return e;
            NSString *tail = [ref componentsSeparatedByString:@"/"].lastObject;
            if (tail.length > 0 && CPModelIdMatches(tail, bid)) return e;
        }
    }
    return nil;
}

- (NSDictionary *)entryForModelId:(NSString *)modelId {
    if (modelId.length == 0) return nil;
    for (NSDictionary *e in [self entries]) {
        NSString *bid = CPStr(CPEntryModel(e)[@"id"]);
        if ([modelId isEqualToString:bid ?: @""]) return e;
    }
    for (NSDictionary *e in [self entries]) {
        NSString *bid = CPStr(CPEntryModel(e)[@"id"]);
        if (CPModelIdMatches(modelId, bid)) return e;
    }
    return nil;
}

/// Bot 1.17 switches models with `UPDATE sessions SET model_id = ?`, leaving
/// the old provider_session_bindings row untouched. Read sessions.model_id
/// first, then fall back to an explicit binding.
- (NSDictionary *)entryForSession:(NSString *)sid source:(NSString **)outSource {
    if (sid.length == 0) return nil;
    NSString *mid = [self sessionModelIdFromDB:sid];
    NSDictionary *byModel = [self entryForModelId:mid];
    if (byModel != nil) { if (outSource) *outSource = @"session-model_id"; return byModel; }
    NSDictionary *binding = nil;
    NSDictionary *bindings = CPDict(_config[@"sessionBindings"]);
    if (bindings != nil) {
        NSDictionary *b = CPDict(bindings[sid]);
        if (b != nil) binding = b;
    }
    if (binding == nil) binding = [self bindingFromDB:sid];
    if (binding != nil) {
        NSDictionary *src = CPDict(binding[@"primarySource"]);
        NSString *ref = nil;
        NSDictionary *direct = CPDict(src[@"directEntry"]);
        NSDictionary *group = CPDict(src[@"group"]);
        if (direct != nil) ref = CPStr(direct[@"compositeKey"]) ?: CPStr(direct[@"modelEntryId"]);
        else if (group != nil) ref = CPStr(group[@"resolvedEntryId"]);
        NSDictionary *e = [self entryByRef:ref];
        if (e != nil) { if (outSource) *outSource = @"binding"; return e; }
    }
    return nil;
}

/// Disabled providers and hidden entries must not win fallback selection.
- (BOOL)entryUsable:(NSDictionary *)e {
    if (e == nil || [e[@"isHidden"] boolValue]) return NO;
    NSString *inst = CPStr(e[@"providerInstanceId"]);
    for (NSDictionary *i in [self instances]) {
        if ([inst isEqualToString:CPStr(i[@"id"]) ?: @""]) {
            id en = i[@"isEnabled"];
            return en == nil || [en boolValue];
        }
    }
    return YES;
}

/// Last resort: the default primary group's first usable member, else any entry.
- (NSDictionary *)fallbackEntry:(NSString **)outSource {
    NSArray *groups = CPArray(_config[@"modelGroups"]);
    NSString *gid = CPStr(_config[@"defaultPrimaryGroupId"]);
    NSDictionary *group = nil;
    for (id g in groups) {
        if ([g isKindOfClass:[NSDictionary class]] && gid.length > 0 && [gid isEqualToString:CPStr(g[@"id"]) ?: @""]) { group = g; break; }
    }
    if (group == nil && groups.count > 0 && [groups.firstObject isKindOfClass:[NSDictionary class]]) group = groups.firstObject;
    if (group != nil) {
        for (id ref in CPArray(group[@"memberEntryIds"])) {
            NSDictionary *e = [self entryByRef:CPStr(ref)];
            if ([self entryUsable:e]) { if (outSource) *outSource = @"default-group"; return e; }
        }
    }
    NSArray *all = [self entries];
    for (NSDictionary *e in all) {
        if (![self entryUsable:e]) continue;
        if (outSource) *outSource = @"first-entry";
        return e;
    }
    if (outSource) *outSource = all.count ? @"first-entry-hidden" : @"none";
    return all.firstObject;
}

- (CPPetModelInfo *)infoFromEntry:(NSDictionary *)entry sessionId:(NSString *)sid source:(NSString *)source {
    CPPetModelInfo *info = [[CPPetModelInfo alloc] init];
    NSDictionary *bm = CPEntryModel(entry) ?: @{};
    NSDictionary *ov = CPDict(entry[@"overrides"]) ?: @{};
    NSString *instId = CPStr(entry[@"providerInstanceId"]) ?: @"";
    NSString *modelId = CPStr(bm[@"id"]) ?: @"";
    NSString *display = CPStr(ov[@"displayName"]) ?: CPStr(bm[@"displayName"]) ?: modelId;

    info.sessionId = sid;
    info.entryKey = (instId.length > 0 && modelId.length > 0) ? [NSString stringWithFormat:@"%@/%@", instId, modelId] : CPStr(entry[@"uuid"]);
    info.modelId = modelId;
    info.displayName = display;
    info.provider = CPStr(bm[@"provider"]) ?: @"";
    info.instanceId = instId;
    info.source = source;

    NSString *label = nil, *ptype = nil;
    for (NSDictionary *inst in [self instances]) {
        if ([instId isEqualToString:CPStr(inst[@"id"]) ?: @""]) {
            label = CPStr(inst[@"label"]);
            ptype = CPStr(inst[@"providerType"]);
            break;
        }
    }
    info.instanceLabel = label ?: @"";
    info.providerType = ptype ?: @"";
    info.characterId = CPCharacterForModel(modelId, display, info.provider, info.providerType);
    return info;
}


#pragma mark Verified root sessions and settled ledgers

- (BOOL)isRootSession:(NSString *)sid {
    return CPIsRoot([self db],sid.UTF8String)==1;
}

/// New-chat draft sessions have a draft id before they are persisted.
- (BOOL)isDraftSession:(NSString *)sid {
    return sid.length > 0 && CPIsDraftSession([self db], sid.UTF8String)==1;
}

/// SQLite is authoritative; merge draft bindings that exist only in the JSON mirror.
- (NSDictionary *)loadMergedConfig {
    NSDictionary *dbConfig = CPLoadProviderConfigFromDB();
    NSDictionary *jsonCfg = nil;
    NSData *data = [NSData dataWithContentsOfFile:CPProviderConfigPath()];
    if (data.length > 0) {
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        jsonCfg = CPDict(obj);
    }
    if (dbConfig == nil) return jsonCfg;
    NSDictionary *jb = jsonCfg ? CPDict(jsonCfg[@"sessionBindings"]) : nil;
    if (jb == nil) return dbConfig;
    NSMutableDictionary *merged = [dbConfig mutableCopy];
    NSMutableDictionary *bindings = [CPDict(dbConfig[@"sessionBindings"]) mutableCopy] ?: [NSMutableDictionary dictionary];
    for (NSString *k in jb) if (bindings[k] == nil && CPDict(jb[k]) != nil) bindings[k] = jb[k];
    merged[@"sessionBindings"] = bindings;
    return merged;
}

// Owned exclusively by _ledgerQueue. A failed read never advances receipts.
- (sqlite3 *)ledgerDB {
    if (_ledgerDB != NULL) return _ledgerDB;
    NSString *path = CPMinisDBPath();
    if (![[NSFileManager defaultManager] fileExistsAtPath:path]) return NULL;
    sqlite3 *h = NULL;
    if (sqlite3_open_v2(path.fileSystemRepresentation, &h, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX, NULL) != SQLITE_OK) {
        if (h) sqlite3_close_v2(h);
        return NULL;
    }
    sqlite3_busy_timeout(h, 300);
    _ledgerDB = h;
    return _ledgerDB;
}

- (CPPetModelInfo *)infoForLedgerRow:(NSDictionary *)row sessionId:(NSString *)sid {
    NSString *model = CPStr(row[@"model"]) ?: @"";
    NSString *inst = CPStr(row[@"instance"]) ?: @"";
    NSString *type = CPStr(row[@"type"]) ?: @"";
    NSString *display = CPStr(row[@"display"]) ?: @"";
    NSDictionary *entry = nil;
    for (NSDictionary *e in [self entries]) {
        if ([inst isEqual:CPStr(e[@"providerInstanceId"]) ?: @""] &&
            [model isEqual:CPStr(CPEntryModel(e)[@"id"]) ?: @""]) { entry = e; break; }
    }
    CPPetModelInfo *info = entry ? [self infoFromEntry:entry sessionId:sid source:@"settled-turn"] : nil;
    if (info == nil) {
        info = [[CPPetModelInfo alloc] init];
        info.sessionId = sid;
        info.entryKey = (inst.length && model.length) ? [NSString stringWithFormat:@"%@/%@", inst, model] : model;
        info.modelId = model;
        info.provider = @"";
        info.instanceId = inst;
        info.source = @"settled-turn";
    }
    if (display.length > 0) info.displayName = display;
    else if (info.displayName.length == 0) info.displayName = model;
    if (type.length > 0) info.providerType = type;
    if (info.instanceLabel.length == 0) {
        for (NSDictionary *i in [self instances]) {
            if ([inst isEqual:CPStr(i[@"id"]) ?: @""]) { info.instanceLabel = CPStr(i[@"label"]) ?: @""; break; }
        }
    }
    info.characterId = CPCharacterForModel(info.modelId, info.displayName, info.provider, info.providerType);
    return info;
}

// Main owns the pending set. Keep at most one read and one dirty bit per root.
- (void)retryRead:(NSString *)sid {
    NSInteger n=[_attempts[sid] integerValue];
    if (n>=4) return; // A fresh database revision or host event can start another cycle.
    _attempts[sid]=@(n+1); [_toRecheck addObject:sid];
}
- (void)observeSession:(NSString *)sid {
    if (!sid.length) return;
    if ([_reading containsObject:sid]) { [_again addObject:sid]; return; }
    NSString *key=[sid copy];
    [_reading addObject:key]; [_toRecheck removeObject:key];
    dispatch_async(_ledgerQueue, ^{
        sqlite3 *db=[self ledgerDB];
        int root=CPIsRoot(db,key.UTF8String);
        CPUsageLedger *ledger=self->_ledgers[key];
        if (root==1 && !ledger) {
            self->_ledgers[key]=ledger=[[CPUsageLedger alloc] initWithStart:self->_bootTime];
        }
        NSArray *settled=root==1 ? [ledger read:db session:key settle:YES] : nil;
        NSString *phase=ledger.phase ?: @"", *promptID=ledger.promptID ?: @"", *tone=ledger.tone ?: @"";
        NSTimeInterval promptAt=ledger.promptAt;
        dispatch_async(dispatch_get_main_queue(), ^{
            [self->_reading removeObject:key];
            if (root==0) {
                [self->_observedSessions removeObject:key]; [self->_attempts removeObjectForKey:key];
            } else if (!settled) [self retryRead:key];
            else {
                [self->_observedSessions addObject:key]; [self->_attempts removeObjectForKey:key];
                [self applyLedgerEvents:settled phase:phase prompt:promptID tone:tone promptAt:promptAt session:key];
            }
            if ([self->_again containsObject:key]) {
                [self->_again removeObject:key]; [self observeSession:key];
            }
        });
    });
}

- (void)applyLedgerEvents:(NSArray *)settled phase:(NSString *)phase prompt:(NSString *)promptID
                     tone:(NSString *)tone promptAt:(NSTimeInterval)promptAt session:(NSString *)sid {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    BOOL newPrompt = NO;
    if (promptID.length > 0) {
        NSString *oldPrompt = _lastPrompts[sid];
        if (![promptID isEqualToString:oldPrompt ?: @""]) {
            _lastPrompts[sid] = promptID;
            BOOL bootPrompt = oldPrompt == nil && promptAt > 0 && promptAt < _bootTime - 1.0;
            newPrompt = !bootPrompt;
        }
    }
    BOOL appActive = [UIApplication sharedApplication].applicationState == UIApplicationStateActive;
    BOOL switched = NO;
    if (newPrompt && promptAt<_latestPromptAt) newPrompt=NO;
    if (newPrompt) _latestPromptAt=promptAt;
    if (newPrompt && appActive && ![_current.sessionId ?: @"" isEqualToString:sid] && [self isRootSession:sid]) {
        // Only a fresh user prompt can move the pet to another conversation;
        // background tool commits, retries and metadata updates cannot.
        _activeSessionId = [sid copy];
        [self refreshNow];
        switched = [_current.sessionId isEqual:sid];
    }
    NSString *oldPhase = _lastPhases[sid] ?: @"";
    if (![phase isEqualToString:oldPhase] || (switched && phase.length > 0)) {
        _lastPhases[sid] = phase;
        [nc postNotificationName:CPWorkPhaseNotification object:phase userInfo:@{@"sessionId": sid}];
    }
    if (newPrompt && tone.length > 0) {
        // Deliver the cue after the model change; never send a transcript.
        dispatch_async(dispatch_get_main_queue(), ^{
            [nc postNotificationName:CPUserPromptNotification object:tone userInfo:@{@"sessionId": sid, @"promptId": promptID}];
        });
    }
    if (settled.count > 0) {
        for (NSDictionary *g in settled) {
            NSDictionary *row = g[@"row"];
            if (![row isKindOfClass:NSDictionary.class]) continue;
            CPPetModelInfo *info = [self infoForLedgerRow:row sessionId:sid];
            BOOL active = [sid isEqualToString:_current.sessionId ?: @""] &&
                ![g[@"correction"] boolValue] && !phase.length;
            [nc postNotificationName:CPSettledTurnNotification object:info userInfo:@{
                @"active": @(active), @"failed": @([g[@"failed"] boolValue]),
                @"credit": @([g[@"credit"] boolValue]), @"tokens": @([g[@"tokens"] longLongValue]),
                @"sessionId": sid
            }];
        }
        // Refresh after real receipts exist.
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:CPModelLoopEndedNotification object:sid];
        });
    }
}

- (void)refreshFromHeaderTitle {
    UIApplication *app = UIApplication.sharedApplication;
    if (app.applicationState != UIApplicationStateActive) return;
    UIWindow *key = nil;
    for (UIScene *sc in app.connectedScenes) {
        if (![sc isKindOfClass:UIWindowScene.class]) continue;
        UIWindowScene *ws = (UIWindowScene *)sc;
        if (ws.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *w in ws.windows) { if (w.isKeyWindow) { key = w; break; } }
        if (key) break;
    }
    if (key == nil || [_config[@"modelEntries"] isKindOfClass:NSArray.class] == NO) return;
    CGFloat maxY = key.bounds.size.height * 0.28;
    NSMutableArray<NSString *> *texts = [NSMutableArray array];
    NSInteger budget = 2500;
    CPGatherHeaderTexts(key, texts, maxY, key, 0, &budget);
    if (texts.count == 0) return;
    NSDictionary *best = nil;
    NSUInteger bestLen = 0;
    NSString *bestTitle = nil;
    for (NSDictionary *e in [self entries]) {
        NSDictionary *m = CPEntryModel(e), *ov = CPDict(e[@"overrides"]);
        for (NSString *c in @[CPStr(ov[@"displayName"]) ?: @"", CPStr(m[@"displayName"]) ?: @"", CPStr(m[@"id"]) ?: @""]) {
            if (c.length < 4) continue;
            for (NSString *t in texts) {
                if (CPMatchesTitleText(t, c) && c.length > bestLen) { best = e; bestLen = c.length; bestTitle = t; }
            }
        }
    }
    if (best == nil) return;
    _titleModel = bestTitle.length > 32 ? [bestTitle substringToIndex:32] : [bestTitle copy];
    CPPetModelInfo *info = [self infoFromEntry:best sessionId:_activeSessionId ?: @"" source:@"title-bar"];
    if (_current != nil && [info isSameSelectionAs:_current]) return;
    self.current = info;
    NSLog(@"[CrossPetMinisBot] header model → %@", info);
    [NSNotificationCenter.defaultCenter postNotificationName:CPModelDidChangeNotification object:info];
    [_lastPhases removeObjectForKey:_activeSessionId ?: @""];
}

#pragma mark Refresh

- (void)refreshNow {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self refreshNow]; });
        return;
    }
    NSDictionary *cfg = [self loadMergedConfig];
    if (cfg != nil) { _config = cfg; _hasConfig = YES; }
    _lastProviderDBVersion = CPProviderDBVersion();

    // Changing a background binding is not proof of a page switch.
    NSString *sid=_activeSessionId;
    int known=CPIsRoot([self db],sid.UTF8String);
    if (known<0) return;
    if (!known && ![self isDraftSession:sid]) sid=[self latestSessionIdFromDB];
    _activeSessionId=[sid copy];

    // 3) resolve the entry
    NSDictionary *entry = nil;
    NSString *source = nil;
    if (sid.length > 0) entry = [self entryForSession:sid source:&source];
    if (entry == nil) entry = [self fallbackEntry:&source];
    if (entry == nil) return;

    CPPetModelInfo *info = [self infoFromEntry:entry sessionId:sid source:source];
    BOOL changedSession = ![(info.sessionId ?: @"") isEqual:(_current.sessionId ?: @"")];
    BOOL changedModel = changedSession || ![info isSameSelectionAs:_current];
    if (changedModel) {
        self.current = info;
        NSLog(@"[CrossPetMinis] active model → %@", info);
        // Already on main: the controller must see the new model before its first phase.
        [NSNotificationCenter.defaultCenter postNotificationName:CPModelDidChangeNotification object:info];
        [_lastPhases removeObjectForKey:sid ?: @""];
        if (sid.length && ![_reading containsObject:sid]) [_toRecheck addObject:sid];
    }
}

- (void)scheduleRefreshAfter:(NSTimeInterval)delay {
    if (_refreshScheduled) return;
    _refreshScheduled = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf->_refreshScheduled = NO;
        [strongSelf refreshNow];
    });
}

- (void)setActiveSession:(NSString *)sessionId {
    CPOnMain(^{
        if (![self isRootSession:sessionId] && ![self isDraftSession:sessionId]) return;
        self->_activeSessionId=[sessionId copy];
        self->_latestPromptAt=NSDate.date.timeIntervalSince1970;
        [self refreshNow]; [self observeSession:sessionId];
    });
}
- (void)visibleSessionChanged:(NSNotification *)n {
    NSString *sid=CPStr(n.userInfo[@"sessionId"]) ?: CPStr(n.object);
    if (sid.length) [self setActiveSession:sid];
}

#pragma mark Notifications

- (void)start {
    if (_started) return;
    _started = YES;
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self selector:@selector(visibleSessionChanged:) name:@"CPVisibleSessionChanged" object:nil];
    [nc addObserver:self selector:@selector(onBindingChanged:) name:@"sessionModelBindingChanged" object:nil];
    [nc addObserver:self selector:@selector(onSessionActivity:) name:@"sessionDidUpdate" object:nil];
    [nc addObserver:self selector:@selector(onSessionCreated:) name:@"sessionDidCreate" object:nil];
    [nc addObserver:self selector:@selector(onLoopEnded:) name:@"sessionAgentLoopDidEnd" object:nil];
    [nc addObserver:self selector:@selector(onAppActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
    __weak typeof(self) weakSelf = self;
    CPOnMain(^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        s->_pollTimer = [NSTimer timerWithTimeInterval:1.5 repeats:YES block:^(NSTimer *t) {
            [weakSelf pollTick];
        }];
        [[NSRunLoop mainRunLoop] addTimer:s->_pollTimer forMode:NSRunLoopCommonModes];
    });
    [self refreshNow];
}

#pragma mark Polling (belt & braces when a notification name drifts)

- (NSArray *)topSessionProbe {
    sqlite3 *db=[self db];
    const char *sql=CPLatestRootQuery(CPLineage(db));
    sqlite3_stmt *st=NULL;
    if (!sql || sqlite3_prepare_v2(db,sql,-1,&st,NULL)!=SQLITE_OK) return nil;
    NSArray *probe=nil;
    int rc=sqlite3_step(st);
    if (rc==SQLITE_ROW) {
        const char *key=(const char *)sqlite3_column_text(st,0);
        NSString *sid=key ? [NSString stringWithUTF8String:key] : nil;
        if (sid.length) probe=@[sid,@(sqlite3_column_double(st,1))];
    } else if (rc==SQLITE_DONE) probe=@[];
    sqlite3_finalize(st);
    return probe;
}

- (void)pollTick {
    [self refreshFromHeaderTitle];
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:CPProviderConfigPath() error:NULL];
    NSTimeInterval mt = [attrs[NSFileModificationDate] timeIntervalSince1970];
    if (mt != _lastConfigMTime) {
        _lastConfigMTime = mt;
        [self scheduleRefreshAfter:0.05];
    }
    // Bot 1.17 SQLite is authoritative: compare DB content directly so a
    // binding write is noticed even when the JSON mirror is collapsed, the
    // sessions row is untouched, or PRAGMA data_version is unavailable.
    NSDictionary *freshDB = [self loadMergedConfig];
    if (freshDB != nil) {
        NSData *oldJSON = [NSJSONSerialization dataWithJSONObject:(_config ?: @{}) options:NSJSONWritingSortedKeys error:NULL];
        NSData *newJSON = [NSJSONSerialization dataWithJSONObject:freshDB options:NSJSONWritingSortedKeys error:NULL];
        if (oldJSON != nil && newJSON != nil && ![oldJSON isEqualToData:newJSON]) {
            _config = freshDB;
            _hasConfig = YES;
            [self refreshNow];
        }
    }
    int dbVersion = CPProviderDBVersion();
    if (dbVersion >= 0 && (dbVersion != _lastProviderDBVersion || _lastProviderDBVersion < 0)) {
        _lastProviderDBVersion = dbVersion;
        [self scheduleRefreshAfter:0.1];
        if (_activeSessionId.length) [self observeSession:_activeSessionId];
    }
    // Same connection every tick. This also sees commits that leave updated_at unchanged.
    int rev=CPDataVersion([self db]);
    if (rev>=0 && rev!=_observedVersion) {
        NSArray *probe=[self topSessionProbe];
        if (probe) {
            _observedVersion=rev;
            if (probe.count && ![_lastTopProbe isEqual:probe]) [self observeSession:probe.firstObject];
            _lastTopProbe=probe;
            if (_activeSessionId.length) [_toRecheck addObject:_activeSessionId];
            for (NSString *sid in _observedSessions) [_toRecheck addObject:sid];
            [self scheduleRefreshAfter:0.2];
        }
    }
    for (NSInteger i=0;i<2 && _toRecheck.count;i++) {
        NSString *sid=_toRecheck.firstObject; [_toRecheck removeObjectAtIndex:0];
        [self observeSession:sid];
    }
}

- (void)onAppActive:(NSNotification *)n {
    CPOnMain(^{
        // Re-read known conversations after suspension; notifications are not
        // queued by the app while it is in the background.
        for (NSString *sid in [self->_observedSessions copy]) [self observeSession:sid];
        if (self->_activeSessionId.length > 0) [self observeSession:self->_activeSessionId];
        [self scheduleRefreshAfter:0.3];
    });
}

- (void)onBindingChanged:(NSNotification *)n {
    NSString *sid = CPStr(n.userInfo[@"sessionId"]) ?: CPStr(n.object);
    CPOnMain(^{
        // A binding change is a deliberate user model switch, not a background
        // commit: follow that root session so the pet changes immediately.
        if (sid.length && ([self isRootSession:sid] || [self isDraftSession:sid]) &&
            [UIApplication sharedApplication].applicationState == UIApplicationStateActive)
            self->_activeSessionId = [sid copy];
        [self observeSession:sid];
        [self scheduleRefreshAfter:0.05];
    });
}

- (void)onSessionActivity:(NSNotification *)n {
    NSString *sid = CPStr(n.object);
    CPOnMain(^{
        // Active-session changes are driven by CPUsageLedger's fresh prompt
        // check below, never by background commits or title edits.
        if (sid.length > 0) [self observeSession:sid];
        [self scheduleRefreshAfter:0.35];
    });
}

- (void)onSessionCreated:(NSNotification *)n {
    NSString *sid = CPStr(n.object);
    CPOnMain(^{
        BOOL appActive = [UIApplication sharedApplication].applicationState == UIApplicationStateActive;
        if (sid.length > 0 && appActive && [self isRootSession:sid] &&
            (!self->_activeSessionId.length || [self isDraftSession:self->_activeSessionId]))
            self->_activeSessionId = [sid copy];
        [self observeSession:sid];
        [self scheduleRefreshAfter:0.3];
    });
}

- (void)onLoopEnded:(NSNotification *)n {
    NSString *sid = CPStr(n.object);
    CPOnMain(^{
        // Detached VMs may belong to background conversations. Observe the
        // database instead of treating this notification as a receipt.
        if (sid.length > 0) [self observeSession:sid];
        [self scheduleRefreshAfter:0.1];
    });
}

#pragma mark Diagnostics

- (NSString *)diagnostics {
    NSString *sid = _activeSessionId ?: @"";
    CPPetModelInfo *c = _current;
    return [NSString stringWithFormat:@"config=%@ entries=%lu bindings=%lu\nsession=%@\nentry=%@\nmodel=%@ (%@)\nprovider=%@ / %@ / %@\nsource=%@\ncharacter=%@\nmodelLabel=%@",
            _hasConfig ? @"ok" : @"none",
            (unsigned long)[self entries].count,
            (unsigned long)[CPDict(_config[@"sessionBindings"]) count],
            sid, c.entryKey ?: @"-", c.modelId ?: @"-", c.displayName ?: @"-",
            c.provider ?: @"-", c.providerType ?: @"-", c.instanceLabel ?: @"-",
            c.source ?: @"-", c.characterId ?: @"-", c ? [c shortLabel] : @"-"];
}
- (NSString *)titleDiagnostics {
    return _titleModel.length ? _titleModel : @"-";
}

@end
