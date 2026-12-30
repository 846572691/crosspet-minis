// Read Minis snapshots and aggregate counters on a single utility queue.
#import "CPPet.h"
#import "CPQuota.h"
#import "CPQuotaRules.h"
#import <CommonCrypto/CommonDigest.h>
#import <sqlite3.h>
#import <fnmatch.h>

static NSString *const QChanged=@"CPQuotaPetUsageChanged";
static NSString *QBudgetKey(NSString *inst){return [@"crosspet.monthBudget." stringByAppendingString:inst];}
static dispatch_queue_t QReader(void){
    static dispatch_queue_t q;static dispatch_once_t once;
    dispatch_once(&once,^{q=dispatch_queue_create("crosspet.usage",dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_UTILITY,0));});
    return q;
}
static NSDictionary *QD(id x){return [x isKindOfClass:NSDictionary.class]?x:nil;}
static NSArray *QA(id x){return [x isKindOfClass:NSArray.class]?x:@[];}
static NSString *QS(id x){return [x isKindOfClass:NSString.class]?x:@"";}
static id QJSON(NSData *d){return d.length?[NSJSONSerialization JSONObjectWithData:d options:0 error:NULL]:nil;}
static double QN(id x){
    if([x isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)x)!=CFBooleanGetTypeID())return isfinite([x doubleValue])?[x doubleValue]:NAN;
    NSString *s=QS(x);if(!s.length||s.length>48)return NAN;
    NSScanner *scan=[NSScanner scannerWithString:s];double v;
    return [scan scanDouble:&v]&&scan.isAtEnd&&isfinite(v)?v:NAN;
}
static NSString *QText(double x,BOOL pct){
    if(!isfinite(x))return @"—";
    static NSNumberFormatter *num,*percent;
    static dispatch_once_t once;dispatch_once(&once,^{
        num=[NSNumberFormatter new];num.numberStyle=NSNumberFormatterDecimalStyle;num.maximumFractionDigits=4;
        percent=[num copy];percent.maximumFractionDigits=2;
    });
    NSString *s=[(pct?percent:num) stringFromNumber:@(x)]?:@"—";
    if(x>0&&x<(pct?.005:.00005))s=pct?@"<0.01":@"<0.0001";
    return pct?[s stringByAppendingString:@"%"]:s;
}
static NSString *QNorm(id s){
    NSString *a=[QS(s) stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].lowercaseString;
    return [[a stringByReplacingOccurrencesOfString:@" " withString:@"-"] stringByReplacingOccurrencesOfString:@"_" withString:@"-"];
}
static NSString *QUnit(NSDictionary *u){
    if(u[@"currency"])return QS(QD(u[@"currency"])[@"code"]);
    if(u[@"tokens"])return @"Token";
    if(u[@"requests"])return @"次";
    if(u[@"credits"])return QS(QD(u[@"credits"])[@"name"]).length?QS(QD(u[@"credits"])[@"name"]):@"积分";
    return QS(QD(u[@"custom"])[@"name"]);
}
// Store only a digest, not native account identifiers. A jump to 95 subsumes 80.
static void QWarn(NSMutableDictionary *row,NSArray *identity,NSNumber *cycle,BOOL reliable){
    int level=CPQuotaLevel([row[@"ratio"] doubleValue],reliable);
    if(!level)return;
    row[@"level"]=@(level);
    NSData *key=[NSJSONSerialization dataWithJSONObject:[identity arrayByAddingObject:cycle] options:0 error:NULL];
    if(!key)return;
    unsigned char hash[CC_SHA256_DIGEST_LENGTH];CC_SHA256(key.bytes,(CC_LONG)key.length,hash);
    NSString *slug=[[NSData dataWithBytes:hash length:sizeof(hash)] base64EncodedStringWithOptions:0];
    NSString *name=@"crosspet.quota.alerts.v1";
    NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
    NSMutableDictionary *ledger=[[defaults dictionaryForKey:name] mutableCopy]?:[NSMutableDictionary dictionary];
    NSDictionary *last=QD(ledger[slug]);
    if(!CPQuotaAlert(level,[last[@"level"] intValue],last!=nil))return;
    double now=NSDate.date.timeIntervalSince1970;
    for(NSString *k in ledger.allKeys){double end=[QD(ledger[k])[@"expires"] doubleValue];if(end>0&&end<=now)[ledger removeObjectForKey:k];}
    if(cycle.doubleValue>0&&cycle.doubleValue<=now)return;
    ledger[slug]=@{@"level":@(level),@"expires":cycle};[defaults setObject:ledger forKey:name];
    NSString *msg=[NSString stringWithFormat:@"%@ 已用达 %d%%，剩余 %@",row[@"title"],level,row[@"values"][2]];
    dispatch_async(dispatch_get_main_queue(),^{[NSNotificationCenter.defaultCenter postNotificationName:@"CPQuotaWarning" object:msg];});
}
static NSDate *QDate(id x){
    NSString *s=QS(x);if(!s.length)return nil;
    static NSISO8601DateFormatter *iso,*frac;
    if(!iso){iso=[NSISO8601DateFormatter new];frac=[NSISO8601DateFormatter new];frac.formatOptions=iso.formatOptions|NSISO8601DateFormatWithFractionalSeconds;}
    return [frac dateFromString:s]?:[iso dateFromString:s];
}
static NSString *QReset(NSDate *date){
    NSInteger minutes=(NSInteger)ceil(date.timeIntervalSinceNow/60.0);
    if(minutes<1)return @"待更新";
    if(minutes>=1440)return [NSString stringWithFormat:@"%ld天%ld小时后重置",(long)minutes/1440,(long)minutes/60%24];
    if(minutes>=60)return [NSString stringWithFormat:@"%ld时%ld分后重置",(long)minutes/60,(long)minutes%60];
    return [NSString stringWithFormat:@"%ld分钟后重置",(long)minutes];
}
static NSArray *QNative(NSString *inst,NSString *model){
    if(!inst.length)return @[];
    NSURL *base=[NSFileManager.defaultManager URLsForDirectory:NSApplicationSupportDirectory inDomains:NSUserDomainMask].firstObject;
    if(!base)return @[];
    NSDictionary *store=QD(QJSON([NSData dataWithContentsOfURL:[base URLByAppendingPathComponent:@"Quota/store.json"]]));
    NSDictionary *sub=QD(QD(store[@"instanceSubjects"])[inst]);
    if(QN(store[@"version"])!=1||!QS(sub[@"accountKey"]).length||!QS(sub[@"vendor"]).length)return @[];
    NSMutableSet *keys=[NSMutableSet set]; NSString *slug=QNorm(model);
    for(id item in QA(store[@"bindings"])){
        NSDictionary *b=QD(item),*t=QD(b[@"target"]);
        NSString *m=QNorm(QD(t[@"model"])[@"key"]),*pat=QNorm(QD(t[@"modelFamily"])[@"pattern"]);
        if(QD(t[@"subject"])||(slug.length&&([m isEqual:slug]||(pat.length&&fnmatch(pat.UTF8String,slug.UTF8String,0)==0))))[keys addObject:QS(b[@"poolKey"])];
    }
    for(id item in QA(store[@"mappings"])){
        NSDictionary *m=QD(item);
        if([inst isEqual:m[@"instanceId"]]&&model.length&&[model isEqual:m[@"modelId"]])[keys addObject:QS(m[@"poolKey"])];
    }
    NSMutableArray *rows=[NSMutableArray array];
    NSDateFormatter *time=[NSDateFormatter new];time.dateFormat=@"HH:mm";
    for(id item in QA(store[@"pools"])){
        NSDictionary *p=QD(item);NSString *kind=QS(p[@"kind"]);
        if(![sub isEqual:p[@"subjectId"]]||!QS(p[@"id"]).length||![keys containsObject:p[@"id"]]||[kind isEqual:@"rateLimit"])continue;
        BOOL capped=![kind isEqual:@"prepaidBalance"],unlimited=[@YES isEqual:p[@"unlimited"]];
        for(id raw in [@[p] arrayByAddingObjectsFromArray:QA(p[@"windows"])]){
            NSDictionary *w=QD(raw),*a=QD(w[@"amounts"]);BOOL window=w!=p;
            NSDate *date=QDate(w[@"observedAt"]),*reset=QDate(w[@"resetsAt"]);
            NSTimeInterval age=-date.timeIntervalSinceNow;
            if(!date||age< -300||age>(window?3600:21600)||(reset&&reset.timeIntervalSinceNow<=0))continue;
            double t=QN(a[@"total"]),u=QN(a[@"used"]),r=QN(a[@"remaining"]);
            double f=QN(w[@"reportedUsedFraction"]);if(isnan(f))f=1-QN(w[@"reportedRemainingFraction"]);
            BOOL partial=[@YES isEqual:w[@"partial"]]||[@YES isEqual:p[@"partial"]]||[@YES isEqual:a[@"partial"]]
                ||[@NO isEqual:w[@"complete"]]||[@NO isEqual:p[@"complete"]]||[@NO isEqual:a[@"complete"]];
            for(NSString *k in @[@"total",@"used",@"remaining"])if(a[k]&&a[k]!=NSNull.null&&!isfinite(QN(a[k])))partial=YES;
            for(NSString *k in @[@"reportedUsedFraction",@"reportedRemainingFraction"])if(w[k]&&w[k]!=NSNull.null&&!isfinite(QN(w[k])))partial=YES;
            if(fabs(QN(w[@"reportedUsedFraction"])+QN(w[@"reportedRemainingFraction"])-1)>.005)partial=YES;
            BOOL pct=QD(p[@"unit"])[@"percentOnly"]!=nil;
            if(capped&&f>=0&&f<=1&&isnan(t)&&isnan(u)&&isnan(r)){t=100;u=f*100;pct=YES;}
            if(!unlimited&&isnan(t)&&isnan(u)&&isnan(r))continue;
            if(capped&&!unlimited){
                if(!partial&&isnan(t)&&u>=0&&r>=0)t=u+r;
                if(!partial&&isnan(u)&&t>=r&&r>=0)u=t-r;
                if(isnan(r)&&t>=0&&u>=0)r=fmax(0,t-u);
            }
            NSString *tag=window?QS(w[@"id"]):QS(p[@"vendorLabel"]);
            NSString *title=[NSString stringWithFormat:@"Minis · %@ %@",tag.length?tag:(capped?@"额度":@"余额"),pct?@"":QUnit(QD(p[@"unit"]))];
            NSString *stamp=reset?QReset(reset):[NSString stringWithFormat:@"更新 %@",[time stringFromDate:date]];
            if(age>=900)stamp=[@"旧快照 · " stringByAppendingString:stamp];
            BOOL reliable=capped&&!unlimited&&t>0&&u>=0&&r>=0&&fabs(r-fmax(0,t-u))<=1e-6*fmax(t,1)
                &&(isnan(f)||(f>=0&&f<=1&&fabs(f-fmin(1,u/t))<=.005))
                &&!partial;
            NSString *spent=QText(u,pct),*left=QText(r,pct);
            if(partial){
                stamp=[@"部分 · " stringByAppendingString:stamp];
                if(isfinite(u))spent=[@"≥" stringByAppendingString:spent];
                if(isfinite(r))left=[@"≤" stringByAppendingString:left];
            }
            NSMutableDictionary *row=[@{@"title":title,@"note":stamp,@"ratio":@(reliable?fmin(1,u/t):-1),
                @"values":@[unlimited?@"不限":QText(t,pct),spent,unlimited?@"不限":left]} mutableCopy];
            // No inferred daily/monthly reset for a pool with no known renewal.
            QWarn(row,@[@"native",sub[@"vendor"],sub[@"accountKey"],p[@"id"],window?tag:@""],@(round(reset.timeIntervalSince1970)),
                  reliable&&age<900&&(!window||tag.length)&&(!w[@"resetsAt"]||reset||w[@"resetsAt"]==NSNull.null));
            [rows addObject:row];
        }
    }
    return rows;
}
// A supplied total already includes cache tokens. Never add it twice.
static double QCount(NSDictionary *u,BOOL *partial){
    if([@YES isEqual:u[@"partial"]]||[@NO isEqual:u[@"complete"]])*partial=YES;
    for(NSString *k in @[@"total_tokens",@"totalTokenCount",@"totalTokens"]){
        if(!u[k]||u[k]==NSNull.null)continue;
        double n=QN(u[k]);if(n>=0&&n<1e14&&n==floor(n))return n;
        *partial=YES;
    }
    double sum=0;unsigned mask=0,i=0;
    for(NSArray *aliases in @[@[@"inputTokens",@"input",@"prompt_tokens",@"input_tokens",@"promptTokenCount"],
        @[@"outputTokens",@"output",@"completion_tokens",@"output_tokens",@"candidatesTokenCount"],
        @[@"cacheCreationTokens",@"cacheWrite",@"cacheWriteInputTokens",@"cache_creation_input_tokens"],
        @[@"cacheReadTokens",@"cacheRead",@"cacheReadInputTokens",@"cache_read_input_tokens"],@[@"thoughtsTokenCount"]]){
        for(NSString *k in aliases){
            if(!u[k]||u[k]==NSNull.null)continue;
            double n=QN(u[k]);if(!(n>=0&&n<1e14&&floor(n)==n)){*partial=YES;break;}
            mask|=1u<<i;sum+=n;break;
        }
        ++i;
    }
    if((mask&3)!=3)*partial=YES;
    return mask?sum:NAN;
}

