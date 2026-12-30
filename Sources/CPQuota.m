// CrossPet Minis: read only Minis' own snapshots. No network, credentials or provider SDK.
#import "CPPet.h"
#import "CPRules.h"
#import <sqlite3.h>
#import <fnmatch.h>

static NSDictionary *QD(id x){return [x isKindOfClass:NSDictionary.class]?x:nil;}
static NSArray *QA(id x){return [x isKindOfClass:NSArray.class]?x:@[];}
static NSString *QS(id x){return [x isKindOfClass:NSString.class]?x:@"";}
static id QJSON(NSData *d){return d.length?[NSJSONSerialization JSONObjectWithData:d options:0 error:NULL]:nil;}
static double QN(id x){
    if([x isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)x)!=CFBooleanGetTypeID())return [x doubleValue];
    NSString *s=QS(x); if(!s.length||s.length>48)return NAN;
    NSScanner *scan=[NSScanner scannerWithString:s]; double v;
    return [scan scanDouble:&v] && scan.isAtEnd && isfinite(v)?v:NAN;
}
static NSString *QText(double x,BOOL pct){
    if(!isfinite(x))return @"—";
    NSNumberFormatter *f=[NSNumberFormatter new]; f.numberStyle=NSNumberFormatterDecimalStyle;
    f.maximumFractionDigits=pct?2:4;
    NSString *s=[f stringFromNumber:@(x)]?:@"—";
    if(x>0 && x<(pct?.005:.00005))s=pct?@"<0.01":@"<0.0001";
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
    if(u[@"credits"])return QD(u[@"credits"])[@"name"] && QS(QD(u[@"credits"])[@"name"]).length?QS(QD(u[@"credits"])[@"name"]):@"积分";
    if(u[@"custom"])return QS(QD(u[@"custom"])[@"name"]);
    return @"";
}
// Keep unknown fields unknown. Never infer a prepaid cap from a balance.
static NSDictionary *QRow(NSString *title,NSString *note,double total,double used,double left,BOOL pct,BOOL capped,BOOL unlimited){
    if(capped && !unlimited){
        if(isnan(total)&&used>=0&&left>=0)total=used+left;
        if(isnan(used)&&total>=left&&left>=0)used=total-left;
        if(isnan(left)&&total>=0&&used>=0)left=fmax(0,total-used);
    }
    double ratio=capped&&!unlimited&&total>0&&used>=0?fmin(1,used/total):-1;
    return @{@"title":title,@"note":note,@"ratio":@(ratio),@"values":@[unlimited?@"不限":QText(total,pct),QText(used,pct),unlimited?@"不限":QText(left,pct)]};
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
    NSISO8601DateFormatter *iso=[NSISO8601DateFormatter new];
    NSDateFormatter *time=[NSDateFormatter new];time.dateFormat=@"HH:mm";
    for(id item in QA(store[@"pools"])){
        NSDictionary *p=QD(item); NSString *kind=QS(p[@"kind"]);
        if(![sub isEqual:p[@"subjectId"]]||!QS(p[@"id"]).length||![keys containsObject:p[@"id"]]||[kind isEqual:@"rateLimit"])continue;
        BOOL capped=![kind isEqual:@"prepaidBalance"],unlimited=[@YES isEqual:p[@"unlimited"]];
        for(id raw in [@[p] arrayByAddingObjectsFromArray:QA(p[@"windows"])]){
            NSDictionary *w=QD(raw),*a=QD(w[@"amounts"]); BOOL window=w!=p;
            NSDate *date=[iso dateFromString:QS(w[@"observedAt"])]; NSTimeInterval age=-date.timeIntervalSinceNow;
            NSDate *reset=[iso dateFromString:QS(w[@"resetsAt"])];
            if(!date||age< -300||age>(window?3600:21600)||(reset&&reset.timeIntervalSinceNow<=0))continue;
            double t=QN(a[@"total"]),u=QN(a[@"used"]),r=QN(a[@"remaining"]);
            double f=QN(w[@"reportedUsedFraction"]); if(isnan(f))f=1-QN(w[@"reportedRemainingFraction"]);
            BOOL pct=QD(p[@"unit"])[@"percentOnly"]!=nil;
            if(capped&&f>=0&&f<=1&&isnan(t)&&isnan(u)&&isnan(r)){t=100;u=f*100;pct=YES;}
            if(!unlimited&&isnan(t)&&isnan(u)&&isnan(r))continue;
            NSString *tag=window?QS(w[@"id"]):QS(p[@"vendorLabel"]);
            NSString *title=[NSString stringWithFormat:@"Minis · %@ %@",tag.length?tag:(capped?@"额度":@"余额"),pct?@"":QUnit(QD(p[@"unit"]))];
            NSString *stamp=[NSString stringWithFormat:@"%@%@",age>=900?@"旧快照 ":@"更新 ",[time stringFromDate:date]];
            [rows addObject:QRow(title,stamp,t,u,r,pct,capped,unlimited)];
        }
    }
    return rows;
}

