// CPPetMenu.m — v1.20.0 Redesigned Minis-style sheet:
// Hero status card (ring avatar + 3 stat pills) / 2x2 quick action grid /
// compact character chips / inset-grouped cards / sub-sheets.
#import "CPPetMenu.h"
#import "CPPetExtras.h"
#import "CPPetProgress.h"
#import <QuartzCore/QuartzCore.h>

static void CPMenuHaptic(UIImpactFeedbackStyle style) {
    id v = [[NSUserDefaults standardUserDefaults] objectForKey:@"crosspet.haptics"];
    if (v != nil && ![v boolValue]) return;
    UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:style];
    [g prepare];
    [g impactOccurred];
}

#pragma mark - Auto avatar badge

/// 「自动」徽标：主题色渐变圆 + 白色魔棒图标（纯代码绘制，保持圆形）
static UIImage *CPAutoAvatarImage(CGFloat size, UIColor *accent) {
    if (size < 1) return nil;
    UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
    fmt.opaque = NO;
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size) format:fmt];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        CGContextRef cg = ctx.CGContext;
        CGRect rect = CGRectMake(0, 0, size, size);
        UIBezierPath *circle = [UIBezierPath bezierPathWithOvalInRect:rect];
        [circle addClip];
        CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
        NSArray *colors = @[(__bridge id)[accent colorWithAlphaComponent:0.55].CGColor,
                            (__bridge id)accent.CGColor];
        CGFloat locs[] = {0.0, 1.0};
        CGGradientRef g = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)colors, locs);
        if (g != NULL) {
            CGContextDrawLinearGradient(cg, g, CGPointMake(0, 0), CGPointMake(size, size), 0);
            CGGradientRelease(g);
        }
        CGColorSpaceRelease(cs);
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:size * 0.40
                                                                                       weight:UIImageSymbolWeightSemibold];
        UIImage *sym = [UIImage systemImageNamed:@"wand.and.stars" withConfiguration:cfg];
        sym = [sym imageWithTintColor:UIColor.whiteColor renderingMode:UIImageRenderingModeAlwaysOriginal];
        if (sym != nil) {
            CGSize ss = sym.size;
            [sym drawInRect:CGRectMake((size - ss.width) * 0.5, (size - ss.height) * 0.5, ss.width, ss.height)];
        }
    }];
}


#pragma mark - Ring Avatar View

@interface CPPetRingAvatarView : UIView
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, assign) CGFloat progress;
@property (nonatomic, strong) UIColor *accentColor;
@end

@implementation CPPetRingAvatarView {
    CAShapeLayer *_trackLayer;
    CAShapeLayer *_progressLayer;
}
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _trackLayer = [CAShapeLayer layer];
    _trackLayer.fillColor = UIColor.clearColor.CGColor;
    _trackLayer.lineWidth = 3.0;
    _trackLayer.strokeColor = [UIColor colorWithWhite:0.5 alpha:0.2].CGColor;
    [self.layer addSublayer:_trackLayer];

    _progressLayer = [CAShapeLayer layer];
    _progressLayer.fillColor = UIColor.clearColor.CGColor;
    _progressLayer.lineWidth = 3.0;
    _progressLayer.lineCap = kCALineCapRound;
    _progressLayer.strokeEnd = 0.0;
    [self.layer addSublayer:_progressLayer];

    _imageView = [[UIImageView alloc] init];
    _imageView.contentMode = UIViewContentModeScaleAspectFill;
    _imageView.clipsToBounds = YES;
    _imageView.backgroundColor = [UIColor colorWithWhite:0.5 alpha:0.12];
    [self addSubview:_imageView];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat s = MIN(self.bounds.size.width, self.bounds.size.height);
    CGPoint c = CGPointMake(self.bounds.size.width * 0.5, self.bounds.size.height * 0.5);
    UIBezierPath *p = [UIBezierPath bezierPathWithArcCenter:c radius:s * 0.5 - 2.0
                                                 startAngle:-M_PI_2 endAngle:M_PI_2 * 3 clockwise:YES];
    _trackLayer.path = p.CGPath;
    _progressLayer.path = p.CGPath;
    _progressLayer.strokeColor = (self.accentColor ?: UIColor.systemBlueColor).CGColor;
    CGFloat inset = 5.5;
    _imageView.frame = CGRectInset(self.bounds, inset, inset);
    _imageView.layer.cornerRadius = (s - inset * 2) * 0.5;
}
- (void)setProgress:(CGFloat)progress {
    _progress = MAX(0.0, MIN(1.0, progress));
    _progressLayer.strokeEnd = _progress;
}
- (void)setAccentColor:(UIColor *)accentColor {
    _accentColor = accentColor;
    _progressLayer.strokeColor = accentColor.CGColor;
}
@end

#pragma mark - 2x2 Action Tile

@interface CPPetActionTile : UIControl
@property (nonatomic, copy) NSString *action;
@property (nonatomic, strong) id value;
- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                       symbol:(NSString *)symbol
                        color:(UIColor *)color
                       action:(NSString *)action
                        value:(nullable id)value;
@end

@implementation CPPetActionTile {
    UIView *_iconBg;
    UIImageView *_iconView;
    UILabel *_titleLabel;
    UILabel *_subLabel;
}
- (instancetype)initWithTitle:(NSString *)title subtitle:(NSString *)subtitle
                       symbol:(NSString *)symbol color:(UIColor *)color
                       action:(NSString *)action value:(nullable id)value {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _action = [action copy];
    _value = value;
    self.backgroundColor = [UIColor.secondarySystemGroupedBackgroundColor colorWithAlphaComponent:0.86];
    self.layer.cornerRadius = 15;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 0.5;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;

    _iconBg = [[UIView alloc] init];
    _iconBg.backgroundColor = [color colorWithAlphaComponent:0.16];
    _iconBg.layer.cornerRadius = 10;
    _iconBg.userInteractionEnabled = NO;
    [self addSubview:_iconBg];

    _iconView = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol]];
    _iconView.tintColor = color;
    _iconView.contentMode = UIViewContentModeScaleAspectFit;
    _iconView.userInteractionEnabled = NO;
    [_iconBg addSubview:_iconView];

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    _titleLabel.textColor = UIColor.labelColor;
    _titleLabel.userInteractionEnabled = NO;
    [self addSubview:_titleLabel];

    _subLabel = [[UILabel alloc] init];
    _subLabel.text = subtitle;
    _subLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    _subLabel.textColor = UIColor.secondaryLabelColor;
    _subLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    _subLabel.userInteractionEnabled = NO;
    [self addSubview:_subLabel];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    _iconBg.frame = CGRectMake(12, 11, 32, 32);
    _iconView.frame = CGRectMake(6, 6, 20, 20);
    _titleLabel.frame = CGRectMake(52, 10, w - 60, 18);
    _subLabel.frame = CGRectMake(52, 28, w - 60, 14);
}
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12 animations:^{
        self.transform = highlighted ? CGAffineTransformMakeScale(0.955, 0.955) : CGAffineTransformIdentity;
        self.alpha = highlighted ? 0.84 : 1.0;
    }];
}
@end

#pragma mark - Grouped Row

@interface CPPetGroupRow : UIControl
@property (nonatomic, copy) NSString *action;
@property (nonatomic, strong) id value;
@property (nonatomic, assign) BOOL destructive;
- (instancetype)initWithTitle:(NSString *)title
                       symbol:(NSString *)symbol
                        color:(UIColor *)color
                       detail:(nullable NSString *)detail
                   disclosure:(BOOL)disclosure
                       action:(NSString *)action
                        value:(nullable id)value
                     showLine:(BOOL)showLine;
