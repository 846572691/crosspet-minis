// No blanket defaults dump. Both directions must pass the same closed schema.
#import "CPArchive.h"
#import "CPPet.h"
#import "CPPetProgress.h"
#import <CommonCrypto/CommonDigest.h>
#import <sys/stat.h>
#import <fcntl.h>
#import <unistd.h>
#import <math.h>

static const NSUInteger CPFileMax = 65536;
static NSString *const CPBudgetPrefix = @"crosspet.monthBudget.";
static NSString *const CPFormat = @"CrossPet.Minis";

static BOOL CPBool(id v) {
    return [v isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)v) == CFBooleanGetTypeID();
}
static BOOL CPNumber(id v, double lo, double hi, BOOL whole) {
    if (![v isKindOfClass:NSNumber.class] || CPBool(v)) return NO;
    double n = [v doubleValue];
    return isfinite(n) && n >= lo && n <= hi && (!whole || [v isEqualToNumber:@([v longLongValue])]);
}
static BOOL CPDay(id v) {
    if (![v isKindOfClass:NSString.class] || [v length] != 10) return NO;
    static NSDateFormatter *df;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        df = [NSDateFormatter new];
        df.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        df.timeZone = [NSTimeZone timeZoneForSecondsFromGMT:0];
        df.dateFormat = @"yyyy-MM-dd";
    });
    NSDate *d = [df dateFromString:v];
    return d && [[df stringFromDate:d] isEqual:v] && d.timeIntervalSince1970 >= 0 && d.timeIntervalSinceNow < 172800;
}
static BOOL CPQuestData(id obj) {
    if (![obj isKindOfClass:NSDictionary.class] || [obj count] > 6) return NO;
    NSDictionary *limits = @{@"feed":@1, @"play":@2, @"pat":@3};
    for (NSString *key in obj) {
        if ([key hasPrefix:@"paid."]) {
            NSString *name = [key substringFromIndex:5];
            if (!limits[name] || !CPBool(obj[key]) || ([obj[key] boolValue] && ![limits[name] isEqual:obj[name]])) return NO;
        } else if (!limits[key] || !CPNumber(obj[key], 0, [limits[key] intValue], YES)) return NO;
    }
    return YES;
}
static NSArray *CPPets(void) {
    NSMutableOrderedSet *ids = [NSMutableOrderedSet orderedSetWithArray:CPCharacterCatalog.allCharacterIds];
    [ids addObject:@"unknown"];
    return ids.array;
}
// Rules are either names or finite enumerations from the bundled catalog.
static NSDictionary *CPRulesForSave(void) {
    NSMutableDictionary *rules = [@{
        @"crosspet.coins":@"count", @"crosspet.scale":@"scale", @"crosspet.chatterLevel":@"chatter",
        @"crosspet.manualChar":[CPCharacterCatalog.allCharacterIds arrayByAddingObject:@""],
        @"crosspet.quest.day":@"day", @"crosspet.quest.data":@"quests",
        @"crosspet.haptics":@"bool", @"crosspet.dockAuto":@"bool", @"crosspet.passthrough":@"bool",
        @"crosspet.avoidDisabled":@"bool"
    } mutableCopy];
    for (NSString *cid in CPPets()) {
        NSString *p = [NSString stringWithFormat:@"crosspet.%@.",cid];
        for (NSString *field in @[@"meals", @"sessions", @"companionDays", @"streak"])
            rules[[p stringByAppendingString:field]] = @"count";
        for (NSString *field in @[@"level", @"xp", @"xpInLevel", @"achievements", @"waterHistory", @"waterStreak"])
            rules[[p stringByAppendingString:field]] = field;
        rules[[p stringByAppendingString:@"waterLast"]] = @"day";
        rules[[p stringByAppendingString:@"lastActive"]] = @"day";
        NSArray *skins = [[CPCharacterCatalog skinsForCharacter:cid] valueForKey:@"id"];
        rules[[@"crosspet.skin." stringByAppendingString:cid]] = [skins arrayByAddingObject:@""];
        for (NSString *field in @[@"hunger", @"mood", @"energy", @"ts"])
            rules[[NSString stringWithFormat:@"crosspet.stat.%@.%@",cid,field]] = [field isEqual:@"ts"] ? @"time" : @"stat";
    }
    return rules;
}
static BOOL CPValidValue(id v, id rule) {
    if ([rule isKindOfClass:NSArray.class]) return [v isKindOfClass:NSString.class] && [rule containsObject:v];
    if ([rule isEqual:@"count"]) return CPNumber(v,0,1000000000,YES);
    if ([rule isEqual:@"scale"]) return CPNumber(v,0.3,3,NO);
    if ([rule isEqual:@"chatter"]) return CPNumber(v,0,2,YES);
    if ([rule isEqual:@"level"]) return CPNumber(v,1,100000,YES);
    if ([rule isEqual:@"xp"]) return CPNumber(v,0,600006000000,YES);
    if ([rule isEqual:@"xpInLevel"]) return CPNumber(v,0,11999999,YES);
    if ([rule isEqual:@"waterStreak"]) return CPNumber(v,0,60,YES);
    if ([rule isEqual:@"bool"]) return CPBool(v);
    if ([rule isEqual:@"day"]) return CPDay(v);
    if ([rule isEqual:@"quests"]) return CPQuestData(v);
    if ([rule isEqual:@"stat"]) return CPNumber(v,0,100,NO);
    if ([rule isEqual:@"time"]) return CPNumber(v,1,NSDate.date.timeIntervalSince1970 + 86400,NO);
    if (![v isKindOfClass:NSArray.class] || [v count] > 60) return NO;
    if ([rule isEqual:@"waterHistory"]) {
        for (id d in v) if (!CPDay(d)) return NO;
        return YES;
    }
    if ([rule isEqual:@"achievements"]) {
        NSArray *names = [[CPPetProgress.shared achievementWallForCharacter:@"unknown"] valueForKey:@"key"];
        for (id s in v) if (![s isKindOfClass:NSString.class] || ![names containsObject:s]) return NO;
        return [NSSet setWithArray:v].count == [v count];
    }
    return NO;
}

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

