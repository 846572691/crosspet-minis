#ifndef MP_HOST_CONSTANTS_H
#define MP_HOST_CONSTANTS_H

#import <Foundation/Foundation.h>

#define MP_RELEASE @"2.0.6"

// Persistence keys. The strings are a compatibility protocol: never rename.
static NSString *const MPRoomKey=@"local.minispip.room.v171";
static NSString *const MPSizeKey=@"local.minispip.width";
static NSString *const MPRoamKey=@"local.minispip.roam";
static NSString *const MPPlaceKey=@"local.minispip.x";
static NSString *const MPSecondsKey=@"local.minispip.seconds";
static NSString *const MPVisitsKey=@"local.minispip.autoVisit";
static NSString *const MPRainKey=@"local.minispip.rainPercent";
static NSString *const MPHomeKey=@"local.minispip.home.v16";
static NSString *const MPHomeXKey=@"local.minispip.homeX.v16";
static NSString *const MPMischiefKey=@"local.minispip.mischiefPercent";
static NSString *const MPHomeNameKey=@"local.minispip.homeName.v161";
static NSString *const MPAtlasKey=@"local.minispip.stars.v2";

// Named defaults, shared by the loader (MPPipHostLifecycle.inc start),
// MPPipHostPreferences.inc and Pip.m reset: so the cold start and the
// "restore defaults" button cannot drift apart.
// Rain and mischief defaults stay next to their model code
// (MPRainDefaultPercent in RainMath.h, MPMischiefDefault in Mischief.h).
static const double MPEdgeGrace=.18;
static const double MPEdgeLost=.70;
static const double MPSizeDefault=56.;
static const double MPSizeMin=28.;
static const double MPSizeMax=88.;
static const double MPHomeXDefault=.87;
static const double MPIntervalDefault=30.;
static const BOOL MPHomeDefault=NO;
static const BOOL MPRoamDefault=YES;
static const BOOL MPAutoVisitDefault=YES;
static const BOOL MPEffectDefault=YES;
static NSString *const MPHomeNameDefault=@"小橘的家";

enum { MPArtCapacity=192, MPHomeNameMax=12 };

// Single authoritative table for the six persistent world-effect toggles.
// The MPWorldEffect* enum (0..5) is at once the UIButton tag minus one, the
// order of the stored keys and the order of the six menu toggles. `kind` is
// the internal effect kind used by worldEffectEnabled:, startWorldEvent:,
// showFullEffectKind: and _fxKind, which is deliberately NOT the tag order:
// 1=automatic star wish, 2=star rain, 3=firework, 4=meteor, 5=firefly,
// 6=heart nebula. Menu/tag order is: 1 star rain, 2 firework, 3 meteor,
// 4 firefly, 5 heart nebula, 6 automatic star wish.
enum {
    MPWorldEffectRain=0,
    MPWorldEffectFirework,
    MPWorldEffectMeteor,
    MPWorldEffectFirefly,
    MPWorldEffectHeart,
    MPWorldEffectSky,
    MPWorldEffectCount
};
typedef struct {
    __unsafe_unretained NSString *key;
    __unsafe_unretained NSString *title;
    int kind;
} MPWorldEffectDef;
static const MPWorldEffectDef MPWorldEffects[MPWorldEffectCount]={
    {@"local.minispip.effect.fullStarRain",@"星雨",2},      // tag 1, kind 2
    {@"local.minispip.effect.fullCelebration",@"烟花",3},   // tag 2, kind 3
    {@"local.minispip.effect.meteor",@"流星",4},            // tag 3, kind 4
    {@"local.minispip.effect.fireflies",@"萤火",5},         // tag 4, kind 5
    {@"local.minispip.effect.heartNebula",@"心云",6},       // tag 5, kind 6
    {@"local.minispip.effect.autoSky",@"自动星愿",1}        // tag 6, kind 1
};
// Legacy key names remain available to call sites and compatibility tests.
// They are views on the table, so each key string has exactly one definition.
// (MPWorldDustKey kept for compatibility even though its key is "fireflies".)
#define MPWorldRainKey (MPWorldEffects[MPWorldEffectRain].key)
#define MPWorldFireworkKey (MPWorldEffects[MPWorldEffectFirework].key)
#define MPWorldMeteorKey (MPWorldEffects[MPWorldEffectMeteor].key)
#define MPWorldDustKey (MPWorldEffects[MPWorldEffectFirefly].key)
#define MPWorldHeartKey (MPWorldEffects[MPWorldEffectHeart].key)
#define MPWorldSkyKey (MPWorldEffects[MPWorldEffectSky].key)

static inline NSArray<NSString *> *mpWorldEffectKeys(void){
    NSMutableArray<NSString *> *keys=[NSMutableArray arrayWithCapacity:MPWorldEffectCount];
    for(int i=0;i<MPWorldEffectCount;i++)[keys addObject:MPWorldEffects[i].key];
    return keys;
}

#endif