- (void)setDetailText:(nullable NSString *)text;
@end

@implementation CPPetGroupRow {
    UIImageView *_iconView;
    UILabel *_titleLabel;
    UILabel *_detailLabel;
    UIImageView *_chevron;
    UIView *_sep;
}
- (instancetype)initWithTitle:(NSString *)title symbol:(NSString *)symbol color:(UIColor *)color
                       detail:(nullable NSString *)detail disclosure:(BOOL)disclosure
                       action:(NSString *)action value:(nullable id)value showLine:(BOOL)showLine {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _action = [action copy];
    _value = value;
    _destructive = [action isEqualToString:@"hide30"];

    _iconView = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbol]];
    _iconView.tintColor = _destructive ? UIColor.systemRedColor : color;
    _iconView.contentMode = UIViewContentModeScaleAspectFit;
    _iconView.userInteractionEnabled = NO;
    [self addSubview:_iconView];

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightRegular];
    _titleLabel.textColor = _destructive ? UIColor.systemRedColor : UIColor.labelColor;
    _titleLabel.userInteractionEnabled = NO;
    [self addSubview:_titleLabel];

    if (detail.length > 0) {
        _detailLabel = [[UILabel alloc] init];
        _detailLabel.text = detail;
        _detailLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
        _detailLabel.textColor = UIColor.secondaryLabelColor;
        _detailLabel.textAlignment = NSTextAlignmentRight;
        _detailLabel.userInteractionEnabled = NO;
        [self addSubview:_detailLabel];
    }
    if (disclosure) {
        _chevron = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.right"]];
        _chevron.tintColor = UIColor.tertiaryLabelColor;
        _chevron.contentMode = UIViewContentModeScaleAspectFit;
        _chevron.userInteractionEnabled = NO;
        [self addSubview:_chevron];
    }
    if (showLine) {
        _sep = [[UIView alloc] init];
        _sep.backgroundColor = [UIColor.separatorColor colorWithAlphaComponent:0.5];
        _sep.userInteractionEnabled = NO;
        [self addSubview:_sep];
    }
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = title;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    _iconView.frame = CGRectMake(14, (h - 20) * 0.5, 20, 20);
    _titleLabel.frame = CGRectMake(44, 0, w - 130, h);
    if (_chevron) _chevron.frame = CGRectMake(w - 22, (h - 13) * 0.5, 10, 13);
    if (_detailLabel) _detailLabel.frame = CGRectMake(w - 138, 0, _chevron ? 108 : 122, h);
    if (_sep) _sep.frame = CGRectMake(44, h - 0.5, w - 44, 0.5);
}
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor = highlighted ? [UIColor colorWithWhite:0.5 alpha:0.12] : UIColor.clearColor;
}
- (void)setDetailText:(nullable NSString *)text {
    if (text.length == 0) return;
    if (_detailLabel == nil) {
        _detailLabel = [[UILabel alloc] init];
        _detailLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
        _detailLabel.textColor = UIColor.secondaryLabelColor;
        _detailLabel.textAlignment = NSTextAlignmentRight;
        _detailLabel.userInteractionEnabled = NO;
        [self addSubview:_detailLabel];
    }
    _detailLabel.text = text;
    [self setNeedsLayout];
}
@end

#pragma mark - Compact Character Chip

@interface CPPetCompactChip : UIControl
@property (nonatomic, copy) NSString *charId;
@end

@implementation CPPetCompactChip {
    UIView *_selBg;
    UIImageView *_avatar;
    UIImageView *_check;
    UILabel *_name;
    BOOL _isSelected;
    BOOL _didPop;
}
- (instancetype)initWithCharId:(NSString *)cid selected:(BOOL)selected accent:(UIColor *)accent {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _charId = [cid copy];
    self.layer.cornerRadius = 14;
    self.layer.cornerCurve = kCACornerCurveContinuous;

    _selBg = [[UIView alloc] init];
    _selBg.backgroundColor = [accent colorWithAlphaComponent:0.12];
    _selBg.layer.cornerRadius = 14;
    _selBg.layer.cornerCurve = kCACornerCurveContinuous;
    _selBg.userInteractionEnabled = NO;
    _selBg.hidden = !selected;
    [self addSubview:_selBg];

    _avatar = [[UIImageView alloc] init];
    _avatar.layer.cornerRadius = 22;
    _avatar.layer.masksToBounds = YES;
    _avatar.contentMode = UIViewContentModeScaleAspectFill;
    _avatar.layer.borderWidth = selected ? 2.5 : 0.5;
    _avatar.layer.borderColor = selected ? accent.CGColor : [UIColor.separatorColor colorWithAlphaComponent:0.6].CGColor;
    _avatar.userInteractionEnabled = NO;
    _avatar.backgroundColor = [UIColor colorWithWhite:0.5 alpha:0.10];
    if (cid.length == 0) {
        // 「自动」：主题色渐变圆 + 白色魔棒
        _avatar.image = CPAutoAvatarImage(44, accent);
        _avatar.backgroundColor = UIColor.clearColor;
    } else {
        _avatar.image = CPAssetImage([cid stringByAppendingString:@"/avatar"]);
        if (_avatar.image == nil) {
            _avatar.image = [UIImage systemImageNamed:@"sparkles"];
            _avatar.contentMode = UIViewContentModeScaleAspectFit;
            _avatar.tintColor = accent;
            _avatar.backgroundColor = [accent colorWithAlphaComponent:0.16];
        }
    }
    [self addSubview:_avatar];

    _check = [[UIImageView alloc] init];
    _check.image = [UIImage systemImageNamed:@"checkmark.circle.fill"];
    _check.tintColor = accent;
    _check.backgroundColor = UIColor.systemBackgroundColor;
    _check.layer.cornerRadius = 8;
    _check.layer.masksToBounds = YES;
    _check.hidden = !selected;
    _check.userInteractionEnabled = NO;
    [self addSubview:_check];

    _name = [[UILabel alloc] init];
    _name.text = cid.length ? ([CPCharacterCatalog infoForId:cid].name ?: cid) : @"自动";
    _name.font = [UIFont systemFontOfSize:11 weight:selected ? UIFontWeightSemibold : UIFontWeightRegular];
    _name.textColor = selected ? accent : UIColor.secondaryLabelColor;
    _name.textAlignment = NSTextAlignmentCenter;
    _name.adjustsFontSizeToFitWidth = YES;
    _name.minimumScaleFactor = 0.72;
    _name.lineBreakMode = NSLineBreakByTruncatingTail;
    _name.userInteractionEnabled = NO;
    [self addSubview:_name];

    _isSelected = selected;
    self.alpha = selected ? 1.0 : 0.88;
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = _name.text;
    self.accessibilityTraits = selected ? (UIAccessibilityTraitButton | UIAccessibilityTraitSelected) : UIAccessibilityTraitButton;
    return self;
}
- (void)didMoveToWindow {
    [super didMoveToWindow];
    if (self.window != nil && _isSelected && !_didPop) {
        _didPop = YES;
        self.transform = CGAffineTransformMakeScale(0.92, 0.92);
        [UIView animateWithDuration:0.36 delay:0 usingSpringWithDamping:0.55 initialSpringVelocity:0.6 options:UIViewAnimationOptionAllowUserInteraction animations:^{
            self.transform = CGAffineTransformMakeScale(1.05, 1.05);
        } completion:nil];
    }
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    _selBg.frame = self.bounds;
    CGFloat av = 44;
    _avatar.frame = CGRectMake((w - av) * 0.5, 5, av, av);
    _check.frame = CGRectMake(CGRectGetMaxX(_avatar.frame) - 15, CGRectGetMaxY(_avatar.frame) - 15, 16, 16);
    _name.frame = CGRectMake(2, h - 21, w - 4, 14);
}
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.6 : 1.0;
}
@end