// Resolve a salted budget tag ONLY to an existing, configured instance. Never
// write a defaults key constructed from an identifier supplied by a file.
@interface CPModelMonitor (CPArchiveInstances)
- (NSArray<NSDictionary *> *)instances;
@end
static NSDictionary *CPBudgetMap(NSString *salt) {
    CPModelMonitor *monitor = CPModelMonitor.shared;
    NSMutableSet *ids = [NSMutableSet set];
    if ([monitor respondsToSelector:@selector(instances)]) {
        for (NSDictionary *row in monitor.instances) {
            if (![row isKindOfClass:NSDictionary.class]) continue;
            id name = row[@"id"];
            if ([name isKindOfClass:NSString.class] && [name length]) [ids addObject:name];
        }
    }
    if (monitor.current.instanceId.length) [ids addObject:monitor.current.instanceId];
    NSMutableDictionary *keys = [NSMutableDictionary dictionary];
    for (NSString *name in ids) {
        if (name.length > 256) continue;
        NSData *input = [[salt stringByAppendingString:name] dataUsingEncoding:NSUTF8StringEncoding];
        unsigned char digest[CC_SHA256_DIGEST_LENGTH];
        CC_SHA256(input.bytes, (CC_LONG)input.length, digest);
        NSString *tag = [[NSData dataWithBytes:digest length:sizeof digest] base64EncodedStringWithOptions:0];
        keys[tag] = [CPBudgetPrefix stringByAppendingString:name];
    }
    return keys;
}

static BOOL CPValidGroups(NSDictionary *values) {
    if (!!values[@"crosspet.quest.day"] != !!values[@"crosspet.quest.data"]) return NO;
    for (NSString *cid in CPPets()) {
        NSString *p = [NSString stringWithFormat:@"crosspet.%@.",cid];
        NSNumber *lv = values[[p stringByAppendingString:@"level"]];
        NSNumber *xp = values[[p stringByAppendingString:@"xp"]];
        NSNumber *part = values[[p stringByAppendingString:@"xpInLevel"]];
        if (lv || xp || part) {
            long long l = lv.longLongValue;
            if (!lv || !xp || !part || part.longLongValue >= 120*l ||
                xp.longLongValue != 60*l*(l-1) + part.longLongValue) return NO;
        }
        NSUInteger count = 0;
        for (NSString *f in @[@"hunger",@"mood",@"energy",@"ts"])
            if (values[[NSString stringWithFormat:@"crosspet.stat.%@.%@",cid,f]]) ++count;
        if (count && count != 4) return NO;
    }
    return YES;
}

