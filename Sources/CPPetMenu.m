// CPPetMenu.m — Minis-styled bottom sheet (regularMaterial card, accent #3686EE / #5490E4)
#import "CPPetMenu.h"

static UIColor *CPMinisAccent(void) {
    static UIColor *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        c = [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
            if (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
                return [UIColor colorWithRed:0.329 green:0.565 blue:0.894 alpha:1.0];
            return [UIColor colorWithRed:0.212 green:0.525 blue:0.933 alpha:1.0];
        }];
    });
    return c;
}

#pragma mark - Row

@interface CPPetMenuRow : UIControl
@property (nonatomic, copy) NSString *action;
@property (nonatomic, strong) id value;
@property (nonatomic, assign) CGFloat rowHeight;
@property (nonatomic, assign) BOOL disclosure;   // show the chevron (opens a sub-sheet)
- (instancetype)initWithTitle:(NSString *)title
                         icon:(NSString *)symbol
                       detail:(nullable NSString *)detail
                       action:(NSString *)action
                        value:(nullable id)value
                  destructive:(BOOL)destructive;
@end

@implementation CPPetMenuRow {
    UIImageView *_iconView;
    UILabel *_titleLabel;
    UILabel *_detailLabel;
    UIImageView *_chevronView;
    UIView *_separator;
}

- (instancetype)initWithTitle:(NSString *)title icon:(NSString *)symbol detail:(NSString *)detail
                       action:(NSString *)action value:(id)value destructive:(BOOL)destructive {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _action = [action copy];
    self.value = value;
    self.rowHeight = 46;
    UIColor *tint = destructive ? UIColor.systemRedColor : CPMinisAccent();

    _iconView = [[UIImageView alloc] init];
    _iconView.image = symbol.length ? [UIImage systemImageNamed:symbol] : nil;
    _iconView.tintColor = tint;
    _iconView.contentMode = UIViewContentModeScaleAspectFit;
    _iconView.userInteractionEnabled = NO;
    [self addSubview:_iconView];

    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
    _titleLabel.textColor = destructive ? UIColor.systemRedColor : UIColor.labelColor;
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
    _chevronView = [[UIImageView alloc] init];
    _chevronView.image = [UIImage systemImageNamed:@"chevron.right"];
    _chevronView.tintColor = UIColor.tertiaryLabelColor;
    _chevronView.contentMode = UIViewContentModeScaleAspectFit;
    _chevronView.userInteractionEnabled = NO;
    _chevronView.hidden = YES;
    [self addSubview:_chevronView];

    _separator = [[UIView alloc] init];
    _separator.backgroundColor = UIColor.separatorColor;
    _separator.userInteractionEnabled = NO;
    [self addSubview:_separator];

    self.isAccessibilityElement = YES;
    self.accessibilityLabel = title;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat h = self.bounds.size.height, w = self.bounds.size.width;
    _iconView.frame = CGRectMake(18, (h - 22) / 2, 22, 22);
    _titleLabel.frame = CGRectMake(54, 0, w - 124, h);
    _chevronView.hidden = !self.disclosure;
    _chevronView.frame = CGRectMake(w - 28, (h - 14) / 2, 12, 14);
    if (_detailLabel != nil) _detailLabel.frame = CGRectMake(w - 140, 0, 104, h);
    _separator.frame = CGRectMake(54, h - 0.5, w - 54, 0.5);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.backgroundColor = highlighted ? [UIColor colorWithWhite:0.5 alpha:0.14] : UIColor.clearColor;
}

