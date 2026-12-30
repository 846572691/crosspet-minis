// CPProviderDB.h — Minis Bot v3 authoritative provider-config.db reader.
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN
// Returns nil when the SQLite DB is absent or unreadable.
// Reconstructs the same shape as provider-config.json: instances,
// modelEntries, modelGroups, sessionBindings, local KV flags.
NSDictionary * _Nullable CPLoadProviderConfigFromDB(void);
// PRAGMA data_version of provider-config.db; -1 when unavailable.
int CPProviderDBVersion(void);
NS_ASSUME_NONNULL_END