#pragma mark - Sheet

@interface CPPetMenu ()
@property (nonatomic, weak) UIView *overlay;
@property (nonatomic, weak) UIView *submenu;
@property (nonatomic, weak) UIView *sizeEditor;
@property (nonatomic, weak) UITextField *sizeField;
@property (nonatomic, weak) UISlider *sizeSlider;
@property (nonatomic, weak) UIWindow *prevKeyWindow;
@property (nonatomic, assign) CGFloat bottomInset;
@property (nonatomic, assign) BOOL hungry;
@property (nonatomic, copy) NSString *sizeText;
@property (nonatomic, copy) NSString *charId;
@property (nonatomic, copy) NSString *manualChar;
@property (nonatomic, strong) UIColor *accent;
@property (nonatomic, copy) CPPetMenuCallback callback;
@property (nonatomic, copy) void (^onDismissBlock)(void);
@end

@implementation CPPetMenu

+ (instancetype)shared {
    static CPPetMenu *m = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ m = [[CPPetMenu alloc] init]; });
    return m;
}

- (BOOL)isVisible {
    return self.overlay != nil && self.overlay.superview != nil;
}

- (void)dismissAnimated:(BOOL)animated {
    if (self.sizeEditor != nil) [self closeSizeEditor];
    if (self.submenu != nil) [self closeSubmenu];
    UIView *ov = self.overlay;
    if (ov == nil) return;
    self.overlay = nil;
    // Clear the modal flags NOW — the fade-out is cosmetic.
    void (^notify)(void) = self.onDismissBlock;
    self.onDismissBlock = nil;
    if (notify != nil) notify();
    if (!animated) { [ov removeFromSuperview]; return; }
    [UIView animateWithDuration:0.2 animations:^{ ov.alpha = 0; } completion:^(BOOL f) { [ov removeFromSuperview]; }];
}

#pragma mark - Small builders

- (UIView *)statPillWithIcon:(NSString *)symbol text:(NSString *)text tint:(UIColor *)tint frame:(CGRect)f {
    UIView *pill = [[UIView alloc] initWithFrame:f];
    pill.backgroundColor = [tint colorWithAlphaComponent:0.14];
    pill.layer.cornerRadius = f.size.height * 0.5;

    UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(7, (f.size.height - 11) * 0.5, 11, 11)];
    iv.image = [UIImage systemImageNamed:symbol];
    iv.tintColor = tint;
    iv.contentMode = UIViewContentModeScaleAspectFit;
    [pill addSubview:iv];

    UILabel *lb = [[UILabel alloc] initWithFrame:CGRectMake(21, 0, f.size.width - 25, f.size.height)];
    lb.text = text;
    lb.font = [UIFont monospacedDigitSystemFontOfSize:10.5 weight:UIFontWeightMedium];
    lb.textColor = UIColor.labelColor;
    lb.adjustsFontSizeToFitWidth = YES;
    lb.minimumScaleFactor = 0.75;
    [pill addSubview:lb];
    return pill;
}

- (UIView *)groupedCardWithFrame:(CGRect)f rows:(NSArray<CPPetGroupRow *> *)rows {
    UIView *card = [[UIView alloc] initWithFrame:f];
    card.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    card.alpha = 0.88;
    card.layer.cornerRadius = 15;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;
    CGFloat ry = 0, rh = 44;
    for (CPPetGroupRow *r in rows) {
        r.frame = CGRectMake(0, ry, f.size.width, rh);
        [r addTarget:self action:@selector(onRowTap:) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:r];
        ry += rh;
    }
    return card;
}

#pragma mark - Present

