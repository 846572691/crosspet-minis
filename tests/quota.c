#include <assert.h>
#include "CPQuotaRules.h"
int main(void){
    // Seven unequal civil days in synthetic hours, month starts on the fourth day.
    CPQuotaRange r={.month=71,.day={0,24,47,71,95,120,144},.until=156};
    CPQuotaUsage a={0};
    CPQuotaAdd(&a,&r,-1,4,1,false);
    CPQuotaAdd(&a,&r,156,5,1,false);
    assert(!a.seen&&a.month.month==0&&CPQuotaLeft(100,a.month.month,true)==100);
    assert(isnan(CPQuotaLeft(100,0,false))&&isnan(CPQuotaLeft(NAN,10,true)));
    CPQuotaAdd(&a,&r,24,11,2,false); // previous month, two pet calls
    CPQuotaAdd(&a,&r,46.99,1,1,false);
    CPQuotaAdd(&a,&r,47,NAN,0,true);
    assert(a.days[1].count==3&&a.days[1].month==12);
    assert(a.days[2].partial&&!a.days[2].count&&!a.month.partial&&!a.month.count);
    CPQuotaAdd(&a,&r,71,0,1,false);
    CPQuotaAdd(&a,&r,119.99,74,1,false);
    CPQuotaAdd(&a,&r,144,5,3,false);
    CPQuotaAdd(&a,&r,155,1,1,false);
    assert(a.days[3].count==1&&!a.days[3].month&&a.days[4].month==74&&!a.days[5].count);
    assert(a.days[6].count==4&&a.days[6].month==6&&a.month.month==80&&!a.month.partial);
    assert(CPQuotaLevel(a.month.month/100,!a.month.partial)==80);
    CPQuotaAdd(&a,&r,155.5,NAN,0,true);
    assert(a.month.partial&&a.days[6].partial&&CPQuotaLeft(100,a.month.month,true)==20);
    assert(!CPQuotaLevel(a.month.month/100,!a.month.partial));
    assert(!CPQuotaLevel(.79,true)&&CPQuotaLevel(.949,true)==80&&CPQuotaLevel(.95,true)==95);
    assert(CPQuotaLevel(1.4,true)==95&&!CPQuotaLevel(NAN,true)&&!CPQuotaLevel(.99,false));
    assert(!CPQuotaAlert(80,80,true)&&CPQuotaAlert(95,80,true)==95&&!CPQuotaAlert(80,95,true));
    assert(CPQuotaAlert(80,95,false)==80&&CPQuotaLeft(100,130,true)==0);
    r.month=-24;CPQuotaUsage b={0};CPQuotaAdd(&b,&r,-23,9,1,false);
    assert(b.month.month==9&&b.days[0].month==0);
}
