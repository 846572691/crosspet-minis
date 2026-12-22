#ifndef MP_CHATTER_H
#define MP_CHATTER_H
#include <stdint.h>
#include <stdbool.h>

typedef enum { MPAmbientVoice, MPDirectVoice, MPStoryVoice } MPVoice;
typedef struct {
    double boredAt, until, ambientAfter, directAfter;
    uint32_t seed;
    int lastIdle;
} MPChatter;
#define MPBubbleMaxWidth 112.
#define MPBubbleMaxBody 36.

static inline double mpChatRandom(MPChatter *c){
    uint32_t x=c->seed?c->seed:1u;
    x^=x<<13; x^=x>>17; x^=x<<5;
    c->seed=x;return (double)x/4294967296.;
}
static inline void mpChatActivity(MPChatter *c,double now){
    double next=now+17.+13.*mpChatRandom(c);
    if(next>c->boredAt)c->boredAt=next;
}
static inline void mpChatReset(MPChatter *c,double now,uint32_t seed){
    *c=(MPChatter){.ambientAfter=now+4.,.lastIdle=-1,.seed=seed};
    mpChatActivity(c,now);
}
static inline bool mpChatIdle(MPChatter *c,double now){
    if(now<c->boredAt||now<c->ambientAfter||now<c->until)return false;
    // A second idle line is farther apart than the first one.
    c->boredAt=now+24.+16.*mpChatRandom(c); return true;
}
static inline int mpIdleLine(MPChatter *c,int count){
    if(count<1)return -1;
    int i=(int)(count*mpChatRandom(c));
    if(i==c->lastIdle&&count>1)i=(i+1)%count;
    c->lastIdle=i;return i;
}
static inline void mpChatSilence(MPChatter *c){c->until=0;}
static inline bool mpChatSpeak(MPChatter *c,double now,MPVoice kind){
    if(kind==MPAmbientVoice&&(now<c->ambientAfter||now<c->until))return false;
    if(kind==MPDirectVoice&&now<c->directAfter)return false;
    c->until=now+(kind==MPStoryVoice?1.85:2.3);
    c->ambientAfter=now+14.;c->directAfter=now+1.55;
    return true;
}
#endif
