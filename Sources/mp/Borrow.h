#import <UIKit/UIKit.h>
#import "Foray.h"

// One transient sprite of one on-screen glyph. No model/storage write path.
@interface MPBorrow : NSObject
@property(nonatomic,readonly) CGRect slot;
@property(nonatomic,readonly) BOOL fromUser;
@property(nonatomic,readonly) BOOL covering;
+ (instancetype)pickIn:(UIView *)host visible:(CGRect)zone preferUser:(BOOL)user;
- (BOOL)stillHere:(UIView *)host visible:(CGRect)zone at:(double)now;
// 0 = still valid; nonzero identifies the safety check that refused it.
- (NSInteger)stillCode:(UIView *)host visible:(CGRect)zone at:(double)now;
- (void)paint:(MPScene)scene actor:(UIView *)actor;
- (void)restore;
@end
