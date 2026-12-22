// CPPetBubble.m — speech bubble: rounded card (dynamic systemBackground) + rotated-square tail
#import "CPPetBubble.h"

static const CGFloat kBubbleTail = 8.0;
static const CGFloat kBubblePadH = 11.0;
static const CGFloat kBubblePadV = 7.0;

@implementation CPPetBubbleView {
    UIView *_card;
    UIView *_tail;
    UILabel *_label;
    NSString *_text;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = NO;
    self.isAccessibilityElement = YES;

    _card = [[UIView alloc] initWithFrame:CGRectZero];
    _card.backgroundColor = UIColor.secondarySystemBackgroundColor;
    _card.layer.cornerRadius = 14;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    _card.layer.shadowColor = UIColor.blackColor.CGColor;
    _card.layer.shadowOpacity = 0.16;
    _card.layer.shadowRadius = 8;
    _card.layer.shadowOffset = CGSizeMake(0, 3);
    [self addSubview:_card];

    _tail = [[UIView alloc] initWithFrame:CGRectZero];
    _tail.backgroundColor = UIColor.secondarySystemBackgroundColor;
    _tail.layer.cornerRadius = 2;
    _tail.transform = CGAffineTransformMakeRotation(M_PI_4);
    [self addSubview:_tail];

    _label = [[UILabel alloc] initWithFrame:CGRectZero];
    _label.numberOfLines = 0;
    _label.textAlignment = NSTextAlignmentCenter;
    _label.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    _label.textColor = UIColor.labelColor;
    _label.userInteractionEnabled = NO;
    [_card addSubview:_label];
    return self;
}

- (void)setText:(NSString *)text {
    _text = [text copy];
    _label.text = text;
    self.accessibilityLabel = text;
    [self setNeedsLayout];
}

- (CGSize)sizeThatFits:(CGSize)size {
    CGFloat maxW = MAX(60, size.width);
    NSDictionary *attrs = @{NSFontAttributeName: _label.font};
    CGRect r = [(_text ?: @"") boundingRectWithSize:CGSizeMake(maxW - kBubblePadH * 2, 220)
                                           options:NSStringDrawingUsesLineFragmentOrigin
                                        attributes:attrs context:nil];
    CGFloat w = MIN(maxW, ceil(r.size.width) + kBubblePadH * 2 + 1);
    CGFloat h = ceil(r.size.height) + kBubblePadV * 2 + kBubbleTail;
    return CGSizeMake(MAX(44, w), MAX(30, h));
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    _card.frame = CGRectMake(0, 0, w, h - kBubbleTail);
    _label.frame = CGRectMake(kBubblePadH, kBubblePadV, w - kBubblePadH * 2, h - kBubbleTail - kBubblePadV * 2);
    CGFloat tx = w / 2 + MAX(-(w / 2 - 18), MIN(self.tailOffset, w / 2 - 18));
    _tail.frame = CGRectMake(tx - 7, h - kBubbleTail - 10, 14, 14);
}
@end
