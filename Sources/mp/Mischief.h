#ifndef MP_MISCHIEF_H
#define MP_MISCHIEF_H
#include <stdbool.h>
#include <stdint.h>

enum { MPMischiefDefault=40, MPMischiefGrabs=3, MPMischiefMaxStep=10 };
static inline int mpMischiefClamp(int value){return value<0?0:value>100?100:value;}
static inline int mpMischiefNext(int value){
    int p=mpMischiefClamp(value);
    if(p>=100)return 0;
    return p/MPMischiefMaxStep*MPMischiefMaxStep+MPMischiefMaxStep;
}
static inline bool mpMischiefRoll(uint32_t roll,int percent){
    int p=mpMischiefClamp(percent);
    return p>0&&(roll%100u)<(uint32_t)p;
}
static inline double mpMischiefGrabWindow(void){return 4.5;}
static inline int mpGrabAgain(int previous,double lastGrab,double now){
    if(previous<0)return 1;
    if(now<lastGrab||now-lastGrab>mpMischiefGrabWindow())return 1;
    return previous+1;
}
static inline double mpMischiefDuration(bool deleted){return deleted?1.30:1.02;}
// 1.6.5 tricks staged next to the composer draft (chosen once per tug).
// Read-only: the draft text and selection are never modified. A trick copies
// a glyph out of the draft and performs the action on the copy (Pip.m runTrick:).
typedef enum {
    MPTrickMunch=0,    // chew a copy of the last grapheme
    MPTrickFeast=1,    // chew copies of 2-3 trailing graphemes
    MPTrickSnatch=2,   // snatch a copy of the last grapheme and throw it on screen
    MPTrickCarry=3,    // carry a copy of the last grapheme across the draft
    MPTrickShuffle=4,  // swap two copied graphemes as a little show
    MPTrickCount=5
} MPTrick;
static inline int mpMischiefTrick(uint32_t roll,int graphemes){
    if(graphemes<2)return MPTrickMunch;
    int t=(int)(roll%(uint32_t)MPTrickCount);
    if(t==MPTrickFeast&&graphemes<3)return MPTrickMunch;
    return t;
}
#endif