static NSCalendar *QCalendar(void){
    NSCalendar *cal=[[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    cal.timeZone=NSTimeZone.localTimeZone;return cal;
}
static CPQuotaRange QRange(NSCalendar *cal,NSDate *now){
    NSDate *today=[cal startOfDayForDate:now];
    NSDate *first=[cal dateFromComponents:[cal components:NSCalendarUnitYear|NSCalendarUnitMonth fromDate:now]];
    CPQuotaRange r={.month=first.timeIntervalSince1970,.until=now.timeIntervalSince1970+.001};
    for(int i=0;i<7;i++)r.day[i]=[cal startOfDayForDate:[cal dateByAddingUnit:NSCalendarUnitDay value:i-6 toDate:today options:0]].timeIntervalSince1970;
    return r;
}
static NSString *QPetKey(NSString *inst){return [@"crosspet.petDays." stringByAppendingString:inst];}
void CPRecordPetUsage(CPPetModelInfo *model,NSDictionary *response){
    NSString *inst=model.instanceId?:@"";NSDate *now=NSDate.date;
    BOOL partial=NO;double tokens=QCount(QD(response[@"usage"])?:QD(response[@"usageMetadata"]),&partial);
    dispatch_async(QReader(),^{@autoreleasepool{
        NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
        NSCalendar *cal=QCalendar();NSDate *day=[cal startOfDayForDate:now];
        NSDate *cut=[cal dateByAddingUnit:NSCalendarUnitDay value:-37 toDate:day options:0];
        NSMutableDictionary *days=[[defaults dictionaryForKey:QPetKey(inst)] mutableCopy]?:[NSMutableDictionary dictionary];
        for(NSString *k in days.allKeys)if(k.doubleValue<cut.timeIntervalSince1970)[days removeObjectForKey:k];
        NSString *key=@(day.timeIntervalSince1970).stringValue;
        NSDictionary *old=QD(days[key]);CPUsage stats={0};
        CPUsageAdd(&stats,tokens,true);
        days[key]=@{@"sum":@([old[@"sum"] doubleValue]+stats.month),@"records":@([old[@"records"] unsignedLongValue]+stats.count),
                   @"partial":@(partial||stats.partial||[old[@"partial"] boolValue])};
        [defaults setObject:days forKey:QPetKey(inst)];
        dispatch_async(dispatch_get_main_queue(),^{[NSNotificationCenter.defaultCenter postNotificationName:QChanged object:model];});
    }});
}
static void QMergePet(NSString *inst,const CPQuotaRange *r,CPQuotaUsage *u){
    NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
    NSDictionary *days=[defaults dictionaryForKey:QPetKey(inst)];
    for(NSString *k in days){
        NSDictionary *d=QD(days[k]);
        CPQuotaAdd(u,r,k.doubleValue,QN(d[@"sum"]),[d[@"records"] unsignedLongValue],[d[@"partial"] boolValue]);
    }
    // v1.29 kept only a month sum and its final day. Never spread that sum across dates.
    NSDictionary *legacy=[defaults dictionaryForKey:[@"crosspet.monthPet." stringByAppendingString:inst]];
    if(![legacy[@"start"] isKindOfClass:NSDate.class])return;
    double start=[legacy[@"start"] timeIntervalSince1970];
    double last=[legacy[@"day"] isKindOfClass:NSDate.class]?[legacy[@"day"] timeIntervalSince1970]:0;
    if(start==r->month){
        u->month.month+=[legacy[@"sum"] doubleValue];u->month.partial|=[legacy[@"partial"] boolValue];
        if([legacy[@"records"] unsignedLongValue]||[legacy[@"sum"] doubleValue]>0)++u->month.count;
    }
    for(int i=0;i<7;i++){
        if(last==r->day[i]){
            u->days[i].month+=[legacy[@"today"] doubleValue];u->days[i].count+=[legacy[@"records"] unsignedLongValue];
            u->days[i].partial|=[legacy[@"dayPartial"] boolValue];
        }else if(r->day[i]>=start&&r->day[i]<last&&([legacy[@"sum"] doubleValue]>[legacy[@"today"] doubleValue]||[legacy[@"partial"] boolValue]))u->days[i].partial=true;
    }
}
// Bounded memoization: changing, deleting or copying a row still takes effect on the next scan.
static NSArray *QDecode(NSData *data){
    if(!data)return @[@(NAN),@YES];
    static NSCache *cache;
    if(!cache){cache=[NSCache new];cache.countLimit=4096;cache.totalCostLimit=2*1024*1024;}
    NSArray *result=[cache objectForKey:data];if(result)return result;
    NSDictionary *u=QD(QJSON(data));
    BOOL partial=[@YES isEqual:u[@"partial"]];double n=QCount(u,&partial);
    result=[@YES isEqual:u[@"copied"]]?@[]:@[@(n),@(partial)];
    [cache setObject:result forKey:data cost:data.length+128];return result;
}
// Only request counters and timestamps. Legacy schemas have no safe instance attribution.
static int QScan(sqlite3 *db,const char *sql,NSString *key,const CPQuotaRange *r,CPQuotaUsage *usage){
    sqlite3_stmt *st=NULL;
    int rc=sqlite3_prepare_v2(db,sql,-1,&st,NULL);if(rc!=SQLITE_OK)return rc;
    sqlite3_bind_double(st,1,fmin(r->month,r->day[0]));sqlite3_bind_double(st,2,r->until);
    if(key)sqlite3_bind_text(st,3,key.UTF8String,-1,SQLITE_TRANSIENT);
    while((rc=sqlite3_step(st))==SQLITE_ROW){@autoreleasepool{
        double when=sqlite3_column_double(st,1);
        const void *bytes=sqlite3_column_blob(st,0);int len=sqlite3_column_bytes(st,0);
        NSArray *usageData=QDecode(bytes&&len>0&&len<=65536?[NSData dataWithBytes:bytes length:len]:nil);
        if(!usageData.count)continue;
        double n=[usageData[0] doubleValue];
        CPQuotaAdd(usage,r,when,n,isfinite(n)?1:0,[usageData[1] boolValue]);
    }}
    sqlite3_finalize(st);return rc;
}
static NSDictionary *QLocalRow(NSString *inst,NSString *scope,CPQuotaUsage usage,CPQuotaRange range,NSCalendar *cal,BOOL ready){
    BOOL account=inst.length>0;
    double limit=account?[NSUserDefaults.standardUserDefaults doubleForKey:QBudgetKey(inst)]:0;
    if(!(limit>0&&limit<1e14))limit=NAN;
    CPUsage month=usage.month;
    BOOL partial=month.partial||!ready;
    double used=month.month,left=CPQuotaLeft(limit,used,ready||month.count);
    NSString *note=ready?(@"已记录"):@"暂不可读";
    if(ready&&!month.count)note=@"暂无记录";
    if(partial&&(ready||month.count))note=isfinite(limit)?@"部分 · 剩余为上界":@"部分记录";
    if(used>limit)note=partial?@"部分 · 已超预算":@"已超预算";
    NSString *value=partial?(month.count?[@"≥" stringByAppendingString:QText(used,NO)]:@"—"):QText(used,NO);
    NSString *remain=isfinite(left)&&partial?[@"≤" stringByAppendingString:QText(left,NO)]:QText(left,NO);
    NSString *title=account?@"本机月预算 · Token":[scope stringByAppendingString:@" · 本月 Token"];
    NSMutableDictionary *row=[@{@"title":title,@"note":note,@"editable":@(account),@"local":@YES,@"scope":scope,
        @"values":@[QText(limit,NO),value,remain],@"ratio":@(partial||!isfinite(limit)?-1:fmin(1,used/limit))} mutableCopy];
    if(account){
        NSDate *end=[cal dateByAddingUnit:NSCalendarUnitMonth value:1 toDate:[NSDate dateWithTimeIntervalSince1970:range.month] options:0];
        QWarn(row,@[@"local",inst],@(end.timeIntervalSince1970),!partial&&month.count&&isfinite(limit));
    }
    NSMutableArray *trend=[NSMutableArray array];double peak=0;
    for(int i=0;i<7;i++){
        CPUsage d=usage.days[i];BOOL missing=d.partial||!ready;
        NSDate *day=[NSDate dateWithTimeIntervalSince1970:range.day[i]];
        NSDateComponents *parts=[cal components:NSCalendarUnitMonth|NSCalendarUnitDay fromDate:day];
        NSString *label=i==6?@"今":[NSString stringWithFormat:@"%ld/%ld",(long)parts.month,(long)parts.day];
        NSString *value=d.count?QText(d.month,NO):@"—";
        if(missing&&d.count)value=[@"≥" stringByAppendingString:value];
        [trend addObject:@{@"date":label,@"value":value,@"n":@(d.month),@"partial":@(missing),@"known":@(d.count>0)}];
        peak=fmax(peak,d.month);
    }
    row[@"trend"]=trend;row[@"peak"]=@(peak);
    CPUsage today=usage.days[6];
    NSString *text=today.count?[NSString stringWithFormat:@"今日 %@ Token · %lu 条%@",trend.lastObject[@"value"],today.count,today.partial||!ready?@"（部分）":@""]:
        (!ready?@"今日暂不可读":today.partial?@"今日未返回用量":@"今日暂无记录");
    row[@"today"]=[NSString stringWithFormat:@"%@七日 · %@ · — 无数据",scope,text];
    return row;
}
static NSArray *QLocal(NSString *inst,NSString *sid,BOOL card){
    NSCalendar *cal=QCalendar();CPQuotaRange r=QRange(cal,NSDate.date);
    NSString *path=[NSHomeDirectory() stringByAppendingPathComponent:@"Library/MinisChat/minis.db"];
    sqlite3 *db=NULL;CPQuotaUsage own={0},other={0};BOOL legacy=NO;
    int rc=SQLITE_ERROR,unassigned=SQLITE_ERROR;
    if(sqlite3_open_v2(path.fileSystemRepresentation,&db,SQLITE_OPEN_READONLY|SQLITE_OPEN_NOMUTEX,NULL)==SQLITE_OK){
        sqlite3_busy_timeout(db,120);
        const char *account="SELECT token_usage, created_at FROM messages WHERE created_at>=?1 AND created_at<?2 AND provider_instance_id=?3 AND (token_usage IS NOT NULL OR role='assistant')";
        const char *session="SELECT token_usage, created_at FROM messages WHERE created_at>=?1 AND created_at<?2 AND session_id=?3 AND (token_usage IS NOT NULL OR role='assistant')";
        const char *unknown="SELECT token_usage, created_at FROM messages WHERE created_at>=?1 AND created_at<?2 AND (provider_instance_id IS NULL OR trim(provider_instance_id)='') AND (token_usage IS NOT NULL OR role='assistant')";
        sqlite3_exec(db,"BEGIN",NULL,NULL,NULL);
        if(inst.length)rc=QScan(db,account,inst,&r,&own);
        if(card)unassigned=QScan(db,unknown,nil,&r,&other);
        if(card&&unassigned==SQLITE_ERROR&&sid.length&&sqlite3_table_column_metadata(db,NULL,"messages","provider_instance_id",NULL,NULL,NULL,NULL,NULL)!=SQLITE_OK){
            legacy=YES;other=(CPQuotaUsage){0};unassigned=QScan(db,session,sid,&r,&other);
        }
        sqlite3_exec(db,"END",NULL,NULL,NULL);
    }
    if(db)sqlite3_close_v2(db);
    NSMutableArray *rows=[NSMutableArray array];
    if(inst.length){
        QMergePet(inst,&r,&own);
        [rows addObject:QLocalRow(inst,@"本机",own,r,cal,rc==SQLITE_DONE)];
    }
    if(!card)return rows;
    QMergePet(@"",&r,&other);
    if(other.seen||!inst.length||legacy)[rows addObject:QLocalRow(@"",legacy?@"未归属·会话":@"未归属",other,r,cal,unassigned==SQLITE_DONE)];
    return rows;
}
// Coalesce the card and the controller's requests, even if a scan is still in flight.
// Only the card asks for trend rows. Without a configured budget the listener skips SQL.
typedef void (^QCompletion)(NSArray *rows);
static void QRequest(NSArray *scope,QCompletion completion){
    static NSMutableDictionary *pending;static NSMutableSet *busy;
    if(!pending){pending=[NSMutableDictionary dictionary];busy=[NSMutableSet set];}
    if(!pending[scope])pending[scope]=[NSNull null];
    if(completion)pending[scope]=[completion copy];
    if([busy containsObject:scope])return;
    [busy addObject:scope];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,250*NSEC_PER_MSEC),dispatch_get_main_queue(),^{
        id callback=pending[scope];[pending removeObjectForKey:scope];
        BOOL card=callback!=NSNull.null;
        dispatch_async(QReader(),^{@autoreleasepool{
            NSArray *rows=QNative(scope[0],scope[1]);
            if(card||[NSUserDefaults.standardUserDefaults doubleForKey:QBudgetKey(scope[0])]>0)
                rows=[rows arrayByAddingObjectsFromArray:QLocal(scope[0],scope[2],card)];
            dispatch_async(dispatch_get_main_queue(),^{
                if(card)((QCompletion)callback)(rows);
                [busy removeObject:scope];if(pending[scope])QRequest(scope,nil);
            });
        }});
    });
}
static NSArray *QScope(CPPetModelInfo *info){return @[info.instanceId?:@"",info.modelId?:@"",info.sessionId?:@""];}
void CPQuotaStart(void){
    static dispatch_once_t once;
    dispatch_once(&once,^{
        NSNotificationCenter *nc=NSNotificationCenter.defaultCenter;
        [nc addObserverForName:QChanged object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){
            if([n.object isKindOfClass:CPPetModelInfo.class])QRequest(QScope(n.object),nil);
        }];
        [nc addObserverForName:CPModelLoopEndedNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n){
            // The monitor publishes its refreshed selection shortly after loop end.
            NSString *sid=QS(n.object);CPPetModelInfo *before=CPModelMonitor.shared.current;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,NSEC_PER_SEC),dispatch_get_main_queue(),^{
                CPPetModelInfo *info=CPModelMonitor.shared.current;
                if(sid.length&&![sid isEqual:info.sessionId])info=[sid isEqual:before.sessionId]?before:nil;
                if(info.instanceId.length)QRequest(QScope(info),nil);
            });
        }];
    });
}
@implementation CPQuotaCard {
    UILabel *_head,*_hint,*_daily;
    NSArray<UILabel *> *_digits;
    NSArray<UIView *> *_bars;
    NSArray<UILabel *> *_dates,*_values;
    UIProgressView *_meter;
    UIButton *_edit;
    NSArray *_rows,*_scope;
    NSString *_instance;
    NSUInteger _index,_generation;
    __weak UIWindow *_oldWindow;
    NSTimer *_tick;
}
- (UILabel *)label:(CGRect)r size:(CGFloat)s {
    UILabel *v=[[UILabel alloc] initWithFrame:r];v.font=[UIFont systemFontOfSize:s weight:UIFontWeightMedium];
    v.adjustsFontSizeToFitWidth=YES;v.minimumScaleFactor=.65;v.textColor=UIColor.secondaryLabelColor;[self addSubview:v];return v;
}
- (instancetype)initWithFrame:(CGRect)frame accent:(UIColor *)color {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.tintColor=color;self.backgroundColor=[color colorWithAlphaComponent:.065];self.layer.cornerRadius=15;
    CGFloat w=frame.size.width;
    _head=[self label:CGRectMake(12,3,w-166,18) size:12];_head.text=@"额度用量";
    _hint=[self label:CGRectMake(w-151,3,97,18) size:11];_hint.textAlignment=NSTextAlignmentRight;
    NSMutableArray *nums=[NSMutableArray array];
    for(int i=0;i<3;i++){
        CGFloat cell=(w-20)/3;CGRect r=CGRectMake(10+cell*i,21,cell-3,14);
        UILabel *caption=[self label:r size:11];caption.text=(@[@"总额度",@"已用额度",@"剩余额度"])[i];caption.textAlignment=NSTextAlignmentCenter;
        UILabel *n=[self label:CGRectMake(r.origin.x,35,r.size.width,20) size:15];
        n.font=[UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightSemibold];n.textColor=UIColor.labelColor;
        n.textAlignment=NSTextAlignmentCenter;n.text=@"—";[nums addObject:n];
    }
    _digits=nums;
    _meter=[[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    _meter.frame=CGRectMake(14,58,w-28,3);_meter.hidden=YES;[self addSubview:_meter];
    _daily=[self label:CGRectMake(10,63,w-20,16) size:11];_daily.textAlignment=NSTextAlignmentCenter;
    NSMutableArray *dates=[NSMutableArray array],*values=[NSMutableArray array],*bars=[NSMutableArray array];
    for(int i=0;i<7;i++){
        CGFloat cell=(w-20)/7,x=10+i*cell;
        UILabel *date=[self label:CGRectMake(x,107,cell,14) size:10];date.textAlignment=NSTextAlignmentCenter;
        UILabel *value=[self label:CGRectMake(x+1,79,cell-2,13) size:10];value.textAlignment=NSTextAlignmentCenter;
        UIView *bar=[[UIView alloc] initWithFrame:CGRectMake(x+cell*.21,106,cell*.58,0)];bar.layer.cornerRadius=2;[self addSubview:bar];
        [dates addObject:date];[values addObject:value];[bars addObject:bar];
    }
    _dates=dates;_values=values;_bars=bars;
    UIButton *cycle=[UIButton buttonWithType:UIButtonTypeCustom];cycle.frame=CGRectMake(0,0,w-54,63);
    cycle.accessibilityLabel=@"切换额度周期或查看本机预算";[cycle addTarget:self action:@selector(next) forControlEvents:UIControlEventTouchUpInside];[self addSubview:cycle];
    _edit=[UIButton buttonWithType:UIButtonTypeSystem];_edit.frame=CGRectMake(w-54,0,54,44);
    _edit.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];_edit.contentEdgeInsets=UIEdgeInsetsMake(0,0,18,0);
    [_edit addTarget:self action:@selector(editBudget) forControlEvents:UIControlEventTouchUpInside];[self addSubview:_edit];
    return self;
}
- (void)didMoveToWindow {
    [super didMoveToWindow];[_tick invalidate];_tick=nil;_generation++;
    NSNotificationCenter *c=NSNotificationCenter.defaultCenter;[c removeObserver:self];
    if(!self.window){[self restore];return;}
    for(NSString *n in @[CPModelDidChangeNotification,CPModelLoopEndedNotification,UIApplicationDidBecomeActiveNotification,NSCalendarDayChangedNotification,NSSystemTimeZoneDidChangeNotification,QChanged])
        [c addObserver:self selector:@selector(changed:) name:n object:nil];
    __weak typeof(self) weak=self;
    _tick=[NSTimer scheduledTimerWithTimeInterval:60 repeats:YES block:^(NSTimer *timer){[weak reload];}];_tick.tolerance=3;
    [self reload];
}
- (void)changed:(NSNotification *)n {
    __weak typeof(self) weak=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,[n.name isEqual:CPModelLoopEndedNotification]?NSEC_PER_SEC:0),dispatch_get_main_queue(),^{[weak reload];});
}
- (void)reload {
    if(!self.window||UIApplication.sharedApplication.applicationState==UIApplicationStateBackground)return;
    NSArray *scope=QScope(CPModelMonitor.shared.current);
    if(![_scope isEqual:scope]){_index=0;_scope=scope;_instance=scope[0];_rows=nil;[self render];}
    NSUInteger gen=++_generation;__weak typeof(self) weak=self;
    QRequest(scope,^(NSArray *all){
        CPQuotaCard *s=weak;if(!s||gen!=s->_generation||!s.window||!all.count)return;
        NSString *selected=s->_rows.count?s->_rows[s->_index][@"scope"]:nil;
        s->_rows=all;s->_index=MIN(s->_index,all.count-1);
        if(selected)for(NSUInteger i=0;i<all.count;i++)if([selected isEqual:all[i][@"scope"]]){s->_index=i;break;}
        [s render];
    });
}
- (void)render {
    NSDictionary *row=_rows.count?_rows[_index]:nil;
    _head.text=row?row[@"title"]:@"正在读取额度…";_hint.text=row[@"note"];
    BOOL can=[row[@"editable"] boolValue];_edit.enabled=can||_rows.count>1;
    [_edit setTitle:can?@"预算":(_rows.count>1?@"切换":@"") forState:UIControlStateNormal];
    if(_rows.count>1)_head.text=[NSString stringWithFormat:@"%@ %lu/%lu ›",_head.text,(unsigned long)_index+1,(unsigned long)_rows.count];
    for(int i=0;i<3;i++)_digits[i].text=row?row[@"values"][i]:@"—";
    double ratio=[row[@"ratio"] doubleValue];_meter.hidden=!row||ratio<0;
    int level=[row[@"level"] intValue];
    _meter.progressTintColor=level==95?UIColor.systemRedColor:(level==80?UIColor.systemOrangeColor:self.tintColor);
    _meter.progress=MAX(0,ratio);_digits[2].textColor=_meter.progressTintColor;
    _hint.textColor=level?_meter.progressTintColor:UIColor.secondaryLabelColor;
    if(level)_hint.text=[NSString stringWithFormat:@"%d%% · %@",level,_hint.text];
    NSDictionary *local=row;
    if(!local[@"local"])for(NSDictionary *item in _rows)if(item[@"local"]){local=item;break;}
    _daily.text=local[@"today"];double peak=[local[@"peak"] doubleValue];
    for(int i=0;i<7;i++){
        NSDictionary *day=local[@"trend"][i];_dates[i].text=day[@"date"];_values[i].text=day[@"value"];
        _values[i].textColor=[day[@"known"] boolValue]?UIColor.labelColor:UIColor.tertiaryLabelColor;
        UIView *bar=_bars[i];bar.backgroundColor=[self.tintColor colorWithAlphaComponent:i==6?1:.55];
        CGFloat h=peak>0?14*[day[@"n"] doubleValue]/peak:0;
        if(h>0)h=MAX(h,2);CGRect rect=bar.frame;rect.origin.y=106-h;rect.size.height=h;bar.frame=rect;
    }
}
- (void)next {if(_rows.count>1){_index=(_index+1)%_rows.count;[self render];}else [self reload];}
- (void)restore {[_oldWindow makeKeyWindow];_oldWindow=nil;}
- (void)editBudget {
    if(!_rows.count||![_rows[_index][@"editable"] boolValue]){[self next];return;}
    UIWindow *w=self.window; UIViewController *vc=w.rootViewController;
    if(!vc||vc.presentedViewController||!_instance.length)return;
    NSString *inst=_instance,*key=QBudgetKey(inst);NSUserDefaults *defaults=NSUserDefaults.standardUserDefaults;
    if(w.windowScene.keyWindow!=w)_oldWindow=w.windowScene.keyWindow;
    [w makeKeyWindow];
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"每月 Token 预算" message:@"按当前服务实例单独统计本机用量（含桌宠，未归属另列），每月 1 日重新计算。不是账户余额，也不会限制请求。留空清除。" preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"例如 1000000"; f.keyboardType=UIKeyboardTypeNumberPad;f.text=[[defaults objectForKey:key] stringValue];}];
    __weak typeof(self) weak=self; __weak UITextField *field=alert.textFields.firstObject;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *a){[weak restore];}]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
        [weak restore];NSString *v=field.text;if(!v||![inst isEqual:CPModelMonitor.shared.current.instanceId])return;
        if(!v.length)[defaults removeObjectForKey:key];
        else if(v.length<=14&&[v longLongValue]>0&&[v rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"0123456789"].invertedSet].location==NSNotFound)[defaults setObject:@(v.longLongValue) forKey:key];
        else {CPQuotaCard *s=weak;if(s)s->_hint.text=@"请填正整数";return;}
        [weak reload];
    }]];
    [vc presentViewController:alert animated:YES completion:nil];
}
@end
