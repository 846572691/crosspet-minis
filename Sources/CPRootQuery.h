#pragma once
#include <sqlite3.h>
#include <string.h>
// -1: schema unavailable; do not interpret a transient database error as a legacy DB.
static inline int CPLineage(sqlite3 *db) {
    sqlite3_stmt *st=NULL;
    if (!db || sqlite3_prepare_v2(db,"PRAGMA table_info(sessions)",-1,&st,NULL)!=SQLITE_OK) return -1;
    int seen=0,parent=0,rc;
    while ((rc=sqlite3_step(st))==SQLITE_ROW) {
        const char *col=(const char *)sqlite3_column_text(st,1);
        if (!col) continue;
        if (!strcmp(col,"id")) seen=1;
        if (!strcmp(col,"parent_session_id")) parent=1;
    }
    sqlite3_finalize(st);
    return rc==SQLITE_DONE && seen ? parent : -1;
}
// 1 when sid is a new-chat draft not yet inserted into sessions.
static inline int CPIsDraftSession(sqlite3 *db,const char *sid) {
    if (!db || !sid || !*sid) return 0;
    if (CPLineage(db)<0) return 0;
    sqlite3_stmt *st=NULL;
    if (sqlite3_prepare_v2(db,"SELECT 1 FROM sessions WHERE id=?1",-1,&st,NULL)!=SQLITE_OK) return 0;
    sqlite3_bind_text(st,1,sid,-1,SQLITE_TRANSIENT);
    int rc=sqlite3_step(st); sqlite3_finalize(st);
    return rc==SQLITE_DONE ? 1 : 0;
}
#define CP_ROOT_FILTER "(parent_session_id IS NULL OR parent_session_id='')"
static inline int CPIsRoot(sqlite3 *db,const char *sid) {
    if (!sid || !*sid) return 0;
    int mode=CPLineage(db);
    if (mode<0) return -1;
    const char *sql=mode ? "SELECT 1 FROM sessions WHERE id=?1 AND " CP_ROOT_FILTER : "SELECT 1 FROM sessions WHERE id=?1";
    sqlite3_stmt *st=NULL;
    if (sqlite3_prepare_v2(db,sql,-1,&st,NULL)!=SQLITE_OK) return -1;
    sqlite3_bind_text(st,1,sid,-1,SQLITE_TRANSIENT);
    int rc=sqlite3_step(st); sqlite3_finalize(st);
    return rc==SQLITE_ROW ? 1 : rc==SQLITE_DONE ? 0 : -1;
}
static inline const char *CPLatestRootQuery(int mode) {
    return mode<0 ? NULL : mode ? "SELECT id,updated_at FROM sessions WHERE " CP_ROOT_FILTER " ORDER BY updated_at DESC,id LIMIT 1" : "SELECT id,updated_at FROM sessions ORDER BY updated_at DESC,id LIMIT 1";
}
static inline int CPDataVersion(sqlite3 *db) {
    sqlite3_stmt *st=NULL;
    if (!db || sqlite3_prepare_v2(db,"PRAGMA data_version",-1,&st,NULL)!=SQLITE_OK) return -1;
    int v=sqlite3_step(st)==SQLITE_ROW ? sqlite3_column_int(st,0) : -1;
    sqlite3_finalize(st); return v;
}
