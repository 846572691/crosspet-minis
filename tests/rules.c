#include <assert.h>
#include "CPRules.h"
int main(void){
    for(int goal=1;goal<=3;goal++){
        int cur=0,paid=0;
        for(int i=0;i<40;i++){
            CPQuestStep step=CPQuestAdvance(cur,goal,1,paid);
            cur=step.count; paid+=step.pay;
            assert(cur<=goal && paid==(i+1>=goal));
        }
        assert(CPQuestAdvance(goal,goal,1,0).pay); // legacy done but unpaid
        assert(!CPQuestAdvance(goal,goal,1,1).pay);
    }
    assert(!CPQuestAdvance(0,1,0,0).pay);
    assert(CPQuestAdvance(1,3,70,0).count==3);
    assert(CPShouldCatch(68,9,.24,0));assert(CPShouldCatch(-54,5,.18,0));
    assert(!CPShouldCatch(80,65,.18,0));assert(!CPShouldCatch(12,0,.1,0));
    assert(!CPShouldCatch(90,2,.22,1));assert(!CPShouldCatch(90,1,.9,0));
    CPUsage t={0};CPUsageAdd(&t,56,0);CPUsageAdd(&t,21,1);CPUsageAdd(&t,0,1);
    assert(t.month==77 && t.today==21 && t.count==2 && !t.partial);
    CPUsageAdd(&t,NAN,0);assert(t.partial && !t.dayPartial);
    CPUsageAdd(&t,-5,1);assert(t.dayPartial && t.month==77 && t.count==2);
    return 0;
}
