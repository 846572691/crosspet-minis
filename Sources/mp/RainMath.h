#ifndef MP_RAIN_MATH_H
#define MP_RAIN_MATH_H
#include <stdbool.h>
#include <stdint.h>

enum { MPRainDefaultPercent=20, MPRainStep=10, MPRainRestSeconds=6 };

static inline int mpRainClamp(int percent){
    return percent<0?0:(percent>100?100:percent);
}
static inline int mpRainNext(int percent){
    int p=mpRainClamp(percent);
    if(p>=100)return 0;
    return p/MPRainStep*MPRainStep+MPRainStep;
}
static inline bool mpRainHits(uint32_t roll,int percent){
    int p=mpRainClamp(percent);
    return p>0&&(roll%100u)<(uint32_t)p;
}
static inline double mpRainReadyAt(double endedAt){
    return endedAt+MPRainRestSeconds;
}
// 1.6.6: the rain amount grows with the percent setting (100% = a full curtain).
// MPRainDropMax is the hard cap; Rain.m asserts it fits its fixed arrays.
enum { MPRainDropMax=120 };
static inline int mpRainDropBudget(int percent,double height){
    int p=mpRainClamp(percent);
    if(p<=0)return 0;
    int base=(int)(height/24.0);
    if(base<16)base=16;
    if(base>26)base=26;
    int n=base+(p*48+99)/100;
    return n>MPRainDropMax?MPRainDropMax:n;
}
#endif
