// CrossPet Minis — asset blob access + character catalog (frames & lines)
#import "CPPet.h"
#import "CPPetAssetIndex.h"
#import <mach-o/getsect.h>
#import <mach-o/loader.h>
#import <dlfcn.h>
#include <string.h>

// ---------------------------------------------------------------------------
// Asset blob: a single file embedded in the dylib via
//   -sectcreate __DATA __cpassets build/assets.bin
// and looked up through the generated table in CPPetAssetIndex.m.
// ---------------------------------------------------------------------------
static const uint8_t *gBlob = NULL;
static size_t gBlobLength = 0;

static void CPLoadBlob(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Dl_info info;
        memset(&info, 0, sizeof(info));
        // dladdr on one of our own functions -> dli_fbase is our Mach-O image
        // (the dylib itself), NOT the main executable.
        if (dladdr((const void *)&CPLoadBlob, &info) != 0 && info.dli_fbase != NULL) {
            unsigned long size = 0;
            const uint8_t *p = getsectiondata((const struct mach_header_64 *)info.dli_fbase,
                                              "__DATA", "__cpassets", &size);
            if (p != NULL && size >= 16 && memcmp(p, "CPMA", 4) == 0) {
                gBlob = p;
                gBlobLength = (size_t)size;
            }
        }
    });
}

static NSDictionary<NSString *, NSNumber *> *gEntryIndex = nil;

static const CPPetAssetEntry *CPEntryForName(const char *name) {
    if (name == NULL) return NULL;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSMutableDictionary<NSString *, NSNumber *> *map = [NSMutableDictionary dictionaryWithCapacity:kCPPetAssetCount];
        for (uint32_t i = 0; i < kCPPetAssetCount; i++) {
            NSString *k = [NSString stringWithUTF8String:kCPPetAssetEntries[i].name];
            if (k != nil) map[k] = @(i);
        }
        gEntryIndex = [map copy];
    });
    NSString *key = [NSString stringWithUTF8String:name];
    NSNumber *idx = key != nil ? gEntryIndex[key] : nil;
    if (idx != nil) {
        uint32_t i = idx.unsignedIntValue;
        if (i < kCPPetAssetCount) return &kCPPetAssetEntries[i];
    }
    return NULL;
}

NSData *CPAssetData(NSString *name) {
    if (name.length == 0) return nil;
    CPLoadBlob();
    if (gBlob != NULL) {
        const CPPetAssetEntry *e = CPEntryForName(name.UTF8String);
        if (e != NULL && (size_t)e->offset + (size_t)e->length <= gBlobLength) {
            // freeWhenDone:NO — the bytes live in our mapped __TEXT/__DATA image forever.
            return [NSData dataWithBytesNoCopy:(void *)(gBlob + e->offset)
                                        length:e->length
                                  freeWhenDone:NO];
        }
    }
    // Dev fallback: loose PNGs in a CrossPetMinis.bundle resource dir.
    NSString *bundlePath = [[NSBundle mainBundle] pathForResource:@"CrossPetMinis" ofType:@"bundle"];
    if (bundlePath.length > 0) {
        NSString *p = [[bundlePath stringByAppendingPathComponent:name] stringByAppendingString:@".png"];
        return [NSData dataWithContentsOfFile:p];
    }
    return nil;
}

UIImage *CPAssetImage(NSString *name) {
    if (name.length == 0) return nil;
    static NSCache *cache = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        cache = [[NSCache alloc] init];
        // v1.25 内存优化：96 → 24 张（每张解码后 ~0.5MB → 缓存 48MB → 12MB）
        cache.countLimit = 24;
        cache.totalCostLimit = 16 * 1024 * 1024;
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidReceiveMemoryWarningNotification
                                                          object:nil queue:NSOperationQueue.mainQueue
                                                      usingBlock:^(__unused NSNotification *note) {
            [cache removeAllObjects];
        }];
    });
    UIImage *img = [cache objectForKey:name];
    if (img != nil) return img;
    NSData *d = CPAssetData(name);
    if (d == nil) return nil;
    img = [UIImage imageWithData:d];
    if (img != nil) {
        CGImageRef cg = img.CGImage;
        NSUInteger cost = cg ? (CGImageGetBytesPerRow(cg) * CGImageGetHeight(cg)) : 0;
        if (cost == 0) cost = (NSUInteger)(img.size.width * img.size.height * 4);
        [cache setObject:img forKey:name cost:cost];
    }
    return img;
}

