#ifndef MP_FORAY_H
#define MP_FORAY_H
#include "Motion.h"
// Window points. A tiny copy of the glyph is lifted; the real text never moves.
typedef enum { MPUp, MPPerch, MPDig, MPNibble, MPMunch, MPReplace, MPDown, MPDone } MPBeat;
typedef struct {double x,y;} MPPoint;
typedef struct {
    MPPoint start, letter, perch;
    double k,top,up,began;
    int face;
} MPRoute;
typedef struct {
    MPPoint pet,bit;
    double scale, phase;
    MPBeat beat;
    int act, face;
    bool mask;
} MPScene;
static inline double mpEase(double f){f=mpClamp(f,0,1);return f*f*(3-2*f);}
static inline double mpArch(double f){return 4*f*(1-f);}
static inline MPPoint mpBetween(MPPoint a,MPPoint b,double f){return (MPPoint){a.x+(b.x-a.x)*f,a.y+(b.y-a.y)*f};}
static inline MPRoute mpRoute(MPPoint start,MPPoint word,double glyphH,double width,double k,double now){
    int d=word.x>=width*.5?1:-1;
    MPPoint stand={mpClamp(word.x-d*9*k,19*k,width-19*k),word.y-glyphH*.5};
    double distance=hypot(start.x-stand.x,start.y-stand.y);
    return (MPRoute){start,word,stand,k,stand.y,mpClamp(.72+distance/260,1.05,2.35),now,d};
}
static inline MPScene mpAt(MPRoute r,double now){
    const double t=fmax(0.,now-r.began),k=r.k;
    double local=t-r.up;
    MPScene s={.pet=r.perch,.bit=r.letter,.beat=MPUp,.act=MPClimb,.face=r.face};
    if(local<0){
        double p=mpEase(t/r.up);s.pet=mpBetween(r.start,r.perch,p);
        s.pet.x+=r.face*2.4*k*sin(8.*3.14159265359*p)*mpArch(p);
        s.phase=fmod(t*1.45,1.);return s;
    }
    MPPoint mouth={r.perch.x+7.*r.face*k,r.perch.y-10.*k};
    if(local<.64){
        s.beat=MPPerch;s.act=MPPat;s.phase=local/.64;
        s.pet.y-=mpArch(s.phase)*3*k;return s;
    }
    if(local<1.58){
        s.beat=MPDig;s.act=MPPluck;s.phase=(local-.64)/.94;
        if(s.phase>.28){
            s.mask=true;double p=mpEase((s.phase-.28)/.72);
            s.scale=1.+.15*mpArch(p);s.bit.y-=p*5*k;
            s.bit.x+=r.face*1.8*k*sin(4*3.14159265359*p)*mpArch(p);
        }
        return s;
    }
    if(local<2.34){
        s.beat=MPNibble;s.act=MPBite;s.phase=(local-1.58)/.76;s.mask=true;
        double p=mpEase(s.phase);MPPoint out=r.letter;out.y-=5*k;
        s.bit=mpBetween(out,mouth,p);s.bit.x+=r.face*mpArch(p)*5*k;
        s.scale=1.-mpEase((s.phase-.36)/.57);return s;
    }
    if(local<3.19){
        s.beat=MPMunch;s.act=MPChew;s.phase=(local-2.34)/.85;s.mask=true;return s;
    }
    if(local<4.09){
        s.beat=MPReplace;s.act=MPSpit;s.phase=(local-3.19)/.90;
        double p=mpEase((s.phase-.13)/.79);
        s.mask=s.phase<.93;s.scale=s.mask?mpEase((s.phase-.13)/.35):0;
        s.bit=mpBetween(mouth,r.letter,p);s.bit.y-=mpArch(p)*9*k;
        s.bit.x+=r.face*mpArch(p)*5*k;return s;
    }
    if(local<4.09+r.up*.72){
        s.beat=MPDown;s.act=MPClimb;
        double u=(local-4.09)/(r.up*.72);s.pet=mpBetween(r.perch,r.start,mpEase(u));
        s.phase=1.-fmod(u*r.up*1.4,1.);return s;
    }
    s.beat=MPDone;s.act=MPIdle;s.pet=r.start;return s;
}
#endif
