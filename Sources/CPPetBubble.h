// CPPetBubble.h — speech bubble for the desk pet (rounded card + small tail)
#ifndef CPPetBubble_h
#define CPPetBubble_h

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface CPPetBubbleView : UIView
@property (nonatomic, assign) CGFloat tailOffset;   // tail x offset from the bubble centre (pt)
- (void)setText:(NSString *)text;
- (CGSize)sizeThatFits:(CGSize)size;
@end

NS_ASSUME_NONNULL_END
#endif /* CPPetBubble_h */