// ---------------------------------------------------------------------------
// Character catalog
// ---------------------------------------------------------------------------
@interface CPCharacterInfo ()
@property (nonatomic, copy, readwrite) NSString *charId;
@property (nonatomic, copy, readwrite) NSString *name;
@property (nonatomic, copy, readwrite) NSString *greeting;
@property (nonatomic, strong, readwrite) UIColor *accent;
@property (nonatomic, copy, readwrite) NSDictionary<NSString *, NSArray<NSString *> *> *lines;
@property (nonatomic, assign, readwrite) CGFloat canvasScale;
@end

@implementation CPCharacterInfo

- (NSString *)randomLineForPose:(NSString *)pose {
    NSArray<NSString *> *chain = @[pose ?: @"idle", @"idle"];
    if ([pose isEqualToString:@"happy"]) chain = @[@"happy", @"proud", @"idle"];
    else if ([pose isEqualToString:@"pat"]) chain = @[@"pat", @"idle"];
    else if ([pose isEqualToString:@"thinking"]) chain = @[@"thinking", @"reading", @"writing", @"idle"];
    else if ([pose isEqualToString:@"sleeping"]) chain = @[@"sleeping", @"tired", @"idle"];
    else if ([pose isEqualToString:@"greet"]) chain = @[@"idle"];
    for (NSString *key in chain) {
        NSArray<NSString *> *pool = self.lines[key];
        if ([pool isKindOfClass:[NSArray class]] && pool.count > 0) {
            return pool[(NSUInteger)arc4random_uniform((uint32_t)pool.count)];
        }
    }
    return self.greeting.length ? self.greeting : @"……";
}

@end

static NSArray<CPCharacterInfo *> *gCatalog = nil;
static NSDictionary<NSString *, CPCharacterInfo *> *gCatalogById = nil;
static NSDictionary<NSString *, NSArray<NSString *> *> *gExtraLines = nil;
static NSArray<NSDictionary<NSString *, NSString *> *> *gSkins = nil;

static NSArray<NSArray<NSString *> *> *CPFrameGroups(NSString *pose);