- (void)presentInView:(UIView *)host
                 info:(CPPetModelInfo *)info
               charId:(NSString *)charId
               manual:(NSString *)manual
             sizeText:(NSString *)sizeText
          bottomInset:(CGFloat)bottomInset
               hungry:(BOOL)hungry
            callbacks:(CPPetMenuCallback)cb
            onDismiss:(void (^)(void))onDismiss {
    if (host == nil || self.overlay != nil) return;
    self.callback = cb;
    self.bottomInset = bottomInset;
    self.hungry = hungry;
    self.sizeText = sizeText ?: @"100%";
    self.charId = charId ?: @"";
    self.manualChar = manual ?: @"";
    self.onDismissBlock = onDismiss;
    self.accent = CPThemeColorForChar(self.charId);

    NSString *cid = self.charId;
    CPCharacterInfo *ci = cid.length ? [CPCharacterCatalog infoForId:cid] : nil;
    CPPetExtras *ex = [CPPetExtras shared];
    NSInteger hVal = [ex hungerForCharacter:cid];
    NSInteger mVal = [ex moodForCharacter:cid];
    NSInteger eVal = [ex energyForCharacter:cid];
    CPPetProgress *prog = [CPPetProgress shared];
    NSInteger lv = [prog levelForCharacter:cid];
    NSString *stage = [prog stageNameForCharacter:cid];
    double ringProg = [prog levelProgressForCharacter:cid];
    if (ringProg <= 0.0) ringProg = 0.02;
    NSInteger xpIn = [prog xpInLevelForCharacter:cid];
    NSInteger xpNeed = [prog xpForNextLevelForCharacter:cid];

    CGRect b = host.bounds;
    CGFloat W = b.size.width, H = b.size.height;
    CGFloat sheetW = MIN(W - 16, 408);
    CGFloat safeBottom = MAX(host.safeAreaInsets.bottom, 12);

    UIView *ov = [[UIView alloc] initWithFrame:b];
    ov.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    ov.alpha = 0;
    [host addSubview:ov];
    self.overlay = ov;

    UIControl *backdrop = [[UIControl alloc] initWithFrame:ov.bounds];
    backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    backdrop.backgroundColor = [UIColor colorWithWhite:0 alpha:0.32];
    [backdrop addTarget:self action:@selector(onBackdrop:) forControlEvents:UIControlEventTouchUpInside];
    [ov addSubview:backdrop];

    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial]];
    card.layer.cornerRadius = 26;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 0.75;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
    card.clipsToBounds = YES;
    [ov addSubview:card];
    UIView *ct = card.contentView;

    UIView *grabber = [[UIView alloc] initWithFrame:CGRectMake((sheetW - 36) * 0.5, 8, 36, 4)];
    grabber.backgroundColor = [UIColor colorWithWhite:0.5 alpha:0.35];
    grabber.layer.cornerRadius = 2;
    [ct addSubview:grabber];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 16, sheetW, 0)];
    scroll.showsVerticalScrollIndicator = YES;
    if (@available(iOS 11.0, *)) scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [ct addSubview:scroll];

    CGFloat pad = 14;
    CGFloat innerW = sheetW - pad * 2;
    CGFloat y = 4;

    // ---- Hero status card ----
    UIView *hero = [[UIView alloc] initWithFrame:CGRectMake(pad, y, innerW, 100)];
    hero.backgroundColor = [self.accent colorWithAlphaComponent:0.09];
    hero.layer.cornerRadius = 18;
    hero.layer.cornerCurve = kCACornerCurveContinuous;
    [scroll addSubview:hero];

    CPPetRingAvatarView *ring = [[CPPetRingAvatarView alloc] initWithFrame:CGRectMake(12, 10, 52, 52)];
    ring.accentColor = self.accent;
    ring.progress = (CGFloat)ringProg;
    UIImage *av = cid.length ? CPAssetImage([cid stringByAppendingString:@"/avatar"]) : nil;
    if (av != nil) {
        ring.imageView.image = av;
    } else {
        ring.imageView.image = [UIImage systemImageNamed:@"sparkles"];
        ring.imageView.contentMode = UIViewContentModeScaleAspectFit;
        ring.imageView.tintColor = self.accent;
    }
    [hero addSubview:ring];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(72, 12, innerW - 118, 22)];
    title.text = [NSString stringWithFormat:@"%@ · Lv.%ld %@", ci.name ?: @"CrossPet", (long)lv, stage ?: @""];
    title.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    title.textColor = UIColor.labelColor;
    title.adjustsFontSizeToFitWidth = YES;
    title.minimumScaleFactor = 0.8;
    [hero addSubview:title];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(72, 35, innerW - 118, 16)];
    sub.text = info != nil ? [NSString stringWithFormat:@"%@ · 经验 %ld/%ld · %@", info.shortLabel, (long)xpIn, (long)xpNeed, self.manualChar.length ? @"手动指定" : @"跟随模型"] : @"等待模型同步";
    sub.adjustsFontSizeToFitWidth = YES;
    sub.minimumScaleFactor = 0.75;
    sub.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    sub.textColor = UIColor.secondaryLabelColor;
    [hero addSubview:sub];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(innerW - 38, 9, 28, 28);
    [close setImage:[UIImage systemImageNamed:@"xmark.circle.fill"] forState:UIControlStateNormal];
    close.tintColor = UIColor.tertiaryLabelColor;
    [close addTarget:self action:@selector(onCloseBtn:) forControlEvents:UIControlEventTouchUpInside];
    [hero addSubview:close];

    CGFloat pillW = (innerW - 24 - 12) / 3.0;
    [hero addSubview:[self statPillWithIcon:@"fork.knife"
                                       text:[NSString stringWithFormat:@"饱食 %ld", (long)hVal]
                                       tint:(hVal < 35 ? UIColor.systemOrangeColor : self.accent)
                                      frame:CGRectMake(12, 68, pillW, 22)]];
    [hero addSubview:[self statPillWithIcon:@"face.smiling"
                                       text:[NSString stringWithFormat:@"心情 %ld", (long)mVal]
                                       tint:UIColor.systemGreenColor
                                      frame:CGRectMake(12 + pillW + 6, 68, pillW, 22)]];
    [hero addSubview:[self statPillWithIcon:@"bolt.fill"
                                       text:[NSString stringWithFormat:@"精力 %ld", (long)eVal]
                                       tint:UIColor.systemIndigoColor
                                      frame:CGRectMake(12 + (pillW + 6) * 2, 68, pillW, 22)]];
    y += 112;

    // ---- 2x2 quick action grid ----
    CGFloat tileGap = 10, tileW = (innerW - tileGap) * 0.5, tileH = 54;
    NSArray<NSDictionary *> *tiles = @[
        @{@"t": @"互动",   @"s": @"摸头 / 戳一戳",              @"i": @"hand.tap.fill",       @"c": self.accent,               @"a": @"pat"},
        @{@"t": @"投喂",   @"s": (hungry ? @"快饿扁了" : @"干饭 · 奶茶 · 点心"), @"i": @"fork.knife", @"c": UIColor.systemOrangeColor, @"a": @"__sub_feed"},
        @{@"t": @"玩耍",   @"s": @"22 种动作 · 模式",           @"i": @"gamecontroller.fill", @"c": UIColor.systemPurpleColor, @"a": @"__sub_play"},
        @{@"t": @"聊两句", @"s": @"听我说句话",                 @"i": @"bubble.left.fill",    @"c": UIColor.systemTealColor,   @"a": @"chat"},
    ];
    for (NSInteger i = 0; i < (NSInteger)tiles.count; i++) {
        NSDictionary *d = tiles[i];
        CPPetActionTile *tile = [[CPPetActionTile alloc] initWithTitle:d[@"t"] subtitle:d[@"s"]
                                                                symbol:d[@"i"] color:d[@"c"]
                                                                action:d[@"a"] value:nil];
        tile.frame = CGRectMake(pad + (i % 2) * (tileW + tileGap),
                                y + (i / 2) * (tileH + tileGap), tileW, tileH);
        [tile addTarget:self action:@selector(onRowTap:) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:tile];
    }
    y += tileH * 2 + tileGap + 12;

    // ---- 选择桌宠（圆头像宫格 6 列，全部可见不用横滑） ----
    NSString *curName = self.manualChar.length ? ([CPCharacterCatalog infoForId:self.manualChar].name ?: self.manualChar) : @"跟随模型";
    UILabel *chTitle = [[UILabel alloc] initWithFrame:CGRectMake(pad + 2, y, innerW - 100, 18)];
    chTitle.text = @"选择桌宠";
    chTitle.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    chTitle.textColor = UIColor.secondaryLabelColor;
    [scroll addSubview:chTitle];
    UILabel *chDetail = [[UILabel alloc] initWithFrame:CGRectMake(pad + innerW - 110, y + 1, 110, 16)];
    chDetail.text = curName;
    chDetail.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    chDetail.textColor = self.accent;
    chDetail.textAlignment = NSTextAlignmentRight;
    chDetail.adjustsFontSizeToFitWidth = YES;
    chDetail.minimumScaleFactor = 0.75;
    [scroll addSubview:chDetail];
    y += 22;

    NSMutableArray<NSString *> *all = [NSMutableArray arrayWithObject:@"auto"];
    [all addObjectsFromArray:[CPCharacterCatalog allCharacterIds]];
    NSInteger cols = 6;
    CGFloat cellGap = 6;
    CGFloat cellW = (innerW - cellGap * (cols - 1)) / cols;
    CGFloat cellH = 74;
    for (NSInteger i = 0; i < (NSInteger)all.count; i++) {
        NSString *ch = all[i];
        NSString *key = [ch isEqualToString:@"auto"] ? @"" : ch;
        BOOL sel = (self.manualChar.length == 0) ? (key.length == 0) : [key isEqualToString:self.manualChar];
        CPPetCompactChip *chip = [[CPPetCompactChip alloc] initWithCharId:key selected:sel accent:self.accent];
        chip.frame = CGRectMake(pad + (i % cols) * (cellW + cellGap), y + (i / cols) * (cellH + 2), cellW, cellH);
        [chip addTarget:self action:@selector(onChip:) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:chip];
    }
    NSInteger chipRows = ((NSInteger)all.count + cols - 1) / cols;
    y += chipRows * (cellH + 2) + 4;

    // ---- grouped cards ----
    CPPetGroupRow *r1 = [[CPPetGroupRow alloc] initWithTitle:@"养成 / 工具"
                                                      symbol:@"sparkles.rectangle.stack"
                                                       color:self.accent
                                                      detail:@"档案 · 签 · 专注"
                                                  disclosure:YES
                                                      action:@"__sub_care" value:nil showLine:YES];
    CPPetGroupRow *r2 = [[CPPetGroupRow alloc] initWithTitle:@"体型"
                                                      symbol:@"arrow.up.left.and.arrow.down.right"
                                                       color:UIColor.systemIndigoColor
                                                      detail:self.sizeText
                                                  disclosure:YES
                                                      action:@"__sub_size" value:nil showLine:YES];
    NSString *curSkin = [[NSUserDefaults standardUserDefaults] stringForKey:[NSString stringWithFormat:@"crosspet.skin.%@", self.charId ?: @""]];
    NSString *skinShow = @"原版";
    if (curSkin.length > 0) {
        for (NSDictionary *sk in [CPCharacterCatalog skinsForCharacter:self.charId]) {
            if ([sk[@"id"] isEqualToString:curSkin]) { skinShow = sk[@"name"] ?: curSkin; break; }
        }
    }
    CPPetGroupRow *r2b = [[CPPetGroupRow alloc] initWithTitle:@"换装"
                                                       symbol:@"tshirt.fill"
                                                        color:UIColor.systemPinkColor
                                                       detail:skinShow
                                                   disclosure:YES
                                                       action:@"__sub_skin" value:nil showLine:NO];
    [scroll addSubview:[self groupedCardWithFrame:CGRectMake(pad, y, innerW, 132) rows:@[r1, r2, r2b]]];
    y += 132 + 10;

    CPPetGroupRow *sSet = [[CPPetGroupRow alloc] initWithTitle:@"设置"
                                                       symbol:@"gearshape.fill"
                                                        color:UIColor.systemGrayColor
                                                       detail:@"震动 · 贴边 · 提示词 · 话痨 · 诊断"
                                                   disclosure:YES
                                                       action:@"__sub_settings" value:nil showLine:NO];
    [scroll addSubview:[self groupedCardWithFrame:CGRectMake(pad, y, innerW, 44) rows:@[sSet]]];
    y += 44;

    y += 6;
    scroll.contentSize = CGSizeMake(sheetW, y);

    CGFloat bodyH = MIN(y, MAX(180, H - safeBottom - bottomInset - 30));
    CGFloat sheetH = bodyH + 22;
    CGFloat sheetY = H - MAX(safeBottom, bottomInset) - sheetH - 10;
    if (sheetY < host.safeAreaInsets.top + 10) sheetY = host.safeAreaInsets.top + 10;
    scroll.frame = CGRectMake(0, 16, sheetW, bodyH);
    card.frame = CGRectMake((W - sheetW) * 0.5, sheetY, sheetW, sheetH);

    ov.alpha = 0;
    card.transform = CGAffineTransformMakeTranslation(0, 28);
    [UIView animateWithDuration:0.32 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.4
                        options:UIViewAnimationOptionAllowUserInteraction animations:^{
        ov.alpha = 1;
        card.transform = CGAffineTransformIdentity;
    } completion:nil];
}

