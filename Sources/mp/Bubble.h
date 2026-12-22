#import <UIKit/UIKit.h>

@interface MPPipBubble : UIView
- (void)prepareLine:(NSString *)line;
- (void)follow:(CGRect)actor inside:(CGRect)bounds safe:(UIEdgeInsets)safe offset:(CGFloat)offset grid:(CGFloat)grid;
@end