static NSDictionary *CPImportPlan(NSDictionary *root, NSUInteger *skipped) {
    if (![root isKindOfClass:NSDictionary.class] || root.count != 5 || ![CPFormat isEqual:root[@"format"]] ||
        !CPNumber(root[@"version"],1,1,YES)) return nil;
    NSString *salt = root[@"salt"];
    NSDictionary *values = root[@"values"], *budgets = root[@"budgets"];
    if (![salt isKindOfClass:NSString.class] || salt.length != 36 || ![[NSUUID alloc] initWithUUIDString:salt] ||
        ![values isKindOfClass:NSDictionary.class] || ![budgets isKindOfClass:NSDictionary.class] || budgets.count > 128) return nil;
    NSDictionary *rules = CPRulesForSave();
    if (values.count > rules.count) return nil;
    for (NSString *key in values) if (!rules[key] || !CPValidValue(values[key],rules[key])) return nil;
    if (!CPValidGroups(values)) return nil;
    NSMutableDictionary *plan = [values mutableCopy];
    NSDictionary *map = CPBudgetMap(salt);
    for (NSString *tag in budgets) {
        if (tag.length != 44 || [[[NSData alloc] initWithBase64EncodedString:tag options:0] length] != CC_SHA256_DIGEST_LENGTH ||
            !CPNumber(budgets[tag],1,99999999999999LL,YES)) return nil;
        if (map[tag]) plan[map[tag]] = budgets[tag];
        else ++*skipped;
    }
    return plan.count ? [plan copy] : nil;
}

static NSData *CPExportData(void) {
    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
    NSString *salt = NSUUID.UUID.UUIDString;
    NSDictionary *rules = CPRulesForSave(), *map = CPBudgetMap(salt);
    NSMutableDictionary *values = [NSMutableDictionary dictionary], *budgets = [NSMutableDictionary dictionary];
    for (NSString *key in rules) {
        id value = [ud objectForKey:key];
        if (value && CPValidValue(value,rules[key])) values[key] = value;
    }
    // Prior versions could persist just the anchor on the first status query.
    for (NSString *cid in CPPets()) {
        NSString *prefix = [NSString stringWithFormat:@"crosspet.stat.%@.",cid];
        if (!values[[prefix stringByAppendingString:@"ts"]]) continue;
        NSDictionary *initial = @{@"hunger":@82,@"mood":@88,@"energy":@90};
        for (NSString *field in initial) {
            NSString *key = [prefix stringByAppendingString:field];
            if (![ud objectForKey:key]) values[key] = initial[field];
        }
    }
    for (NSString *tag in map) {
        id v = [ud objectForKey:map[tag]];
        if (CPNumber(v,1,99999999999999LL,YES)) budgets[tag] = v;
    }
    NSDictionary *root = @{@"format":CPFormat,@"version":@1,@"values":values,@"salt":salt,@"budgets":budgets};
    NSUInteger skipped = 0;
    if (!CPImportPlan(root,&skipped)) return nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:root options:NSJSONWritingSortedKeys error:NULL];
    return data.length <= CPFileMax ? data : nil;
}

// Bound byte count, nesting and number of object fields before decoding. Our
// format has no escaped keys or text fields (base64 '/' can be escaped).
static NSInteger CPFieldCount(const unsigned char *p, NSUInteger n) {
    NSInteger depth = 0, fields = 0;
    BOOL quoted = NO;
    for (NSUInteger i=0; i<n; ++i) {
        unsigned char c = p[i];
        if (!c) return -1;
        if (quoted && c == '\\') { if (++i == n) return -1; continue; }
        if (c == '"') quoted = !quoted;
        else if (!quoted) {
            if ((c == '{' || c == '[') && ++depth > 3) return -1;
            if ((c == '}' || c == ']') && --depth < 0) return -1;
            if (c == ':' && ++fields > 512) return -1;
        }
    }
    return depth || quoted ? -1 : fields;
}

