// CPPetModel.m — CrossPet Minis
// Reads Minis' provider-config.json (+ minis.db as fallback), watches the
// notifications the app posts when a session model changes, and maps the
// active model to one of the CrossPet characters.

#import "CPPet.h"
#import <sqlite3.h>
#import "CPUsageLedger.h"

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
    NSMutableDictionary<NSString *, NSString *> *_bindingSigs;
    NSString *_activeSessionId;
    CPPetModelInfo *_current;
    BOOL _hasConfig;
    BOOL _started;
    BOOL _refreshScheduled;
    sqlite3 *_db;
    NSTimer *_pollTimer;
    NSString *_lastTopProbe;
    NSTimeInterval _lastConfigMTime;
    NSTimeInterval _bootTime;
    dispatch_queue_t _ledgerQueue;
    sqlite3 *_ledgerDB;
    NSMutableDictionary<NSString *, CPUsageLedger *> *_ledgers;
    NSMutableDictionary<NSString *, NSString *> *_lastPhases;
    NSMutableDictionary<NSString *, NSString *> *_lastPrompts;
    NSMutableSet<NSString *> *_observedSessions;
}
@property (nonatomic, strong, readwrite) CPPetModelInfo *current;
@end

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
        _bindingSigs = [NSMutableDictionary dictionary];
        _bootTime = [NSDate date].timeIntervalSince1970;
        _ledgerQueue = dispatch_queue_create("com.crosspet.minis.ledger", DISPATCH_QUEUE_SERIAL);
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
    return [self dbSingleText:@"SELECT id FROM sessions ORDER BY updated_at DESC LIMIT 1" arg:nil];
}

- (NSString *)sessionModelIdFromDB:(NSString *)sid {
    return [self dbSingleText:@"SELECT model_id FROM sessions WHERE id = ?" arg:sid];
}

- (BOOL)isTopLevelSession:(NSString *)sid {
    sqlite3 *db = [self db];
    if (db == NULL || sid.length == 0) return YES;
    sqlite3_stmt *st = NULL;
    BOOL top = YES;
    if (sqlite3_prepare_v2(db, "SELECT parent_session_id FROM sessions WHERE id = ?", -1, &st, NULL) == SQLITE_OK) {
        sqlite3_bind_text(st, 1, sid.UTF8String, -1, SQLITE_TRANSIENT);
        if (sqlite3_step(st) == SQLITE_ROW && sqlite3_column_type(st, 0) != SQLITE_NULL) {
            const unsigned char *t = sqlite3_column_text(st, 0);
            if (t != NULL && t[0] != 0) top = NO;
        }
        sqlite3_finalize(st);
    }
    return top;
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
    return nil;
}