#pragma mark - Sub-sheet

- (void)showSubSheetTitle:(NSString *)title rows:(NSArray *)rows {
    if (self.overlay == nil) return;
    [self closeSubmenu];
    CGRect b = self.overlay.bounds;
    CGFloat w = MIN(b.size.width - 32, 360);
    CGFloat rowH = 44, headerH = 46;
    CGFloat bottomPad = MAX(self.overlay.safeAreaInsets.bottom, self.bottomInset) + 12;
    CGFloat listH = 0;
    for (id o in rows) listH += [o isKindOfClass:[NSString class]] ? 28.0 : rowH;
    CGFloat maxListH = MAX(160, b.size.height - bottomPad - headerH - 30);
    CGFloat bodyH = MIN(listH, maxListH);
    CGFloat h = headerH + bodyH + 8;
    CGFloat y0 = b.size.height - bottomPad - h;
    if (y0 < self.overlay.safeAreaInsets.top + 20) y0 = self.overlay.safeAreaInsets.top + 20;

    UIView *dim = [[UIView alloc] initWithFrame:b];
    dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.28];
    dim.tag = 77002;
    [self.overlay addSubview:dim];

    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial]];
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 0.75;
    card.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
    card.clipsToBounds = YES;
    card.frame = CGRectMake((b.size.width - w) * 0.5, y0, w, h);
    [self.overlay addSubview:card];
    self.submenu = card;
    UIView *c = card.contentView;

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.frame = CGRectMake(8, 6, 84, 34);
    [back setTitle:@"‹ 返回" forState:UIControlStateNormal];
    back.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    [back addTarget:self action:@selector(onSubmenuBack:) forControlEvents:UIControlEventTouchUpInside];
    [c addSubview:back];

    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(0, 10, w, 24)];
    t.text = title;
    t.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    t.textColor = UIColor.labelColor;
    t.textAlignment = NSTextAlignmentCenter;
    [c addSubview:t];

    UIScrollView *list = [[UIScrollView alloc] initWithFrame:CGRectMake(0, headerH, w, bodyH)];
    list.showsVerticalScrollIndicator = (listH > bodyH);
    list.contentSize = CGSizeMake(w, listH);
    if (@available(iOS 11.0, *)) list.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [c addSubview:list];

    CGFloat yCur = 0;
    for (id obj in rows) {
        if ([obj isKindOfClass:[NSString class]]) {
            UILabel *h = [[UILabel alloc] initWithFrame:CGRectMake(16, yCur + 8, w - 32, 16)];
            h.text = (NSString *)obj;
            h.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
            h.textColor = UIColor.secondaryLabelColor;
            [list addSubview:h];
            yCur += 28.0;
            continue;
        }
        CPPetGroupRow *r = (CPPetGroupRow *)obj;
        r.frame = CGRectMake(0, yCur, w, rowH);
        [r addTarget:self action:@selector(onRowTap:) forControlEvents:UIControlEventTouchUpInside];
        [list addSubview:r];
        yCur += rowH;
    }

    card.alpha = 0;
    card.transform = CGAffineTransformMakeTranslation(0, 16);
    [UIView animateWithDuration:0.2 animations:^{
        card.alpha = 1;
        card.transform = CGAffineTransformIdentity;
    }];
    (void)y0;
}

- (void)closeSubmenu {
    UIView *sm = self.submenu;
    self.submenu = nil;
    if (sm != nil) {
        UIView *cont = sm.superview;
        [sm removeFromSuperview];
        UIView *dim = [cont viewWithTag:77002];
        [dim removeFromSuperview];
    }
}

- (void)onSubmenuBack:(id)sender {
    [self closeSubmenu];
}

#pragma mark - Size editor (custom percent)