- (void)setDetailText:(NSString *)text {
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

#pragma mark - Character chip

@interface CPPetCharChip : UIControl
@property (nonatomic, copy) NSString *charId;   // @"" = auto
@end

@implementation CPPetCharChip {
    UIImageView *_avatar;
    UILabel *_label;
}

- (instancetype)initWithCharId:(NSString *)cid selected:(BOOL)selected {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;
    _charId = [cid copy];

    _avatar = [[UIImageView alloc] init];
    _avatar.userInteractionEnabled = NO;
    _avatar.layer.cornerRadius = 21;
    _avatar.layer.masksToBounds = YES;
    _avatar.contentMode = UIViewContentModeScaleAspectFill;
    _avatar.backgroundColor = [UIColor colorWithWhite:0.5 alpha:0.12];
    if (cid.length > 0) {
        _avatar.image = CPAssetImage([cid stringByAppendingString:@"/avatar"]);
    } else {
        _avatar.image = [UIImage systemImageNamed:@"sparkles"];
        _avatar.contentMode = UIViewContentModeScaleAspectFit;
        _avatar.tintColor = CPMinisAccent();
        _avatar.backgroundColor = [CPMinisAccent() colorWithAlphaComponent:0.14];
    }
    [self addSubview:_avatar];

    _label = [[UILabel alloc] init];
    _label.text = cid.length > 0 ? ([CPCharacterCatalog infoForId:cid].name ?: cid) : @"自动";
    _label.font = [UIFont systemFontOfSize:11 weight:selected ? UIFontWeightSemibold : UIFontWeightRegular];
    _label.textColor = selected ? CPMinisAccent() : UIColor.secondaryLabelColor;
    _label.textAlignment = NSTextAlignmentCenter;
    _label.userInteractionEnabled = NO;
    [self addSubview:_label];

    if (selected) {
        self.backgroundColor = [CPMinisAccent() colorWithAlphaComponent:0.12];
        self.layer.cornerRadius = 14;
    }
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = _label.text;
    self.accessibilityTraits = selected ? (UIAccessibilityTraitButton | UIAccessibilityTraitSelected) : UIAccessibilityTraitButton;
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = self.bounds.size.width;
    _avatar.frame = CGRectMake((w - 42) / 2, 5, 42, 42);
    _label.frame = CGRectMake(0, 50, w, 14);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.55 : 1.0;
}

@end

#pragma mark - Sheet

@interface CPPetMenu ()
@property (nonatomic, weak) UIView *overlay;
@property (nonatomic, weak) UIView *sheetHost;
@property (nonatomic, weak) UIView *sizeEditor;
@property (nonatomic, weak) UITextField *sizeField;
@property (nonatomic, weak) UIWindow *prevKeyWindow;
@property (nonatomic, weak) UIView *submenu;
@property (nonatomic, assign) CGFloat bottomInset;
@property (nonatomic, assign) BOOL hungry;
@property (nonatomic, copy) NSString *sizeText;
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
    // Clear the modal flags NOW — the fade-out is cosmetic. Handlers fired right after
    // a tap used to see "menu still presented" and bail out (that's why v1.5's new
    // menu rows did nothing).
    void (^notify)(void) = self.onDismissBlock;
    self.onDismissBlock = nil;
    if (notify != nil) notify();
    if (!animated) { [ov removeFromSuperview]; return; }
    [UIView animateWithDuration:0.22 animations:^{ ov.alpha = 0; } completion:^(BOOL finished) { [ov removeFromSuperview]; }];
}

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
    self.sizeText = sizeText ?: @"100%";
    self.bottomInset = bottomInset;
    self.hungry = hungry;
    self.onDismissBlock = onDismiss;

    CGRect b = host.bounds;
    CGFloat W = b.size.width, H = b.size.height;
    CGFloat sheetW = MIN(W - 16, 420);
    UIEdgeInsets si = host.safeAreaInsets;
    CGFloat safeBottom = MAX(si.bottom, 10);

    UIView *ov = [[UIView alloc] initWithFrame:b];
    ov.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

    UIControl *backdrop = [[UIControl alloc] initWithFrame:ov.bounds];
    backdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    backdrop.backgroundColor = [UIColor colorWithWhite:0 alpha:0.36];
    [backdrop addTarget:self action:@selector(onBackdrop:) forControlEvents:UIControlEventTouchUpInside];
    [ov addSubview:backdrop];

    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;
    UIView *content = card.contentView;

    CGFloat headerH = 62;
    NSString *cid = charId ?: @"";
    CPCharacterInfo *ci = cid.length > 0 ? [CPCharacterCatalog infoForId:cid] : nil;

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectMake(14, 11, 40, 40)];
    avatar.layer.cornerRadius = 20;
    avatar.layer.masksToBounds = YES;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.backgroundColor = [CPMinisAccent() colorWithAlphaComponent:0.14];
    avatar.image = cid.length > 0 ? CPAssetImage([cid stringByAppendingString:@"/avatar"]) : nil;
    if (avatar.image == nil) {
        avatar.image = [UIImage systemImageNamed:@"sparkles"];
        avatar.contentMode = UIViewContentModeScaleAspectFit;
        avatar.tintColor = CPMinisAccent();
    }
    [content addSubview:avatar];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(64, 10, sheetW - 110, 22)];
    title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    title.textColor = UIColor.labelColor;
    title.text = [NSString stringWithFormat:@"%@ · 桌宠", ci.name ?: @"CrossPet"];
    [content addSubview:title];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(64, 32, sheetW - 110, 18)];
    sub.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    sub.textColor = UIColor.secondaryLabelColor;
    sub.text = info != nil ? [NSString stringWithFormat:@"%@ · %@", info.shortLabel, manual.length ? @"手动角色" : @"跟随当前模型"] : @"还没读到当前模型";
    [content addSubview:sub];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(sheetW - 42, 12, 34, 34);
    [close setImage:[UIImage systemImageNamed:@"xmark.circle.fill"] forState:UIControlStateNormal];
    close.tintColor = UIColor.tertiaryLabelColor;
    [close addTarget:self action:@selector(onCloseBtn:) forControlEvents:UIControlEventTouchUpInside];
    [content addSubview:close];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, headerH, sheetW, 0)];
    scroll.showsVerticalScrollIndicator = YES;
    if (@available(iOS 11.0, *)) scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [content addSubview:scroll];

    CGFloat y = 0;
    CGFloat chipH = 72, chipW = 58;

    UILabel *sec1 = [self sectionLabel:@"角色 · 点头像换装，选「自动」跟随当前模型"];
    sec1.frame = CGRectMake(16, y, sheetW - 32, 20);
    [scroll addSubview:sec1];
    y += 22;

    UIScrollView *chips = [[UIScrollView alloc] initWithFrame:CGRectMake(0, y, sheetW, chipH)];
    chips.showsHorizontalScrollIndicator = NO;
    NSMutableArray<NSString *> *all = [NSMutableArray arrayWithObject:@"auto"];
    [all addObjectsFromArray:[CPCharacterCatalog allCharacterIds]];
    CGFloat cx = 12;
    for (NSString *ch in all) {
        NSString *key = [ch isEqualToString:@"auto"] ? @"" : ch;
        BOOL sel = (manual.length == 0) ? (key.length == 0) : [key isEqualToString:manual];
        CPPetCharChip *chip = [[CPPetCharChip alloc] initWithCharId:key selected:sel];
        chip.frame = CGRectMake(cx, 2, chipW, chipH - 4);
        [chip addTarget:self action:@selector(onChip:) forControlEvents:UIControlEventTouchUpInside];
        [chips addSubview:chip];
        cx += chipW + 4;
    }
    chips.contentSize = CGSizeMake(cx + 6, chipH);
    [scroll addSubview:chips];
    y += chipH + 8;

    UILabel *sec2 = [self sectionLabel:@"动作"];
    sec2.frame = CGRectMake(16, y, sheetW - 32, 20);
    [scroll addSubview:sec2];
    y += 22;

    BOOL hapticsOn = YES;
    BOOL dockAutoOn = YES;
    {
        id v = [[NSUserDefaults standardUserDefaults] objectForKey:@"crosspet.haptics"];
        if (v != nil) hapticsOn = [v boolValue];
        id dv = [[NSUserDefaults standardUserDefaults] objectForKey:@"crosspet.dockAuto"];
        if (dv != nil) dockAutoOn = [dv boolValue];
    }

    NSArray<NSDictionary *> *actRows = @[
        @{@"icon": @"hand.tap.fill", @"title": @"摸一摸", @"action": @"pat"},
        @{@"icon": @"hand.wave.fill", @"title": @"打个招呼", @"action": @"greet"},
        @{@"icon": @"hand.point.up.left.fill", @"title": @"戳一戳", @"action": @"poke"},
        @{@"icon": @"bubble.left.fill", @"title": @"聊两句", @"action": @"chat"},
        @{@"icon": @"star.fill", @"title": @"养成 / 工具",
          @"detail": @"等级 · 幸运签 · 番茄钟", @"action": @"care_menu", @"sub": @YES},
        @{@"icon": @"fork.knife", @"title": @"喂点吃的",
          @"detail": (hungry ? @"有点饿了…" : @"干饭 · 奶茶 · 点心"), @"action": @"feed_menu", @"sub": @YES},
        @{@"icon": @"gamecontroller.fill", @"title": @"一起玩",
          @"detail": @"22 种动作", @"action": @"play_menu", @"sub": @YES},
        @{@"icon": @"arrow.up.left.and.arrow.down.right", @"title": @"体型",
          @"detail": sizeText ?: @"", @"action": @"size", @"sub": @YES},
    ];
    NSArray<NSDictionary *> *setRows = @[
        @{@"icon": @"iphone.radiowaves.left.and.right", @"title": @"震动反馈",
          @"detail": (hapticsOn ? @"开" : @"关"), @"action": @"haptics"},
        @{@"icon": @"pin.fill", @"title": @"自动贴边",
          @"detail": (dockAutoOn ? @"开" : @"关"),
          @"action": @"dockauto"},
        @{@"icon": @"location.fill", @"title": @"回到默认位置", @"action": @"resetpos"},
        @{@"icon": @"eye.slash.fill", @"title": @"隐藏 30 分钟", @"action": @"hide30"},
        @{@"icon": @"info.circle.fill", @"title": @"关于 / 诊断", @"action": @"diag"},
    ];

    __block CGFloat yCursor = y;
    void (^addRows)(NSArray<NSDictionary *> *) = ^(NSArray<NSDictionary *> *list) {
        for (NSDictionary *r in list) {
            NSString *action = r[@"action"];
            CPPetMenuRow *row = [[CPPetMenuRow alloc] initWithTitle:r[@"title"]
                                                               icon:r[@"icon"]
                                                             detail:r[@"detail"]
                                                             action:action
                                                              value:nil
                                                        destructive:[action isEqualToString:@"hide30"]];
            row.disclosure = [r[@"sub"] boolValue];
            row.frame = CGRectMake(0, yCursor, sheetW, row.rowHeight);
            [row addTarget:self action:@selector(onRow:) forControlEvents:UIControlEventTouchUpInside];
            [scroll addSubview:row];
            yCursor += row.rowHeight;
        }
    };
    addRows(actRows);

    UILabel *sec3 = [self sectionLabel:@"设置"];
    sec3.frame = CGRectMake(16, yCursor + 4, sheetW - 32, 20);
    [scroll addSubview:sec3];
    yCursor += 26;

    addRows(setRows);
    y = yCursor;
    y += 4;

    UIButton *cancelBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    cancelBtn.frame = CGRectMake(0, y, sheetW, 48);
    [cancelBtn setTitle:@"取消" forState:UIControlStateNormal];
    cancelBtn.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [cancelBtn addTarget:self action:@selector(onCancel:) forControlEvents:UIControlEventTouchUpInside];
    [scroll addSubview:cancelBtn];
    y += 52;
    scroll.contentSize = CGSizeMake(sheetW, y);

    // sit above the keyboard when it is up (never behind it), otherwise above the safe area
    CGFloat bottomPad = MAX(safeBottom, bottomInset) + 8;
    CGFloat maxBodyH = MAX(140, H - bottomPad - 52 - headerH - 10);
    CGFloat bodyH = MIN(y, maxBodyH);
    CGFloat sheetH = headerH + bodyH;
    CGFloat sheetY = H - bottomPad - sheetH;
    card.frame = CGRectMake((W - sheetW) / 2, sheetY, sheetW, sheetH);
    scroll.frame = CGRectMake(0, headerH, sheetW, bodyH);
    [ov addSubview:card];

    [host addSubview:ov];
    self.overlay = ov;

    ov.alpha = 0;
    card.transform = CGAffineTransformMakeTranslation(0, 28);
    [UIView animateWithDuration:0.32 delay:0 usingSpringWithDamping:0.88 initialSpringVelocity:0.4 options:UIViewAnimationOptionAllowUserInteraction animations:^{
        ov.alpha = 1;
        card.transform = CGAffineTransformIdentity;
    } completion:nil];
}

