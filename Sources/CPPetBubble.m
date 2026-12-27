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
    NSTimer *_typeTimer;
    NSUInteger _revealIndex;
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
    [_typeTimer invalidate];
    _typeTimer = nil;
    _text = [text copy];
    self.accessibilityLabel = text;
    [self setNeedsLayout];
    // v1.20.0: 打字机吐字（25ms/字），超长文本自动加速
    NSUInteger total = _text.length;
    _revealIndex = 0;
    if (total == 0) { _label.text = @""; return; }
    NSTimeInterval step = total > 80 ? 0.008 : 0.025;
    _label.text = [_text substringToIndex:MIN((NSUInteger)1, total)];
    _revealIndex = 1;
    if (total <= 1) { _label.text = _text; return; }
    __weak typeof(self) ws = self;
    _typeTimer = [NSTimer scheduledTimerWithTimeInterval:step repeats:YES block:^(NSTimer *timer) {
        __strong typeof(ws) s = ws;
        if (s == nil) { [timer invalidate]; return; }
        s->_revealIndex += 1;
        if (s->_revealIndex >= total) {
            s->_label.text = s->_text;
            [timer invalidate];
            s->_typeTimer = nil;
        } else {
            s->_label.text = [s->_text substringToIndex:s->_revealIndex];
        }
    }];
}

- (void)dealloc {
    [_typeTimer invalidate];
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