/// Resolves the model entry a session is bound to (explicit binding first, then sessions.model_id).
- (NSDictionary *)entryForSession:(NSString *)sid source:(NSString **)outSource {
    if (sid.length == 0) return nil;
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
    NSString *mid = [self sessionModelIdFromDB:sid];
    NSDictionary *e = [self entryForModelId:mid];
    if (e != nil) { if (outSource) *outSource = @"session-model_id"; return e; }
    return nil;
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
            if (e != nil) { if (outSource) *outSource = @"default-group"; return e; }
        }
    }
    NSArray *all = [self entries];
    for (NSDictionary *e in all) {
        if ([e[@"isHidden"] boolValue]) continue;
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
    if (sid.length == 0) return NO;
    sqlite3 *db = [self db];
    if (db == NULL) return NO;
    sqlite3_stmt *st = NULL;
    const char *sql = "SELECT parent_session_id FROM sessions WHERE id = ?";
    if (sqlite3_prepare_v2(db, sql, -1, &st, NULL) != SQLITE_OK) {
        // Very old schema: no lineage column, but the session row must exist.
        st = NULL;
        if (sqlite3_prepare_v2(db, "SELECT 1 FROM sessions WHERE id = ?", -1, &st, NULL) != SQLITE_OK) return NO;
        sqlite3_bind_text(st, 1, sid.UTF8String, -1, SQLITE_TRANSIENT);
        BOOL exists = sqlite3_step(st) == SQLITE_ROW;
        sqlite3_finalize(st);
        return exists;
    }
    sqlite3_bind_text(st, 1, sid.UTF8String, -1, SQLITE_TRANSIENT);
    BOOL root = NO;
    if (sqlite3_step(st) == SQLITE_ROW) {
        const unsigned char *p = sqlite3_column_text(st, 0);
        root = (sqlite3_column_type(st, 0) == SQLITE_NULL || p == NULL || p[0] == 0);
    }
    sqlite3_finalize(st);
    return root;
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

- (void)observeSession:(NSString *)sid {
    if (sid.length == 0 || ![self isRootSession:sid]) return;
    [_observedSessions addObject:sid];
    NSString *key = [sid copy];
    __weak typeof(self) weakSelf = self;
    dispatch_async(_ledgerQueue, ^{
        CPModelMonitor *m = weakSelf;
        if (m == nil) return;
        CPUsageLedger *ledger = m->_ledgers[key];
        if (ledger == nil) {
            ledger = [[CPUsageLedger alloc] initWithStart:m->_bootTime];
            m->_ledgers[key] = ledger;
        }
        NSArray *settled = [ledger read:[m ledgerDB] session:key settle:YES];
        if (settled == nil) return;
        NSString *phase = ledger.phase ?: @"";
        NSString *promptID = ledger.promptID ?: @"";
        NSString *tone = ledger.tone ?: @"";
        NSTimeInterval promptAt = ledger.promptAt;
        dispatch_async(dispatch_get_main_queue(), ^{ [m applyLedgerEvents:settled phase:phase prompt:promptID tone:tone promptAt:promptAt session:key]; });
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
    if (newPrompt && appActive && ![_current.sessionId ?: @"" isEqualToString:sid] && [self isRootSession:sid]) {
        // Only a fresh user prompt can move the pet to another conversation;
        // background tool commits, retries and metadata updates cannot.
        _activeSessionId = [sid copy];
        [self refreshNow];
        switched = YES;
    }
    NSString *oldPhase = _lastPhases[sid] ?: @"";
    if (![phase isEqualToString:oldPhase] || (switched && phase.length > 0)) {
        _lastPhases[sid] = phase;
        [nc postNotificationName:CPWorkPhaseNotification object:phase userInfo:@{@"sessionId": sid}];
    }
    if (newPrompt && tone.length > 0) {
        // Queued after refreshNow's model-change notification. No transcript.
        dispatch_async(dispatch_get_main_queue(), ^{
            [nc postNotificationName:CPUserPromptNotification object:tone userInfo:@{@"sessionId": sid, @"promptId": promptID}];
        });
    }
    if (settled.count > 0) {
        for (NSDictionary *g in settled) {
            NSDictionary *row = g[@"row"];
            if (![row isKindOfClass:NSDictionary.class]) continue;
            CPPetModelInfo *info = [self infoForLedgerRow:row sessionId:sid];
            BOOL active = [sid isEqualToString:_current.sessionId ?: @""];
            [nc postNotificationName:CPSettledTurnNotification object:info userInfo:@{
                @"active": @(active), @"failed": @([g[@"failed"] boolValue]),
                @"credit": @([g[@"credit"] boolValue]), @"tokens": @([g[@"tokens"] longLongValue]),
                @"sessionId": sid
            }];
        }
        // Let quota and other observers reload once after real receipts exist.
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:CPModelLoopEndedNotification object:sid];
        });
    }
}

#pragma mark Refresh

