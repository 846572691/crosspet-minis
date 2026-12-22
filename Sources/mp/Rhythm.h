#ifndef MP_RHYTHM_H
#define MP_RHYTHM_H
#include "Motion.h"
// Short direct responses overlay (and pause) the autonomous clock; no tap
// waits for the next autonomous turn. Shuffled without replacement.
enum { MPBagSize=37, MPExtras=MPCount-MPPat, MPManualCount=MPMenuCount+MPExtras };
_Static_assert(MPManualCount==48,"3 pages x 16 actions");
typedef struct {
    int bag[MPBagSize],left,chain,reaction;
    double last,from,end;
    uint32_t random;
    unsigned taps;
} MPTouches;
static inline void mpTapBeat(MPTouches *r,double now){
    r->chain=r->taps&&now>=r->last&&now-r->last<=.55?r->chain+1:1;
    r->last=now;r->taps++;
}
static inline int mpDrawReaction(MPTouches *r,int current){
    static const int pool[]={MPPat,MPShy,MPSpin,MPConfetti,MPSwish,MPLove,MPJump,MPMagic,
        MPBall,MPBeats,MPTea,MPBook,MPBored,MPStretch,MPSniff,MPYawn,MPDrum,MPSneeze,MPButterfly,MPUmbrella,
        MPStorybookActions};
    _Static_assert(sizeof(pool)/sizeof(*pool)==MPBagSize,"tap deck");
    if(!r->left){
        for(int i=0;i<MPBagSize;i++)r->bag[i]=pool[i];
        r->left=MPBagSize;
    }
    uint32_t x=r->random?r->random:12345;
    x^=x<<13; x^=x>>17;x^=x<<5;r->random=x;
    int i=(int)(x%(unsigned)r->left);
    if(r->bag[i]==current && r->left>1)i=(i+1)%r->left;
    int a=r->bag[i];r->bag[i]=r->bag[--r->left];
    if(a==current)a=current==MPConfetti?MPPat:MPConfetti;
    return a;
}
static inline int mpTapPick(MPTouches *r,int current,double now){
    mpTapBeat(r,now);return mpDrawReaction(r,current);
}
static inline void mpReact(MPTouches *r,int a,double now){
    r->from=now;r->reaction=a;r->end=now+mpClamp((double)MPPeriod(a)/MPFPS,1.,a>=MPBubbles?3.:2.7);
}
static inline bool mpManualAction(int a){return (a>=0&&a<MPMenuCount)||(a>=MPPat&&a<MPCount);}
#endif
