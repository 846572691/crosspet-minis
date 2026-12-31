#import "CPUsageLedger.h"
#import "CPRootQuery.h"
#include <string.h>

// OpenMinis 91901db: ChatStore+Messages posts sessionDidUpdate AFTER COMMIT;
// tool calls and results are committed together. A sessionAgentLoopDidEnd is
// posted for DETACHED VMs only (AIChatViewModel.swift:1038). Neither notification
// is a receipt. Use assistant ids, terminal part shape and actual serving snapshots.
static NSString *CPColumn(sqlite3_stmt *st, int i) {
    const unsigned char *s = sqlite3_column_text(st, i);
    return s ? [NSString stringWithUTF8String:(const char *)s] : nil;
}
static id CPJSONColumn(sqlite3_stmt *st, int i) {
    const void *p = sqlite3_column_blob(st, i);
    if (!p) return nil;
    NSData *data = [NSData dataWithBytes:p length:sqlite3_column_bytes(st, i)];
    return [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
}
static long long CPUsageAmount(NSDictionary *u) {
    long long amount = 0;
    for (NSArray *names in @[@[@"inputTokens",@"input",@"prompt_tokens",@"input_tokens"],
                             @[@"outputTokens",@"output",@"completion_tokens",@"output_tokens"],
                             @[@"cacheCreationTokens",@"cacheWriteInputTokens",@"cacheWrite",@"cacheCreationInputTokens"],
                             @[@"cacheReadTokens",@"cacheReadInputTokens",@"cacheRead"]]) {
        for (NSString *key in names) {
            id n = u[key];
            if (![n isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)n)==CFBooleanGetTypeID()) continue;
            if ([n doubleValue] == [n longLongValue]) amount = CPTokenAdd(amount, [n longLongValue]);
            break;
        }
    }
    return amount;
}

// The old synchronous tone API is used by Window. Reduce locally to one of
// six fixed cues understood by that API. Never cache or publish a transcript.
static NSString *CPToneCue(NSString *text) {
    if (!text.length) return nil;
    for (NSArray *group in @[@[@"气死",@"烦死",@"无语",@"垃圾",@"真烂",@"好烂",@"错了",@"不行",@"讨厌",@"怎么又",@"卧槽",@"我靠",@"妈的",@"废物",@"什么鬼",@"离谱",@"服了",@"差劲",@"搞什么",@"又报错",@"又错"],
                           @[@"好累",@"累死",@"难过",@"想哭",@"唉",@"emo",@"好困",@"睡不着",@"伤心",@"压力",@"难受",@"委屈",@"焦虑",@"郁闷",@"心累",@"疲惫",@"撑不住",@"好烦",@"崩溃"],
                           @[@"快点",@"赶紧",@"马上",@"来不及",@"急",@"deadline",@"抓紧",@"快快",@"速度"],
                           @[@"加油",@"冲",@"试试",@"开干",@"干吧",@"上吧",@"走起",@"继续"],
                           @[@"谢谢",@"感谢",@"太棒",@"好棒",@"真棒",@"厉害",@"牛",@"赞",@"喜欢",@"爱你",@"哈哈",@"好耶",@"完美",@"成功",@"搞定",@"nice",@"thanks",@"thank you",@"thx",@"666",@"聪明",@"可爱",@"辛苦",@"不错",@"真好"],
                           @[@"？",@"?",@"怎么",@"为什么",@"是什么",@"能不能",@"可以吗",@"是不是",@"如何",@"咋",@"吗"]]) {
        for (NSString *word in group)
            if ([text rangeOfString:word options:NSCaseInsensitiveSearch].location != NSNotFound) return group.firstObject;
    }
    return @"·";
}

@interface CPMessageReceipt : NSObject {
@public CPReceipt amounts;
    NSDictionary *serving;
}
@end
@implementation CPMessageReceipt
@end

@implementation CPUsageLedger {
    NSTimeInterval _start;
    NSMutableDictionary<NSString *,CPMessageReceipt *> *_receipts;
    NSString *_phaseID;
    long long _floor, _firstOrder;
    int _checkedRevision;
}
- (instancetype)initWithStart:(NSTimeInterval)start {
    if ((self = [super init])) {
        _start = start;
        _receipts = [NSMutableDictionary dictionary];
        _floor = LLONG_MIN; _firstOrder=LLONG_MAX; _checkedRevision=-1;
    }
    return self;
}

