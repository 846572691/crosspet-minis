// One ledger per verified root session, confined to CPModelMonitor's serial queue.
#pragma once
#include <sqlite3.h>
#include <stdbool.h>
#include <limits.h>

// A correction can only raise the high water mark; pruning, retries and
// replays must not manufacture a second meal or a second successful turn.
typedef struct { long long paid; bool credited, failed; } CPReceipt;
typedef struct { long long tokens; bool credit, failure; } CPDelta;
static inline CPDelta CPApplyReceipt(CPReceipt *r, long long total, bool terminal, bool failed) {
    CPDelta d = {total > r->paid ? total - r->paid : 0,
                 terminal && !failed && !r->credited && !r->failed,
                 terminal && failed && !r->failed && !r->credited};
    r->paid += d.tokens;
    r->credited |= d.credit;
    r->failed |= d.failure;
    return d;
}
static inline long long CPTokenAdd(long long a, long long b) {
    return b < 0 ? a : (b > LLONG_MAX - a ? LLONG_MAX : a + b);
}

static inline int CPPrepareEarlier(sqlite3 *db,const char *sid,long long first,
        long long floor,double start,sqlite3_stmt **out) {
    const char *sql="SELECT id,token_usage FROM messages WHERE session_id=?1 AND sort_order>=?2 "
        "AND sort_order<?3 AND created_at>=?4 AND role='assistant' AND token_usage IS NOT NULL";
    int rc=sqlite3_prepare_v2(db,sql,-1,out,NULL);
    if (rc==SQLITE_OK) rc=sqlite3_bind_text(*out,1,sid,-1,SQLITE_TRANSIENT);
    if (rc==SQLITE_OK) rc=sqlite3_bind_int64(*out,2,first);
    if (rc==SQLITE_OK) rc=sqlite3_bind_int64(*out,3,floor);
    if (rc==SQLITE_OK) rc=sqlite3_bind_double(*out,4,start);
    if (rc!=SQLITE_OK) { sqlite3_finalize(*out); *out=NULL; }
    return rc;
}
#ifdef __OBJC__
#import <Foundation/Foundation.h>
@interface CPUsageLedger : NSObject
- (instancetype)initWithStart:(NSTimeInterval)start;
// nil on SQLite errors: never advance receipts on a partial read.
- (NSArray *)read:(sqlite3 *)db session:(NSString *)sid settle:(BOOL)settle;
@property(nonatomic, readonly) long long total;
@property(nonatomic, copy, readonly) NSString *phase;
@property(nonatomic, copy, readonly) NSString *promptID;
@property(nonatomic, copy, readonly) NSString *tone;
@property(nonatomic, readonly) NSTimeInterval promptAt;
@property(nonatomic, readonly) BOOL waiting;
@end
#endif
