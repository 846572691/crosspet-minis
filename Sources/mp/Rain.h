#ifndef MP_RAIN_H
#define MP_RAIN_H
#import <UIKit/UIKit.h>
#import "RainMath.h"

// Short, input-transparent overlay; the host steps it on the shared display link.
@interface MPGlyphRainView : UIView
@property(nonatomic,readonly) double endsAt;
@property(nonatomic,readonly) NSInteger dropCount;
- (instancetype)initWithArea:(CGRect)area startedAt:(double)now;
- (instancetype)initWithArea:(CGRect)area startedAt:(double)now percent:(int)percent;
- (void)stepAt:(double)now;
@end
#endif
