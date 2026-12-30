#ifndef CP_COMPANION_RULES_H
#define CP_COMPANION_RULES_H
#include <math.h>
#include <stdbool.h>
static inline int CPFocusXP(long minutes) {
    if(minutes<1 || minutes>180) return 0;
    int raw=(int)(minutes/5);
    return raw<1?1:(raw>30?30:raw);
}
static inline bool CPFocusDue(double remaining,bool visible,bool active,bool presenting){
    return isfinite(remaining) && remaining<=0 && active && visible && !presenting;
}
static inline double CPAvoidY(double obstacle,double height,double safeTop){
    return fmax(safeTop,obstacle-10-height);
}
static inline double CPReadingX(double origin,double width,double screenWidth){
    return origin+.5*width<screenWidth*.5 ? -.65*width : screenWidth-.35*width;
}
#endif