#pragma mark - Actions

- (void)fire:(NSString *)action value:(id)value {
    CPPetMenuCallback cb = self.callback;
    [self dismissAnimated:YES];
    if (cb != nil) cb(action, value);
}

- (void)onRow:(CPPetMenuRow *)row {
    if ([row.action isEqualToString:@"size"]) {
        [self showSizeEditor];
        return;
    }
    if ([row.action isEqualToString:@"feed_menu"]) {
        [self showSubmenu:@"feed"];
        return;
    }
    if ([row.action isEqualToString:@"play_menu"]) {
        [self showSubmenu:@"play"];
        return;
    }
    if ([row.action isEqualToString:@"care_menu"]) {
        [self showSubmenu:@"care"];
        return;
    }
    if ([row.action isEqualToString:@"haptics"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id v = [ud objectForKey:@"crosspet.haptics"];
        BOOL on = (v == nil) ? YES : [v boolValue];
        [ud setBool:!on forKey:@"crosspet.haptics"];
        [row setDetailText:(!on ? @"开" : @"关")];
        return;
    }
    if ([row.action isEqualToString:@"dockauto"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id v = [ud objectForKey:@"crosspet.dockAuto"];
        BOOL on = (v == nil) ? YES : [v boolValue];
        [ud setBool:!on forKey:@"crosspet.dockAuto"];
        [row setDetailText:(!on ? @"开" : @"关")];
        return;
    }
    [self fire:row.action value:row.value];
}

#pragma mark - Third-level submenu (feed / play)

- (void)showSubmenu:(NSString *)kind {
    UIView *host = self.overlay;
    if (host == nil || self.submenu != nil) return;

    NSArray<NSDictionary *> *options = nil;
    NSString *titleText = nil;
    if ([kind isEqualToString:@"feed"]) {
        titleText = @"喂点吃的";
        options = @[
            @{@"icon": @"fork.knife", @"title": @"干饭", @"value": @"eat"},
            @{@"icon": @"cup.and.saucer.fill", @"title": @"喝奶茶", @"value": @"drink"},
            @{@"icon": @"takeoutbag.and.cup.and.straw", @"title": @"吃点心", @"value": @"snack"},
            @{@"icon": @"drop.fill", @"title": @"喝水", @"value": @"water"},
            @{@"icon": @"sparkles", @"title": @"随便来点", @"value": @"random_food"},
        ];
    } else if ([kind isEqualToString:@"care"]) {
        titleText = @"养成 / 工具";
        options = @[
            @{@"icon": @"chart.bar.fill", @"title": @"成长档案", @"action": @"care_profile"},
            @{@"icon": @"calendar.badge.clock", @"title": @"每日幸运签", @"action": @"fortune"},
            @{@"icon": @"arrow.triangle.2.circlepath", @"title": @"再抽一签", @"action": @"fortune_redraw"},
            @{@"icon": @"questionmark.circle.fill", @"title": @"魔法 8 球", @"action": @"magic8"},
            @{@"icon": @"timer", @"title": @"25 分钟专注", @"action": @"pomodoro"},
            @{@"icon": @"person.crop.circle", @"title": @"设置昵称", @"action": @"nickname"},
            @{@"icon": @"hand.raised.fingers.spread", @"title": @"透明穿透（点我切）", @"action": @"passthrough"},
            @{@"icon": @"sparkles.rectangle.stack", @"title": @"AI 说一句", @"action": @"ai_say"},
            @{@"icon": @"person.wave.2.fill", @"title": @"我是谁", @"action": @"whoami"},
            @{@"icon": @"pawprint.fill", @"title": @"小橘面板（48 动作 · 小家）", @"action": @"mp_panel"},
        ];
    } else {
        titleText = @"一起玩";
        options = @[
            @{@"icon": @"bolt.horizontal.fill", @"title": @"跳绳", @"value": @"rope"},
            @{@"icon": @"pawprint.fill", @"title": @"舞狮", @"value": @"lion"},
            @{@"icon": @"music.note", @"title": @"跳舞", @"value": @"dance"},
            @{@"icon": @"music.mic", @"title": @"唱歌", @"value": @"sing"},
            @{@"icon": @"arrow.triangle.2.circlepath", @"title": @"打滚", @"value": @"roll"},
            @{@"icon": @"arrow.up.and.down", @"title": @"伸懒腰", @"value": @"stretch"},
            @{@"icon": @"moon.zzz.fill", @"title": @"打哈欠", @"value": @"yawn"},
            @{@"icon": @"figure.walk", @"title": @"散步", @"value": @"stroll"},
            @{@"icon": @"book.fill", @"title": @"看书", @"value": @"read"},
            @{@"icon": @"square.and.pencil", @"title": @"写东西", @"value": @"write"},
            @{@"icon": @"magnifyingglass", @"title": @"找资料", @"value": @"search"},
            @{@"icon": @"cloud.fill", @"title": @"发呆", @"value": @"daydream"},
            @{@"icon": @"arrow.up.to.line", @"title": @"蹦蹦跳", @"value": @"jump"},
            @{@"icon": @"arrow.triangle.2.circlepath", @"title": @"转圈圈", @"value": @"spin"},
            @{@"icon": @"hand.wave.fill", @"title": @"挥挥手", @"value": @"wave"},
            @{@"icon": @"checkmark.seal.fill", @"title": @"骄傲", @"value": @"proud"},
            @{@"icon": @"flame.fill", @"title": @"气鼓鼓", @"value": @"puffed"},
            @{@"icon": @"arrow.uturn.backward", @"title": @"委屈", @"value": @"sulk"},
            @{@"icon": @"aqi.medium", @"title": @"头晕", @"value": @"dizzy"},
            @{@"icon": @"lightbulb.fill", @"title": @"思考", @"value": @"think"},
            @{@"icon": @"bed.double.fill", @"title": @"躺平", @"value": @"lie"},
            @{@"icon": @"sparkles", @"title": @"随便玩", @"value": @"random_play"},
        ];
    }

    CGRect b = host.bounds;
    CGFloat W = MIN(b.size.width - 40, 320);
    CGFloat rowH = 46;
    CGFloat headerH = 46;
    CGFloat bottomPad = MAX(host.safeAreaInsets.bottom, self.bottomInset) + 12;
    CGFloat listH = options.count * rowH;
    CGFloat maxListH = MAX(160, b.size.height - bottomPad - headerH - 28);
    CGFloat bodyH = MIN(listH, maxListH);
    CGFloat H = headerH + bodyH + 8;
    CGFloat y0 = b.size.height - bottomPad - H;

    UIView *dim = [[UIView alloc] initWithFrame:host.bounds];
    dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.28];
    dim.tag = 77002;
    [host addSubview:dim];

    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial]];
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;
    card.frame = CGRectMake((b.size.width - W) / 2, y0, W, H);
    UIView *c = card.contentView;

    UIButton *back = [UIButton buttonWithType:UIButtonTypeSystem];
    back.frame = CGRectMake(8, 6, 84, 34);
    [back setTitle:@"‹ 返回" forState:UIControlStateNormal];
    back.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    [back addTarget:self action:@selector(onSubmenuBack:) forControlEvents:UIControlEventTouchUpInside];
    [c addSubview:back];

    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(0, 10, W, 24)];
    t.text = titleText;
    t.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    t.textColor = UIColor.labelColor;
    t.textAlignment = NSTextAlignmentCenter;
    [c addSubview:t];

    UIScrollView *list = [[UIScrollView alloc] initWithFrame:CGRectMake(0, headerH, W, bodyH)];
    list.showsVerticalScrollIndicator = (listH > bodyH);
    list.contentSize = CGSizeMake(W, listH);
    if (@available(iOS 11.0, *)) list.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    [c addSubview:list];

    for (NSUInteger i = 0; i < options.count; i++) {
        NSDictionary *o = options[i];
        CPPetMenuRow *row = [[CPPetMenuRow alloc] initWithTitle:o[@"title"]
                                                           icon:o[@"icon"]
                                                         detail:nil
                                                         action:(o[@"action"] ?: @"activity")
                                                          value:o[@"value"]
                                                    destructive:NO];
        row.frame = CGRectMake(0, i * rowH, W, rowH);
        [row addTarget:self action:@selector(onRow:) forControlEvents:UIControlEventTouchUpInside];
        [list addSubview:row];
    }

    card.alpha = 0;
    card.transform = CGAffineTransformMakeTranslation(0, 16);
    [host addSubview:card];
    self.submenu = card;
    [UIView animateWithDuration:0.2 animations:^{
        card.alpha = 1;
        card.transform = CGAffineTransformIdentity;
    }];
}

