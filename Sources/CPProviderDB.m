// CPProviderDB.m — Minis Bot v3 authoritative provider-config.db reader.
// In Bot 1.17 SQLite is authoritative; provider-config.json is only a
// compatibility mirror and can be collapsed/stale. Reading the DB directly
// fixes model switching and keeps provider keys/entries current.
#import "CPProviderDB.h"
#import <sqlite3.h>

static NSString *CPProviderDBPath(void) {
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Library/MinisChat/provider-config.db"];
}

static sqlite3 *CPOpenProviderDB(void) {
    NSString *path = CPProviderDBPath();
    if (![[NSFileManager defaultManager] fileExistsAtPath:path]) return NULL;
    sqlite3 *db = NULL;
    if (sqlite3_open_v2(path.fileSystemRepresentation, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_NOMUTEX, NULL) != SQLITE_OK) {
        if (db) sqlite3_close_v2(db);
        db = NULL;
        if (sqlite3_open_v2(path.fileSystemRepresentation, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_NOMUTEX, NULL) != SQLITE_OK) {
            if (db) sqlite3_close_v2(db);
            return NULL;
        }
    }
    sqlite3_busy_timeout(db, 60);
    return db;
}

static NSString *CPText(sqlite3_stmt *st, int col) {
    const unsigned char *p = sqlite3_column_text(st, col);
    return p ? [NSString stringWithUTF8String:(const char *)p] : nil;
}
static NSDictionary *CPJSON(id obj) {
    if (![obj isKindOfClass:[NSString class]]) return nil;
    NSData *d = [(NSString *)obj dataUsingEncoding:NSUTF8StringEncoding];
    id parsed = d.length ? [NSJSONSerialization JSONObjectWithData:d options:0 error:NULL] : nil;
    return [parsed isKindOfClass:[NSDictionary class]] ? parsed : nil;
}
static NSArray *CPJSONArray(id obj) {
    if (![obj isKindOfClass:[NSString class]]) return nil;
    NSData *d = [(NSString *)obj dataUsingEncoding:NSUTF8StringEncoding];
    id parsed = d.length ? [NSJSONSerialization JSONObjectWithData:d options:0 error:NULL] : nil;
    return [parsed isKindOfClass:[NSArray class]] ? parsed : nil;
}
static NSNumber *CPBool(sqlite3_stmt *st, int col, BOOL def) {
    return @(sqlite3_column_type(st, col) == SQLITE_NULL ? def : sqlite3_column_int(st, col) != 0);
}

// One persistent read-only handle so PRAGMA data_version actually advances when
// the host process commits (a fresh connection always reports 1).
int CPProviderDBVersion(void) {
    static sqlite3 *db = NULL;
    static time_t opened = 0;
    NSString *path = CPProviderDBPath();
    NSDictionary *attrs = [[NSFileManager defaultManager] attributesOfItemAtPath:path error:NULL];
    NSDate *mod = attrs ? attrs[NSFileModificationDate] : nil;
    time_t mtime = [mod isKindOfClass:NSDate.class] ? (time_t)[mod timeIntervalSince1970] : 0;
    if (db == NULL || mtime != opened) {
        if (db != NULL) { sqlite3_close_v2(db); db = NULL; }
        db = CPOpenProviderDB();
        opened = mtime;
    }
    if (db == NULL) return -1;
    sqlite3_stmt *st = NULL;
    int v = -1;
    if (sqlite3_prepare_v2(db, "PRAGMA data_version", -1, &st, NULL) == SQLITE_OK) {
        if (sqlite3_step(st) == SQLITE_ROW) v = sqlite3_column_int(st, 0);
        sqlite3_finalize(st);
    }
    return v;
}