static NSDictionary *CPReadDocument(NSURL *url) {
    if (!url.isFileURL || ![url.pathExtension.lowercaseString isEqual:@"json"]) return nil;
    BOOL scoped = [url startAccessingSecurityScopedResource];
    __block NSDictionary *document = nil;
    @try {
        NSFileCoordinator *coordinator = [[NSFileCoordinator alloc] initWithFilePresenter:nil];
        [coordinator coordinateReadingItemAtURL:url options:0 error:NULL byAccessor:^(NSURL *file){
            if (!file.isFileURL || !file.fileSystemRepresentation) return;
            int fd = open(file.fileSystemRepresentation, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
            if (fd < 0) return;
            struct stat st;
            NSMutableData *data = nil;
            if (!fstat(fd,&st) && S_ISREG(st.st_mode) && st.st_size > 0 && st.st_size <= (off_t)CPFileMax) {
                data = [NSMutableData dataWithLength:(NSUInteger)st.st_size + 1];
                NSUInteger used = 0;
                while (used < data.length) {
                    ssize_t got = read(fd, (char *)data.mutableBytes + used, data.length - used);
                    if (got == 0) break;
                    if (got < 0) { used = 0; break; }
                    used += (NSUInteger)got;
                }
                if (used != (NSUInteger)st.st_size) data = nil;
                else data.length = used;
            }
            close(fd);
            NSInteger fields = CPFieldCount(data.bytes,data.length);
            if (fields < 5) return;
            NSDictionary *root = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
            if (![root isKindOfClass:NSDictionary.class]) return;
            // A duplicate dictionary key is collapsed by Foundation. Compare
            // field counts before and after decoding to reject ambiguous files.
            NSData *encoded = [NSJSONSerialization dataWithJSONObject:root options:0 error:NULL];
            if (fields == CPFieldCount(encoded.bytes,encoded.length)) document = root;
        }];
    } @catch (NSException *e) { document = nil; }
    @finally { if (scoped) [url stopAccessingSecurityScopedResource]; }
    return document;
}

// Snapshot exactly the affected keys. NSNull is an internal tombstone only;
// the importer never accepts it. No gameplay setters or XP notifications here.
static NSDictionary *CPSnapshot(NSDictionary *plan) {
    NSMutableDictionary *saved = [NSMutableDictionary dictionary];
    for (NSString *k in plan) saved[k] = [NSUserDefaults.standardUserDefaults objectForKey:k] ?: NSNull.null;
    return saved;
}
static BOOL CPApply(NSDictionary *plan) {
    NSUserDefaults *ud = NSUserDefaults.standardUserDefaults;
    @try {
        for (NSString *k in plan) {
            if (plan[k] == NSNull.null) [ud removeObjectForKey:k];
            else [ud setObject:plan[k] forKey:k];
        }
        return [CPSnapshot(plan) isEqual:plan];
    } @catch (NSException *e) { return NO; }
}

@interface CPArchiveSession : NSObject <UIDocumentPickerDelegate, UIAdaptivePresentationControllerDelegate>
@property(nonatomic,strong) UIWindow *window;
@property(nonatomic,weak) UIWindow *previous;
@property(nonatomic,copy) void (^result)(NSString *, BOOL);
@property(nonatomic,strong) NSURL *temporary;
@property(nonatomic,strong) UIDocumentPickerViewController *picker;
@property(nonatomic,assign) BOOL importing;
@property(nonatomic,assign) BOOL changed;
- (void)start;
@end

// UIKit's picker delegate is weak. Keep one strong owner through every sheet.
static CPArchiveSession *CPActiveArchive;
@implementation CPArchiveSession
- (void)finish:(NSString *)message {
    if (CPActiveArchive != self) return;
    if (_temporary) [NSFileManager.defaultManager removeItemAtURL:_temporary error:NULL];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    UIWindow *prev = _previous;
    if (_window.isKeyWindow && prev != _window) {
        if (prev && !prev.hidden && prev.windowScene == _window.windowScene) [prev makeKeyWindow];
        else [_window resignKeyWindow];
    }
    void (^callback)(NSString *, BOOL) = _result;
    BOOL changed = _changed;
    CPActiveArchive = nil;
    if (callback) callback(message,changed);
}
// Picker and UIAlertAction delegate methods can arrive before the automatic
// dismissal ends. Don't stack controllers or dismiss somebody else's sheet.
- (void)afterDismissal:(NSInteger)tries then:(dispatch_block_t)next {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 50 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        if (CPActiveArchive != self) return;
        if (!self.window.rootViewController.presentedViewController) { next(); return; }
        if (tries > 0) [self afterDismissal:tries-1 then:next];
        else [self finish:self.changed ? @"已恢复存档" : @"窗口忙，操作已结束"];
    });
}
- (void)show:(UIViewController *)vc {
    UIViewController *host = _window.rootViewController;
    if (!host.viewIfLoaded.window || host.presentedViewController || _window.hidden) {
        [self finish:_changed ? @"已恢复存档" : @"当前窗口不可用"]; return;
    }
    [host presentViewController:vc animated:YES completion:nil];
    if (!vc.presentingViewController) [self finish:_changed ? @"已恢复存档" : @"窗口忙，请稍后重试"];
}
- (void)ask:(NSString *)title message:(NSString *)message accept:(NSString *)label
      style:(UIAlertActionStyle)style action:(dispatch_block_t)action {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:_changed ? @"保留" : @"取消" style:UIAlertActionStyleCancel handler:^(UIAlertAction *sender){
        [self afterDismissal:60 then:^{ [self finish:self.changed ? @"已恢复存档" : @"已取消"]; }];
    }]];
    [a addAction:[UIAlertAction actionWithTitle:label style:style handler:^(UIAlertAction *sender){
        [self afterDismissal:60 then:action];
    }]];
    [self show:a];
}

