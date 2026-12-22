// CrossPet Minis — generated asset table header (table body comes from build_assets.py)
#ifndef CPPetAssetIndex_h
#define CPPetAssetIndex_h

#include <stdint.h>

typedef struct {
    const char *name;      // e.g. "claude/idle" or "meta/characters.json"
    uint32_t offset;       // absolute offset into the __cpassets blob
    uint32_t length;       // byte length of the PNG payload
} CPPetAssetEntry;

extern const CPPetAssetEntry kCPPetAssetEntries[];
extern const uint32_t kCPPetAssetCount;

#endif /* CPPetAssetIndex_h */