NSDictionary *CPLoadProviderConfigFromDB(void) {
    sqlite3 *db = CPOpenProviderDB();
    if (!db) return nil;
    NSMutableArray *instances = [NSMutableArray array], *entries = [NSMutableArray array], *groups = [NSMutableArray array];
    NSMutableDictionary *bindings = [NSMutableDictionary dictionary], *kv = [NSMutableDictionary dictionary];
    sqlite3_stmt *st = NULL;

    // provider_instances
    if (sqlite3_prepare_v2(db, "SELECT id,label,provider_type,credential_type,custom_base_url,append_v1_suffix,"
                               "custom_user_agent,azure_mode,is_enabled,image_endpoint_mode,image_endpoint_resolved "
                               "FROM provider_instances", -1, &st, NULL) == SQLITE_OK) {
        while (sqlite3_step(st) == SQLITE_ROW) @autoreleasepool {
            NSString *iid = CPText(st, 0);
            if (!iid.length) continue;
            NSMutableDictionary *d = [NSMutableDictionary dictionary];
            d[@"id"] = iid;
            if (CPText(st, 1)) d[@"label"] = CPText(st, 1);
            if (CPText(st, 2)) d[@"providerType"] = CPText(st, 2);
            if (CPText(st, 3)) d[@"credentialType"] = CPText(st, 3);
            if (CPText(st, 4)) d[@"customBaseURL"] = CPText(st, 4);
            d[@"appendV1Suffix"] = CPBool(st, 5, YES);
            if (CPText(st, 6)) d[@"customUserAgent"] = CPText(st, 6);
            d[@"azureMode"] = CPBool(st, 7, NO);
            d[@"isEnabled"] = CPBool(st, 8, YES);
            if (CPText(st, 9)) d[@"imageEndpointMode"] = CPText(st, 9);
            if (CPText(st, 10)) d[@"imageEndpointResolved"] = CPText(st, 10);
            [instances addObject:d];
        }
        sqlite3_finalize(st); st = NULL;
    }

    // provider_model_entries
    if (sqlite3_prepare_v2(db, "SELECT id,provider_instance_id,base_model_json,overrides_json,is_custom,is_hidden,sort_order "
                               "FROM provider_model_entries", -1, &st, NULL) == SQLITE_OK) {
        while (sqlite3_step(st) == SQLITE_ROW) @autoreleasepool {
            NSString *uuid = CPText(st, 0), *inst = CPText(st, 1);
            NSDictionary *base = CPJSON(CPText(st, 2));
            if (!uuid.length || !inst.length || !base) continue;
            NSMutableDictionary *e = [NSMutableDictionary dictionary];
            e[@"uuid"] = uuid;
            e[@"providerInstanceId"] = inst;
            e[@"model"] = base;
            NSDictionary *ov = CPJSON(CPText(st, 3));
            if (ov) e[@"overrides"] = ov;
            e[@"isCustom"] = CPBool(st, 4, NO);
            e[@"isHidden"] = CPBool(st, 5, NO);
            e[@"sortOrder"] = @(sqlite3_column_int(st, 6));
            [entries addObject:e];
        }
        sqlite3_finalize(st); st = NULL;
    }

    // provider_model_groups
    if (sqlite3_prepare_v2(db, "SELECT id,name,member_entry_ids_json FROM provider_model_groups", -1, &st, NULL) == SQLITE_OK) {
        while (sqlite3_step(st) == SQLITE_ROW) @autoreleasepool {
            NSString *gid = CPText(st, 0);
            NSArray *members = CPJSONArray(CPText(st, 2));
            if (!gid.length) continue;
            NSMutableDictionary *g = [NSMutableDictionary dictionary];
            g[@"id"] = gid;
            if (CPText(st, 1)) g[@"name"] = CPText(st, 1);
            if (members) g[@"memberEntryIds"] = members;
            [groups addObject:g];
        }
        sqlite3_finalize(st); st = NULL;
    }

    // provider_local_kv
    if (sqlite3_prepare_v2(db, "SELECT key,value FROM provider_local_kv", -1, &st, NULL) == SQLITE_OK) {
        while (sqlite3_step(st) == SQLITE_ROW) {
            NSString *k = CPText(st, 0), *v = CPText(st, 1);
            if (k.length && v) kv[k] = v;
        }
        sqlite3_finalize(st); st = NULL;
    }

    // provider_session_bindings — authoritative per-session model binding
    if (sqlite3_prepare_v2(db, "SELECT session_id,binding_json FROM provider_session_bindings", -1, &st, NULL) == SQLITE_OK) {
        while (sqlite3_step(st) == SQLITE_ROW) @autoreleasepool {
            NSString *sid = CPText(st, 0);
            NSDictionary *b = CPJSON(CPText(st, 1));
            if (sid.length && b) bindings[sid] = b;
        }
        sqlite3_finalize(st); st = NULL;
    }
    sqlite3_close_v2(db);

    if (!instances.count && !entries.count && !bindings.count) return nil;
    NSMutableDictionary *cfg = [NSMutableDictionary dictionary];
    cfg[@"instances"] = instances;
    cfg[@"modelEntries"] = entries;
    cfg[@"modelGroups"] = groups;
    cfg[@"sessionBindings"] = bindings;
    for (NSString *k in @[@"defaultPrimaryGroupId", @"defaultSubGroupId", @"voiceInputGroupId", @"voiceOutputGroupId", @"visionGroupId"]) {
        if (kv[k]) cfg[k] = kv[k];
    }
    return [cfg copy];
}