// The opening fence is wall-clock creation time, not first observer delivery:
// a fast first turn already on disk counts, pre-upgrade rows never count.
// Seek backwards using idx_messages_session. Retain a tail for late updates;
// no dependence on ROWID surviving vacuum, pruning or a rewritten DB.
- (NSArray *)read:(sqlite3 *)db session:(NSString *)sid settle:(BOOL)settle {
    _phase = nil;
    _promptAt = 0;
    if (!db || !sid.length) return nil;
    NSString *fields = @"model_id,provider_instance_id,provider_type,model_display_name,error_info IS NOT NULL AND length(error_info)>0";
    NSMutableArray *cols = [NSMutableArray array];
    for (NSString *key in @[@"model_id",@"provider_instance_id",@"provider_type",@"model_display_name",@"error_info"]) {
        BOOL ok = sqlite3_table_column_metadata(db,NULL,"messages",key.UTF8String,NULL,NULL,NULL,NULL,NULL)==SQLITE_OK;
        [cols addObject:!ok ? @"NULL" : ([key isEqual:@"error_info"] ? @"length(error_info)>0" : key)];
    }
    fields = [cols componentsJoinedByString:@","];
    BOOL hasParts = sqlite3_table_column_metadata(db,NULL,"messages","parts_json",NULL,NULL,NULL,NULL,NULL)==SQLITE_OK;
    sqlite3_stmt *probe = NULL;
    BOOL hasAt = NO, hasSort = NO;
    if (sqlite3_prepare_v2(db,"PRAGMA table_info(messages)",-1,&probe,NULL)==SQLITE_OK) {
        while (sqlite3_step(probe)==SQLITE_ROW) {
            const unsigned char *n=sqlite3_column_text(probe,1);
            if (!n) continue;
            if (!strcmp((const char *)n,"created_at")) hasAt=YES;
            if (!strcmp((const char *)n,"sort_order")) hasSort=YES;
        }
        sqlite3_finalize(probe);
    }
    if (!hasAt || !hasSort) return nil;
    NSString *sql = [NSString stringWithFormat:@"SELECT id,sort_order,role,token_usage,%@,%@,created_at FROM messages WHERE session_id=?1 AND sort_order>=?2 ORDER BY sort_order DESC",fields,hasParts?@"parts_json":@"NULL"];
    sqlite3_stmt *st = NULL;
    if (sqlite3_prepare_v2(db,sql.UTF8String,-1,&st,NULL)!=SQLITE_OK) return nil;
    sqlite3_bind_text(st,1,sid.UTF8String,-1,SQLITE_TRANSIENT);
    sqlite3_bind_int64(st,2,_floor);
    NSMutableArray *rows = [NSMutableArray array];
    int rc;
    while ((rc=sqlite3_step(st))==SQLITE_ROW) @autoreleasepool {
        if (sqlite3_column_double(st,10)<_start) { rc=SQLITE_DONE; break; }
        NSString *mid=CPColumn(st,0), *role=CPColumn(st,2);
        BOOL user=[role isEqual:@"user"];
        if (!mid.length || (!user && ![role isEqual:@"assistant"])) continue;
        NSDictionary *u=CPJSONColumn(st,3);
        if (![u isKindOfClass:NSDictionary.class]) u=nil;
        if ([u[@"copied"] respondsToSelector:@selector(boolValue)] && [u[@"copied"] boolValue]) continue;
        BOOL tool=NO, result=NO, search=NO, write=NO, media=NO, ask=NO;
        NSString *cue=nil;
        NSTimeInterval createdAt=sqlite3_column_double(st,10);
        NSArray *parts=CPJSONColumn(st,9);
        if (![parts isKindOfClass:NSArray.class]) parts=nil;
        for (NSDictionary *p in parts) {
            if (![p isKindOfClass:NSDictionary.class]) continue;
            id type=p[@"type"], value=p[@"value"];
            if ([type isEqual:@"toolUse"]) {
                tool=YES;
                id name=[value isKindOfClass:NSDictionary.class] ? value[@"name"] : p[@"name"];
                search |= [@[@"web_search",@"memory_get",@"search",@"file_search"] containsObject:name ?: @""];
                write |= [name isEqual:@"file_write"] || [name isEqual:@"file_edit"];
                ask |= [name isEqual:@"user_ask"];
            } else if ([type isEqual:@"toolResult"]) result=YES;
            else if ([type isEqual:@"mediaRef"]) media=YES;
            else if (user && [type isEqual:@"text"] && !cue) {
                NSString *s=[value isKindOfClass:NSString.class] ? value : p[@"text"];
                if ([s isKindOfClass:NSString.class]) cue=CPToneCue([s substringToIndex:MIN(500,s.length)]);
            }
        }
        if (user && (result || (!media && !cue))) continue;
        BOOL failed=sqlite3_column_int(st,8)!=0;
        BOOL terminal=!user && (failed || (!tool && (parts.count || u)));
        NSString *phase = failed ? @"error" : user ? @"thinking" : !tool ? @"" : ask ? @"asking" : search ? @"searching" : write ? @"writing" : @"running";
        [rows addObject:@{@"id":mid,@"order":@(sqlite3_column_int64(st,1)),@"user":@(user),@"cue":cue ?: @"",
                          @"tokens":@(user ? 0 : CPUsageAmount(u)),@"model":CPColumn(st,4) ?: @"",
                          @"instance":CPColumn(st,5) ?: @"",@"type":CPColumn(st,6) ?: @"",@"display":CPColumn(st,7) ?: @"",
                          @"failed":@(failed),@"terminal":@(terminal),@"phase":phase,@"at":@(createdAt)}];
    }
    sqlite3_finalize(st);
    if (rc!=SQLITE_DONE) return nil;
    // Only the cheap usage projection of the current process's settled history.
    // Stage all changes first: busy/error on either query must not advance receipts.
    int rev=CPDataVersion(db);
    NSMutableDictionary *changes=[NSMutableDictionary dictionary];
    if (settle && _firstOrder<_floor && (rev<0 || rev!=_checkedRevision)) {
        sqlite3_stmt *prior=NULL;
        if (CPPrepareEarlier(db,sid.UTF8String,_firstOrder,_floor,_start,&prior)!=SQLITE_OK) return nil;
        while ((rc=sqlite3_step(prior))==SQLITE_ROW) @autoreleasepool {
            NSString *mid=CPColumn(prior,0);
            CPMessageReceipt *r=mid.length ? _receipts[mid] : nil;
            if (!r) continue;
            NSDictionary *usage=CPJSONColumn(prior,1);
            if (![usage isKindOfClass:NSDictionary.class]) continue;
            id copied=usage[@"copied"];
            if ([copied respondsToSelector:@selector(boolValue)] && [copied boolValue]) continue;
            long long amount=CPUsageAmount(usage);
            if (amount>r->amounts.paid) changes[mid]=@(amount);
        }
        sqlite3_finalize(prior);
        if (rc!=SQLITE_DONE) return nil;
    }
    NSDictionary *latest=rows.firstObject;
    NSString *edge=[latest[@"id"] stringByAppendingString:latest[@"phase"]];
    if (edge && ![edge isEqual:_phaseID]) _phaseID=edge;
    if ([latest[@"phase"] length]) _phase=latest[@"phase"];
    _waiting=latest && ![latest[@"terminal"] boolValue];
    for (NSDictionary *row in rows) if ([row[@"user"] boolValue]) {
        _promptID=row[@"id"]; _tone=row[@"cue"]; _promptAt=[row[@"at"] doubleValue]; break;
    }
    if (!settle) return @[];
    // Commit only through a finished assistant row. Group consecutive tool
    // iterations by serving provider/model. A tool can never earn +25.
    NSMutableArray *out=[NSMutableArray array], *pending=[NSMutableArray array];
    for (NSString *mid in changes) {
        CPMessageReceipt *r=_receipts[mid];
        CPDelta d=CPApplyReceipt(&r->amounts,[changes[mid] longLongValue],false,false);
        if (!d.tokens) continue;
        _total=CPTokenAdd(_total,d.tokens);
        [out addObject:@{@"row":r->serving,@"tokens":@(d.tokens),@"credit":@NO,@"failed":@NO,@"correction":@YES}];
    }
    _checkedRevision=rev;
    long long lastClosed=LLONG_MIN;
    for (NSDictionary *row in rows.reverseObjectEnumerator) {
        if ([row[@"user"] boolValue]) continue;
        [pending addObject:row];
        if (![row[@"terminal"] boolValue]) continue;
        BOOL failed=[row[@"failed"] boolValue];
        lastClosed=[row[@"order"] longLongValue];
        NSMutableDictionary *groups=[NSMutableDictionary dictionary];
        NSArray *lastKey=nil;
        for (NSDictionary *item in pending) {
            NSString *mid=item[@"id"];
            CPMessageReceipt *r=_receipts[mid];
            if (!r) {
                _receipts[mid]=r=[CPMessageReceipt new];
                r->serving=@{@"instance":item[@"instance"],@"model":item[@"model"],@"type":item[@"type"],@"display":item[@"display"]};
                _firstOrder=MIN(_firstOrder,[item[@"order"] longLongValue]);
            }
            CPDelta delta=CPApplyReceipt(&r->amounts,[item[@"tokens"] longLongValue],item==row,failed);
            if (!delta.tokens && !delta.credit && !delta.failure) continue;
            _total=CPTokenAdd(_total,delta.tokens);
            NSArray *key=@[item[@"instance"],item[@"model"],item[@"type"]];
            NSMutableDictionary *g=groups[key];
            if (!g) groups[key]=g=[@{@"tokens":@0,@"credit":@NO,@"failed":@(failed),@"row":item} mutableCopy];
            g[@"tokens"]=@(CPTokenAdd([g[@"tokens"] longLongValue],delta.tokens));
            if (item==row) { g[@"credit"]=@(delta.credit); g[@"row"]=item; lastKey=key; }
        }
        for (NSArray *key in groups) if (![key isEqual:lastKey]) [out addObject:groups[key]];
        if (lastKey) [out addObject:groups[lastKey]];
        [pending removeAllObjects];
    }
    if (lastClosed>LLONG_MIN+24 && lastClosed-24>_floor) {
        _floor=lastClosed-24;
        _checkedRevision=-1; // New rows just moved out of the tail.
    }
    return out;
}
@end
