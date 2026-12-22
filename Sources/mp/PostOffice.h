#pragma once
#import "PostOfficeArt.h"

static NSString * const MPPostOfficeSavedKey = @"local.minispip.postOffice.saved.v1";

typedef struct {
    __unsafe_unretained NSString *title;
    __unsafe_unretained NSString *body;
    __unsafe_unretained NSString *sender;
    __unsafe_unretained NSString *note;
} MPPostLetter;

static const MPPostLetter MPPostLetters[] = {
    {@"半颗心", @"小墨说它只会画半颗心。等我把另外半颗补上，它才告诉我，原来它两边都会画。", @"小橘", @"纸背还有两道铅笔印。小墨趁我去拿橡皮，又偷偷练了一遍。"},
    {@"爪印签名", @"信封上有个墨点，不是写错字。是我按的。小橘说签名要端正，所以我又按了三遍。", @"小墨", @"桌上有四个印子。最后一个按偏了，贴到了小橘的尾巴上。"},
    {@"寄给明天", @"我把纸飞机往明天扔了两次，都落回窗台。第三次我没扔，留在这儿等你拆。", @"小橘", @"飞机的折缝里写着一行字：到了明天，也可以慢慢来。"},
    {@"鲸鱼来过", @"今晚湖面鼓起一个蓝色的小包。小墨趴在窗边数了半天，最后说，那是海在打呼噜。", @"小橘", @"邮戳旁有一圈水渍。小墨说鲸鱼路过时，替我们在信上吹了个泡泡。"},
    {@"兜里的星", @"刚才那颗流星没有掉在地上。你摸摸围巾左边的小口袋，我缝得有点歪的那个。", @"小橘", @"口袋里有一小截金线。遇上阴天，可以用它补一针亮光。"},
    {@"留一盏灯", @"小橘趴在沙发上睡着了。我本来想关灯，想起你还没回来，就把灯调小了一格。", @"小墨", @"门外的灯也亮着。回来的时候，记得把围巾挂在离暖气最近的钩子上。"},
};

enum { MPPostLetterCount = sizeof MPPostLetters / sizeof *MPPostLetters };
_Static_assert(MPPostLetterCount == sizeof MPPostOfficeArt / sizeof *MPPostOfficeArt, "Every letter needs an illustration");

@interface MPPostOfficeView : UIScrollView
@property(nonatomic, readonly) NSUInteger page;
@property(nonatomic, readonly) NSUInteger savedMask;
- (instancetype)initWithFrame:(CGRect)frame defaults:(NSUserDefaults *)defaults;
@end

@implementation MPPostOfficeView {
    NSUserDefaults *_defaults;
    UIView *_paper;
    UIImageView *_art;
    UILabel *_title, *_count, *_body, *_signature;
    UIButton *_previous, *_next, *_save, *_flip;
    BOOL _showNote;
    CGFloat _laidOutWidth;
}

