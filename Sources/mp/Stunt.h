#ifndef MP_STUNT_H
#define MP_STUNT_H
#include "Landing.h"

// Window-space free fall, then three distinct poses bound to the current roof.
// Nothing in this state machine is stored in preferences.
typedef enum { MPGrounded, MPFreefall, MPImpact, MPWoozy, MPRecovery } MPStage;
typedef struct { MPStage stage; double since, origin, height; } MPStunt;
typedef struct { double feet, progress; MPStage stage; bool entered; } MPStuntFrame;
#define MPGravity 2100.
#define MPImpactSeconds .33
#define MPWoozySeconds 1.15
#define MPRecoverySeconds .68

static inline double mpHighLift(double roof,double safeTop,double canvasHeight){
    return fmax(0.,roof-safeTop-canvasHeight-6.);
}
static inline MPStunt mpLetGo(double roof,double height,double now){
    if(height<=.5)return (MPStunt){0}; // horizontal movement / touch jitter
    return (MPStunt){MPFreefall,now,roof-height,height};
}
static inline double mpStageSeconds(MPStage stage){
    switch(stage){
        case MPImpact:return MPImpactSeconds;
        case MPWoozy:return MPWoozySeconds;
        case MPRecovery:return MPRecoverySeconds;
        default:return 0.;
    }
}
static inline MPStuntFrame mpStuntAt(MPStunt *s,double roof,double now){
    MPStuntFrame f={.feet=roof,.stage=s->stage};
    double t=fmax(0.,now-s->since);
    if(s->stage==MPGrounded)return f;
    if(s->stage==MPFreefall){
        // Do not drag the falling character along with the keyboard. Its feet
        // move in window space until they intersect the live card top.
        double y=s->origin+.5*MPGravity*t*t;
        if(y<roof){
            f.feet=y;
            f.progress=mpClamp(t/fmax(.08,sqrt(2.*s->height/MPGravity)),0,1);
            return f;
        }
        s->stage=MPImpact;s->since=now;f.stage=MPImpact;f.entered=true;return f;
    }
    double duration=mpStageSeconds(s->stage);
    if(t+1e-9<duration){f.progress=mpClamp(t/duration,0,1);return f;}
    // A slow display frame must not skip a pose. Start each stage when first
    // painted; keep it long enough to read as impact -> faint -> get up.
    if(s->stage==MPImpact)s->stage=MPWoozy;
    else if(s->stage==MPWoozy)s->stage=MPRecovery;
    else *s=(MPStunt){0};
    s->since=now;f.stage=s->stage;f.entered=true;return f;
}
#endif
