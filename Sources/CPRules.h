#ifndef CROSSPET_RULES_H
#define CROSSPET_RULES_H
#include <math.h>
#include <stdbool.h>

// On-device rules also exercised by tests/rules.c without UIKit.
typedef struct { long count; bool pay; } CPQuestStep;
static inline CPQuestStep CPQuestAdvance(long cur, long goal, long delta, bool paid) {
    if (cur < 0) cur = 0;
    if (goal <= 0 || delta <= 0) return (CPQuestStep){cur, false};
    cur = cur >= goal || delta >= goal - cur ? goal : cur + delta;
    return (CPQuestStep){cur, cur == goal && !paid};
}
static inline bool CPShouldCatch(double x, double y, double seconds, bool circled) {
    return !circled && seconds >= 0 && seconds <= .42 && fabs(x) >= 46 && fabs(x) > 2.4 * fabs(y);
}
typedef struct {
    double month, today;
    unsigned long count;
    bool partial, dayPartial;
} CPUsage;
static inline void CPUsageAdd(CPUsage *stats, double tokens, bool today) {
    if (!isfinite(tokens) || tokens < 0) {
        stats->partial = true;
        if (today) stats->dayPartial = true;
        return;
    }
    stats->month += tokens;
    if (today) { stats->today += tokens; ++stats->count; }
}
#endif
