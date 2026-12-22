#ifndef MP_DAILY_MOMENT_H
#define MP_DAILY_MOMENT_H

#include <stdbool.h>
#include <stdint.h>

// Built-in, offline-only suggestions. The text never comes from editor input,
// clipboard contents, network data or any other host text.
typedef struct {
    const char *title;
    const char *detail;
} MPDailyMoment;

typedef struct {
    uint32_t dayKey;
    uint8_t index;
    bool hasValue;
} MPDailyMomentState;

static const MPDailyMoment MPDailyMoments[] = {
    {"晒太阳", "找光暖一会儿"},
    {"整理毛线球", "把线团收好"},
    {"给花浇水", "慢慢浇一点"},
    {"去邮局", "寄出一封信"},
    {"屋顶看星星", "抬头看亮星"},
    {"和小墨午睡", "安静睡一会儿"}
};

enum { MPDailyMomentCount = (int)(sizeof(MPDailyMoments) / sizeof(MPDailyMoments[0])) };

// Gregorian dates are used only as a stable local day input. The time fields
// are deliberately ignored, so midnight and the last second of a day agree.
static inline uint32_t mpDailyMomentDayKey(int year, int month, int day) {
    uint32_t x=(uint32_t)year*374761393u+(uint32_t)month*668265263u+(uint32_t)day*362437u;
    x^=x>>13;x*=1274126177u;x^=x>>16;
    return x?:1u;
}

static inline void mpDailyMomentReset(MPDailyMomentState *state) {
    if(state)*state=(MPDailyMomentState){0};
}

static inline const MPDailyMoment *mpDailyMomentPick(MPDailyMomentState *state,int year,int month,int day) {
    uint32_t key=mpDailyMomentDayKey(year,month,day);
    if(!state)return &MPDailyMoments[key%MPDailyMomentCount];
    if(!state->hasValue||state->dayKey!=key){
        state->dayKey=key;
        state->index=(uint8_t)(key%MPDailyMomentCount);
        state->hasValue=true;
    }
    return &MPDailyMoments[state->index];
}

static inline const MPDailyMoment *mpDailyMomentPickAt(MPDailyMomentState *state,
                                                       int year,int month,int day,
                                                       int hour,int minute,int second) {
    (void)hour;(void)minute;(void)second;
    return mpDailyMomentPick(state,year,month,day);
}

#endif
