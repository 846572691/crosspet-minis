#ifndef MP_MOTION_H
#define MP_MOTION_H
#include "Sprite.h"
#include <math.h>
#include <stdbool.h>
typedef struct {
    double pos, target, elapsed, limit, speed;
    int face, act, lastTrick;
    uint32_t seed;
    uint64_t propDeck; // stationary tricks already seen in this cycle
    bool glide;
    double interval; // active seconds in the current autonomous pose
    double legStart,legTime,legRun,ramp,rest,stepPhase; // independent gait clock
} MPLife;
static inline double mpInterval(double raw){
    if(!isfinite(raw)||raw<=0)return 30.;
    return fmax(5.,fmin(120.,5.*round(raw/5.)));
}
static inline void mpSetInterval(MPLife *p,double seconds){
    p->interval=mpInterval(seconds);p->limit=p->interval;p->elapsed=0;
}
static inline double mpClamp(double v,double a,double b){return v<a?a:v>b?b:v;}
static inline double mpRand(MPLife*p){
    uint32_t x=p->seed; x^=x<<13;x^=x>>17;x^=x<<5;
    p->seed=x; return (double)x/4294967296.;
}
static inline int mpTick(const MPLife *p){
    // Let feet cover ground, not elapsed wall time. Settle the planted cel
    // and the skateboard's wheels at each turn.
    if(p->glide&&p->act==MPSkate&&p->rest>0)return 0;
    if(p->glide&&(p->act==MPWalk||p->act==MPRun))
        return p->rest>0?(p->act==MPWalk?1:0):(int)floor(p->stepPhase+.5)%MPPeriod(p->act);
    // A tiny rest at a natural seam keeps 30-second vignettes from looking
    // like a three-second GIF. Independent of the next main action deadline.
    if(p->act>=MPBubbles&&p->act<=MPRope){
        int duration=MPPeriod(p->act),first=duration+4+(p->act%3),
            cycle=first+duration+7+(p->act%4);
        int beat=(int)floor(p->elapsed*MPFPS+1.e-8)%cycle;
        if(beat>=first)beat-=first;
        return beat<duration?beat:duration-1;
    }
    // Stabilize exact cel boundaries (e.g. 25 s at 30 versus 120 Hz).
    return (int)floor(p->elapsed*MPFPS+1.e-8)%MPPeriod(p->act);
}
static inline void mpPlay(MPLife*p,int a,double seconds){
    p->act=a;p->elapsed=0;p->limit=seconds>0?seconds:(double)MPPeriod(a)/MPFPS;
    p->glide=false;p->rest=p->legTime=p->stepPhase=0;
}
static inline void mpInit(MPLife*p,uint32_t seed){
    *p=(MPLife){.pos=.87,.face=-1,.seed=seed?seed:1,.lastTrick=-1};
    mpSetInterval(p,30.);mpPlay(p,MPWave,p->interval);
}
static inline void mpLeg(MPLife *p,int a,double range){
    double u=mpRand(p),v=mpRand(p);
    double to=p->pos>.72 ? u*.52 : p->pos<.28 ? .48+u*.52 :
        u>.5 ? p->pos+(.20+v*.55)*(1.-p->pos) : p->pos-(.20+v*.55)*p->pos;
    if(fabs(to-p->pos)<.21)to=p->pos>.5?.06:.94;
    p->target=to;p->glide=true;p->face=to>p->pos?1:-1;
    p->speed=(a==MPSkate?80:a==MPRun?62:30)*(1.+mpRand(p)*.35);
    p->legStart=p->pos;p->legTime=p->rest=p->stepPhase=0.;
    p->legRun=fmax(.10,fabs(to-p->pos)*fmax(1.,range)/p->speed);
    p->ramp=fmin(p->legRun*.45,a==MPSkate?.30:a==MPRun?.12:.19);
}
static inline void mpTravel(MPLife*p,int a,double range){
    mpPlay(p,a,p->interval);mpLeg(p,a,range);
}
static inline void mpAuto(MPLife*p,bool roam,double range){
    if(!roam){mpPlay(p,MPIdle,p->interval);return;}
    if(!p->glide&&(p->act==MPIdle||mpRand(p)<.54)){
        double v=mpRand(p);int action=v<.64?MPWalk:v<.85?MPRun:MPSkate;
        if(action==p->act)action=action==MPWalk?MPRun:MPWalk;
        mpTravel(p,action,range);return;
    }
    static const int pool[]={MPWave,MPJump,MPBeats,MPCowboy,MPMagic,MPKeys,MPLens,MPBall,MPCook,MPWork,MPSleep,MPLove,
                       MPYawn,MPStretch,MPSniff,MPTea,MPBook,MPDrum,MPSneeze,MPUmbrella,MPButterfly,MPIdle,
                       MPStorybookActions};
    // Shuffle the prop scenes without replacement. Locomotion has its own
    // draw so the newcomer list never displaces the walks or the 30 s clock.
    int n=(int)(sizeof(pool)/sizeof(*pool)),open=0;
    for(int i=0;i<n;i++)if(!(p->propDeck&(UINT64_C(1)<<pool[i])))++open;
    if(!open){p->propDeck=0;open=n;}
    int choices[sizeof(pool)/sizeof(*pool)],count=0;
    for(int i=0;i<n;i++){
        int a=pool[i];
        if(!(p->propDeck&(UINT64_C(1)<<a))&&a!=p->act&&(a!=p->lastTrick||open==1))choices[count++]=a;
    }
    if(!count){mpTravel(p,p->act==MPWalk?MPRun:MPWalk,range);return;}
    int a=choices[(int)(mpRand(p)*count)];
    p->propDeck|=UINT64_C(1)<<a;p->lastTrick=a;mpPlay(p,a,p->interval);
}
static inline void mpStep(MPLife*p,double dt,bool roam,double range){
    // Keep wall-clock cadence without flinging the sprite across the screen
    // after a slow frame. Arriving starts another leg, never another pose.
    if(!isfinite(dt)||dt<0)dt=0;
    p->elapsed+=dt;
    if(p->elapsed+1e-8>=p->limit){mpAuto(p,roam,range);return;}
    if(!p->glide||!roam)return;
    // Analytic speed profile. Acceleration and braking each cover half a
    // ramp at cruise speed. Spend the fractional last frame on the pause,
    // then on the new leg. No frame-count dependency or catch-up bursts.
    double left=fmin(.060,dt);
    while(left>1.e-10){
        if(p->rest>0.){
            double h=fmin(p->rest,left);p->rest-=h;left-=h;
            if(p->rest<=1.e-10)mpLeg(p,p->act,range);
            continue;
        }
        double ramp=p->ramp,end=p->legRun+ramp;
        double h=fmin(left,fmax(0.,end-p->legTime));
        p->legTime+=h;left-=h;
        double t=p->legTime,z=end-t;
        double dist=t<ramp?.5*t*t/ramp:z<ramp?p->legRun-.5*z*z/ramp:t-ramp*.5;
        double u=mpClamp(dist/p->legRun,0.,1.);
        p->pos=mpClamp(p->legStart+(p->target-p->legStart)*u,0.,1.);
        p->stepPhase=dist*p->speed*MPFPS/(p->act==MPRun?70.:35.);
        if(z<=1.e-10){
            p->pos=p->target;
            // No extra RNG draws: the existing action lottery stays independent.
            p->rest=(p->act==MPWalk?.27:p->act==MPRun?.12:.16)+.12*((p->seed>>8)&255)/255.;
        }
    }
}
// Visible rect of the actual 1.17 build 16 text view, not its content size.
typedef struct {double x,y,w,h;} MPBox;
static inline bool mpNear(MPBox f, MPBox s){
    return fabs(s.x+s.w/2-f.x-f.w/2)<=12 && s.w>=f.w-8 && s.w<=f.w+42;
}
static inline bool mpSurface(MPBox f,MPBox s){
    // Compare the field in the *candidate's local bounds*. Build 16 on-device
    // measured 63 2/3 pt below a 17 pt editor, also with a 94 pt attachment row.
    // Multiline / larger text may consume the extra padding (nominal footer 54).
    double foot=s.y+s.h-f.y-f.h,head=f.y-s.y;
    return mpNear(f,s)&&fabs(s.w-f.w-32)<4 && foot>=51 && foot<=67 && head>=10 && head<320;
}
static inline double mpRoof(MPBox f,const MPBox*scroll,int n){
    double top=f.y-16;
    for(int i=0;i<n;i++){
        MPBox r=scroll[i];double gap=f.y-r.y-r.h;
        if(!mpNear(f,r)||r.h<28||r.h>162||gap<13||gap>24)continue;
        // A horizontal pasted-row has no outside top pad. Vertical attachments have 8 pt.
        bool pasted=gap>18.5;double a=r.y-(pasted?0:8);
        if(a<top)top=a;
        if(!pasted)for(int j=0;j<n;j++){
            MPBox b=scroll[j];double skip=r.y-b.y-b.h;
            if(mpNear(f,b)&&b.h>=32&&b.h<=105&&skip>=10&&skip<=16&&b.y<top)top=b.y;
        }
    }
    return top;
}
#endif