static UIColor *CPColorFromHex(NSString *hex, UIColor *fallback) {
    if (![hex isKindOfClass:[NSString class]]) return fallback;
    NSString *s = [hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([s hasPrefix:@"#"]) s = [s substringFromIndex:1];
    if (s.length != 6) return fallback;
    unsigned int v = 0;
    NSScanner *sc = [NSScanner scannerWithString:s];
    if (![sc scanHexInt:&v]) return fallback;
    return [UIColor colorWithRed:((v >> 16) & 0xFF) / 255.0
                           green:((v >> 8) & 0xFF) / 255.0
                            blue:(v & 0xFF) / 255.0
                           alpha:1.0];
}

@implementation CPCharacterCatalog

+ (void)ensureCatalog {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSMutableArray<CPCharacterInfo *> *list = [NSMutableArray array];
        NSData *d = CPAssetData(@"meta/characters.json");
        if (d != nil) {
            id obj = [NSJSONSerialization JSONObjectWithData:d options:0 error:NULL];
            if ([obj isKindOfClass:[NSDictionary class]]) {
                NSArray *chars = obj[@"chars"];
                if ([chars isKindOfClass:[NSArray class]]) {
                    for (NSDictionary *c in chars) {
                        if (![c isKindOfClass:[NSDictionary class]]) continue;
                        NSString *cid = c[@"id"];
                        if (![cid isKindOfClass:[NSString class]] || cid.length == 0) continue;
                        CPCharacterInfo *info = [[CPCharacterInfo alloc] init];
                        info.charId = cid;
                        info.name = [c[@"name"] isKindOfClass:[NSString class]] ? c[@"name"] : cid;
                        info.greeting = [c[@"greeting"] isKindOfClass:[NSString class]] ? c[@"greeting"] : @"";
                        info.accent = CPColorFromHex(c[@"accent"], [UIColor colorWithWhite:0.6 alpha:1]);
                        info.canvasScale = [c[@"canvasScale"] isKindOfClass:[NSNumber class]] ? [c[@"canvasScale"] doubleValue] : 1.0;
                        NSMutableDictionary *lines = [NSMutableDictionary dictionary];
                        NSDictionary *rawLines = [c[@"lines"] isKindOfClass:[NSDictionary class]] ? c[@"lines"] : @{};
                        for (NSString *k in rawLines) {
                            id arr = rawLines[k];
                            if ([arr isKindOfClass:[NSArray class]]) {
                                NSMutableArray<NSString *> *ss = [NSMutableArray array];
                                for (id s in (NSArray *)arr) {
                                    if ([s isKindOfClass:[NSString class]] && [s length] > 0) [ss addObject:s];
                                }
                                lines[k] = [ss copy];
                            }
                        }
                        info.lines = lines;
                        [list addObject:info];
                    }
                }
            }
        NSDictionary *rawExtra = [obj isKindOfClass:[NSDictionary class]] && [obj[@"extra"] isKindOfClass:[NSDictionary class]] ? obj[@"extra"] : nil;
        NSMutableDictionary *extra = [NSMutableDictionary dictionary];
        for (NSString *k in rawExtra) {
            id arr = rawExtra[k];
            if (![arr isKindOfClass:[NSArray class]]) continue;
            NSMutableArray<NSString *> *ss = [NSMutableArray array];
            for (id x in (NSArray *)arr) if ([x isKindOfClass:[NSString class]] && [x length] > 0) [ss addObject:x];
            if (ss.count) extra[k] = [ss copy];
        }
        gExtraLines = [extra copy];
        // v1.25: 换装皮肤列表（meta.skins: [{id,char,name}]）
        NSMutableArray<NSDictionary<NSString *, NSString *> *> *skins = [NSMutableArray array];
        if ([obj isKindOfClass:[NSDictionary class]] && [obj[@"skins"] isKindOfClass:[NSArray class]]) {
            for (id s in (NSArray *)obj[@"skins"]) {
                if (![s isKindOfClass:[NSDictionary class]]) continue;
                NSString *sid = ((NSDictionary *)s)[@"id"];
                if (![sid isKindOfClass:[NSString class]] || sid.length == 0) continue;
                NSString *ch = ((NSDictionary *)s)[@"char"];
                NSString *nm = ((NSDictionary *)s)[@"name"];
                [skins addObject:@{ @"id": sid,
                                    @"char": [ch isKindOfClass:[NSString class]] ? ch : @"",
                                    @"name": [nm isKindOfClass:[NSString class]] ? nm : sid }];
            }
        }
        gSkins = [skins copy];
        }
        gCatalog = [list copy];
        NSMutableDictionary *byId = [NSMutableDictionary dictionary];
        for (CPCharacterInfo *i in gCatalog) byId[i.charId] = i;
        gCatalogById = [byId copy];
    });
}

+ (NSArray<NSString *> *)allCharacterIds {
    [self ensureCatalog];
    NSMutableArray *ids = [NSMutableArray array];
    for (CPCharacterInfo *i in gCatalog) [ids addObject:i.charId];
    return ids;
}

+ (nullable CPCharacterInfo *)infoForId:(NSString *)charId {
    if (charId.length == 0) return nil;
    [self ensureCatalog];
    return gCatalogById[charId];
}

+ (BOOL)hasCharacter:(NSString *)charId {
    return [self infoForId:charId] != nil;
}

+ (BOOL)hasFrame:(NSString *)name forCharacter:(NSString *)charId {
    if (charId.length == 0 || name.length == 0) return NO;
    return CPAssetImage([charId stringByAppendingFormat:@"/%@", name]) != nil;
}

