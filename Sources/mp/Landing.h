#ifndef MP_LANDING_H
#define MP_LANDING_H
#include "Motion.h"

// Pixel-align the bottom anchor after calculating the live lift.
static inline double mpFloor(double top,double lift,double scale){
    return round((top-lift)*scale)/scale;
}

// Gate only the FIRST paint after an attachment. No lag or easing is added to
// normal keyboard motion once visible. A new window/card resets all samples.
typedef struct {
    MPBox seed;
    double attached,since,last;
    unsigned count;
    bool visible,deferred;
} MPReveal;
static inline void mpBeginReveal(MPReveal *g,double now){*g=(MPReveal){.attached=now};}
static inline bool mpMatches(MPBox a, MPBox b,double eps){
    return fabs(a.x-b.x)<=eps&&fabs(a.y-b.y)<=eps&&
           fabs(a.w-b.w)<=eps&&fabs(a.h-b.h)<=eps;
}
static inline bool mpReady(MPReveal *g,MPBox rect,MPBox target,double now,double scale){
    if(g->visible){
        // Discard ONE isolated position far from both the last accepted sample
        // and the model. Do not delay ordinary keyboard steps, actual cuts or
        // a confirmed move. A stale keyboard-off copy was 302 pt away.
        bool outlier=(fabs(rect.y-g->seed.y)>96 && fabs(rect.y-target.y)>2) ||
                     (fabs(rect.x-g->seed.x)>96 && fabs(rect.x-target.x)>2);
        if(outlier&&!g->deferred){g->deferred=true;return false;}
        g->seed=rect;g->deferred=false;return true;
    }
    const double eps=1./scale+.001;
    if(!mpMatches(rect,target,eps)) {g->count=0;return false;}
    if(!g->count||now-g->last>.08||now<=g->last||!mpMatches(rect,g->seed,eps)){
        g->count=0;g->seed=rect;g->since=now;
    }
    ++g->count;g->last=now;
    // A seemingly quiet 0.10s between layout phases was not sufficient.
    g->visible=g->count>=4 && now-g->attached>=.24 && now-g->since>=.15;
    return g->visible;
}
#endif