static NSString *CPSignature(id obj) {
    if (obj == nil) return nil;
    NSData *d = [NSJSONSerialization dataWithJSONObject:obj options:NSJSONWritingSortedKeys error:NULL];
    if (d == nil) return nil;
    return [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
}

- (void)refreshNow {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self refreshNow]; });
        return;
    }
    NSData *data = [NSData dataWithContentsOfFile:CPProviderConfigPath()];
    if (data.length > 0) {
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
        NSDictionary *cfg = CPDict(obj);
        if (cfg != nil) {
            _config = cfg;
            _hasConfig = YES;
        }
    }

    // 1) which session binding changed since the last pass? (one change = the user just switched the model)
    NSDictionary *bindings = CPDict(_config[@"sessionBindings"]) ?: @{};
    NSMutableArray *changed = [NSMutableArray array];
    for (NSString *sid in bindings) {
        NSString *sig = CPSignature(bindings[sid]);
        NSString *old = _bindingSigs[sid];
        if (old == nil) _bindingSigs[sid] = sig ?: @"";
        else if (sig != nil && ![old isEqualToString:sig]) { _bindingSigs[sid] = sig; [changed addObject:sid]; }
    }
    for (NSString *sid in [_bindingSigs.allKeys copy]) {
        if (bindings[sid] == nil) [_bindingSigs removeObjectForKey:sid];
    }
    if (changed.count == 1) _activeSessionId = changed.firstObject;

    // 2) which session is the pet following?
    NSString *sid = _activeSessionId;
    if (sid.length == 0) sid = [self latestSessionIdFromDB];
    if (sid.length > 0 && bindings[sid] == nil && [self dbSingleText:@"SELECT id FROM sessions WHERE id = ?" arg:sid] == nil) {
        // session vanished (deleted / other device) — fall back to the most recent one
        sid = [self latestSessionIdFromDB];
    }
    if (sid.length > 0) _activeSessionId = sid;

    // 3) resolve the entry
    NSDictionary *entry = nil;
    NSString *source = nil;
    if (sid.length > 0) entry = [self entryForSession:sid source:&source];
    if (entry == nil) entry = [self fallbackEntry:&source];
    if (entry == nil) return;

    CPPetModelInfo *info = [self infoFromEntry:entry sessionId:sid source:source];
    BOOL changedSession = ![(info.sessionId ?: @"") isEqual:(_current.sessionId ?: @"")];
    BOOL changedModel = changedSession || ![info isSameSelectionAs:_current];
    self.current = info;
    if (changedModel) {
        NSLog(@"[CrossPetMinis] active model → %@", info);
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter] postNotificationName:CPModelDidChangeNotification object:info];
        });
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
    if (sessionId.length == 0) return;
    _activeSessionId = [sessionId copy];
    [self scheduleRefreshAfter:0.05];
}

#pragma mark Notifications

- (void)start {
    if (_started) return;
    _started = YES;
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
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

- (NSString *)topSessionProbe {
    sqlite3 *db = [self db];
    if (db == NULL) return nil;
    sqlite3_stmt *st = NULL;
    NSString *out = nil;
    const char *sql = "SELECT id || '|' || IFNULL(model_id,'') || '|' || IFNULL(model_binding,'') FROM sessions ORDER BY updated_at DESC LIMIT 1";
    if (sqlite3_prepare_v2(db, sql, -1, &st, NULL) == SQLITE_OK) {
        if (sqlite3_step(st) == SQLITE_ROW) {
            const unsigned char *t = sqlite3_column_text(st, 0);
            if (t) out = [NSString stringWithUTF8String:(const char *)t];
        }
        sqlite3_finalize(st);
    }
    return out;
}

- (void)pollTick {
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:CPProviderConfigPath() error:NULL];
    NSTimeInterval mt = [attrs[NSFileModificationDate] timeIntervalSince1970];
    if (mt != _lastConfigMTime) {
        _lastConfigMTime = mt;
        [self scheduleRefreshAfter:0.05];
    }
    NSString *probe = [self topSessionProbe];
    if (probe.length > 0 && ![_lastTopProbe isEqualToString:probe]) {
        _lastTopProbe = probe;
        NSRange bar = [probe rangeOfString:@"|"];
        if (bar.location != NSNotFound) [self observeSession:[probe substringToIndex:bar.location]];
        [self scheduleRefreshAfter:0.2];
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
        if (sid.length > 0) self->_activeSessionId = sid;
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
        if (sid.length > 0 && appActive && [self isRootSession:sid]) self->_activeSessionId = sid;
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

@end
