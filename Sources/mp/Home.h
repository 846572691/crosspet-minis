#import <UIKit/UIKit.h>

// Purely decorative overlay: it never receives touch or accessibility focus.
// The composer remains the real UIKit text view underneath.
@interface MPComposerDecor : UIView
@property(nonatomic) BOOL liveBunting;
@property(nonatomic) CGFloat homeX;
@property(nonatomic,copy) NSString *name; // home plaque caption; nil/empty -> 小橘的家
- (instancetype)initWithFrame:(CGRect)frame homeX:(CGFloat)homeX;
- (instancetype)initWithFrame:(CGRect)frame homeX:(CGFloat)homeX name:(NSString *)name liveBunting:(BOOL)liveBunting;
@end