#import "CPQuota.h"
static NSString *const QChanged=@"CPQuotaPetUsageChanged";
static NSString *QBudgetKey(NSString *inst){return [@"crosspet.monthBudget." stringByAppendingString:inst];}
static NSDate *QStart(void){
    NSCalendar *cal=[[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    return [cal dateFromComponents:[cal components:NSCalendarUnitYear|NSCalendarUnitMonth fromDate:NSDate.date]];
}
static NSString *QPetKey(NSString *inst){return [@"crosspet.monthPet." stringByAppendingString:inst];}
// Mirror Minis' four disjoint counters. A provider total, when given, already includes caches.
static double QCount(NSDictionary *u){
    for(NSString *k in @[@"total_tokens",@"totalTokenCount",@"totalTokens"]){
        double n=QN(u[k]); if(n>=0&&n<1e14&&n==floor(n))return n;
    }
    double sum=0;BOOL seen=NO;
    for(NSArray *aliases in @[@[@"inputTokens",@"input",@"prompt_tokens",@"input_tokens",@"promptTokenCount"],
        @[@"outputTokens",@"output",@"completion_tokens",@"output_tokens",@"candidatesTokenCount"],
        @[@"cacheCreationTokens",@"cacheWrite",@"cacheWriteInputTokens",@"cache_creation_input_tokens"],
        @[@"cacheReadTokens",@"cacheRead",@"cacheReadInputTokens",@"cache_read_input_tokens"],@[@"thoughtsTokenCount"]]){
        for(NSString *k in aliases){
            if(!u[k]||u[k]==NSNull.null)continue;
            double n=QN(u[k]); if(!(n>=0&&n<1e14&&floor(n)==n))return NAN;
            seen=YES;sum+=n;break;
        }
    }
    return seen?sum:NAN;
}
static NSDictionary *QPet(NSString *inst,NSDate *start){
    NSDictionary *data=[NSUserDefaults.standardUserDefaults dictionaryForKey:QPetKey(inst)];
    return [data[@"start"] isEqual:start]?data:@{};
}
void CPRecordPetUsage(CPPetModelInfo *model,NSDictionary *response){
    NSString *inst=model.instanceId; if(!inst.length)return;
    double n=QCount(QD(response[@"usage"])?:QD(response[@"usageMetadata"]));
    dispatch_async(dispatch_get_main_queue(),^{
        NSDate *start=QStart(); NSDictionary *was=QPet(inst,start);
        NSDate *day = [[NSCalendar currentCalendar] startOfDayForDate:NSDate.date];
        BOOL sameDay = [was[@"day"] isEqual:day];
        double daily = sameDay ? [was[@"today"] doubleValue] : 0;
        NSUInteger records = sameDay ? [was[@"records"] unsignedIntegerValue] : 0;
        BOOL incomplete = sameDay && [was[@"dayPartial"] boolValue];
        NSDictionary *now=@{@"day":day, @"today":@(daily+(isfinite(n)?n:0)),
                            @"records":@(records+(isfinite(n)?1:0)), @"dayPartial":@(incomplete||!isfinite(n)),@"start":start,@"sum":@([was[@"sum"] doubleValue]+(isfinite(n)?n:0)),
                            @"partial":@([was[@"partial"] boolValue]||!isfinite(n))};
        [NSUserDefaults.standardUserDefaults setObject:now forKey:QPetKey(inst)];
        [NSNotificationCenter.defaultCenter postNotificationName:QChanged object:nil];
    });
}
// Called on a utility queue, not the model monitor's main-thread SQLite handle.
static NSDictionary *QLocal(NSString *inst,NSString *sid){
    NSDate *start=QStart(); double limit=inst.length?[NSUserDefaults.standardUserDefaults doubleForKey:QBudgetKey(inst)]:0;
    NSString *path=[NSHomeDirectory() stringByAppendingPathComponent:@"Library/MinisChat/minis.db"];
    sqlite3 *db=NULL; sqlite3_stmt *st=NULL; BOOL exact=NO,partial=NO; int rc=SQLITE_ERROR;
    CPUsage stats = {0};
    NSDate *day = [[NSCalendar currentCalendar] startOfDayForDate:NSDate.date];
    NSUInteger valid=0;
    if(sqlite3_open_v2(path.fileSystemRepresentation,&db,SQLITE_OPEN_READONLY|SQLITE_OPEN_NOMUTEX,NULL)==SQLITE_OK){
        sqlite3_busy_timeout(db,120);
        const char *account="SELECT token_usage, created_at FROM messages WHERE created_at>=?1 AND created_at<?2 AND provider_instance_id=?3 AND (token_usage IS NOT NULL OR role='assistant')";
        const char *session="SELECT token_usage, created_at FROM messages WHERE created_at>=?1 AND created_at<?2 AND session_id=?3 AND (token_usage IS NOT NULL OR role='assistant')";
        exact=inst.length&&sqlite3_prepare_v2(db,account,-1,&st,NULL)==SQLITE_OK;
        if(exact||(sid.length&&sqlite3_prepare_v2(db,session,-1,&st,NULL)==SQLITE_OK)){
            sqlite3_bind_double(st,1,start.timeIntervalSince1970);
            sqlite3_bind_double(st,2,NSDate.date.timeIntervalSince1970+1);
            sqlite3_bind_text(st,3,(exact?inst:sid).UTF8String,-1,SQLITE_TRANSIENT);
            while((rc=sqlite3_step(st))==SQLITE_ROW){@autoreleasepool{
                BOOL today = sqlite3_column_double(st,1) >= day.timeIntervalSince1970;
                const void *bytes=sqlite3_column_blob(st,0); int len=sqlite3_column_bytes(st,0);
                if(!bytes||len<=0||len>65536){CPUsageAdd(&stats,NAN,today);continue;}
                NSDictionary *u=QD(QJSON([NSData dataWithBytes:bytes length:len]));
                if([@YES isEqual:u[@"copied"]])continue;
                double n=QCount(u);
                CPUsageAdd(&stats,n,today);
                if(isfinite(n))valid++;
            }}
        }
    }
    if(st)sqlite3_finalize(st);if(db)sqlite3_close_v2(db);
    double used=stats.month;
    partial=stats.partial;
    if(exact){
        NSDictionary *pet=QPet(inst,start);
        used+=[pet[@"sum"] doubleValue];partial|=[pet[@"partial"] boolValue];
        if([day isEqual:pet[@"day"]]){
            stats.today += [pet[@"today"] doubleValue];
            stats.count += [pet[@"records"] unsignedIntegerValue];
            stats.dayPartial |= [pet[@"dayPartial"] boolValue];
        }
    }
    NSString *note=exact?@"已记录":@"仅本会话";
    if(rc!=SQLITE_DONE){used=NAN;note=@"暂不可读";}
    else if(partial){note=@"部分记录";if(!valid&&!used)used=NAN;}
    else if(!valid&&!used){note=@"暂无记录";used=NAN;}
    if(!exact||limit<=0)limit=NAN;
    if(used>limit)note=partial?@"部分 · 超预算":@"已超预算";
    NSMutableDictionary *row=[QRow(exact?@"本机月预算 · Token":@"会话本月 · Token",note,limit,used,NAN,NO,YES,NO) mutableCopy];
    row[@"local"]=@YES;row[@"editable"]=@(exact&&rc==SQLITE_DONE);
    if(partial||!isfinite(used))row[@"values"]=@[QText(limit,NO),QText(used,NO),@"—"];
    if(partial) row[@"ratio"]=@(-1);
    if(rc!=SQLITE_DONE)row[@"today"]=@"今日用量暂不可读";
    else if(!stats.count) row[@"today"]=stats.dayPartial?@"今日 · 接口未返回用量":@"今日 · 暂无用量记录";
    else row[@"today"]=[NSString stringWithFormat:@"今日%@ · %@ Token · %lu 条用量记录%@",
         exact?@"本机":@"本会话",QText(stats.today,NO),stats.count,stats.dayPartial?@"（部分）":@""];
    return row;
}

@implementation CPQuotaCard {
    UILabel *_head,*_hint,*_daily;
    NSArray<UILabel *> *_digits;
    UIProgressView *_meter;
    UIButton *_edit;
    NSArray *_rows;
    NSString *_scope,*_instance;
    NSUInteger _index,_generation;
    __weak UIWindow *_oldWindow;
    NSTimer *_tick;
}
- (UILabel *)label:(CGRect)r size:(CGFloat)s {
    UILabel *v=[[UILabel alloc] initWithFrame:r];v.font=[UIFont systemFontOfSize:s weight:UIFontWeightMedium];
    v.adjustsFontSizeToFitWidth=YES;v.minimumScaleFactor=.68;v.textColor=UIColor.secondaryLabelColor;[self addSubview:v];return v;
}
- (instancetype)initWithFrame:(CGRect)frame accent:(UIColor *)color {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.tintColor=color;self.backgroundColor=[color colorWithAlphaComponent:.065]; self.layer.cornerRadius=15;
    CGFloat w=frame.size.width;
    _head=[self label:CGRectMake(12,4,w-157,19) size:12];_head.text=@"额度用量";
    _hint=[self label:CGRectMake(w-143,4,84,19) size:11];_hint.textAlignment=NSTextAlignmentRight;
    NSMutableArray *nums=[NSMutableArray array];
    for(int i=0;i<3;i++){
        CGFloat cell=(w-20)/3; CGRect r=CGRectMake(10+cell*i,25,cell-3,15);
        UILabel *caption=[self label:r size:11]; caption.text=(@[@"总额度",@"已用额度",@"剩余额度"])[i];caption.textAlignment=NSTextAlignmentCenter;
        UILabel *n=[self label:CGRectMake(r.origin.x,40,r.size.width,21) size:15];
        n.font=[UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightSemibold];n.textColor=UIColor.labelColor;
        n.textAlignment=NSTextAlignmentCenter;n.text=@"—";[nums addObject:n];
    }
    _digits=nums;
    _meter=[[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
    _meter.frame=CGRectMake(14,66,w-28,3);_meter.hidden=YES;[self addSubview:_meter];
    _daily=[self label:CGRectMake(10,72,w-20,17) size:11];
    _daily.textAlignment=NSTextAlignmentCenter;
    UIButton *cycle=[UIButton buttonWithType:UIButtonTypeCustom];cycle.frame=CGRectMake(0,0,w-56,74);
    cycle.accessibilityLabel=@"切换额度周期或查看本机预算";[cycle addTarget:self action:@selector(next) forControlEvents:UIControlEventTouchUpInside];[self addSubview:cycle];
    _edit=[UIButton buttonWithType:UIButtonTypeSystem];_edit.frame=CGRectMake(w-56,0,54,44);
    _edit.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];_edit.contentEdgeInsets=UIEdgeInsetsMake(0,0,16,0);
    [_edit addTarget:self action:@selector(editBudget) forControlEvents:UIControlEventTouchUpInside];[self addSubview:_edit];
    return self;
}
- (void)didMoveToWindow {
    [super didMoveToWindow]; [_tick invalidate]; _tick=nil; _generation++;
    NSNotificationCenter *c=NSNotificationCenter.defaultCenter;[c removeObserver:self];
    if(!self.window){[self restore];return;}
    for(NSString *n in @[CPModelDidChangeNotification,CPModelLoopEndedNotification,UIApplicationDidBecomeActiveNotification,NSCalendarDayChangedNotification,QChanged])
        [c addObserver:self selector:@selector(changed:) name:n object:nil];
    __weak typeof(self) weak=self;
    _tick=[NSTimer scheduledTimerWithTimeInterval:60 repeats:YES block:^(NSTimer *timer){[weak reload];}];
    [self reload];
}
- (void)changed:(NSNotification *)n {
    __weak typeof(self) weak=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,[n.name isEqual:CPModelLoopEndedNotification]?NSEC_PER_SEC:0),dispatch_get_main_queue(),^{[weak reload];});
}
- (void)reload {
    if(!self.window || UIApplication.sharedApplication.applicationState==UIApplicationStateBackground)return;
    CPPetModelInfo *info=CPModelMonitor.shared.current;
    NSString *inst=info.instanceId?:@"",*mid=info.modelId?:@"",*sid=info.sessionId?:@"";
    NSString *scope=[NSString stringWithFormat:@"%@/%@/%@",inst,mid,sid];
    if(![_scope isEqual:scope]){_index=0;_scope=scope;_instance=inst;_rows=nil;[self render];}
    NSUInteger gen=++_generation;
    __weak typeof(self) weak=self;
    static dispatch_queue_t reader;
    static dispatch_once_t once;
    dispatch_once(&once, ^{reader=dispatch_queue_create("crosspet.usage", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_UTILITY,0));});
    dispatch_async(reader,^{@autoreleasepool{
        if (!weak) return;
        NSArray *all=[QNative(inst,mid) arrayByAddingObject:QLocal(inst,sid)];
        dispatch_async(dispatch_get_main_queue(),^{
            CPQuotaCard *s=weak;if(!s||gen!=s->_generation||!s.window)return;
            BOOL local=s->_rows.count>1&&[s->_rows[s->_index][@"local"] boolValue];
            s->_rows=all;s->_index=local?all.count-1:MIN(s->_index,all.count-1);[s render];
        });
    }});
}
- (void)render {
    NSDictionary *row=_rows.count?_rows[_index]:nil;
    _head.text=row?row[@"title"]:@"正在读取额度…";_hint.text=row[@"note"];
    _daily.text=[_rows.lastObject objectForKey:@"today"];
    BOOL can=[row[@"editable"] boolValue];_edit.enabled=can||_rows.count>1;
    [_edit setTitle:can?@"预算":(_rows.count>1?@"切换":@"") forState:UIControlStateNormal];
    if(_rows.count>1)_head.text=[NSString stringWithFormat:@"%@  %lu/%lu ›",_head.text,(unsigned long)_index+1,(unsigned long)_rows.count];
    for(int i=0;i<3;i++)_digits[i].text=row?row[@"values"][i]:@"—";
    float ratio=[row[@"ratio"] floatValue];_meter.hidden=!row||ratio<0;
    _meter.progressTintColor=ratio>=.95?UIColor.systemRedColor:(ratio>=.8?UIColor.systemOrangeColor:self.tintColor);
    _meter.progress=MAX(0,ratio);_digits[2].textColor=ratio>=.8?_meter.progressTintColor:self.tintColor;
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
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"每月 Token 预算" message:@"仅统计当前服务在本机记录的用量，每月 1 日重新计算。不是账户余额，也不会限制请求。留空清除。" preferredStyle:UIAlertControllerStyleAlert];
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
