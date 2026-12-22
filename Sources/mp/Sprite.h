#ifndef MP_SPRITE_H
#define MP_SPRITE_H
#include <stdint.h>
// Width of the standing silhouette (in texels); origin is centre of the floor.
enum { MPW=40, MPH=36, MPSpan=24, MPFPS=12 };
typedef enum {
    MPIdle, MPWalk, MPRun, MPWave, MPJump, MPLove, MPBeats, MPSkate,
    MPMagic, MPSleep, MPKeys, MPCowboy, MPLens, MPCook, MPBall, MPWork,
    MPBored, MPYawn, MPStretch, MPSniff, MPTea, MPBook, MPDrum, MPSneeze,
    MPUmbrella, MPButterfly, MPGrab, MPTumble, MPThud, MPStun, MPRise,
    MPClimb, MPPluck, MPBite, MPChew, MPSpit,
    MPPat, MPShy, MPSpin, MPConfetti, MPSwish,
    // Preserve every legacy ID, including the ten story-only actions.
    MPBubbles, MPKite, MPBloom, MPFirefly, MPPicnic, MPPhoto, MPPlane, MPPinwheel,
    MPScope, MPStarLamp, MPPillow, MPScarf, MPGuitar, MPJuggle, MPBouquet, MPSparkler,
    MPRope, MPCount
} MPAct;
enum { MPMenuCount = MPGrab };
#define MPStorybookActions MPBubbles,MPKite,MPBloom,MPFirefly,MPPicnic,MPPhoto,MPPlane,MPPinwheel, \
    MPScope,MPStarLamp,MPPillow,MPScarf,MPGuitar,MPJuggle,MPBouquet,MPSparkler,MPRope
_Static_assert(MPCount<64 && MPCount-MPBubbles==17,"sprite ID coverage");
typedef struct { uint8_t rgba[MPH][MPW][4]; } MPImage;
void MPRender(MPImage *image,int action,int tick,int facing);
int MPPeriod(int action);
int MPLift(int action,int tick);
int MPTop(int action);
// Furniture-only scenes, deliberately not part of the standing/tap lottery.
void MPLoungeRender(MPImage *image,int mode,int tick);
void MPHouseRender(MPImage *image,int mode,int tick,int facing);
#endif