- (void)closeSubmenu {
    UIView *sm = self.submenu;
    self.submenu = nil;
    [sm removeFromSuperview];
    [[self.overlay viewWithTag:77002] removeFromSuperview];
}

- (void)onSubmenuBack:(id)sender {
    [self closeSubmenu];
}

#pragma mark - Size editor (custom percent)

- (UILabel *)sectionLabel:(NSString *)text {
    UILabel *l = [[UILabel alloc] initWithFrame:CGRectZero];
    l.text = text;
    l.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    l.textColor = UIColor.secondaryLabelColor;
    return l;
}

- (void)showSizeEditor {
    UIView *host = self.overlay;
    if (host == nil || self.sizeEditor != nil) return;
    self.sheetHost = host;

    CGRect b = host.bounds;
    CGFloat W = MIN(b.size.width - 40, 320);

    // second dim layer so the sheet underneath dims further
    UIView *dim = [[UIView alloc] initWithFrame:host.bounds];
    dim.backgroundColor = [UIColor colorWithWhite:0 alpha:0.28];
    dim.tag = 77001;
    [host addSubview:dim];

    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial]];
    card.layer.cornerRadius = 22;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.clipsToBounds = YES;
    CGFloat cardH = 236;
    CGFloat cardY = MAX(host.safeAreaInsets.top + 24, 70);   // top half: keeps clear of the keyboard
    card.frame = CGRectMake((b.size.width - W) / 2, cardY, W, cardH);
    UIView *c = card.contentView;

    UILabel *t = [[UILabel alloc] initWithFrame:CGRectMake(0, 14, W, 22)];
    t.text = @"自定义体型";
    t.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    t.textColor = UIColor.labelColor;
    t.textAlignment = NSTextAlignmentCenter;
    [c addSubview:t];

    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(0, 36, W, 16)];
    hint.text = @"输入 30 – 300 之间的百分比";
    hint.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    hint.textColor = UIColor.secondaryLabelColor;
    hint.textAlignment = NSTextAlignmentCenter;
    [c addSubview:hint];

    UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(28, 62, W - 56, 46)];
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

    // quick presets
    NSArray<NSNumber *> *presets = @[@50, @75, @100, @130, @160, @200];
    CGFloat bw = 44, gap = 4;
    CGFloat totalW = presets.count * bw + (presets.count - 1) * gap;
    CGFloat bx = (W - totalW) / 2;
    for (NSNumber *n in presets) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(bx, 116, bw, 30);
        [b setTitle:[NSString stringWithFormat:@"%@%%", n] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        b.backgroundColor = UIColor.tertiarySystemFillColor;
        b.layer.cornerRadius = 15;
        b.tag = n.integerValue;
        [b addTarget:self action:@selector(onSizePreset:) forControlEvents:UIControlEventTouchUpInside];
        [c addSubview:b];
        bx += bw + gap;
    }

    UIView *sep = [[UIView alloc] initWithFrame:CGRectMake(0, 160, W, 0.5)];
    sep.backgroundColor = UIColor.separatorColor;
    [c addSubview:sep];

    UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
    cancel.frame = CGRectMake(0, 162, W / 2, 50);
    [cancel setTitle:@"取消" forState:UIControlStateNormal];
    cancel.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
    [cancel addTarget:self action:@selector(onSizeCancel:) forControlEvents:UIControlEventTouchUpInside];
    [c addSubview:cancel];

    UIView *vsep = [[UIView alloc] initWithFrame:CGRectMake(W / 2 - 0.25, 172, 0.5, 30)];
    vsep.backgroundColor = UIColor.separatorColor;
    [c addSubview:vsep];

    UIButton *apply = [UIButton buttonWithType:UIButtonTypeSystem];
    apply.frame = CGRectMake(W / 2, 162, W / 2, 50);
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
    // Typing needs our overlay window to be the key window while the editor is open;
    // the previous key window is restored in -closeSizeEditor.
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
}

