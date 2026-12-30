#ifndef CP_QUOTA_RULES_H
#define CP_QUOTA_RULES_H
#include "CPRules.h"

// Civil-day boundaries are supplied by NSCalendar, never by dividing by 86400.
typedef struct {
    double month, day[7], until;
} CPQuotaRange;
typedef struct {
    CPUsage month, days[7];
    bool seen;
} CPQuotaUsage;
static inline void CPQuotaAdd(CPQuotaUsage *u,const CPQuotaRange *r,double when,double tokens,unsigned long records,bool partial){
    if(!(when>=fmin(r->month,r->day[0]) && when<r->until))return;
    u->seen=true;
    int i=6;
    while(i>=0 && when<r->day[i])--i;
    CPUsage *bins[]={when>=r->month?&u->month:0,i>=0?&u->days[i]:0};
    for(int j=0;j<2;j++){
        CPUsage *b=bins[j];if(!b)continue;
        if(records && isfinite(tokens) && tokens>=0){
            CPUsageAdd(b,tokens,true);
            b->count+=records-1;
        }else partial=true;
        b->partial|=partial;
    }
}
static inline int CPQuotaLevel(double ratio,bool reliable){
    if(!reliable||!isfinite(ratio))return 0;
    return ratio>=.95?95:ratio>=.8?80:0;
}
static inline int CPQuotaAlert(int level,int previous,bool sameCycle){
    return level>(sameCycle?previous:0)?level:0;
}
static inline double CPQuotaLeft(double limit,double known,bool readable){
    return readable&&isfinite(limit)&&limit>0&&isfinite(known)&&known>=0?fmax(0,limit-known):NAN;
}
#endif