+ (NSArray<NSDictionary<NSString *, NSString *> *> *)skinsForCharacter:(NSString *)charId {
    if (charId.length == 0) return @[];
    [self ensureCatalog];
    NSMutableArray *out = [NSMutableArray array];
    for (NSDictionary *sk in gSkins) {
        if ([sk[@"char"] isEqualToString:charId]) [out addObject:sk];
    }
    return [out copy];
}

+ (nullable NSString *)randomExtraLineForKey:(NSString *)key {
    if (key.length == 0) return nil;
    [self ensureCatalog];
    NSArray<NSString *> *pool = gExtraLines[key];
    if (![pool isKindOfClass:[NSArray class]] || pool.count == 0) return nil;
    return pool[(NSUInteger)arc4random_uniform((uint32_t)pool.count)];
}

+ (NSArray<UIImage *> *)framesForCharacter:(NSString *)charId pose:(NSString *)pose {
    if (charId.length == 0) return @[];
    NSArray<NSArray<NSString *> *> *groups = CPFrameGroups(pose);
    for (NSArray<NSString *> *group in groups) {
        NSMutableArray<UIImage *> *frames = [NSMutableArray array];
        for (NSString *name in group) {
            UIImage *img = CPAssetImage([charId stringByAppendingFormat:@"/%@", name]);
            if (img != nil) [frames addObject:img];
        }
        if (frames.count > 0) return [frames copy];
    }
    UIImage *idle = CPAssetImage([charId stringByAppendingString:@"/idle"]);
    return idle ? @[idle] : @[];
}

@end

static NSArray<NSArray<NSString *> *> *CPFrameGroups(NSString *pose) {
    if ([pose isEqualToString:@"idle-blink"]) return @[@[@"idle-blink"], @[@"idle"]];
    if ([pose isEqualToString:@"idle-2"]) return @[@[@"idle-2"], @[@"idle"]];
    if ([pose isEqualToString:@"idle-3"]) return @[@[@"idle-3"], @[@"idle"]];
    if ([pose isEqualToString:@"thinking"]) return @[@[@"thinking", @"thinking-2"], @[@"writing"], @[@"reading", @"reading-2"], @[@"idle"]];
    if ([pose isEqualToString:@"happy"]) return @[@[@"happy", @"happy-2"], @[@"proud"], @[@"idle"]];
    if ([pose isEqualToString:@"pat"]) return @[@[@"pat", @"pat-2"], @[@"happy", @"happy-2"], @[@"idle"]];
    if ([pose isEqualToString:@"sleeping"]) return @[@[@"sleeping", @"sleeping-2"], @[@"tired"], @[@"idle"]];
    if ([pose isEqualToString:@"reading"]) return @[@[@"reading", @"reading-2"], @[@"writing"], @[@"idle"]];
    if ([pose isEqualToString:@"writing"]) return @[@[@"writing"], @[@"running"], @[@"idle"]];
    if ([pose isEqualToString:@"running"]) return @[@[@"running"], @[@"writing"], @[@"idle"]];
    if ([pose isEqualToString:@"searching"]) return @[@[@"searching"], @[@"running"], @[@"idle"]];
    if ([pose isEqualToString:@"delegating"]) return @[@[@"delegating"], @[@"thinking", @"thinking-2"], @[@"idle"]];
    if ([pose isEqualToString:@"listening"]) return @[@[@"listening"], @[@"idle"]];
    if ([pose isEqualToString:@"asking"]) return @[@[@"asking"], @[@"listening"], @[@"idle"]];
    if ([pose isEqualToString:@"surprised"]) return @[@[@"surprised"], @[@"idle"]];
    if ([pose isEqualToString:@"hum"]) return @[@[@"hum"], @[@"idle-2"], @[@"idle"]];
    if ([pose isEqualToString:@"stretch"]) return @[@[@"stretch"], @[@"idle-2"], @[@"idle"]];
    if ([pose isEqualToString:@"yawn"]) return @[@[@"yawn"], @[@"tired"], @[@"idle"]];
    if ([pose isEqualToString:@"oops"]) return @[@[@"oops"], @[@"surprised"], @[@"idle"]];
    if (pose.length == 0) return @[@[@"idle"]];
    return @[@[pose, [pose stringByAppendingString:@"-2"]], @[@"idle"]];
}