- (void)onSizePreset:(UIButton *)b {
    self.sizeField.text = [NSString stringWithFormat:@"%ld", (long)b.tag];
}

- (void)closeSizeEditor {
    UIView *ed = self.sizeEditor;
    if (ed == nil) return;
    [self.sizeField resignFirstResponder];
    self.sizeEditor = nil;
    self.sizeField = nil;
    [ed removeFromSuperview];
    UIView *dim = [self.overlay viewWithTag:77001];
    [dim removeFromSuperview];
    if (self.prevKeyWindow != nil) {
        [self.prevKeyWindow makeKeyWindow];
        self.prevKeyWindow = nil;
    }
}

- (void)onSizeCancel:(id)sender {
    [self closeSizeEditor];
}

- (void)onSizeApply:(id)sender {
    NSInteger pct = self.sizeField.text.integerValue;
    if (pct < 30) pct = 30;
    if (pct > 300) pct = 300;
    [self closeSizeEditor];
    [self fire:@"size" value:@(pct)];
}

- (void)onChip:(CPPetCharChip *)chip {
    [self fire:@"char" value:chip.charId ?: @""];
}

- (void)onBackdrop:(id)sender { [self dismissAnimated:YES]; }
- (void)onCloseBtn:(id)sender { [self dismissAnimated:YES]; }
- (void)onCancel:(id)sender { [self dismissAnimated:YES]; }

@end