- (void)showSizeEditor {
    UIView *host = self.overlay;
    if (host == nil || self.sizeEditor != nil) return;

    CGRect b = host.bounds;
    CGFloat W = MIN(b.size.width - 40, 320);

    UIView *dim = [[UIView alloc] initWithFrame:host.bounds];
    dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.28];
    dim.tag = 77001;
    [host addSubview:dim];

    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial]];
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;
    CGFloat cardH = 260;
    CGFloat cardY = MAX(host.safeAreaInsets.top + 24, 70);
    card.frame = CGRectMake((b.size.width - W) * 0.5, cardY, W, cardH);
    UIView *c = card.contentView;

    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(0, 14, W, 22)];
    t.text = @"自定义体型";
    t.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    t.textColor = UIColor.labelColor;
    t.textAlignment = NSTextAlignmentCenter;
    [c addSubview:t];

    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(0, 36, W, 16)];
    hint.text = @"拖动滑块或输入 30 – 300 之间的百分比";
    hint.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    hint.textColor = UIColor.secondaryLabelColor;
    hint.textAlignment = NSTextAlignmentCenter;
    [c addSubview:hint];

    UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(28, 96, W - 56, 44)];
    field.backgroundColor = UIColor.tertiarySystemFillColor;
    field.layer.cornerRadius = 12;
    field.layer.cornerCurve = kCACornerCurveContinuous;
    field.font = [UIFont systemFontOfSize:28 weight:UIFontWeightSemibold];
    field.textColor = UIColor.labelColor;
    field.textAlignment = NSTextAlignmentCenter;
    field.keyboardType = UIKeyboardTypeNumberPad;
    field.text = [self.sizeText stringByReplacingOccurrencesOfString:@"%" withString:@""] ?: @"100";
    field.placeholder = @"100";
    field.returnKeyType = UIReturnKeyDone;
    field.accessibilityLabel = @"体型百分比";
    [field addTarget:self action:@selector(onSizeFieldChanged:) forControlEvents:UIControlEventEditingChanged];
    [c addSubview:field];
    self.sizeField = field;

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(28, 60, W - 56, 28)];
    sl.minimumValue = 30;
    sl.maximumValue = 300;
    sl.value = MAX(30, MIN(300, field.text.floatValue > 0 ? field.text.floatValue : 100));
    sl.minimumTrackTintColor = self.accent;
    sl.continuous = YES;
    [sl addTarget:self action:@selector(onSizeSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [c addSubview:sl];
    self.sizeSlider = sl;

    NSArray<NSNumber *> *presets = @[@50, @75, @100, @130, @160, @200];
    CGFloat bw = 44, gap = 4;
    CGFloat totalW = presets.count * bw + (presets.count - 1) * gap;
    CGFloat bx = (W - totalW) / 2;
    for (NSNumber *n in presets) {
        UIButton *pb = [UIButton buttonWithType:UIButtonTypeSystem];
        pb.frame = CGRectMake(bx, 146, bw, 30);
        [pb setTitle:[NSString stringWithFormat:@"%@%%", n] forState:UIControlStateNormal];
        pb.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        pb.backgroundColor = UIColor.tertiarySystemFillColor;
        pb.layer.cornerRadius = 15;
        pb.tag = n.integerValue;
        [pb addTarget:self action:@selector(onSizePreset:) forControlEvents:UIControlEventTouchUpInside];
        [c addSubview:pb];
        bx += bw + gap;
    }

    UIView *sep = [[UIView alloc] initWithFrame:CGRectMake(0, 186, W, 0.5)];
    sep.backgroundColor = UIColor.separatorColor;
    [c addSubview:sep];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.frame = CGRectMake(0, 188, W / 2, 50);
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
    [cancel addTarget:self action:@selector(onSizeCancel:) forControlEvents:UIControlEventTouchUpInside];
    [c addSubview:cancel];

    UIView *vsep = [[UIView alloc] initWithFrame:CGRectMake(W / 2 - 0.25, 198, 0.5, 30)];
    vsep.backgroundColor = UIColor.separatorColor;
    [c addSubview:vsep];

    UIButton *apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(W / 2, 188, W / 2, 50);
    [apply setTitle:@"应用" forState:UIControlStateNormal];
    apply.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [apply addTarget:self action:@selector(onSizeApply:) forControlEvents:UIControlEventTouchUpInside];
    [c addSubview:apply];

    card.alpha = 0;
    card.transform = CGAffineTransformMakeScale(0.96, 0.96);
    [host addSubview:card];
    self.sizeEditor = card;
    [UIView animateWithDuration:0.2 animations:^{
        card.alpha = 1;
        card.transform = CGAffineTransformIdentity;
    }];
    UIWindow *w = host.window;
    if (w != nil) {
        UIWindow *prev = nil;
        if (@available(iOS 15.0, *)) prev = w.windowScene.keyWindow;
        if (prev != w) self.prevKeyWindow = prev;
        [w makeKeyWindow];
    }
    [field becomeFirstResponder];
}

- (void)onSizeFieldChanged:(UITextField *)f {
    NSString *digits = [[f.text componentsSeparatedByCharactersInSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]] componentsJoinedByString:@""];
    if (![digits isEqualToString:f.text] && digits.length <= 3) f.text = digits;
    NSInteger v = f.text.integerValue;
    if (v >= 30 && v <= 300 && self.sizeSlider != nil) self.sizeSlider.value = (float)v;
}
- (void)onSizeSliderChanged:(UISlider *)s {
    NSInteger v = (NSInteger)llround(s.value);
    self.sizeField.text = [NSString stringWithFormat:@"%ld", (long)v];
}
- (void)onSizePreset:(UIButton *)b {
    self.sizeField.text = [NSString stringWithFormat:@"%ld", (long)b.tag];
    if (self.sizeSlider != nil) self.sizeSlider.value = (float)b.tag;
}
- (void)closeSizeEditor {
    UIView *ed = self.sizeEditor;
    if (ed == nil) return;
    [self.sizeField resignFirstResponder];
    self.sizeEditor = nil;
    self.sizeField = nil;
    self.sizeSlider = nil;
    [ed removeFromSuperview];
    UIView *dim = [self.overlay viewWithTag:77001];
    [dim removeFromSuperview];
    if (self.prevKeyWindow != nil) {
        [self.prevKeyWindow makeKeyWindow];
        self.prevKeyWindow = nil;
    }
}
- (void)onSizeCancel:(id)sender { [self closeSizeEditor]; }
- (void)onSizeApply:(id)sender {
    NSInteger pct = self.sizeField.text.integerValue;
    if (pct < 30) pct = 30;
    if (pct > 300) pct = 300;
    [self closeSizeEditor];
    [self fire:@"size" value:@(pct)];
}

#pragma mark - Actions

- (void)fire:(NSString *)action value:(id)value {
    CPPetMenuCallback cb = self.callback;
    [self dismissAnimated:YES];
    if (cb != nil) cb(action, value);
}

- (void)onBackdrop:(id)sender { [self dismissAnimated:YES]; }
- (void)onCloseBtn:(id)sender { [self dismissAnimated:YES]; }

- (void)onChip:(CPPetCompactChip *)chip {
    CPMenuHaptic(UIImpactFeedbackStyleLight);
    [self fire:@"char" value:chip.charId ?: @""];
}