- (void)confirmDocument:(NSDictionary *)root {
    NSUInteger skipped = 0;
    NSDictionary *plan = CPImportPlan(root,&skipped);
    if (!plan) { [self finish:@"文件无效、版本不兼容或没有匹配项，未导入。"]; return; }
    NSString *summary = [NSString stringWithFormat:@"将覆盖文件中匹配的 %lu 项成长、金币、委托、偏好或预算。未列出的项目保留。跳过 %lu 项未匹配的实例预算。仅导入可信文件，可立即撤销。",(unsigned long)plan.count,(unsigned long)skipped];
    [self ask:@"恢复本地存档？" message:summary accept:@"确认恢复" style:UIAlertActionStyleDestructive action:^{
        NSDictionary *old = CPSnapshot(plan);
        if (!CPApply(plan)) {
            BOOL reverted = CPApply(old);
            [self finish:reverted ? @"恢复失败，已还原" : @"写入异常，请核查本地数据"];
            return;
        }
        self.changed = YES;
        [self ask:@"存档已恢复" message:@"现在可以撤销本次导入。关闭后将不再保留撤销副本。" accept:@"撤销导入" style:UIAlertActionStyleDestructive action:^{
            if (![CPSnapshot(plan) isEqual:plan]) { [self finish:@"进度已有新变化，为避免覆盖未撤销"]; return; }
            if (CPApply(old)) { self.changed = NO; [self finish:@"已撤销导入"]; }
            else { CPApply(plan); [self finish:@"撤销失败，请核查本地数据"]; }
        }];
    }];
}
- (void)openPicker {
    if (_importing) {
        _picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeJSON] asCopy:NO];
        _picker.allowsMultipleSelection = NO;
    } else {
        NSData *json = CPExportData();
        if (!json.length) { [self finish:@"没有可导出的数据，或本地记录异常"]; return; }
        NSString *name = [NSString stringWithFormat:@"CrossPet-%@.json",NSUUID.UUID.UUIDString];
        _temporary = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:name]];
        if (![json writeToURL:_temporary options:NSDataWritingAtomic | NSDataWritingFileProtectionComplete error:NULL]) {
            [self finish:@"未能创建临时存档"]; return;
        }
        _picker = [[UIDocumentPickerViewController alloc] initForExportingURLs:@[_temporary] asCopy:YES];
    }
    _picker.delegate = self;
    _picker.presentationController.delegate = self;
    [self show:_picker];
}
- (void)sceneDisconnected:(NSNotification *)note {
    [self finish:_changed ? @"已恢复存档" : @"已取消"];
}
- (void)start {
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(sceneDisconnected:)
        name:UISceneDidDisconnectNotification object:_window.windowScene];
    _previous = _window.windowScene.keyWindow;
    [_window makeKeyWindow];
    if (_importing) [self openPicker];
    else [self ask:@"导出本地存档？" message:@"JSON 明文包含成长、状态、金币、委托、外观偏好及已配置服务的月预算。不含聊天、昵称、凭据或用量。请妥善保存。" accept:@"选择保存位置" style:UIAlertActionStyleDefault action:^{ [self openPicker]; }];
}
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    if (!_picker || controller != _picker) return;
    _picker = nil;
    [self afterDismissal:60 then:^{ [self finish:@"已取消"]; }];
}
- (void)presentationControllerDidDismiss:(UIPresentationController *)presentationController {
    if (presentationController.presentedViewController == _picker) [self documentPickerWasCancelled:_picker];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    if (!_picker || controller != _picker) return;
    _picker = nil;
    if (urls.count != 1 || !_importing) {
        NSString *message = urls.count == 1 ? @"存档已导出" : @"已取消";
        [self afterDismissal:60 then:^{ [self finish:message]; }];
        return;
    }
    NSURL *url = urls.firstObject;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0), ^{
        NSDictionary *root = CPReadDocument(url);
        dispatch_async(dispatch_get_main_queue(), ^{
            [self afterDismissal:60 then:^{ [self confirmDocument:root]; }];
        });
    });
}
@end

void CPArchivePresent(UIWindow *window, BOOL importing, void (^result)(NSString *, BOOL)) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ CPArchivePresent(window, importing, result); });
        return;
    }
    if (CPActiveArchive || !window.windowScene || !window.rootViewController.viewIfLoaded.window ||
        window.hidden || window.rootViewController.presentedViewController) {
        if (result) result(@"窗口忙，请稍后再试",NO);
        return;
    }
    CPArchiveSession *session = [CPArchiveSession new];
    CPActiveArchive = session;
    session.window = window;
    session.importing = importing;
    session.result = result;
    [session start];
}