- (UIButton *)control:(NSString *)title identifier:(NSString *)identifier action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.labelColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    button.backgroundColor = UIColor.tertiarySystemFillColor;
    button.layer.cornerRadius = 10;
    button.accessibilityIdentifier = identifier;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (instancetype)initWithFrame:(CGRect)frame defaults:(NSUserDefaults *)defaults {
    if (!(self = [super initWithFrame:frame])) return nil;
    _defaults = defaults;
    id value = [defaults objectForKey:MPPostOfficeSavedKey];
    if ([value isKindOfClass:NSNumber.class]) {
        double mask = [value doubleValue];
        if (mask >= 0 && mask < (1u << MPPostLetterCount) && floor(mask) == mask) _savedMask = (NSUInteger)mask;
    }

    self.accessibilityIdentifier = @"MinisPip.PostOffice";
    self.scrollsToTop = NO;
    self.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    self.autoresizingMask = UIViewAutoresizingFlexibleHeight;
    _previous = [self control:@"‹" identifier:@"MinisPip.Post.Previous" action:@selector(previousLetter)];
    _previous.accessibilityLabel = @"上一封信";
    _next = [self control:@"›" identifier:@"MinisPip.Post.Next" action:@selector(nextLetter)];
    _next.accessibilityLabel = @"下一封信";
    for (UIButton *button in @[_previous, _next]) button.titleLabel.font = [UIFont systemFontOfSize:25 weight:UIFontWeightMedium];
    _save = [self control:@"" identifier:@"MinisPip.Post.Save" action:@selector(saveLetter)];
    [self addSubview:_previous];
    [self addSubview:_save];
    [self addSubview:_next];

    _paper = [UIView new];
    _paper.backgroundColor = [UIColor colorWithRed:1 green:.95 blue:.85 alpha:1];
    _paper.layer.cornerRadius = 13;
    [self addSubview:_paper];
    _title = [UILabel new];
    _title.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
    _title.accessibilityTraits |= UIAccessibilityTraitHeader;
    _title.accessibilityIdentifier = @"MinisPip.Post.Title";
    _count = [UILabel new];
    _count.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
    _count.textAlignment = NSTextAlignmentRight;
    _count.accessibilityIdentifier = @"MinisPip.Post.Count";
    _body = [UILabel new];
    _body.font = [UIFont preferredFontForTextStyle:UIFontTextStyleBody];
    _body.adjustsFontForContentSizeCategory = YES;
    _body.numberOfLines = 0;
    _body.accessibilityIdentifier = @"MinisPip.Post.Body";
    _signature = [UILabel new];
    _signature.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    _signature.textAlignment = NSTextAlignmentRight;
    _art = mpFurnishing();
    _art.accessibilityIdentifier = @"MinisPip.Post.Art";
    _art.layer.cornerRadius = 7;
    _art.clipsToBounds = YES;
    _flip = [self control:@"" identifier:@"MinisPip.Post.Flip" action:@selector(flipLetter)];
    UIColor *ink = [UIColor colorWithRed:.26 green:.16 blue:.17 alpha:1];
    for (UILabel *label in @[_title, _count, _body, _signature]) label.textColor = ink;
    [_flip setTitleColor:ink forState:UIControlStateNormal];
    _flip.backgroundColor = [UIColor colorWithRed:.94 green:.84 blue:.70 alpha:1];
    for (UIView *view in @[_title, _count, _art, _body, _signature, _flip]) [_paper addSubview:view];
    [self showLetter:0];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    if (width == _laidOutWidth || width < 160) return;
    _laidOutWidth = width;
    const CGFloat inset = 12, rowHeight = 44, gap = 6;
    CGFloat paperWidth = width - 2 * inset;
    _previous.frame = CGRectMake(inset, 3, rowHeight, rowHeight);
    _next.frame = CGRectMake(width - inset - rowHeight, 3, rowHeight, rowHeight);
    _save.frame = CGRectMake(CGRectGetMaxX(_previous.frame) + gap, 3, paperWidth - 2 * (rowHeight + gap), rowHeight);
    CGFloat paperTop = 3 + rowHeight + 8;
    CGFloat inner = paperWidth - 2 * inset;
    _title.frame = CGRectMake(inset, 8, inner - 78, 30);
    _count.frame = CGRectMake(inset + inner - 78, 8, 78, 30);
    _art.frame = CGRectMake(inset, 44, inner, round(inner * 84 / 152));
    CGFloat y = CGRectGetMaxY(_art.frame) + 11;
    CGFloat bodyHeight = ceil([_body sizeThatFits:CGSizeMake(inner, CGFLOAT_MAX)].height);
    _body.frame = CGRectMake(inset, y, inner, bodyHeight);
    _signature.frame = CGRectMake(inset, CGRectGetMaxY(_body.frame) + 4, inner, 22);
    _flip.frame = CGRectMake(inset, CGRectGetMaxY(_signature.frame) + 8, inner, rowHeight);
    CGFloat paperHeight = CGRectGetMaxY(_flip.frame) + inset;
    _paper.frame = CGRectMake(inset, paperTop, paperWidth, paperHeight);
    self.contentSize = CGSizeMake(width, paperTop + paperHeight + inset);
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    if (![self.traitCollection.preferredContentSizeCategory isEqual:previous.preferredContentSizeCategory]) {
        _laidOutWidth = 0;
        [self setNeedsLayout];
    }
}

- (void)updateLetterText {
    const MPPostLetter *letter = &MPPostLetters[_page];
    _body.text = _showNote ? letter->note : letter->body;
    _signature.text = _showNote ? @"信纸背面" : [NSString stringWithFormat:@"—— %@ 寄", letter->sender];
    [_flip setTitle:_showNote ? @"翻回正面" : @"看看背面" forState:UIControlStateNormal];
    _laidOutWidth = 0;
    [self setNeedsLayout];
}

- (void)updateCollection {
    BOOL saved = (_savedMask & (1u << _page)) != 0;
    [_save setTitle:saved ? @"★ 已收藏" : @"☆ 收进邮册" forState:UIControlStateNormal];
    _save.accessibilityHint = saved ? @"双击取消收藏" : nil;
    _save.accessibilityTraits = UIAccessibilityTraitButton | (saved ? UIAccessibilityTraitSelected : 0);
    _save.backgroundColor = saved ? [mpOrange() colorWithAlphaComponent:.33] : UIColor.tertiarySystemFillColor;
    unsigned count = __builtin_popcount((unsigned)_savedMask);
    _count.text = [NSString stringWithFormat:@"邮册 %u/%d", count, MPPostLetterCount];
    _count.accessibilityLabel = [NSString stringWithFormat:@"邮册已收藏 %u 封，共 %d 封", count, MPPostLetterCount];
}

- (void)showLetter:(NSUInteger)page {
    _page = page;
    _showNote = NO;
    _title.text = MPPostLetters[page].title;
    _title.accessibilityLabel = [NSString stringWithFormat:@"第 %lu 封，共 %d 封，%@", (unsigned long)page + 1, MPPostLetterCount, _title.text];
    NSData *png = [[NSData alloc] initWithBase64EncodedString:MPPostOfficeArt[page] options:0];
    _art.image = [UIImage imageWithData:png];
    [self updateLetterText];
    [self updateCollection];
    [self setContentOffset:CGPointZero animated:NO];
}

- (void)previousLetter { [self showLetter:(_page + MPPostLetterCount - 1) % MPPostLetterCount]; }
- (void)nextLetter { [self showLetter:(_page + 1) % MPPostLetterCount]; }

- (void)flipLetter {
    _showNote = !_showNote;
    [self updateLetterText];
    if (UIAccessibilityIsVoiceOverRunning()) UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, _body.text);
    [self layoutIfNeeded];
    CGRect text = [_paper convertRect:_body.frame toView:self];
    text.size.height = MIN(text.size.height, self.bounds.size.height);
    [self scrollRectToVisible:text animated:NO];
}

- (void)saveLetter {
    _savedMask ^= 1u << _page;
    [_defaults setObject:@(_savedMask) forKey:MPPostOfficeSavedKey];
    [self updateCollection];
}
@end