- (void)onRowTap:(UIControl *)sender {
    CPMenuHaptic(UIImpactFeedbackStyleLight);
    NSString *act = [sender valueForKey:@"action"];
    id val = [sender valueForKey:@"value"];
    if (act.length == 0) return;   // 成就列表等纯展示行

    if ([act isEqualToString:@"__sub_feed"]) {
        [self showSubSheetTitle:@"喂点吃的" rows:@[
            [[CPPetGroupRow alloc] initWithTitle:@"干饭" symbol:@"fork.knife" color:UIColor.systemOrangeColor detail:nil disclosure:NO action:@"activity" value:@"eat" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"喝奶茶" symbol:@"cup.and.saucer.fill" color:UIColor.systemBrownColor detail:nil disclosure:NO action:@"activity" value:@"drink" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"吃点心" symbol:@"takeoutbag.and.cup.and.straw" color:UIColor.systemPinkColor detail:nil disclosure:NO action:@"activity" value:@"snack" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"喝水" symbol:@"drop.fill" color:UIColor.systemCyanColor detail:nil disclosure:NO action:@"activity" value:@"water" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"随便来点" symbol:@"sparkles" color:self.accent detail:nil disclosure:NO action:@"activity" value:@"random_food" showLine:NO],
        ]];
        return;
    }
    if ([act isEqualToString:@"__sub_play"]) {
        [self showSubSheetTitle:@"一起玩" rows:@[
            [[CPPetGroupRow alloc] initWithTitle:@"放烟花 🎆" symbol:@"sparkles" color:UIColor.systemYellowColor detail:@"试试" disclosure:NO action:@"fireworks" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"一直跳舞模式" symbol:@"music.note" color:UIColor.systemPinkColor detail:@"开关" disclosure:NO action:@"mode_dance" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"自由漫步模式" symbol:@"figure.walk" color:self.accent detail:@"开关" disclosure:NO action:@"mode_follow" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"晚安休眠模式" symbol:@"moon.stars.fill" color:UIColor.systemIndigoColor detail:@"开关" disclosure:NO action:@"mode_sleep" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"跳绳" symbol:@"bolt.horizontal.fill" color:UIColor.systemPurpleColor detail:nil disclosure:NO action:@"activity" value:@"rope" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"舞狮" symbol:@"pawprint.fill" color:UIColor.systemOrangeColor detail:nil disclosure:NO action:@"activity" value:@"lion" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"跳舞" symbol:@"music.note" color:UIColor.systemPinkColor detail:nil disclosure:NO action:@"activity" value:@"dance" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"唱歌" symbol:@"music.mic" color:UIColor.systemTealColor detail:nil disclosure:NO action:@"activity" value:@"sing" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"打滚" symbol:@"arrow.triangle.2.circlepath" color:UIColor.systemGreenColor detail:nil disclosure:NO action:@"activity" value:@"roll" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"伸懒腰" symbol:@"arrow.up.and.down" color:UIColor.systemGreenColor detail:nil disclosure:NO action:@"activity" value:@"stretch" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"打哈欠" symbol:@"moon.zzz.fill" color:UIColor.systemIndigoColor detail:nil disclosure:NO action:@"activity" value:@"yawn" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"散步" symbol:@"figure.walk" color:self.accent detail:nil disclosure:NO action:@"activity" value:@"stroll" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"看书" symbol:@"book.fill" color:UIColor.systemBrownColor detail:nil disclosure:NO action:@"activity" value:@"read" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"写东西" symbol:@"square.and.pencil" color:UIColor.systemBrownColor detail:nil disclosure:NO action:@"activity" value:@"write" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"找资料" symbol:@"magnifyingglass" color:self.accent detail:nil disclosure:NO action:@"activity" value:@"search" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"发呆" symbol:@"cloud.fill" color:UIColor.systemGrayColor detail:nil disclosure:NO action:@"activity" value:@"daydream" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"蹦蹦跳" symbol:@"arrow.up.to.line" color:UIColor.systemOrangeColor detail:nil disclosure:NO action:@"activity" value:@"jump" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"转圈圈" symbol:@"arrow.triangle.2.circlepath" color:UIColor.systemPurpleColor detail:nil disclosure:NO action:@"activity" value:@"spin" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"挥挥手" symbol:@"hand.wave.fill" color:self.accent detail:nil disclosure:NO action:@"activity" value:@"wave" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"骄傲" symbol:@"checkmark.seal.fill" color:UIColor.systemOrangeColor detail:nil disclosure:NO action:@"activity" value:@"proud" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"气鼓鼓" symbol:@"flame.fill" color:UIColor.systemRedColor detail:nil disclosure:NO action:@"activity" value:@"puffed" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"委屈" symbol:@"arrow.uturn.backward" color:UIColor.systemGrayColor detail:nil disclosure:NO action:@"activity" value:@"sulk" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"头晕" symbol:@"aqi.medium" color:UIColor.systemPurpleColor detail:nil disclosure:NO action:@"activity" value:@"dizzy" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"思考" symbol:@"lightbulb.fill" color:UIColor.systemYellowColor detail:nil disclosure:NO action:@"activity" value:@"think" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"躺平" symbol:@"bed.double.fill" color:UIColor.systemIndigoColor detail:nil disclosure:NO action:@"activity" value:@"lie" showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"随便玩" symbol:@"sparkles" color:self.accent detail:nil disclosure:NO action:@"activity" value:@"random_play" showLine:NO],
        ]];
        return;
    }
    if ([act isEqualToString:@"__sub_care"]) {
        BOOL moodDone = [[CPPetExtras shared] hasCheckedInMoodToday];
        [self showSubSheetTitle:@"养成 / 工具" rows:@[
            @"数据",
            [[CPPetGroupRow alloc] initWithTitle:@"成长档案" symbol:@"chart.bar.fill" color:UIColor.systemIndigoColor detail:nil disclosure:NO action:@"care_profile" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"成就墙" symbol:@"trophy.fill" color:UIColor.systemYellowColor detail:nil disclosure:YES action:@"__sub_ach" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"昨日小记" symbol:@"book.closed.fill" color:UIColor.systemBrownColor detail:@"记忆日记" disclosure:NO action:@"diary" value:nil showLine:NO],
            @"每日",
            [[CPPetGroupRow alloc] initWithTitle:@"情绪打卡" symbol:@"face.smiling" color:UIColor.systemGreenColor detail:(moodDone ? @"今日已打" : @"未打卡") disclosure:YES action:@"__sub_mood" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"心情趋势（7 天）" symbol:@"chart.line.uptrend.xyaxis" color:UIColor.systemPinkColor detail:nil disclosure:NO action:@"mood_trend" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"每日 3 个小委托" symbol:@"checklist" color:self.accent detail:nil disclosure:NO action:@"daily_quests" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"小游戏" symbol:@"dice.fill" color:UIColor.systemOrangeColor detail:@"猜拳 · 骰子 · 硬币" disclosure:YES action:@"__sub_game" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"每日幸运签" symbol:@"calendar.badge.clock" color:UIColor.systemYellowColor detail:nil disclosure:NO action:@"fortune" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"再抽一签" symbol:@"arrow.triangle.2.circlepath" color:UIColor.systemYellowColor detail:nil disclosure:NO action:@"fortune_redraw" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"魔法 8 球" symbol:@"questionmark.circle.fill" color:UIColor.systemPurpleColor detail:nil disclosure:NO action:@"magic8" value:nil showLine:NO],
            @"工具",
            [[CPPetGroupRow alloc] initWithTitle:@"25 分钟专注" symbol:@"timer" color:UIColor.systemRedColor detail:nil disclosure:NO action:@"pomodoro" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"设置昵称" symbol:@"person.crop.circle" color:self.accent detail:nil disclosure:NO action:@"nickname" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"透明穿透（点我切）" symbol:@"hand.raised.fingers.spread" color:self.accent detail:nil disclosure:NO action:@"passthrough" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"AI 说一句" symbol:@"sparkles.rectangle.stack" color:self.accent detail:nil disclosure:NO action:@"ai_say" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"我是谁" symbol:@"person.wave.2.fill" color:self.accent detail:nil disclosure:NO action:@"whoami" value:nil showLine:NO],
        ]];
        return;
    }
    if ([act isEqualToString:@"__sub_settings"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id hv = [ud objectForKey:@"crosspet.haptics"]; BOOL hapticsOn = (hv == nil) ? YES : [hv boolValue];
        id dv = [ud objectForKey:@"crosspet.dockAuto"]; BOOL dockAutoOn = (dv == nil) ? YES : [dv boolValue];
        id av2 = [ud objectForKey:@"crosspet.promptAutoTip"]; BOOL autoTipOn = (av2 == nil) ? YES : [av2 boolValue];
        id cv = [ud objectForKey:@"crosspet.chatterLevel"]; NSInteger chLv = (cv != nil) ? [cv integerValue] : 1;
        NSArray *chNames = @[@"安静", @"适中", @"话痨"];
        [self showSubSheetTitle:@"设置" rows:@[
            [[CPPetGroupRow alloc] initWithTitle:@"震动反馈" symbol:(hapticsOn ? @"waveform" : @"speaker.slash") color:UIColor.systemGrayColor detail:(hapticsOn ? @"开" : @"关") disclosure:NO action:@"haptics" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"自动贴边" symbol:@"pin.fill" color:UIColor.systemGrayColor detail:(dockAutoOn ? @"开" : @"关") disclosure:NO action:@"dockauto" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"实时提示词建议" symbol:@"wand.and.stars" color:self.accent detail:(autoTipOn ? @"开" : @"关") disclosure:NO action:@"prompt_autotip" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"话痨程度" symbol:@"bubble.left.and.bubble.right" color:UIColor.systemTealColor detail:chNames[MAX(0, MIN(2, chLv))] disclosure:NO action:@"chatter_level" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"回到默认位置" symbol:@"location.fill" color:UIColor.systemBlueColor detail:nil disclosure:NO action:@"resetpos" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"隐藏 30 分钟" symbol:@"eye.slash.fill" color:UIColor.systemRedColor detail:nil disclosure:NO action:@"hide30" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"关于 / 诊断" symbol:@"info.circle.fill" color:UIColor.systemGrayColor detail:nil disclosure:NO action:@"diag" value:nil showLine:NO],
        ]];
        return;
    }
    if ([act isEqualToString:@"__sub_ach"]) {
        NSArray<NSDictionary *> *wall = [[CPPetProgress shared] achievementWallForCharacter:self.charId];
        NSMutableArray *rows = [NSMutableArray array];
        NSInteger got = 0;
        for (NSDictionary *a in wall) {
            BOOL u = [a[@"unlocked"] boolValue];
            if (u) got++;
            [rows addObject:[[CPPetGroupRow alloc] initWithTitle:a[@"title"]
                                                           symbol:(u ? @"checkmark.seal.fill" : @"lock.fill")
                                                            color:(u ? UIColor.systemGreenColor : UIColor.tertiaryLabelColor)
                                                           detail:(u ? @"已解锁" : @"未解锁")
                                                       disclosure:NO action:@"" value:nil showLine:YES]];
        }
        [rows insertObject:[NSString stringWithFormat:@"已解锁 %ld / %lu", (long)got, (unsigned long)wall.count] atIndex:0];
        [self showSubSheetTitle:@"成就墙" rows:rows];
        return;
    }
    if ([act isEqualToString:@"__sub_mood"]) {
        [self showSubSheetTitle:@"今天心情怎么样？" rows:@[
            [[CPPetGroupRow alloc] initWithTitle:@"😄 开心" symbol:@"sun.max.fill" color:UIColor.systemOrangeColor detail:nil disclosure:NO action:@"mood_checkin" value:@0 showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"🙂 平静" symbol:@"leaf.fill" color:UIColor.systemGreenColor detail:nil disclosure:NO action:@"mood_checkin" value:@1 showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"😮‍💨 有点累" symbol:@"zzz" color:UIColor.systemIndigoColor detail:nil disclosure:NO action:@"mood_checkin" value:@2 showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"😖 烦躁" symbol:@"bolt.fill" color:UIColor.systemRedColor detail:nil disclosure:NO action:@"mood_checkin" value:@3 showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"😔 低落" symbol:@"cloud.rain.fill" color:UIColor.systemBlueColor detail:nil disclosure:NO action:@"mood_checkin" value:@4 showLine:NO],
        ]];
        return;
    }
    if ([act isEqualToString:@"__sub_game"]) {
        [self showSubSheetTitle:@"陪我玩一局" rows:@[
            [[CPPetGroupRow alloc] initWithTitle:@"猜拳：我出石头 ✊" symbol:@"hand.raised.fill" color:self.accent detail:nil disclosure:NO action:@"game_rps" value:@0 showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"猜拳：我出剪刀 ✌️" symbol:@"scissors" color:UIColor.systemOrangeColor detail:nil disclosure:NO action:@"game_rps" value:@1 showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"猜拳：我出布 ✋" symbol:@"hand.wave.fill" color:UIColor.systemGreenColor detail:nil disclosure:NO action:@"game_rps" value:@2 showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"投骰子 🎲" symbol:@"dice.fill" color:UIColor.systemPurpleColor detail:nil disclosure:NO action:@"game_dice" value:nil showLine:YES],
            [[CPPetGroupRow alloc] initWithTitle:@"抛硬币 🪙" symbol:@"circle.inset.filled" color:UIColor.systemYellowColor detail:nil disclosure:NO action:@"game_coin" value:nil showLine:NO],
        ]];
        return;
    }
    if ([act isEqualToString:@"__sub_size"]) {
        [self showSizeEditor];
        return;
    }
    if ([act isEqualToString:@"__sub_skin"]) {
        NSString *cur = [[NSUserDefaults standardUserDefaults] stringForKey:[NSString stringWithFormat:@"crosspet.skin.%@", self.charId ?: @""]];
        NSMutableArray *rows = [NSMutableArray array];
        NSArray<NSDictionary<NSString *, NSString *> *> *skins = [CPCharacterCatalog skinsForCharacter:self.charId];
        [rows addObject:[[CPPetGroupRow alloc] initWithTitle:@"原版"
                                                       symbol:@"tshirt"
                                                        color:self.accent
                                                       detail:(cur.length == 0 ? @"当前" : nil)
                                                   disclosure:NO action:@"skin" value:@"" showLine:(skins.count > 0)]];
        for (NSUInteger i = 0; i < skins.count; i++) {
            NSDictionary *sk = skins[i];
            BOOL on = [sk[@"id"] isEqualToString:(cur ?: @"")];
            [rows addObject:[[CPPetGroupRow alloc] initWithTitle:sk[@"name"] ?: sk[@"id"]
                                                           symbol:@"tshirt.fill"
                                                            color:self.accent
                                                           detail:(on ? @"当前" : nil)
                                                       disclosure:NO action:@"skin" value:sk[@"id"] showLine:(i + 1 < skins.count)]];
        }
        [self showSubSheetTitle:@"换装" rows:rows];
        return;
    }
    if ([act isEqualToString:@"haptics"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id v = [ud objectForKey:@"crosspet.haptics"];
        BOOL on = (v == nil) ? YES : [v boolValue];
        [ud setBool:!on forKey:@"crosspet.haptics"];
        [(CPPetGroupRow *)sender setDetailText:(!on ? @"开" : @"关")];
        return;
    }
    if ([act isEqualToString:@"dockauto"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id v = [ud objectForKey:@"crosspet.dockAuto"];
        BOOL on = (v == nil) ? YES : [v boolValue];
        [ud setBool:!on forKey:@"crosspet.dockAuto"];
        [(CPPetGroupRow *)sender setDetailText:(!on ? @"开" : @"关")];
        return;
    }
    if ([act isEqualToString:@"prompt_autotip"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id v = [ud objectForKey:@"crosspet.promptAutoTip"];
        BOOL on = (v == nil) ? YES : [v boolValue];
        [ud setBool:!on forKey:@"crosspet.promptAutoTip"];
        [(CPPetGroupRow *)sender setDetailText:(!on ? @"开" : @"关")];
        return;
    }
    if ([act isEqualToString:@"chatter_level"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id v = [ud objectForKey:@"crosspet.chatterLevel"];
        NSInteger cur = (v != nil) ? [v integerValue] : 1;
        NSInteger next = (cur + 1) % 3;
        [ud setInteger:next forKey:@"crosspet.chatterLevel"];
        NSArray *names = @[@"安静", @"适中", @"话痨"];
        [(CPPetGroupRow *)sender setDetailText:names[next]];
        return;
    }
    [self fire:act value:val];
}

@end
