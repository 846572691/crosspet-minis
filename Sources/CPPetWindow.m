// CPPetWindow.m — CrossPet Minis: floating desk pet UI (v1.1)
// States: idle (random fidgets) / listening (user typing → peek poses) /
// working (AI running → work poses) / sleeping; quadruple-tap cycles the size.
#import "CPPet.h"
#import "CPRules.h"
#import "CPPetMenu.h"
#import "CPPetBubble.h"
#import "CPPetProgress.h"
#import "CPPetAI.h"
#import "CPPetPersona.h"
#import "CPPetExtras.h"
#import <CoreMotion/CoreMotion.h>

static NSString * const kPosXKey = @"crosspet.pos.x";
static NSString * const kPosYKey = @"crosspet.pos.y";
static NSString * const kScaleKey = @"crosspet.scale";
static NSString * const kHiddenUntilKey = @"crosspet.hiddenUntil";
static NSString * const kManualCharKey = @"crosspet.manualChar";
static NSString * const kInsanePoseKey = @"crosspet.lastPose";
static NSString * const kLastFedKey = @"crosspet.lastFed";
static NSString * const kHapticsKey = @"crosspet.haptics";
static NSString * const kPetVersion = @"1.30.0";
static NSString * const kDockEdgeKey = @"crosspet.dockEdge";     // left / right / top / bottom
static NSString * const kDockAutoKey = @"crosspet.dockAuto";     // 自动贴附默认开
static const CGFloat kDockThreshold = 46.0;                      // 拖松手离边缘多少点以内就吸附
static const CGFloat kPeekKeepFrac = 0.42;                       // 探头时露在屏幕里的比例
static NSString * const kVersionSeenKey = @"crosspet.versionSeen";

// Above UIWindowLevelAlert (2000) *and* above the keyboard window (UITextEffectsWindow,
// ~1e7) so the pet + its menu stay visible while the keyboard is up. Touches still
// pass through because -hitTest: returns nil anywhere outside the pet / open menu.
static const CGFloat CPPetWindowLevel = 10000100.0;

typedef NS_ENUM(NSInteger, CPPetState) {
    CPPetStateIdle = 0,
    CPPetStateListening,
    CPPetStateWorking,
    CPPetStateSleeping,
};

// A window that lets touches through everywhere except the pet itself — and
// everywhere while the menu sheet is up (otherwise the sheet could never be tapped).
@interface CPPetWindow : UIWindow
@property (nonatomic, weak) UIView *petHitView;
@property (nonatomic, assign) BOOL modalActive;
@end

@implementation CPPetWindow

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || !self.userInteractionEnabled) return nil;
    if (self.modalActive) return [super hitTest:point withEvent:event];
    UIView *pet = self.petHitView;
    if (pet == nil || pet.hidden) return nil;
    CGPoint p = [pet convertPoint:point fromView:self];
    BOOL inside = [pet pointInside:p withEvent:event];
    if (!inside) {
        // v1.18: 宽姿态（imageView 比 petView 宽）也要能点到
        for (UIView *sv in pet.subviews) {
            if (!sv.hidden && CGRectContainsPoint(sv.frame, p)) { inside = YES; break; }
        }
    }
    if (!inside) return nil;
    return [pet hitTest:p withEvent:event] ?: pet;
}

- (BOOL)accessibilityViewIsModal { return NO; }

@end

@interface CPPetController () {
    CPPetWindow *_window;
    UIView *_petView;
    UIImageView *_imageView;
    CPPetBubbleView *_bubble;
    NSString *_currentPose;
    NSString *_tempPose;
    NSTimeInterval _tempPoseUntil;
    CPPetState _state;
    CPPetState _stateSince;
    NSTimeInterval _stateSinceTime;
    NSTimeInterval _lastInteraction;
    NSTimeInterval _busyUntil;
    NSTimeInterval _nextBlink;
    NSTimeInterval _nextFidget;
    NSTimeInterval _nextIdleBubble;
    NSTimeInterval _nextPoseRotate;
    NSInteger _workPoseIndex;
    NSInteger _peekPoseIndex;
    BOOL _keyboardVisible;
    NSInteger _tapCount;
    NSString *_manualChar;
    BOOL _menuPresented;
    NSTimer *_tickTimer;
    NSTimer *_bubbleTimer;
    NSTimer *_animTimer;
    NSTimer *_tapTimer;
    CGSize _spriteSize;
    NSInteger _startRetries;
    BOOL _bootstrapDone;
    CGFloat _keyboardHeight;
    CGPoint _dragAnchor;
    CGPoint _dragOrigin;
    CMMotionManager *_motion;
    NSTimeInterval _lastShakeTime;
    NSInteger _shakeHits;
    NSInteger _shakeRage;
    NSTimeInterval _patWindow;
    NSInteger _patCount;
    NSTimeInterval _sulkUntil;
    NSString *_greetSlot;
    NSInteger _sleepStage;
    NSTimeInterval _nextZzz;
    NSTimeInterval _typingUntil;
    NSTimeInterval _nextDaydream;
    NSTimeInterval _nextAutoActivity;
    NSTimeInterval _nextHungryBubble;
    NSString *_activityName;
    UILabel *_levelBadge;
    NSTimer *_badgeTimer;
    BOOL _badgeShownOnce;
    NSInteger _breathGen;
    BOOL _breathPaused;
    NSString *_dockEdge;
    BOOL _dockPeeked;
    NSTimer *_dockTimer;
    NSInteger _tapRegion;
    CGFloat _patLastAngle;
    CGFloat _patCircleAccum;
    NSTimeInterval _nextRoam;
    BOOL _roaming;
    NSString *_pendingRewardPet;
    NSInteger _pendingXP;
    NSMutableArray *_pendingLevels;
    UIView *_catchBall;
    CFTimeInterval _twoFingerStart;
    BOOL _circleDone;
    CGFloat _maxSwipeY;
    NSInteger _tapCombo;
    NSTimeInterval _lastComboTs;
    UIView *_shadowView;
    UIView *_flipContainer;
    UIView *_animContainer;
    CAShapeLayer *_auraLayer;
    CAShapeLayer *_auraOuterLayer;
    CGFloat _facingX;
    BOOL _danceMode;
    BOOL _roamMode;
    BOOL _sleepMode;
    NSTimeInterval _lastBubbleAt;
    NSTimeInterval _nextPeekBubble;
    NSTimeInterval _nextWorkBubble;
    __weak UIView *_activeInput;
    NSTimer *_promptDebounceTimer;
    NSInteger _promptCheckGen;
    NSString *_lastCheckedPrompt;
    NSString *_savedOriginalPrompt;
    NSString *_lastOptimizedPrompt;
    BOOL _promptOptimizing;
    NSInteger _promptOptGen;
    NSString *_lastUserMsgId;
    BOOL _toneCheckPending;
    NSTimeInterval _lastTypeBounce;
    NSTimeInterval _nextBatteryCheck;
    NSTimeInterval _lastBatteryWarn;
    NSString *_skin;
}
@property (nonatomic, strong, readwrite, nullable) CPPetModelInfo *currentModel;
@end

@implementation CPPetController

+ (instancetype)shared {
    static CPPetController *c = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ c = [[CPPetController alloc] init]; });
    return c;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _spriteSize = CGSizeMake(132, 148);
    }
    return self;
}

#pragma mark - Lifecycle

- (void)start {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self start]; });
        return;
    }
    if (_window != nil) { [self bringUp]; return; }

    if (!_bootstrapDone) {
        _bootstrapDone = YES;
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver:self selector:@selector(interactionXP:) name:@"CPInteractionXP" object:nil];
        [nc addObserver:self selector:@selector(onModelChanged:) name:CPModelDidChangeNotification object:nil];
        [nc addObserver:self selector:@selector(onBusy:) name:CPModelBusyNotification object:nil];
        [nc addObserver:self selector:@selector(onLoopEnded:) name:CPModelLoopEndedNotification object:nil];
        [nc addObserver:self selector:@selector(onSceneActivated:) name:UISceneDidActivateNotification object:nil];
        [nc addObserver:self selector:@selector(onKeyboardShow:) name:UIKeyboardWillShowNotification object:nil];
        [nc addObserver:self selector:@selector(onKeyboardHide:) name:UIKeyboardWillHideNotification object:nil];
        [nc addObserver:self selector:@selector(onAppForeground:) name:UIApplicationWillEnterForegroundNotification object:nil];
        [nc addObserver:self selector:@selector(onAppBackground:) name:UIApplicationDidEnterBackgroundNotification object:nil];
        [nc addObserver:self selector:@selector(onTextChanged:) name:UITextFieldTextDidChangeNotification object:nil];
        [nc addObserver:self selector:@selector(onTextChanged:) name:UITextViewTextDidChangeNotification object:nil];
        [nc addObserver:self selector:@selector(onInputDidBegin:) name:UITextFieldTextDidBeginEditingNotification object:nil];
        [nc addObserver:self selector:@selector(onInputDidBegin:) name:UITextViewTextDidBeginEditingNotification object:nil];
        [[CPModelMonitor shared] start];
        [UIDevice currentDevice].batteryMonitoringEnabled = YES;   // v1.25: 低电量提醒
        _manualChar = [[NSUserDefaults standardUserDefaults] stringForKey:kManualCharKey];
        if (_manualChar.length == 0) _manualChar = nil;
        if ([[NSUserDefaults standardUserDefaults] doubleForKey:kLastFedKey] <= 0) {
            [[NSUserDefaults standardUserDefaults] setDouble:CFAbsoluteTimeGetCurrent() forKey:kLastFedKey];
        }
    }

    // The scene + a sized window usually exist a moment after didFinishLaunching. If not yet
    // (slow cold start), retry briefly instead of building a zero-sized window at (0,0).
    UIWindowScene *scene = [self activeScene];
    CGRect bounds = [self screenBounds];
    if (scene == nil || bounds.size.width < 50 || bounds.size.height < 50) {
        if (_startRetries < 40) {
            _startRetries += 1;
            __weak typeof(self) weakSelf = self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [weakSelf start];
            });
        }
        return;
    }

    self.currentModel = [CPModelMonitor shared].current;
    [self createWindow];
    [self applyModel:self.currentModel announce:YES];
    [self startTickTimer];
    [self startMotion];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf maybeGreetByTimeOfDay];
        [weakSelf announceWhatIsNewIfNeeded];
    });
}

// v1.12: 刚升级后第一次启动，冒一条「新功能在哪儿」的气泡，并顺手把等级条亮 3 秒
- (void)announceWhatIsNewIfNeeded {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *seen = [ud stringForKey:kVersionSeenKey];
    if ([seen isEqualToString:kPetVersion]) return;
    [ud setObject:kPetVersion forKey:kVersionSeenKey];
    if (seen.length == 0) return;                // 第一次装（没有旧版本）就不打扰
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        [s showBubble:[NSString stringWithFormat:@"已更新 v%@：双指在我身上横划，来接球～", kPetVersion] duration:4.5];
        [s showLevelBadgeTemporarily];
    });
}

- (void)bringUp {
    if (_window == nil) return;
    UIWindowScene *scene = [self activeScene];
    if (scene != nil && _window.windowScene != scene) _window.windowScene = scene;
    if (_window.bounds.size.width < 50 || _window.bounds.size.height < 50) {
        CGRect b = [self screenBounds];
        _window.frame = b;
        _window.rootViewController.view.frame = b;
    }
    _window.hidden = NO;
}

- (UIWindowScene *)activeScene {
    UIWindowScene *fallback = nil;
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *ws = (UIWindowScene *)s;
        if (ws.activationState == UISceneActivationStateForegroundActive) return ws;
        if (ws.activationState == UISceneActivationStateForegroundInactive && fallback == nil) fallback = ws;
    }
    return fallback;
}

- (CGRect)screenBounds {
    // 1) our own window, once it has a real size
    CGRect b = _window.bounds;
    if (b.size.width > 50 && b.size.height > 50) return b;
    // 2) any window of a connected UIWindowScene (works before our window exists)
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *ws = (UIWindowScene *)sc;
        for (UIWindow *w in ws.windows) {
            if (w.bounds.size.width > 50 && w.bounds.size.height > 50) return w.bounds;
        }
        if ([ws respondsToSelector:@selector(coordinateSpace)]) {
            CGRect cb = ws.coordinateSpace.bounds;
            if (cb.size.width > 50 && cb.size.height > 50) return cb;
        }
    }
    // 3) any app window at all (UIScreen.mainScreen is deprecated and may be nil on newer iOS)
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        if (w.bounds.size.width > 50 && w.bounds.size.height > 50) return w.bounds;
    }
    // 4) last resort
    b = UIScreen.mainScreen.bounds;
    return b;
}

- (CGFloat)savedScale {
    CGFloat s = [[NSUserDefaults standardUserDefaults] doubleForKey:kScaleKey];
    if (s < 0.3 || s > 3.0) s = 1.0;
    return s;
}

#pragma mark - UI construction

- (void)createWindow {
    UIWindowScene *scene = [self activeScene];
    CGRect bounds = [self screenBounds];
    _window = [[CPPetWindow alloc] initWithWindowScene:scene];
    _window.frame = bounds;
    _window.windowLevel = CPPetWindowLevel;
    _window.backgroundColor = [UIColor clearColor];
    _window.userInteractionEnabled = YES;
    _window.opaque = NO;
    _window.rootViewController = [[UIViewController alloc] init];

    UIView *pet = [[UIView alloc] initWithFrame:CGRectZero];
    pet.backgroundColor = [UIColor clearColor];
    _petView = pet;
    _window.petHitView = pet;

    // v1.21: 软边椭圆径向渐变阴影（告别硬黑条）
    _shadowView = [[UIView alloc] initWithFrame:CGRectZero];
    _shadowView.backgroundColor = UIColor.clearColor;
    _shadowView.userInteractionEnabled = NO;
    [pet addSubview:_shadowView];

    // v1.21: 阶段光环（Lv.5 主题环 / Lv.10 星点环 / Lv.20 双层光晕 / Lv.35 传说金）
    _auraOuterLayer = [CAShapeLayer layer];
    _auraOuterLayer.fillColor = UIColor.clearColor.CGColor;
    _auraOuterLayer.lineWidth = 1.5;
    _auraOuterLayer.hidden = YES;
    [pet.layer addSublayer:_auraOuterLayer];

    _auraLayer = [CAShapeLayer layer];
    _auraLayer.fillColor = UIColor.clearColor.CGColor;
    _auraLayer.lineWidth = 2.0;
    _auraLayer.lineCap = kCALineCapRound;
    _auraLayer.hidden = YES;
    [pet.layer addSublayer:_auraLayer];

    // v1.22: 三层解耦容器——_flipContainer 只负责左右镜像(scale.x = ±1)，_animContainer 只负责旋转/缩放/呼吸，_imageView 永远 Identity + AspectFit
    _facingX = 1.0;
    _flipContainer = [[UIView alloc] initWithFrame:CGRectZero];
    _flipContainer.userInteractionEnabled = NO;
    [pet addSubview:_flipContainer];

    _animContainer = [[UIView alloc] initWithFrame:CGRectZero];
    _animContainer.userInteractionEnabled = NO;
    _animContainer.layer.anchorPoint = CGPointMake(0.5, 1.0);
    [_flipContainer addSubview:_animContainer];

    _imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _imageView.contentMode = UIViewContentModeScaleAspectFit;
    _imageView.clipsToBounds = YES;
    _imageView.userInteractionEnabled = NO;
    [_animContainer addSubview:_imageView];

    _levelBadge = [[UILabel alloc] initWithFrame:CGRectZero];
    _levelBadge.font = [UIFont boldSystemFontOfSize:11];
    _levelBadge.textColor = UIColor.whiteColor;
    _levelBadge.textAlignment = NSTextAlignmentCenter;
    _levelBadge.layer.cornerRadius = 9;
    _levelBadge.clipsToBounds = YES;
    _levelBadge.userInteractionEnabled = NO;
    [pet addSubview:_levelBadge];
    _levelBadge.hidden = YES;
    [self refreshLevelBadge];

    _bubble = [[CPPetBubbleView alloc] initWithFrame:CGRectZero];
    _bubble.alpha = 0;
    _bubble.hidden = YES;
    [_window.rootViewController.view addSubview:_bubble];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onPetTap:)];
    tap.numberOfTapsRequired = 1;
    [pet addGestureRecognizer:tap];
    UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(onPetLongPress:)];
    lp.minimumPressDuration = 0.55;
    [pet addGestureRecognizer:lp];
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPetPan:)];
    pan.maximumNumberOfTouches = 1;
    [pet addGestureRecognizer:pan];
    // v1.14: 双指在头上画圈 = 划圈摸头（Mate-Engine patMode）
    UIPanGestureRecognizer *circlePan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPatCircle:)];
    circlePan.minimumNumberOfTouches = 2;
    circlePan.maximumNumberOfTouches = 2;
    [pet addGestureRecognizer:circlePan];

    [_window.rootViewController.view addSubview:pet];     // <-- the pet itself (was missing in v1.1)
    _window.rootViewController.view.frame = bounds;

    [self applyScale];
    [self loadPosition];
    [self applyPassthroughState];
    [self addBreathing];
    _window.hidden = NO;   // never makeKeyAndVisible: Minis keeps the keyboard/focus
}

- (UIImage *)cp_softShadowImageOfSize:(CGSize)sz {
    if (sz.width < 2 || sz.height < 2) return nil;
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:sz];
    return [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        CGContextRef cg = ctx.CGContext;
        CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
        CGFloat comps[] = {0,0,0,0.28, 0,0,0,0.12, 0,0,0,0.0};
        CGFloat locs[] = {0.0, 0.55, 1.0};
        CGGradientRef g = CGGradientCreateWithColorComponents(cs, comps, locs, 3);
        CGContextScaleCTM(cg, 1.0, sz.height / sz.width);
        CGPoint c = CGPointMake(sz.width * 0.5, sz.width * 0.5);
        CGContextDrawRadialGradient(cg, g, c, 0, c, sz.width * 0.5, 0);
        CGGradientRelease(g);
        CGColorSpaceRelease(cs);
    }];
}

- (void)refreshAuraForCurrentCharacter {
    if (_auraLayer == nil || _auraOuterLayer == nil) return;
    NSString *cid = [self charIdForInfo:self.currentModel];
    NSInteger lv = [[CPPetProgress shared] levelForCharacter:cid];
    UIColor *theme = CPThemeColorForChar(cid);
    CGFloat w = _spriteSize.width, h = _spriteSize.height;
    CGPoint foot = CGPointMake(w * 0.5, h - 2);
    if (lv < 5) {
        _auraLayer.hidden = YES;
        _auraOuterLayer.hidden = YES;
        return;
    }
    CGFloat rx = w * 0.36, ry = MAX(7.0, h * 0.06);
    UIBezierPath *ell = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(foot.x - rx, foot.y - ry, rx * 2, ry * 2)];
    _auraLayer.path = ell.CGPath;
    _auraLayer.hidden = NO;
    if (lv >= 35) {
        _auraLayer.strokeColor = [UIColor colorWithRed:0.98 green:0.74 blue:0.24 alpha:0.85].CGColor;
        _auraLayer.lineDashPattern = nil;
    } else if (lv >= 10) {
        _auraLayer.strokeColor = [theme colorWithAlphaComponent:0.72].CGColor;
        _auraLayer.lineDashPattern = @[@4, @4];
    } else {
        _auraLayer.strokeColor = [theme colorWithAlphaComponent:0.45].CGColor;
        _auraLayer.lineDashPattern = nil;
    }
    if (lv >= 20) {
        CGFloat orx = rx * 1.24, ory = ry * 1.38;
        UIBezierPath *outer = [UIBezierPath bezierPathWithOvalInRect:CGRectMake(foot.x - orx, foot.y - ory, orx * 2, ory * 2)];
        _auraOuterLayer.path = outer.CGPath;
        _auraOuterLayer.strokeColor = [theme colorWithAlphaComponent:0.30].CGColor;
        _auraOuterLayer.hidden = NO;
    } else {
        _auraOuterLayer.hidden = YES;
    }
}

- (void)applyScale {
    CGFloat s = [self savedScale];
    // v1.23: 归一化后每角色的画布高度可能 > 360，按 canvasScale 把显示尺寸补回来
    CGFloat cs = 1.0;
    NSString *acid = [self charIdForInfo:self.currentModel];
    CPCharacterInfo *aci = acid.length > 0 ? [CPCharacterCatalog infoForId:acid] : nil;
    if (aci != nil && aci.canvasScale > 0.5 && aci.canvasScale < 2.0) cs = aci.canvasScale;
    _spriteSize = CGSizeMake(172 * s * cs, 148 * s * cs);
    _petView.bounds = CGRectMake(0, 0, _spriteSize.width, _spriteSize.height + 24);
    _flipContainer.bounds = CGRectMake(0, 0, _spriteSize.width, _spriteSize.height);
    _flipContainer.center = CGPointMake(_spriteSize.width * 0.5, _spriteSize.height * 0.5);
    _flipContainer.transform = CGAffineTransformMakeScale(_facingX ?: 1.0, 1.0);
    _animContainer.bounds = CGRectMake(0, 0, _spriteSize.width, _spriteSize.height);
    _animContainer.layer.position = CGPointMake(_spriteSize.width * 0.5, _spriteSize.height);
    _animContainer.transform = CGAffineTransformIdentity;
    _imageView.transform = CGAffineTransformIdentity;
    _imageView.frame = _animContainer.bounds;
    CGSize shSize = CGSizeMake(_spriteSize.width * 0.54, MAX(12.0, 14.0 * s));
    _shadowView.frame = CGRectMake((_spriteSize.width - shSize.width) * 0.5, _spriteSize.height - shSize.height * 0.45, shSize.width, shSize.height);
    _shadowView.layer.contents = (__bridge id)[self cp_softShadowImageOfSize:shSize].CGImage;
    [self refreshAuraForCurrentCharacter];
    CGFloat bw = 62, bh = 18;
    _levelBadge.frame = CGRectMake(_spriteSize.width - bw - 2, 2, bw, bh);
}

- (void)refreshLevelBadge {
    if (_levelBadge == nil) return;
    CPPetProgress *p = [CPPetProgress shared];
    NSString *cid = [self charIdForInfo:self.currentModel];
    _levelBadge.text = [NSString stringWithFormat:@"Lv.%ld %@", (long)[p levelForCharacter:cid], [p stageNameForCharacter:cid]];
    _levelBadge.backgroundColor = [p stageColorForCharacter:cid];
    [self refreshAuraForCurrentCharacter];
}

// v1.11: 等级条平时隐藏，只在切换桌宠时显示 3 秒再淡出——不再一直挂在头上碍眼
- (void)showLevelBadgeTemporarily {
    if (_levelBadge == nil) return;
    [self refreshLevelBadge];
    [_badgeTimer invalidate];
    _levelBadge.hidden = NO;
    _levelBadge.alpha = 1.0;
    __weak typeof(self) weakSelf = self;
    _badgeTimer = [NSTimer scheduledTimerWithTimeInterval:3.0 repeats:NO block:^(NSTimer *t) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        [UIView animateWithDuration:0.5 animations:^{
            s->_levelBadge.alpha = 0.0;
        } completion:^(BOOL finished) {
            if (s->_levelBadge.alpha < 0.05) s->_levelBadge.hidden = YES;
        }];
    }];
}

- (void)loadPosition {
    CGRect b = [self screenBounds];
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    CGFloat x = [ud objectForKey:kPosXKey] ? [ud doubleForKey:kPosXKey] : (b.size.width - _spriteSize.width - 12);
    CGFloat y = [ud objectForKey:kPosYKey] ? [ud doubleForKey:kPosYKey] : (b.size.height * 0.32);
    x = MAX(0, MIN(x, b.size.width - _spriteSize.width));
    y = MAX(0, MIN(y, b.size.height - _spriteSize.height - 24));
    CGRect f = _petView.frame;
    f.origin = CGPointMake(x, y);
    _petView.frame = f;

    // 上次是贴边状态（且自动贴附还开着）→ 恢复贴边 / 探头
    NSString *edge = [ud stringForKey:kDockEdgeKey];
    if (edge.length > 0 && [self autoDockOn]) {
        _dockEdge = [edge copy];
        if (([edge isEqualToString:@"left"] || [edge isEqualToString:@"right"])) {
            _petView.frame = [self dockFrameForEdge:edge full:NO];
            _dockPeeked = YES;
        } else {
            _petView.frame = [self dockFrameForEdge:edge full:YES];
        }
    }
}

- (BOOL)autoDockOn {
    id v = [[NSUserDefaults standardUserDefaults] objectForKey:kDockAutoKey];
    return v == nil ? YES : [v boolValue];
}

- (BOOL)isDocked {
    return _dockEdge.length > 0;
}

// 贴到某一侧：full=YES 时整只贴边，full=NO 时只露 kPeekKeepFrac 探头
- (CGRect)dockFrameForEdge:(NSString *)edge full:(BOOL)full {
    CGRect b = [self screenBounds];
    CGRect f = _petView.frame;
    CGFloat w = f.size.width, h = f.size.height;
    if ([edge isEqualToString:@"left"]) {
        f.origin.x = full ? 0 : -(w * (1.0 - kPeekKeepFrac));
    } else if ([edge isEqualToString:@"right"]) {
        f.origin.x = full ? (b.size.width - w) : (b.size.width - w * kPeekKeepFrac);
    } else if ([edge isEqualToString:@"top"]) {
        f.origin.y = 0;
    } else if ([edge isEqualToString:@"bottom"]) {
        f.origin.y = b.size.height - h;
    }
    return f;
}

- (void)setDockEdge:(NSString *)edge full:(BOOL)full animated:(BOOL)animated completion:(void (^ _Nullable)(void))completion {
    _dockEdge = [edge copy];
    _dockPeeked = NO;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if (edge.length > 0) [ud setObject:edge forKey:kDockEdgeKey];
    else [ud removeObjectForKey:kDockEdgeKey];

    CGRect target = [self dockFrameForEdge:edge full:full];
    void (^done)(void) = ^{
        if (completion != nil) completion();
    };
    if (!animated) {
        _petView.frame = target;
        [self savePosition];
        done();
        return;
    }
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        typeof(self) s = weakSelf;
        if (s != nil) s->_petView.frame = target;
    } completion:^(BOOL finished) {
        typeof(self) s = weakSelf;
        if (s != nil) [s savePosition];
        done();
    }];
}

// 松手后判断离哪条边最近且不超过阈值 → 自动吸过去
- (void)evaluateDockAfterDrag {
    if (![self autoDockOn]) return;
    CGRect b = [self screenBounds];
    CGRect f = _petView.frame;
    CGFloat dLeft = f.origin.x;
    CGFloat dRight = b.size.width - (f.origin.x + f.size.width);
    CGFloat dTop = f.origin.y;
    CGFloat dBottom = b.size.height - (f.origin.y + f.size.height);
    CGFloat best = kDockThreshold;
    NSString *edge = nil;
    if (dLeft <= best) { best = dLeft; edge = @"left"; }
    if (dRight < best) { best = dRight; edge = @"right"; }
    if (dTop < best) { best = dTop; edge = @"top"; }
    if (dBottom < best) { edge = @"bottom"; }
    if (edge == nil) {
        // 不再贴边了 → 清掉记录
        if (_dockEdge.length > 0) [self setDockEdge:@"" full:YES animated:NO completion:nil];
        return;
    }
    __weak typeof(self) weakSelf = self;
    [self setDockEdge:edge full:YES animated:YES completion:^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            typeof(self) s = weakSelf;
            if (s == nil) return;
            // 左右吸边后自动滑成「探头」：只露一小半在屏幕里
            if ([s->_dockEdge isEqualToString:@"left"] || [s->_dockEdge isEqualToString:@"right"]) {
                [s tuckToPeek];
            }
        });
    }];
}

- (void)tuckToPeek {
    if (![self isDocked]) return;
    _dockPeeked = YES;
    CGRect target = [self dockFrameForEdge:_dockEdge full:NO];
    [UIView animateWithDuration:0.28 delay:0 options:UIViewAnimationOptionCurveEaseInOut animations:^{
        self->_petView.frame = target;
    } completion:nil];
}

// 点一下探出头（整只贴边 2.2 秒，再滑回去）
- (void)peekOut {
    if (!_dockPeeked) return;
    _dockPeeked = NO;
    CGRect target = [self dockFrameForEdge:_dockEdge full:YES];
    [UIView animateWithDuration:0.18 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        self->_petView.frame = target;
    } completion:^(BOOL finished) {
        __weak typeof(self) weakSelf = self;
        typeof(self) ss = weakSelf;
        if (ss == nil) return;
        [ss->_dockTimer invalidate];
        ss->_dockTimer = [NSTimer scheduledTimerWithTimeInterval:2.2 repeats:NO block:^(NSTimer *t) {
            typeof(self) s = weakSelf;
            if (s == nil) return;
            if (!s->_menuPresented && !s->_window.hidden) [s tuckToPeek];
        }];
    }];
}

- (void)clearDockRestoringVisible {
    [_dockTimer invalidate];
    _dockTimer = nil;
    if (![self isDocked]) return;
    CGRect target = [self dockFrameForEdge:_dockEdge full:YES];
    _dockEdge = nil;
    _dockPeeked = NO;
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:kDockEdgeKey];
    _petView.frame = target;
}

- (void)savePosition {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setDouble:CGRectGetMinX(_petView.frame) forKey:kPosXKey];
    [ud setDouble:CGRectGetMinY(_petView.frame) forKey:kPosYKey];
}

- (void)resetPosition {
    [_dockTimer invalidate];
    _dockTimer = nil;
    _dockEdge = nil;
    _dockPeeked = NO;
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:kDockEdgeKey];
    CGRect b = [self screenBounds];
    CGRect f = _petView.frame;
    f.origin = CGPointMake(b.size.width - _spriteSize.width - 12, b.size.height * 0.32);
    _petView.frame = f;
    [self savePosition];
}

#pragma mark - Model / character

- (NSString *)charIdForInfo:(CPPetModelInfo *)info {
    if (_manualChar.length > 0) return _manualChar;
    return info.characterId ?: @"unknown";
}

// v1.25: 当前角色有没有穿皮肤（<skinId> 存在且属于该角色）→ 用皮肤当 asset 前缀
- (NSString *)assetCharId {
    NSString *cid = [self charIdForInfo:self.currentModel];
    if (_skin.length > 0) {
        for (NSDictionary *sk in [CPCharacterCatalog skinsForCharacter:cid]) {
            if ([sk[@"id"] isEqualToString:_skin]) return _skin;
        }
    }
    return cid;
}

- (BOOL)cp_hasFrame:(NSString *)pose forChar:(NSString *)cid {
    return [CPCharacterCatalog hasFrame:pose forCharacter:[self assetCharId]] ||
           [CPCharacterCatalog hasFrame:pose forCharacter:cid];
}

- (void)applyModel:(CPPetModelInfo *)info announce:(BOOL)announce {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        s->_tempPose = nil;
        // v1.25: 切角色时载入该角色的换装皮肤
        NSString *cidNow = [s charIdForInfo:info];
        NSString *skv = [[NSUserDefaults standardUserDefaults] stringForKey:[NSString stringWithFormat:@"crosspet.skin.%@", cidNow ?: @""]];
        s->_skin = skv.length > 0 ? [skv copy] : nil;
        [s applyScale];
        [s restoreStatePose];
        [s refreshLevelBadge];   // 切角色 → 更新该角色自己的等级/形态
        if (announce && s->_badgeShownOnce) {
            [s showLevelBadgeTemporarily];   // 只在切换桌宠时露 3 秒
        }
        s->_badgeShownOnce = YES;
        if (announce && s->_state != CPPetStateWorking && s->_state != CPPetStateSleeping) {
            NSString *line = [s lineForPose:@"happy" extraKey:@"switch"];
            if (line.length == 0) line = @"换衣服啦～";
            [s setTempPose:@"happy" duration:1.6 bubble:line];
        }
    });
}

- (void)onModelChanged:(NSNotification *)n {
    [self cancelCatch];
    CPPetModelInfo *info = [n.object isKindOfClass:[CPPetModelInfo class]] ? n.object : nil;
    if (info == nil) return;
    CPPetModelInfo *prev = self.currentModel;
    self.currentModel = info;
    BOOL charChanged = (prev == nil) || ![(prev.characterId ?: @"") isEqualToString:(info.characterId ?: @"")];
    NSString *oldCid = prev.characterId ?: @"";
    NSString *newCid = info.characterId ?: @"";
    BOOL doHandover = charChanged && oldCid.length > 0 && newCid.length > 0 && ![oldCid isEqualToString:newCid];
    dispatch_async(dispatch_get_main_queue(), ^{
        [self applyModel:info announce:charChanged];
        if (doHandover) {   // v1.25: 模型切换「交接班」台词
            CPCharacterInfo *o = [CPCharacterCatalog infoForId:oldCid];
            CPCharacterInfo *n = [CPCharacterCatalog infoForId:newCid];
            NSString *line = [NSString stringWithFormat:@"%@ → %@：%@", o.name ?: oldCid, n.name ?: newCid,
                              n.greeting.length > 0 ? n.greeting : @"交给我吧！"];
            __weak typeof(self) ws = self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                typeof(self) s2 = ws;
                if (s2 != nil) [s2 showBubble:line duration:4.0 force:YES];
            });
        }
    });
}

- (NSString *)lineForPose:(NSString *)pose extraKey:(NSString *)key {
    if (key.length > 0) {
        NSString *l = [CPCharacterCatalog randomExtraLineForKey:key];
        if (l.length > 0) return l;
    }
    CPCharacterInfo *ci = nil;
    NSString *cid = [self charIdForInfo:self.currentModel];
    if (cid.length > 0) ci = [CPCharacterCatalog infoForId:cid];
    return ci != nil ? [ci randomLineForPose:pose] : @"";
}

#pragma mark - Pose machinery

- (void)setPose:(NSString *)pose {
    _currentPose = pose;
    NSString *cid = [self charIdForInfo:self.currentModel];
    NSString *aid = [self assetCharId];
    // v1.25.2: 皮肤缺该姿态帧时回退到基础角色对应姿态，而不是直接掉回 idle
    NSString *useId = aid;
    if (![aid isEqualToString:cid] && ![CPCharacterCatalog hasFrame:pose forCharacter:aid]) {
        if ([CPCharacterCatalog hasFrame:pose forCharacter:cid]) {
            useId = cid;
        }
    }
    NSArray<UIImage *> *frames = [CPCharacterCatalog framesForCharacter:useId pose:pose];
    [self applyFrames:frames];
}

// v1.18: 所有姿态按「高度」统一缩放——素材都是 360 高但宽度 219~411 不等，
// 用 ScaleAspectFit 塞进固定 132x148 的框会让宽姿态被压矮、窄姿态撑满，看起来忽胖忽瘦。
// 这里改成：高度始终等于 _spriteSize.height，宽度按图片长宽比算，并左右居中。
- (void)layoutImageForCurrentImage {
    // v1.21: 禁止在动画层/逐帧切换时改写 _imageView.frame，比例由 AspectFit + _animContainer 严格锁定
    if (_imageView == nil || _animContainer == nil) return;
    if (!CGRectEqualToRect(_imageView.bounds, _animContainer.bounds)) {
        _imageView.frame = _animContainer.bounds;
    }
}

- (void)applyFrames:(NSArray<UIImage *> *)frames {
    [_animTimer invalidate];
    _animTimer = nil;
    if (frames.count == 0) {
        _imageView.image = [self placeholderImage];   // unknown model → visible "?" mascot
        [self layoutImageForCurrentImage];
        return;
    }
    _imageView.image = frames.firstObject;
    [self layoutImageForCurrentImage];
    if (frames.count == 1) return;
    __block NSUInteger idx = 0;
    __weak typeof(self) weakSelf = self;
    _animTimer = [NSTimer scheduledTimerWithTimeInterval:0.42 repeats:YES block:^(NSTimer *t) {
        typeof(self) s = weakSelf;
        if (s == nil || frames.count == 0) { [t invalidate]; return; }
        idx = (idx + 1) % frames.count;
        s->_imageView.image = frames[idx];
        [s layoutImageForCurrentImage];
    }];
}

- (UIImage *)placeholderImage {
    static UIImage *img = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        CGSize s = CGSizeMake(120, 140);
        UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:s];
        img = [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
            UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(10, 14, 100, 112) cornerRadius:36];
            [[UIColor colorWithWhite:0.92 alpha:1] setFill];
            [p fill];
            [[UIColor colorWithWhite:0.55 alpha:1] setStroke];
            p.lineWidth = 3;
            [p stroke];
            NSString *q = @"?";
            NSDictionary *attrs = @{ NSFontAttributeName: [UIFont systemFontOfSize:56 weight:UIFontWeightHeavy],
                                     NSForegroundColorAttributeName: [UIColor colorWithWhite:0.45 alpha:1] };
            CGSize qs = [q sizeWithAttributes:attrs];
            [q drawAtPoint:CGPointMake((s.width - qs.width) / 2, (s.height - qs.height) / 2 - 2) withAttributes:attrs];
        }];
    });
    return img;
}

- (void)setTempPose:(NSString *)pose duration:(NSTimeInterval)duration bubble:(NSString *)bubble {
    _tempPose = pose;
    _tempPoseUntil = CFAbsoluteTimeGetCurrent() + duration;
    [self setPose:pose];
    if (bubble.length > 0) [self showBubble:bubble duration:duration + 0.9];
}

- (void)restoreStatePose {
    static NSArray<NSString *> *workPool = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        workPool = @[@"thinking", @"reading", @"writing", @"running", @"searching", @"delegating"];
    });
    switch (_state) {
        case CPPetStateWorking: {
            NSUInteger i = (NSUInteger)MAX(0, _workPoseIndex) % workPool.count;
            [self setPose:workPool[i]];
            break;
        }
        case CPPetStateListening:
            [self setPose:@"listening"];
            break;
        case CPPetStateSleeping:
            [self setPose:@"sleeping"];
            break;
        default:
            [self setPose:@"idle"];
            break;
    }
}

#pragma mark - Bubble

- (CGFloat)chatterMultiplier {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    id v = [ud objectForKey:@"crosspet.chatterLevel"];
    NSInteger lv = (v != nil) ? [v integerValue] : 1;
    if (lv == 0) return 2.0;
    if (lv == 2) return 0.6;
    return 1.0;
}

- (void)showBubble:(NSString *)text duration:(NSTimeInterval)duration {
    [self showBubble:text duration:duration force:YES];
}

- (void)showBubble:(NSString *)text duration:(NSTimeInterval)duration force:(BOOL)force {
    if (text.length == 0 || _bubble == nil) return;
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    if (!force && (now - _lastBubbleAt) < (15.0 * [self chatterMultiplier])) return;
    _lastBubbleAt = now;
    NSTimeInterval stay = MAX(duration, MAX(3.5, MIN(9.0, 2.2 + text.length * 0.14)));
    duration = stay;
    [_bubble setText:text];
    CGRect sc = [self screenBounds];
    CGFloat maxW = MIN(240, sc.size.width - 24);
    CGSize sz = [_bubble sizeThatFits:CGSizeMake(maxW, 220)];
    CGPoint pc = _petView.center;
    CGSize ps = _petView.bounds.size;
    CGFloat topY = pc.y - ps.height / 2;
    CGFloat x = pc.x - sz.width / 2;
    x = MAX(8, MIN(x, sc.size.width - sz.width - 8));
    CGFloat y = topY - sz.height + 4;
    if (y < 30) y = topY + ps.height + sz.height - 4;   // too close to the top edge → put it below the pet
    _bubble.tailOffset = pc.x - (x + sz.width / 2);
    _bubble.frame = CGRectMake(x, y, sz.width, sz.height);
    _bubble.hidden = NO;
    if (_bubble.superview == nil) [_window.rootViewController.view addSubview:_bubble];
    [_window.rootViewController.view bringSubviewToFront:_bubble];
    _bubble.transform = CGAffineTransformMakeScale(0.86, 0.86);
    [UIView animateWithDuration:0.3 delay:0 usingSpringWithDamping:0.72 initialSpringVelocity:0.7
                        options:UIViewAnimationOptionAllowUserInteraction animations:^{
        self->_bubble.alpha = 1;
        self->_bubble.transform = CGAffineTransformIdentity;
    } completion:nil];
    [_bubbleTimer invalidate];
    __weak typeof(self) weakSelf = self;
    _bubbleTimer = [NSTimer scheduledTimerWithTimeInterval:duration repeats:NO block:^(NSTimer *t) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        [UIView animateWithDuration:0.3 animations:^{ s->_bubble.alpha = 0; } completion:^(BOOL finished) {
            if (s->_bubble.alpha < 0.05) s->_bubble.hidden = YES;
        }];
    }];
}

#pragma mark - Gestures

- (void)onPetTap:(UITapGestureRecognizer *)g {
    [self cancelCatch];
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    if (_dockPeeked) { [self peekOut]; return; }      // 贴着边探头时：点一下探出来
    if (_state == CPPetStateSleeping) { _sleepMode = NO; [self wakeUp]; return; }
    // v1.14: 分部位点击——头 / 身体 / 脚三个区域反应不同（LingChat TouchAreas 思路）
    CGPoint loc = [g locationInView:_petView];
    CGFloat relY = loc.y / MAX(1.0, _petView.bounds.size.height);
    _tapRegion = (relY < 0.50) ? 0 : ((relY > 0.80) ? 2 : 1);
    // v1.20: 1 秒内连戳 >= 5 次 → 晕乎乎彩蛋
    NSTimeInterval cnow = CACurrentMediaTime();
    _tapCombo = (cnow - _lastComboTs < 0.85) ? (_tapCombo + 1) : 1;
    _lastComboTs = cnow;
    if (_tapCombo >= 5) {
        _tapCombo = 0;
        [self triggerDizzyEgg];
        return;
    }
    _tapCount += 1;
    [_tapTimer invalidate];
    _tapTimer = nil;
    if (_tapCount >= 4) {           // single-finger quadruple tap → cycle size
        _tapCount = 0;
        _tapCombo = 0;
        [self cycleScale];
        return;
    }
    __weak typeof(self) weakSelf = self;
    _tapTimer = [NSTimer scheduledTimerWithTimeInterval:0.42 repeats:NO block:^(NSTimer *t) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        NSInteger n = s->_tapCount;
        s->_tapCount = 0;
        if (n == 1) {
            if (s->_tapRegion == 0) [s doPat];
            else if (s->_tapRegion == 2) [s doFootPoke];
            else [s doBodyPoke];
        } else if (n == 2) {
            if ([s handleDoubleTapPromptOptimizer]) return;
            [s setTempPose:@"surprised" duration:0.9 bubble:nil];
        }
    }];
}

- (void)onPetLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state != UIGestureRecognizerStateBegan) return;
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    [self showMenu];
}

- (void)onPetPan:(UIPanGestureRecognizer *)g {
    // Absolute (anchor based) tracking + 0.65 damping: no translation accumulation,
    // and the pet trails the finger like a small weight instead of zooming across the screen.
    UIView *host = _petView.superview;
    if (host == nil) return;
    CGPoint p = [g locationInView:host];
    if (g.state == UIGestureRecognizerStateBegan) {
        [self cancelCatch];
        [self cancelRoamIfNeeded];
        if ([self isDocked]) {
            [self clearDockRestoringVisible];
            if (_dockTimer != nil) { [_dockTimer invalidate]; _dockTimer = nil; }
        }
        _dragAnchor = p;
        _dragOrigin = _petView.frame.origin;
        [self pauseBreathing];   // avoid fighting the tilt / squash transforms
        if (!_menuPresented && arc4random_uniform(100) < 35) {   // Mate-Engine style drag reaction line
            NSString *l = [CPCharacterCatalog randomExtraLineForKey:@"drag"];
            if (l.length > 0) [self showBubble:l duration:1.6];
        }
    }
    if (g.state == UIGestureRecognizerStateBegan || g.state == UIGestureRecognizerStateChanged) {
        const CGFloat kDamp = 0.65;
        CGRect b = [self screenBounds];
        CGRect f = _petView.frame;
        f.origin.x = _dragOrigin.x + (p.x - _dragAnchor.x) * kDamp;
        f.origin.y = _dragOrigin.y + (p.y - _dragAnchor.y) * kDamp;
        f.origin.x = MAX(0, MIN(f.origin.x, b.size.width - f.size.width));
        f.origin.y = MAX(0, MIN(f.origin.y, b.size.height - f.size.height));
        _petView.frame = f;
        CGPoint pv = [g velocityInView:host];
        CGFloat tilt = MAX(-0.22, MIN(0.22, pv.x / 1800.0));
        _animContainer.transform = CGAffineTransformMakeRotation(tilt * (_facingX < 0 ? -1.0 : 1.0));
        [self followBubbleToPet];
    }
    if (g.state == UIGestureRecognizerStateEnded || g.state == UIGestureRecognizerStateCancelled) {
        CGPoint v = [g velocityInView:host];
        [self savePosition];
        if (g.state == UIGestureRecognizerStateEnded && hypot(v.x, v.y) > 380) {
            [self glideWithVelocity:v];   // throw → short glide + squash on landing
        } else {
            [self settleDragTransform];
            [self evaluateDockAfterDrag];
        }
    }
    _lastInteraction = CFAbsoluteTimeGetCurrent();
}

- (void)followBubbleToPet {
    if (_bubble.superview == nil || _bubble.alpha <= 0.05) return;
    CGPoint c = _petView.center;
    _bubble.center = CGPointMake(c.x, c.y - _petView.bounds.size.height / 2 - _bubble.bounds.size.height / 2 - 2);
}

- (void)glideWithVelocity:(CGPoint)v {
    CGRect b = [self screenBounds];
    CGRect f = _petView.frame;
    CGPoint target = CGPointMake(f.origin.x + v.x * 0.085, f.origin.y + v.y * 0.085);
    target.x = MAX(0, MIN(target.x, b.size.width - f.size.width));
    target.y = MAX(0, MIN(target.y, b.size.height - f.size.height));
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.28 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        CGRect nf = s->_petView.frame;
        nf.origin = target;
        s->_petView.frame = nf;
        s->_animContainer.transform = CGAffineTransformIdentity;
    } completion:^(BOOL finished) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        [s savePosition];
        [s playLandSquash];
        [s evaluateDockAfterDrag];
    }];
}

- (void)settleDragTransform {
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:0.16 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        typeof(self) s = weakSelf;
        if (s != nil) s->_animContainer.transform = CGAffineTransformIdentity;
    } completion:^(BOOL finished) {
        typeof(self) s = weakSelf;
        if (s != nil) [s addBreathing];
    }];
}

- (void)playLandSquash {
    __weak typeof(self) weakSelf = self;
    [self pauseBreathing];
    [UIView animateKeyframesWithDuration:0.34 delay:0 options:0 animations:^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        [UIView addKeyframeWithRelativeStartTime:0.0 relativeDuration:0.35 animations:^{
            s->_animContainer.transform = CGAffineTransformMakeScale(0.94, 0.94);
        }];
        [UIView addKeyframeWithRelativeStartTime:0.35 relativeDuration:0.35 animations:^{
            s->_animContainer.transform = CGAffineTransformMakeScale(1.04, 1.04);
        }];
        [UIView addKeyframeWithRelativeStartTime:0.70 relativeDuration:0.30 animations:^{
            s->_animContainer.transform = CGAffineTransformIdentity;
        }];
    } completion:^(BOOL finished) {
        typeof(self) s = weakSelf;
        if (s != nil) [s addBreathing];
    }];
}

#pragma mark - Size (quad tap / menu / custom %)

- (NSArray<NSNumber *> *)sizePresets {
    return @[@50, @75, @100, @125, @150, @200, @250];
}

- (void)cycleScale {
    CGFloat curPct = round([self savedScale] * 100.0);
    NSArray<NSNumber *> *presets = [self sizePresets];
    CGFloat next = presets.firstObject.doubleValue;
    for (NSNumber *n in presets) {
        if (n.doubleValue > curPct + 1) { next = n.doubleValue; break; }
    }
    [self setScalePercent:next announce:YES];
}

/// Sets the pet size to `pct` percent (30 – 300), keeping its centre in place.
- (void)setScalePercent:(CGFloat)pct announce:(BOOL)announce {
    pct = MAX(30.0, MIN(300.0, pct));
    CGRect old = _petView.frame;
    CGPoint c = CGPointMake(CGRectGetMidX(old), CGRectGetMidY(old));
    [[NSUserDefaults standardUserDefaults] setDouble:pct / 100.0 forKey:kScaleKey];
    [self applyScale];
    CGRect b = [self screenBounds];
    CGRect f = _petView.frame;
    f.origin = CGPointMake(c.x - f.size.width / 2, c.y - f.size.height / 2);
    f.origin.x = MAX(0, MIN(f.origin.x, b.size.width - f.size.width));
    f.origin.y = MAX(0, MIN(f.origin.y, b.size.height - f.size.height));
    _petView.frame = f;
    if ([self isDocked] && [self autoDockOn]) {
        _petView.frame = [self dockFrameForEdge:_dockEdge full:!_dockPeeked];
    }
    [self savePosition];
    [self restoreStatePose];
    if (announce) [self showBubble:[NSString stringWithFormat:@"体型 %.0f%%", pct] duration:1.5];
}

#pragma mark - Activities (eat / rope / lion dance / dance / drink / read / stroll)

- (BOOL)hapticsOn {
    id v = [[NSUserDefaults standardUserDefaults] objectForKey:kHapticsKey];
    return v == nil ? YES : [v boolValue];
}

- (BOOL)needsFeeding {
    NSTimeInterval last = [[NSUserDefaults standardUserDefaults] doubleForKey:kLastFedKey];
    if (last <= 0) return NO;
    return (CFAbsoluteTimeGetCurrent() - last) > 3 * 3600;   // 3 小时没喂 → 会喊饿
}

- (void)applyPassthroughState {
    BOOL on = [[NSUserDefaults standardUserDefaults] boolForKey:@"crosspet.passthrough"];
    _petView.alpha = on ? 0.5 : 1.0;
}

- (NSString *)cp_foodLineForName:(NSString *)name {
    NSDictionary *pool = @{
        @"eat":   @[@"干饭啦！吧唧吧唧～", @"好吃！还要一口～", @"嗷呜一大口！"],
        @"drink": @[@"奶茶续命～🧋", @"咕嘟咕嘟，甜的～"],
        @"snack": @[@"点心最好吃了～", @"啊呜～谢谢投喂！"],
        @"water": @[@"咕嘟咕嘟喝水水～", @"补水完成，状态满满！"],
    };
    NSArray *lines = pool[name] ?: @[@"谢谢投喂～"];
    return lines[arc4random_uniform((uint32_t)lines.count)];
}

- (void)feedPet {
    [self feedPetWithName:@"eat"];
}

- (void)feedPetWithName:(NSString *)name {
    if (name.length == 0) name = @"eat";
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setDouble:CFAbsoluteTimeGetCurrent() forKey:kLastFedKey];
    NSString *fid = [self charIdForInfo:self.currentModel];
    [[CPPetProgress shared] recordMealForCharacter:fid];
    [[CPPetExtras shared] applyFeedForCharacter:fid];
    if ([name isEqualToString:@"water"]) {
        [[CPPetProgress shared] recordWaterForCharacter:fid];
        [[CPPetExtras shared] applyRestForCharacter:fid];
    }
    [self showBubble:[self cp_foodLineForName:name] duration:2.0 force:YES];
    [self runActivityNamed:name];
}

- (void)runActivityNamed:(NSString *)name {
    if (_menuPresented || _window.hidden || name.length == 0) return;
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    _lastInteraction = now;
    if (_state == CPPetStateSleeping) [self wakeUp];

    NSString *charId = [self charIdForInfo:self.currentModel];
    NSString *pose = @"idle";
    NSTimeInterval dur = 4.0;
    if ([name isEqualToString:@"eat"]) {
        pose = [self cp_hasFrame:@"happy" forChar:charId] ? @"happy" : @"idle";
        dur = 4.2;
    } else if ([name isEqualToString:@"rope"]) {
        pose = @"idle"; dur = 4.4;
    } else if ([name isEqualToString:@"lion"]) {
        if ([self cp_hasFrame:@"fest_newyear" forChar:charId]) pose = @"fest_newyear";
        else if ([self cp_hasFrame:@"fest_spring" forChar:charId]) pose = @"fest_spring";
        else pose = [self cp_hasFrame:@"happy" forChar:charId] ? @"happy" : @"idle";
        dur = 4.6;
    } else if ([name isEqualToString:@"dance"]) {
        pose = @"hum"; dur = 4.2;
    } else if ([name isEqualToString:@"drink"]) {
        pose = @"drink"; dur = 3.8;
    } else if ([name isEqualToString:@"read"]) {
        pose = @"reading"; dur = 4.2;
    } else if ([name isEqualToString:@"stroll"]) {
        pose = @"running"; dur = 4.4;
    } else if ([name isEqualToString:@"sing"]) {
        pose = @"hum"; dur = 4.2;
    } else if ([name isEqualToString:@"roll"]) {
        pose = [self cp_hasFrame:@"happy" forChar:charId] ? @"happy" : @"idle";
        dur = 4.0;
    } else if ([name isEqualToString:@"stretch"]) {
        pose = @"stretch"; dur = 3.2;
    } else if ([name isEqualToString:@"yawn"]) {
        pose = @"yawn"; dur = 3.4;
    } else if ([name isEqualToString:@"write"]) {
        pose = @"writing"; dur = 4.2;
    } else if ([name isEqualToString:@"search"]) {
        pose = @"searching"; dur = 4.2;
    } else if ([name isEqualToString:@"daydream"]) {
        pose = @"thinking"; dur = 4.6;
    } else if ([name isEqualToString:@"snack"]) {
        pose = [self cp_hasFrame:@"happy" forChar:charId] ? @"happy" : @"idle";
        dur = 3.8;
    } else if ([name isEqualToString:@"water"]) {
        pose = @"drink"; dur = 3.2;
    } else if ([name isEqualToString:@"jump"]) {
        pose = @"idle"; dur = 3.0;
    } else if ([name isEqualToString:@"spin"]) {
        pose = @"idle"; dur = 3.6;
    } else if ([name isEqualToString:@"wave"]) {
        pose = [self cp_hasFrame:@"happy" forChar:charId] ? @"happy" : @"idle"; dur = 3.4;
    } else if ([name isEqualToString:@"proud"]) {
        pose = @"proud"; dur = 3.6;
    } else if ([name isEqualToString:@"puffed"]) {
        pose = @"puffed"; dur = 3.0;
    } else if ([name isEqualToString:@"sulk"]) {
        pose = @"sulk"; dur = 3.4;
    } else if ([name isEqualToString:@"dizzy"]) {
        pose = @"dizzy"; dur = 3.2;
    } else if ([name isEqualToString:@"think"]) {
        pose = @"thinking"; dur = 4.2;
    } else if ([name isEqualToString:@"lie"]) {
        pose = @"sleeping"; dur = 5.0;
    }

    // activity line: the character's own line for this activity first, then the shared extra pool
    CPCharacterInfo *ci = [CPCharacterCatalog infoForId:charId];
    NSArray<NSString *> *pool = ci != nil ? ci.lines[name] : nil;
    NSString *line = (pool.count > 0) ? pool[arc4random_uniform((uint32_t)pool.count)] : [CPCharacterCatalog randomExtraLineForKey:name];
    if (line.length == 0) line = [self lineForPose:pose extraKey:nil];
    [self setTempPose:pose duration:dur bubble:line];
    _activityName = [name copy];
    [self startActivityMotion:name duration:dur];

    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(dur * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        s->_activityName = nil;
        [s stopActivityMotion];
        if ([name isEqualToString:@"eat"]) {
            NSString *fl = [s lineForPose:@"happy" extraKey:@"feed_done"];
            if (fl.length > 0) [s showBubble:fl duration:2.2];
        }
    });
}

- (void)startActivityMotion:(NSString *)name duration:(NSTimeInterval)dur {
    if (_animContainer == nil) return;
    [self pauseBreathing];
    [_animContainer.layer removeAnimationForKey:@"cp.activity"];
    [_animContainer.layer removeAnimationForKey:@"cp.activity2"];
    _animContainer.transform = CGAffineTransformIdentity;
    CALayer *layer = _animContainer.layer;

    if ([name isEqualToString:@"rope"]) {           // 跳绳：上下蹦 + 落地压扁
        NSInteger hops = 12;
        NSMutableArray *vals = [NSMutableArray array];
        for (NSInteger i = 0; i < hops; i++) { [vals addObject:@0.0]; [vals addObject:@(-20.0)]; [vals addObject:@(-26.0)]; [vals addObject:@(-20.0)]; }
        [vals addObject:@0.0];
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        a.values = vals;
        a.duration = dur;
        a.calculationMode = kCAAnimationLinear;
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"dance"] || [name isEqualToString:@"lion"]) {   // 摇摆
        NSString *key = [name isEqualToString:@"lion"] ? @"transform.rotation.z" : @"transform.rotation.z";
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:key];
        a.values = @[@(-0.12), @(0.12), @(-0.12), @(0.12), @(0.0)];
        a.duration = 0.7;
        a.repeatCount = (float)(dur / 0.7);
        a.autoreverses = NO;
        [layer addAnimation:a forKey:@"cp.activity"];
        if ([name isEqualToString:@"lion"]) {
            CAKeyframeAnimation *b = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
            b.values = @[@0.0, @(-12.0), @0.0, @(-12.0), @0.0];
            b.duration = 0.55;
            b.repeatCount = (float)(dur / 0.55);
            [layer addAnimation:b forKey:@"cp.activity2"];
        }
    } else if ([name isEqualToString:@"sing"]) {     // 唱歌：轻轻点头
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        a.values = @[@0.0, @(-6.0), @0.0, @(-6.0), @0.0];
        a.duration = 0.8;
        a.repeatCount = (float)(dur / 0.8);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"roll"]) {     // v1.22 打滚：左右大幅度晃动，不再倒立
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
        a.values = @[@0.0, @(-0.28), @(0.28), @(-0.22), @(0.22), @0.0];
        a.duration = 0.85;
        a.repeatCount = MAX(1.0f, floorf((float)(dur / 0.85)));
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"eat"] || [name isEqualToString:@"snack"]) {      // 干饭/点心：等比微弹不压扁
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.scale"];
        a.values = @[@1.0, @0.96, @1.03, @0.96, @1.0];
        a.duration = 0.5;
        a.repeatCount = (float)(dur / 0.5);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"jump"]) {     // 蹦蹦跳
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        a.values = @[@0.0, @(-26.0), @(-30.0), @(-26.0), @0.0, @(4.0), @0.0];
        a.duration = 0.64;
        a.repeatCount = (float)(dur / 0.64);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"spin"]) {     // v1.22 转圈圈：绕 Y 轴翻面，不倒立
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.y"];
        a.values = @[@0.0, @(M_PI), @(2 * M_PI)];
        a.duration = 0.75;
        a.repeatCount = MAX(1.0f, floorf((float)(dur / 0.75)));
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"wave"]) {     // 挥挥手
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
        a.values = @[@0.0, @(7.0), @(-7.0), @(7.0), @(-7.0), @0.0];
        a.duration = 0.6;
        a.repeatCount = (float)(dur / 0.6);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"proud"]) {    // 骄傲
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.y"];
        a.values = @[@0.0, @(-8.0), @0.0];
        a.duration = 0.9;
        a.repeatCount = (float)(dur / 0.9);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"puffed"] || [name isEqualToString:@"sulk"]) {   // 气鼓鼓/委屈
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
        a.values = @[@0.0, @0.06, @-0.06, @0.06, @-0.06, @0.0];
        a.duration = 0.5;
        a.repeatCount = (float)(dur / 0.5);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"dizzy"]) {    // 头晕：晃
        CAKeyframeAnimation *a = [CAKeyframeAnimation animationWithKeyPath:@"transform.rotation.z"];
        a.values = @[@-0.18, @0.18, @-0.18, @0.18, @0.0];
        a.duration = 0.55;
        a.repeatCount = (float)(dur / 0.55);
        [layer addAnimation:a forKey:@"cp.activity"];
    } else if ([name isEqualToString:@"stroll"]) {   // 散步：来回走一段
        UIView *host = _petView.superview;
        if (host != nil) {
            CGRect b = [self screenBounds];
            CGRect f = _petView.frame;
            CGFloat leftTarget = MAX(0, MIN(f.origin.x - 110, b.size.width - f.size.width));
            CGFloat rightTarget = MAX(0, MIN(f.origin.x + 110, b.size.width - f.size.width));
            CGFloat target = (f.origin.x > b.size.width / 2) ? leftTarget : rightTarget;
            __weak typeof(self) weakSelf = self;
            [UIView animateKeyframesWithDuration:dur delay:0 options:0 animations:^{
                typeof(self) s = weakSelf; if (s == nil) return;
                [UIView addKeyframeWithRelativeStartTime:0.0 relativeDuration:0.5 animations:^{
                    CGRect nf = s->_petView.frame; nf.origin.x = target; s->_petView.frame = nf;
                }];
                [UIView addKeyframeWithRelativeStartTime:0.5 relativeDuration:0.5 animations:^{
                    CGRect nf = s->_petView.frame; nf.origin.x = f.origin.x; s->_petView.frame = nf;
                }];
            } completion:nil];
        }
    }
}

- (void)stopActivityMotion {
    [_animContainer.layer removeAnimationForKey:@"cp.activity"];
    [_animContainer.layer removeAnimationForKey:@"cp.activity2"];
    _animContainer.transform = CGAffineTransformIdentity;
    [self savePosition];
    [self addBreathing];
}

#pragma mark - Pat reactions (streak → puffed → sulk → forgive)

// Meal XP and the daily bonus can cross a level in the same gesture.
- (void)interactionXP:(NSNotification *)n {
    if (![n.object isEqual:[self charIdForInfo:self.currentModel]]) return;
    [self refreshLevelBadge];
    if (!_pendingRewardPet || ![_pendingRewardPet isEqual:n.object]) {
        _pendingRewardPet = [n.object copy];
        _pendingLevels = [NSMutableArray array];
        _pendingXP = 0;
    }
    _pendingXP += [n.userInfo[@"reward"] integerValue];
    [_pendingLevels addObjectsFromArray:n.userInfo[@"levels"]];
    if (!_pendingXP && !_pendingLevels.count) return;
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(showInteractionReward) object:nil];
    [self performSelector:@selector(showInteractionReward) withObject:nil afterDelay:0.5];
}
- (void)showInteractionReward {
    NSString *cid = _pendingRewardPet;
    _pendingRewardPet = nil;
    if (![cid isEqual:[self charIdForInfo:self.currentModel]] || _window.hidden || _menuPresented) return;
    NSMutableArray *lines = [NSMutableArray array];
    if (_pendingXP) [lines addObject:[NSString stringWithFormat:@"委托完成 +%ld XP",(long)_pendingXP]];
    if (_pendingLevels.count) {
        [self showLevelBadgeTemporarily];
        [lines addObject:[[CPPetProgress shared] levelUpRewardTextForLevels:_pendingLevels character:cid]];
    }
    if (lines.count) [self showBubble:[lines componentsJoinedByString:@"\n"] duration:3 force:YES];
}

- (void)doPat {
    [[CPPetExtras shared] applyPatForCharacter:[self charIdForInfo:self.currentModel]];
    if ([self maybeGreetByTimeOfDay]) return;          // first pat in a new time slot: say hello first
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    if (_sulkUntil > now) {                              // petted while sulking → coax → forgive
        _sulkUntil = 0;
        _patCount = 0;
        _patWindow = 0;
        [self setTempPose:@"coaxed" duration:1.2 bubble:nil];
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            typeof(self) s = weakSelf;
            if (s == nil) return;
            [s setTempPose:@"forgiven" duration:1.8 bubble:[s lineForPose:@"forgiven" extraKey:@"forgive"]];
        });
        return;
    }
    if (now - _patWindow > 2.2) _patCount = 0;
    _patWindow = now;
    _patCount += 1;
    if (_patCount >= 5) {                                // too much poking → turn away
        _patCount = 0;
        _sulkUntil = now + 6.0;
        [self setTempPose:@"sulk" duration:2.8 bubble:[self lineForPose:@"sulk" extraKey:@"angry"]];
        return;
    }
    if (_patCount == 3) {                                // third pat in a row → puffed cheeks
        [self setTempPose:@"puffed" duration:1.4 bubble:[self lineForPose:@"annoyed" extraKey:@"angry"]];
        return;
    }
    [self setTempPose:@"pat" duration:1.5 bubble:[self lineForPose:@"pat" extraKey:nil]];
    if ([self hapticsOn]) {
        UIImpactFeedbackGenerator *h = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [h impactOccurred];
    }
}

// v1.20: 连戳彩蛋
- (void)triggerDizzyEgg {
    CAKeyframeAnimation *shake = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
    shake.values = @[@0, @-8, @8, @-6, @6, @-3, @3, @0];
    shake.duration = 0.42;
    [_animContainer.layer addAnimation:shake forKey:@"cp.dizzy"];
    [[CPPetExtras shared] recordEvent:@"连戳5次把我戳晕了" forCharacter:[self charIdForInfo:self.currentModel]];
    if ([self hapticsOn]) {
        UIImpactFeedbackGenerator *h = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        [h impactOccurred];
    }
    [self showBubble:@"别戳啦 晕乎乎～" duration:2.0];
}

#pragma mark - v1.20 持续模式

- (void)toggleDanceMode {
    NSString *cid = [self charIdForInfo:self.currentModel];
    if (!_danceMode && ![[CPPetProgress shared] isFeatureUnlocked:@"dance" forCharacter:cid]) {
        [self showBubble:[NSString stringWithFormat:@"Lv.%ld 解锁「一直跳舞」哦～", (long)[[CPPetProgress shared] requiredLevelForFeature:@"dance"]] duration:2.4];
        return;
    }
    _danceMode = !_danceMode;
    if (_danceMode) {
        CABasicAnimation *rock = [CABasicAnimation animationWithKeyPath:@"transform.rotation.z"];
        rock.fromValue = @(-0.12);
        rock.toValue = @(0.12);
        rock.duration = 0.26;
        rock.autoreverses = YES;
        rock.repeatCount = HUGE_VALF;
        [_animContainer.layer addAnimation:rock forKey:@"cp.danceMode"];
        [self showBubble:@"蹦迪模式开启～" duration:2.2];
    } else {
        [_animContainer.layer removeAnimationForKey:@"cp.danceMode"];
        [self showBubble:@"停下来歇会儿" duration:2.0];
    }
}

- (void)toggleRoamMode {
    NSString *cid = [self charIdForInfo:self.currentModel];
    if (!_roamMode && ![[CPPetProgress shared] isFeatureUnlocked:@"roam" forCharacter:cid]) {
        [self showBubble:[NSString stringWithFormat:@"Lv.%ld 解锁「自由漫步」哦～", (long)[[CPPetProgress shared] requiredLevelForFeature:@"roam"]] duration:2.4];
        return;
    }
    _roamMode = !_roamMode;
    if (_roamMode) _nextRoam = 0;   // 马上开始逛
    [self showBubble:(_roamMode ? @"自由漫步模式开启～" : @"我就在这儿待着") duration:2.2];
}

- (void)toggleSleepMode {
    _sleepMode = !_sleepMode;
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    if (_sleepMode) {
        [self showBubble:@"晚安，我去打个盹儿～" duration:2.4];
        [self enterState:CPPetStateSleeping at:now];
    } else {
        [self wakeUp];
    }
}

- (void)maybeDropCoin {
    if (arc4random_uniform(100) >= 30) return;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSInteger coins = [ud integerForKey:@"crosspet.coins"] + 1;
    [ud setInteger:coins forKey:@"crosspet.coins"];
    UIView *host = _window.rootViewController.view;
    if (host == nil) return;
    UILabel *coin = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 72, 30)];
    coin.text = @"🪙 +1";
    coin.font = [UIFont boldSystemFontOfSize:14];
    coin.textAlignment = NSTextAlignmentCenter;
    coin.textColor = [UIColor colorWithRed:0.98 green:0.72 blue:0.22 alpha:1];
    CGPoint pc = _petView.center;
    coin.center = CGPointMake(pc.x, pc.y - _petView.bounds.size.height / 2 - 12);
    [host addSubview:coin];
    [UIView animateWithDuration:0.9 animations:^{
        coin.center = CGPointMake(coin.center.x, coin.center.y - 48);
        coin.alpha = 0;
    } completion:^(BOOL finished) {
        [coin removeFromSuperview];
    }];
}

- (void)doBodyPoke {
    NSString *line = [self lineForPose:@"surprised" extraKey:@"poke"];
    [self setTempPose:@"surprised" duration:0.9 bubble:line];
    [self maybeDropCoin];
}

- (void)doFootPoke {
    NSString *line = [self lineForPose:@"annoyed" extraKey:@"poke"];
    [self setTempPose:@"annoyed" duration:1.2 bubble:line];
    [self maybeDropCoin];
}

// v1.14: 双指在宠物头上画圈 → 划圈摸头
- (void)cancelCatch {
    if (!_catchBall) return;
    UIView *old = _catchBall;
    _catchBall = nil;
    [old.layer removeAllAnimations];
    [old removeFromSuperview];
    [_flipContainer.layer removeAnimationForKey:@"cp.catch"];
}

- (void)catchBall:(CGFloat)dx {
    if (_catchBall || _menuPresented || _window.hidden || _dockPeeked || _state == CPPetStateSleeping || _roaming) return;
    UIView *host = _petView.superview;
    if (!host) return;
    CGPoint origin = _petView.center;
    CGFloat dir = dx > 0 ? 1 : -1;
    CGFloat room = dir > 0 ? host.bounds.size.width-origin.x : origin.x;
    if (room < 74) dir = -dir;
    room = dir > 0 ? host.bounds.size.width-origin.x : origin.x;
    CGFloat reach = MIN(112, room-24);
    if (reach < 30) return;
    BOOL reduced = UIAccessibilityIsReduceMotionEnabled();
    if (reduced) reach = 12;
    CGFloat distance = dir * reach;
    UIView *ball = [[UIView alloc] initWithFrame:CGRectMake(0,0,16,16)];
    _catchBall = ball;
    ball.userInteractionEnabled = NO;
    ball.backgroundColor = UIColor.systemOrangeColor;
    ball.layer.borderWidth = 1.6;
    ball.layer.borderColor = UIColor.whiteColor.CGColor;
    ball.layer.cornerRadius = 8;
    ball.center = origin;
    [host addSubview:ball];
    NSTimeInterval dur = reduced ? 0.28 : 1.12;
    [self setTempPose:@"running" duration:dur+0.05 bubble:nil];
    CAKeyframeAnimation *run = [CAKeyframeAnimation animationWithKeyPath:@"position.x"];
    run.additive = YES;
    run.values = @[@0,@0,@(distance),@(distance),@0];
    run.keyTimes = @[@0,@0.15,@0.55,@0.65,@1];
    run.duration = dur;
    [_flipContainer.layer addAnimation:run forKey:@"cp.catch"];
    __weak typeof(self) weak = self;
    [UIView animateKeyframesWithDuration:dur delay:0 options:UIViewKeyframeAnimationOptionAllowUserInteraction animations:^{
        [UIView addKeyframeWithRelativeStartTime:0 relativeDuration:0.23 animations:^{
            ball.center = CGPointMake(origin.x+distance*0.6, MAX(12, origin.y-(reduced?0:36)));
        }];
        [UIView addKeyframeWithRelativeStartTime:0.23 relativeDuration:0.22 animations:^{
            ball.center = CGPointMake(origin.x+distance, origin.y+6);
        }];
        [UIView addKeyframeWithRelativeStartTime:0.55 relativeDuration:0.1 animations:^{ ball.alpha = 0; }];
    } completion:^(BOOL finished) {
        typeof(self) s = weak;
        if (!s || s->_catchBall != ball) return;
        [s cancelCatch];
        if (!finished || s->_menuPresented || s->_window.hidden) return;
        [[CPPetExtras shared] applyPlayForCharacter:[s charIdForInfo:s.currentModel]];
        [s setTempPose:@"happy" duration:1.6 bubble:nil];
        if ([s hapticsOn]) [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    }];
}

- (void)onPatCircle:(UIPanGestureRecognizer *)g {
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    if (_dockPeeked) return;
    CGPoint delta = [g translationInView:_petView.superview];
    if (g.state == UIGestureRecognizerStateBegan) {
        _twoFingerStart = CACurrentMediaTime();
        _circleDone = NO;
        _maxSwipeY = 0;
    }
    _maxSwipeY = MAX(_maxSwipeY, fabs(delta.y));
    if (g.state == UIGestureRecognizerStateEnded && CPShouldCatch(delta.x, _maxSwipeY, CACurrentMediaTime()-_twoFingerStart, _circleDone)) {
        [self catchBall:delta.x];
        return;
    }
    CGPoint p = [g locationInView:_petView];
    CGPoint c = CGPointMake(_petView.bounds.size.width / 2, _petView.bounds.size.height * 0.35);
    CGFloat ang = atan2(p.y - c.y, p.x - c.x);
    if (g.state == UIGestureRecognizerStateBegan) {
        _patLastAngle = ang;
        _patCircleAccum = 0;
        return;
    }
    if (g.state == UIGestureRecognizerStateChanged) {
        CGFloat d = ang - _patLastAngle;
        while (d > M_PI) d -= 2 * M_PI;
        while (d < -M_PI) d += 2 * M_PI;
        _patLastAngle = ang;
        _patCircleAccum += d;
        if (fabs(_patCircleAccum) >= 2 * M_PI) {
            _circleDone = YES;
            [[CPPetExtras shared] applyPatForCharacter:[self charIdForInfo:self.currentModel]];
            _patCircleAccum = 0;
            [self setTempPose:@"coaxed" duration:1.6 bubble:[self lineForPose:@"pat" extraKey:nil]];
            if ([self hapticsOn]) {
                UIImpactFeedbackGenerator *h = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
                [h impactOccurred];
            }
            [self maybeDropCoin];
        }
    }
}

- (UIImage *)sparkDotImage {
    static UIImage *img = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(16, 16), NO, 0);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        [[UIColor whiteColor] setFill];
        CGContextFillEllipseInRect(ctx, CGRectMake(0, 0, 16, 16));
        img = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
    });
    return img;
}

// v1.14: 升级/成就时的小烟花（Mate-Engine particles 思路，CAEmitterLayer）
- (void)playFireworks {
    UIView *host = _window.rootViewController.view;
    if (host == nil) return;
    CAEmitterLayer *em = [CAEmitterLayer layer];
    em.emitterPosition = CGPointMake(_petView.center.x, _petView.center.y - _petView.bounds.size.height * 0.35);
    em.emitterSize = CGSizeMake(6, 6);
    em.emitterMode = kCAEmitterLayerOutline;
    em.emitterShape = kCAEmitterLayerCircle;
    em.renderMode = kCAEmitterLayerAdditive;
    NSArray<UIColor *> *colors = @[[UIColor colorWithRed:1 green:0.82 blue:0.25 alpha:1],
                                   [UIColor colorWithRed:1 green:0.45 blue:0.6 alpha:1],
                                   [UIColor colorWithRed:0.45 green:0.78 blue:1 alpha:1],
                                   [UIColor colorWithRed:0.65 green:0.9 blue:0.5 alpha:1]];
    UIImage *dot = [self sparkDotImage];
    NSMutableArray *cells = [NSMutableArray array];
    for (UIColor *c in colors) {
        CAEmitterCell *cell = [CAEmitterCell emitterCell];
        cell.birthRate = 55;
        cell.lifetime = 0.85;
        cell.lifetimeRange = 0.3;
        cell.velocity = 150;
        cell.velocityRange = 80;
        cell.emissionRange = M_PI * 2;
        cell.yAcceleration = 160;
        cell.scale = 0.05;
        cell.scaleRange = 0.03;
        cell.scaleSpeed = -0.04;
        cell.alphaSpeed = -1.2;
        cell.contents = (id)dot.CGImage;
        cell.color = c.CGColor;
        [cells addObject:cell];
    }
    em.emitterCells = cells;
    [host.layer addSublayer:em];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.18 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        em.birthRate = 0.0;
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [em removeFromSuperlayer];
    });
}

#pragma mark - Shake reaction (accelerometer)

- (void)startMotion {
    if (_motion == nil) _motion = [[CMMotionManager alloc] init];
    if (!_motion.accelerometerAvailable || _motion.accelerometerActive) return;
    _motion.accelerometerUpdateInterval = 0.08;
    __weak typeof(self) weakSelf = self;
    [_motion startAccelerometerUpdatesToQueue:[NSOperationQueue mainQueue]
                                  withHandler:^(CMAccelerometerData *data, NSError *error) {
        typeof(self) s = weakSelf;
        if (s == nil || data == nil) return;
        CMAcceleration a = data.acceleration;
        double mag = sqrt(a.x * a.x + a.y * a.y + a.z * a.z);
        [s handleAccelerationMagnitude:mag];
    }];
}

- (void)stopMotion {
    if (_motion != nil && _motion.accelerometerActive) [_motion stopAccelerometerUpdates];
}

- (void)handleAccelerationMagnitude:(double)mag {
    if (mag < 2.1) return;                         // ~1g at rest; 2.1g+ = a shake stroke
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    if (now - _lastShakeTime > 1.4) {              // a fresh shake stroke starts a new window
        _shakeHits = 0;
        _lastShakeTime = now;
        return;
    }
    if (now - _lastShakeTime < 0.14) return;       // debounce the same stroke
    _lastShakeTime = now;
    _shakeHits += 1;
    if (_shakeHits >= 3) {                         // 3 strokes inside 1.4 s → shaken
        _shakeHits = 0;
        [self onShaken];
    }
}

- (void)onShaken {
    if (_menuPresented) return;
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    _lastInteraction = now;
    if (_state == CPPetStateSleeping) [self wakeUp];
    _shakeRage += 1;
    if (_shakeRage >= 3) {
        [self setTempPose:@"annoyed" duration:2.4 bubble:[self lineForPose:@"annoyed" extraKey:@"angry"]];
    } else {
        [self setTempPose:@"dizzy" duration:1.9 bubble:[self lineForPose:@"dizzy" extraKey:@"shake"]];
    }
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(18 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s->_shakeRage > 0) s->_shakeRage -= 1;
    });
}

#pragma mark - Time-of-day greeting

- (NSString *)greetKeyForHour:(NSInteger)hour {
    if (hour >= 5 && hour < 11) return @"greet_morning";
    if (hour >= 11 && hour < 14) return @"greet_noon";
    if (hour >= 14 && hour < 17) return @"greet_afternoon";
    if (hour >= 17 && hour < 21) return @"greet_evening";
    if (hour >= 21) return @"greet_night";
    return @"greet_dawn";
}

/// Returns YES when a greeting pose/bubble was played.
- (NSString *)festivalPoseForToday {
    NSDate *now = [NSDate date];
    NSDateComponents *g = [[NSCalendar currentCalendar] components:NSCalendarUnitMonth | NSCalendarUnitDay fromDate:now];
    if (g.month == 1 && g.day == 1) return @"fest_newyear";
    NSCalendar *cn = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierChinese];
    NSDateComponents *c = [cn components:NSCalendarUnitMonth | NSCalendarUnitDay fromDate:now];
    if (c.month == 1 && c.day == 1) return @"fest_spring";
    return nil;
}

- (void)maybeShowDailySummary {
    if (_menuPresented || _window.hidden) return;
    NSInteger hour = [[NSCalendar currentCalendar] component:NSCalendarUnitHour fromDate:[NSDate date]];
    if (hour < 20) return;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    static NSDateFormatter *df = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ df = [[NSDateFormatter alloc] init]; df.dateFormat = @"yyyy-MM-dd"; });
    NSString *today = [df stringFromDate:[NSDate date]];
    if ([[ud stringForKey:@"crosspet.summary.day"] isEqualToString:today]) return;
    [ud setObject:today forKey:@"crosspet.summary.day"];
    CPPetExtras *ex = [CPPetExtras shared];
    NSString *cid = [self charIdForInfo:self.currentModel];
    NSArray<NSDictionary *> *qs = [ex dailyQuestsStatus];
    NSMutableArray *done = [NSMutableArray array];
    for (NSDictionary *q in qs) {
        if ([q[@"done"] boolValue]) [done addObject:q[@"title"]];
    }
    NSString *questText = done.count > 0 ? [done componentsJoinedByString:@"、"] : @"0 项完成";
    NSString *txt = [NSString stringWithFormat:@"📋 今日小结\n委托完成：%@\n状态：%@\n今日 token %ld",
                     questText, [ex statusSummaryForCharacter:cid],
                     (long)[[CPPetProgress shared] tokensTodayForCharacter:cid]];
    [self showBubble:txt duration:7.0 force:YES];
}

- (BOOL)maybeGreetByTimeOfDay {
    if (_menuPresented || _window.hidden || _state == CPPetStateWorking || _state == CPPetStateSleeping) return NO;
    NSInteger hour = [[NSCalendar currentCalendar] component:NSCalendarUnitHour fromDate:[NSDate date]];
    NSString *slot = [self greetKeyForHour:hour];
    // v1.25: 节庆自动换装（元旦 / 春节）
    NSString *cid = [self charIdForInfo:self.currentModel];
    NSString *fest = [self festivalPoseForToday];
    if (fest.length > 0 && [self cp_hasFrame:fest forChar:cid]) {
        static NSDateFormatter *fdf = nil;
        static dispatch_once_t fonce;
        dispatch_once(&fonce, ^{ fdf = [[NSDateFormatter alloc] init]; fdf.dateFormat = @"yyyy-MM-dd"; });
        NSString *fday = [fdf stringFromDate:[NSDate date]];
        NSString *fkey = [NSString stringWithFormat:@"%@_%@", fest, fday];
        NSString *savedFkey = [[NSUserDefaults standardUserDefaults] stringForKey:@"crosspet.festival.lastDay"];
        if ([fkey isEqualToString:savedFkey ?: @""] || [fkey isEqualToString:_greetSlot ?: @""]) {
            [self maybeShowDailySummary];
            return NO;
        }
        _greetSlot = [fkey copy];
        [[NSUserDefaults standardUserDefaults] setObject:fkey forKey:@"crosspet.festival.lastDay"];
        [self setTempPose:fest duration:3.4 bubble:nil];
        NSString *fline = [fest isEqualToString:@"fest_newyear"] ? @"新年快乐呀～🎆" : @"春节快乐，恭喜发财～🧧🎆";
        [self cp_playFireworksLarge:YES text:fline];
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf maybeShowDailySummary];
        });
        return YES;
    }
    if ([slot isEqualToString:_greetSlot ?: @""] && _greetSlot != nil) return NO;
    _greetSlot = [slot copy];
    NSString *line = [self lineForPose:slot extraKey:slot];
    [self setTempPose:slot duration:2.6 bubble:line];
    [self maybeShowDailySummary];
    return YES;
}

#pragma mark - v1.25 烟花

- (UIImage *)cp_sparkImageWithColor:(UIColor *)color {
    static NSMutableDictionary<NSString *, UIImage *> *cache = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSMutableDictionary dictionary]; });
    NSString *key = color.description;
    UIImage *img = cache[key];
    if (img != nil) return img;
    CGSize sz = CGSizeMake(18, 18);
    UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
    fmt.opaque = NO;
    UIGraphicsImageRenderer *r = [[UIGraphicsImageRenderer alloc] initWithSize:sz format:fmt];
    img = [r imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        CGContextRef cg = ctx.CGContext;
        CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
        NSArray *colors = @[(__bridge id)color.CGColor, (__bridge id)[color colorWithAlphaComponent:0].CGColor];
        CGFloat locs[] = {0.0, 1.0};
        CGGradientRef g = CGGradientCreateWithColors(cs, (__bridge CFArrayRef)colors, locs);
        if (g != NULL) {
            CGPoint c = CGPointMake(9, 9);
            CGContextDrawRadialGradient(cg, g, c, 0, c, 9, 0);
            CGGradientRelease(g);
        }
        CGColorSpaceRelease(cs);
    }];
    if (img != nil) cache[key] = img;
    return img;
}

- (NSString *)cp_fireworksLine {
    static NSArray<NSString *> *pool = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        pool = @[@"看我的烟花～🎆", @"咻——嘭！好看吗？", @"送你一场小烟花 ✨", @"嘭！心情也放晴啦～", @"烟花给你，要开心哦～"];
    });
    return pool[arc4random_uniform((uint32_t)pool.count)];
}

- (void)cp_playFireworksLarge:(BOOL)large text:(NSString *)text {
    UIView *host = _window.rootViewController.view;
    if (host == nil) return;
    CGPoint pt = CGPointMake(_petView.center.x, _petView.center.y - _petView.bounds.size.height * 0.40);
    CGRect b = host.bounds;
    pt.x = MAX(40, MIN(b.size.width - 40, pt.x));
    pt.y = MAX(90, MIN(b.size.height - 140, pt.y));

    CAEmitterLayer *em = [CAEmitterLayer layer];
    em.frame = host.bounds;
    em.emitterPosition = pt;
    em.emitterSize = CGSizeMake(3, 3);
    em.emitterShape = kCAEmitterLayerPoint;
    em.emitterMode = kCAEmitterLayerPoints;
    em.renderMode = kCAEmitterLayerAdditive;

    NSString *cid = [self charIdForInfo:self.currentModel];
    NSArray<UIColor *> *cols = @[CPThemeColorForChar(cid), UIColor.systemYellowColor,
                                 UIColor.systemPinkColor, UIColor.systemTealColor];
    NSMutableArray *cells = [NSMutableArray array];
    for (UIColor *c in cols) {
        CAEmitterCell *cell = [CAEmitterCell emitterCell];
        cell.birthRate = (float)(large ? 520 : 360);
        cell.lifetime = 1.15f;
        cell.lifetimeRange = 0.45f;
        cell.velocity = (large ? 240 : 150);
        cell.velocityRange = 110;
        cell.emissionRange = (CGFloat)(M_PI * 2);
        cell.yAcceleration = 60;
        cell.scale = 0.11;
        cell.scaleRange = 0.05;
        cell.scaleSpeed = -0.10;
        cell.alphaSpeed = -0.9;
        cell.alphaRange = 0.7;
        UIImage *sp = [self cp_sparkImageWithColor:c];
        if (sp != nil) cell.contents = (__bridge id)sp.CGImage;
        [cells addObject:cell];
    }
    em.emitterCells = cells;
    [host.layer addSublayer:em];
    __weak typeof(self) ws = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        em.birthRate = 0;
    });
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [em removeFromSuperlayer];
        (void)ws;
    });
    if (text.length > 0) [self showBubble:text duration:3.2 force:YES];
}

#pragma mark - Breathing

- (void)addBreathing {
    if (_animContainer == nil) return;
    _breathPaused = NO;
    _breathGen += 1;
    [self cycleBreathing:_breathGen];
}

// v1.11: 呼吸改成随机节拍——每次呼吸时长 2.4~4.6s，呼吸之间停 0.8~3.0s，不再是死板的 1.9s 循环
- (void)cycleBreathing:(NSInteger)gen {
    if (gen != _breathGen || _breathPaused || _animContainer == nil) return;
    NSTimeInterval dur = 2.4 + (arc4random_uniform(2201) / 1000.0);   // 2.4 ~ 4.6s
    NSTimeInterval gap = 0.8 + (arc4random_uniform(2201) / 1000.0);   // 0.8 ~ 3.0s
    CABasicAnimation *br = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    br.fromValue = @1.0;
    br.toValue = @1.022;
    br.duration = dur;
    br.autoreverses = YES;      // 一来一回 = 2*dur
    br.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
    [_animContainer.layer addAnimation:br forKey:@"cp.breath"];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((dur * 2 + gap) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf cycleBreathing:gen];
    });
}

- (void)pauseBreathing {
    _breathPaused = YES;
    _breathGen += 1;
    [_animContainer.layer removeAnimationForKey:@"cp.breath"];
}

#pragma mark - Menu

- (void)showMenu {
    [self cancelCatch];
    if (_window == nil || _menuPresented) return;
    // v1.24.4: 键盘弹着时打开面板 → 先把键盘收回去（不然面板只能挤在键盘上方那一截）
    UIView *inp = _activeInput;
    if (inp != nil && [inp isFirstResponder]) {
        [inp resignFirstResponder];
        _keyboardVisible = NO;
        _keyboardHeight = 0;
    }
    _menuPresented = YES;
    _window.modalActive = YES;
    CPPetModelInfo *info = self.currentModel;
    NSString *cid = [self charIdForInfo:info];
    UIView *host = _window.rootViewController.view;
    if (host == nil) return;
    if (!CGRectEqualToRect(host.frame, _window.bounds)) host.frame = _window.bounds;
    __weak typeof(self) weakSelf = self;
    [[CPPetMenu shared] presentInView:host
                                 info:info
                               charId:cid
                               manual:_manualChar
                             sizeText:[NSString stringWithFormat:@"%.0f%%", [self savedScale] * 100]
                          bottomInset:(_keyboardVisible ? _keyboardHeight : 0)
                               hungry:[self needsFeeding]
                            callbacks:^(NSString *action, id value) {
        [weakSelf handleMenuAction:action value:value];
    } onDismiss:^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        s->_menuPresented = NO;
        s->_window.modalActive = NO;
        s->_lastInteraction = CFAbsoluteTimeGetCurrent();
    }];
}

- (void)handleMenuAction:(NSString *)action value:(id)value {
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    if ([action isEqualToString:@"pat"]) {
        NSString *line = [self lineForPose:@"pat" extraKey:nil];
        [self setTempPose:@"pat" duration:1.5 bubble:line];
    } else if ([action isEqualToString:@"fireworks"]) {
        // v1.25.1: 烟花改到「玩耍」里
        [self cp_playFireworksLarge:NO text:[self cp_fireworksLine]];
    } else if ([action isEqualToString:@"greet"]) {
        NSString *line = [self lineForPose:@"happy" extraKey:@"switch"];
        CPCharacterInfo *ci = [CPCharacterCatalog infoForId:[self charIdForInfo:self.currentModel]];
        if (ci.greeting.length > 0) line = ci.greeting;
        [self setTempPose:@"happy" duration:1.8 bubble:line];
    } else if ([action isEqualToString:@"poke"]) {
        NSString *line = [self lineForPose:@"surprised" extraKey:@"poke"];
        if (line.length == 0) line = [self lineForPose:@"idle" extraKey:@"poke"];
        [self setTempPose:@"surprised" duration:0.9 bubble:line];
    } else if ([action isEqualToString:@"chat"]) {
        if (_sulkUntil > CFAbsoluteTimeGetCurrent()) {
            [self setTempPose:@"sulk" duration:1.8 bubble:@"哼…还在生气呢，先摸摸头或者喂点吃的再说。"];
            return;
        }
        CPCharacterInfo *ci = [CPCharacterCatalog infoForId:[self charIdForInfo:self.currentModel]];
        NSArray<NSString *> *pool = ci != nil ? ci.lines[@"idle"] : nil;
        NSString *line = pool.count > 0 ? pool[arc4random_uniform((uint32_t)pool.count)] : [CPCharacterCatalog randomExtraLineForKey:@"chat"];
        if (line.length == 0) line = [CPCharacterCatalog randomExtraLineForKey:@"chat"];
        line = [[CPPetProgress shared] applyNickname:line];
        if (line.length > 0) [self showBubble:line duration:2.6];
    } else if ([action isEqualToString:@"care_profile"]) {
        NSString *cid = [self charIdForInfo:self.currentModel];
        NSInteger coins = [[NSUserDefaults standardUserDefaults] integerForKey:@"crosspet.coins"];
        NSString *summary = [NSString stringWithFormat:@"%@\n金币 %ld",
                             [[CPPetProgress shared] progressSummaryForCharacter:cid], (long)coins];
        [self showBubble:summary duration:6.0];
    } else if ([action isEqualToString:@"fortune"]) {
        [self showBubble:[[CPPetProgress shared] dailyFortune] duration:4.0];



    } else if ([action isEqualToString:@"nickname"]) {
        [self promptNickname];
    } else if ([action isEqualToString:@"passthrough"]) {
        NSUserDefaults *udp = [NSUserDefaults standardUserDefaults];
        BOOL on = ![udp boolForKey:@"crosspet.passthrough"];
        [udp setBool:on forKey:@"crosspet.passthrough"];
        [self applyPassthroughState];
        [self showBubble:(on ? @"半透明模式：开（设置里可切回）" : @"半透明模式：关") duration:2.2];
    } else if ([action isEqualToString:@"ai_say"]) {
        [self aiSaySomething];

    } else if ([action isEqualToString:@"haptics"]) {
        BOOL on = [self hapticsOn];
        [[NSUserDefaults standardUserDefaults] setBool:!on forKey:kHapticsKey];
        [self showBubble:(!on ? @"震动反馈：开" : @"震动反馈：关") duration:1.6];
    } else if ([action isEqualToString:@"activity"]) {
        NSString *name = [value isKindOfClass:[NSString class]] ? (NSString *)value : @"";
        if ([name isEqualToString:@"random_food"]) {
            NSArray<NSString *> *pool = @[@"eat", @"drink", @"snack", @"water"];
            name = pool[arc4random_uniform((uint32_t)pool.count)];
        } else if ([name isEqualToString:@"random_play"]) {
            NSArray<NSString *> *pool = @[@"rope", @"lion", @"dance", @"sing", @"roll", @"stretch", @"yawn",
                                          @"stroll", @"read", @"write", @"search", @"daydream",
                                          @"jump", @"spin", @"wave", @"proud", @"puffed", @"sulk", @"dizzy", @"think", @"lie"];
            name = pool[arc4random_uniform((uint32_t)pool.count)];
        }
        if ([name isEqualToString:@"eat"] || [name isEqualToString:@"snack"] || [name isEqualToString:@"drink"] || [name isEqualToString:@"water"]) {
            [self feedPetWithName:name];
        } else {
            [[CPPetExtras shared] applyPlayForCharacter:[self charIdForInfo:self.currentModel]];
            [self runActivityNamed:name];
        }
    } else if ([action isEqualToString:@"feed"]) {
        [self feedPet];
    } else if ([action isEqualToString:@"play"]) {
        NSArray<NSString *> *pool = @[@"rope", @"lion", @"dance", @"stroll", @"drink", @"read"];
        [[CPPetExtras shared] applyPlayForCharacter:[self charIdForInfo:self.currentModel]];
        [self runActivityNamed:pool[arc4random_uniform((uint32_t)pool.count)]];
    } else if ([action isEqualToString:@"size"]) {
        if ([value isKindOfClass:[NSNumber class]]) [self setScalePercent:[(NSNumber *)value doubleValue] announce:YES];
        else [self cycleScale];
    } else if ([action isEqualToString:@"resetpos"]) {
        [self resetPosition];
        [self showBubble:@"回到老位置啦" duration:1.5];
    } else if ([action isEqualToString:@"hide30"]) {
        [self hideForSeconds:1800];
    } else if ([action isEqualToString:@"diag"]) {
        [self showBubble:[self diagnosticsText] duration:6.0];
    } else if ([action isEqualToString:@"char"]) {
        NSString *cid = [value isKindOfClass:[NSString class]] ? (NSString *)value : @"";
        _manualChar = cid.length > 0 ? [cid copy] : nil;
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        if (_manualChar != nil) [ud setObject:_manualChar forKey:kManualCharKey];
        else [ud removeObjectForKey:kManualCharKey];
        [self applyModel:self.currentModel announce:NO];
        [self showLevelBadgeTemporarily];
        CPCharacterInfo *ci = _manualChar != nil ? [CPCharacterCatalog infoForId:_manualChar] : nil;
        if (ci != nil) {
            [self setTempPose:@"happy" duration:1.6 bubble:ci.greeting.length > 0 ? ci.greeting : ci.name];
        } else {
            [self showBubble:@"好啦，跟着当前模型换形象～" duration:2.2];
        }
    } else if ([action isEqualToString:@"mood_checkin"]) {
        CPPetMoodLevel lv = (CPPetMoodLevel)[value integerValue];
        NSString *cid = [self charIdForInfo:self.currentModel];
        NSString *reply = [[CPPetExtras shared] recordMoodCheckIn:lv forCharacter:cid];
        [self showBubble:reply duration:4.5];
    } else if ([action isEqualToString:@"skin"]) {
        NSString *sid = [value isKindOfClass:[NSString class]] ? (NSString *)value : @"";
        NSString *cid = [self charIdForInfo:self.currentModel];
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        NSString *key = [NSString stringWithFormat:@"crosspet.skin.%@", cid ?: @""];
        NSString *nm = @"原版";
        if (sid.length > 0) {
            _skin = [sid copy];
            [ud setObject:_skin forKey:key];
            for (NSDictionary *sk in [CPCharacterCatalog skinsForCharacter:cid]) {
                if ([sk[@"id"] isEqualToString:sid]) { nm = sk[@"name"] ?: sid; break; }
            }
        } else {
            _skin = nil;
            [ud removeObjectForKey:key];
        }
        [self applyScale];
        [self restoreStatePose];
        [self showLevelBadgeTemporarily];
        [self showBubble:[NSString stringWithFormat:@"换上了「%@」～", nm] duration:2.4 force:YES];

    } else if ([action isEqualToString:@"daily_quests"]) {
        [self showBubble:[[CPPetExtras shared] dailyQuestsSummaryText] duration:5.0];
    } else if ([action isEqualToString:@"game_rps"]) {
        NSString *cid = [self charIdForInfo:self.currentModel];
        [[CPPetExtras shared] applyPlayForCharacter:cid];
        [self showBubble:[[CPPetExtras shared] playRPS:[value integerValue]] duration:3.5];
    } else if ([action isEqualToString:@"game_dice"]) {
        NSString *cid = [self charIdForInfo:self.currentModel];
        if (![[CPPetProgress shared] isFeatureUnlocked:@"dice" forCharacter:cid]) {
            [self showBubble:[NSString stringWithFormat:@"Lv.%ld 解锁「投骰子」哦～", (long)[[CPPetProgress shared] requiredLevelForFeature:@"dice"]] duration:2.4];
            return;
        }
        [self showBubble:[[CPPetExtras shared] rollDice] duration:3.0];
    } else if ([action isEqualToString:@"diary"]) {
        NSString *cid = [self charIdForInfo:self.currentModel];
        [self showBubble:[[CPPetExtras shared] diarySummaryForCharacter:cid] duration:5.5];
    } else if ([action isEqualToString:@"prompt_autotip"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id av = [ud objectForKey:@"crosspet.promptAutoTip"];
        BOOL on = (av == nil) ? YES : [av boolValue];
        [ud setBool:!on forKey:@"crosspet.promptAutoTip"];
        [self showBubble:(!on ? @"实时提示词建议：开" : @"实时提示词建议：关") duration:2.4];
    } else if ([action isEqualToString:@"chatter_level"]) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id v = [ud objectForKey:@"crosspet.chatterLevel"];
        NSInteger cur = (v != nil) ? [v integerValue] : 1;
        NSInteger next = (cur + 1) % 3;
        [ud setInteger:next forKey:@"crosspet.chatterLevel"];
        NSArray *names = @[@"安静", @"适中", @"话痨"];
        [self showBubble:[NSString stringWithFormat:@"话痨程度：%@", names[next]] duration:2.2];
    } else if ([action isEqualToString:@"game_coin"]) {
        [self showBubble:[[CPPetExtras shared] flipCoin] duration:3.0];
    } else if ([action isEqualToString:@"mode_dance"]) {
        [self toggleDanceMode];
    } else if ([action isEqualToString:@"mode_follow"]) {
        [self toggleRoamMode];
    } else if ([action isEqualToString:@"mode_sleep"]) {
        [self toggleSleepMode];
    }
}

// v1.15: 桌宠专属 AI 接口——复用 Minis 已配置的模型 provider 生成一句角色台词
- (void)aiSaySomething {
    @try {
        CPPetModelInfo *m = self.currentModel;
        CPPetProgress *prog = [CPPetProgress shared];
        NSString *cid = [self charIdForInfo:m] ?: @"unknown";
        CPCharacterInfo *ci = [CPCharacterCatalog infoForId:cid];
        NSString *name = ci != nil ? (ci.name ?: cid) : (cid ?: @"桌宠");
        NSString *nick = prog.nickname ?: @"你";
        NSDateFormatter *fmt = [[NSDateFormatter alloc] init];
        fmt.dateFormat = @"HH:mm";
        NSString *time = [fmt stringFromDate:[NSDate date]];
        NSString *persona = CPPersonaForCharacter(cid);
        CPPetExtras *ex = [CPPetExtras shared];
        NSString *attitude = [prog attitudePromptForCharacter:cid];
        NSString *mem = [ex recentEventsPromptForCharacter:cid];
        NSString *stats = [ex statusSummaryForCharacter:cid];
        NSString *sulkHint = (_sulkUntil > CFAbsoluteTimeGetCurrent()) ? @"你现在正在生闷气，语气要有点傲娇或冷淡，等对方哄你。" : @"";
        NSString *sys = [NSString stringWithFormat:@"%@\n%@\n\n你现在的身份是 Minis 里的桌宠「%@」，称呼用户为「%@」。请保持角色人设与当前关系阶段，只用一句很短的中文回话，不超过 45 个字，不要 markdown、不要加引号。", persona, attitude, name, nick];
        NSString *usr = [NSString stringWithFormat:@"现在是 %@，等级 Lv.%ld（%@），状态：%@。%@ %@ 用「%@」的口吻说一句现在想对我说的话。", time, (long)[prog levelForCharacter:cid], [prog stageNameForCharacter:cid], stats, mem, sulkHint, name];

        [[NSUserDefaults standardUserDefaults] setObject:@"bubble" forKey:@"crosspet.ai.lastStep"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self showBubble:@"嗯…让我想想…" duration:2.5];
        __weak typeof(self) weakSelf = self;
        [CPPetAI generateLineForModel:m system:sys user:usr completion:^(NSString *text, NSString *error) {
            typeof(self) s = weakSelf;
            if (s == nil) return;
            if (text.length > 0) {
                [s showBubble:text duration:4.0];
                return;
            }
            NSString *fallback = [s lineForPose:@"idle" extraKey:@"chat"];
            if (fallback.length == 0) fallback = [NSString stringWithFormat:@"（AI 没接通：%@）", error ?: @"未知原因"];
            [s showBubble:fallback duration:3.0];
        }];
    } @catch (id ex) {
        [[NSUserDefaults standardUserDefaults] setObject:@"exception" forKey:@"crosspet.ai.lastStep"];
        [[NSUserDefaults standardUserDefaults] synchronize];
        [self showBubble:@"AI 接口暂时没接通" duration:2.6];
    }
}

- (void)promptNickname {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"想让我怎么称呼你？"
                                                               message:@"台词里的 USERTAG 会替换成这个名字"
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField * _Nonnull tf) {
        tf.placeholder = @"比如：爸爸";
        tf.text = [CPPetProgress shared].nickname;
    }];
    __weak typeof(self) weakSelf = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull a) {
        NSString *n = ac.textFields.firstObject.text;
        [CPPetProgress shared].nickname = n.length > 0 ? n : nil;
        typeof(self) s = weakSelf;
        if (s != nil) {
            s->_window.modalActive = NO;
            s->_lastInteraction = CFAbsoluteTimeGetCurrent();
            [s showBubble:[NSString stringWithFormat:@"好嘞，%@！", [CPPetProgress shared].nickname] duration:2.2];
        }
    }]];
    _window.modalActive = YES;
    [_window.rootViewController presentViewController:ac animated:YES completion:nil];
}

- (void)hideForSeconds:(NSTimeInterval)seconds {
    _window.hidden = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        s->_window.hidden = NO;
        s->_lastInteraction = CFAbsoluteTimeGetCurrent();
        [s showBubble:@"我回来啦～" duration:2.0];
    });
}

- (NSString *)diagnosticsText {
    CPPetModelInfo *m = self.currentModel;
    if (m == nil) return @"还没读到模型配置";
    NSString *sid = m.sessionId.length > 8 ? [m.sessionId substringToIndex:8] : (m.sessionId ?: @"-");
    return [NSString stringWithFormat:@"CrossPet Minis v%@\n%@\n模型 %@\n角色 %@\n实例 %@ · %@\n来源 %@ · 会话 %@\n%@\nAI %@ · 步骤 %@",
            kPetVersion, m.shortLabel, m.modelId.length > 0 ? m.modelId : @"-", [self charIdForInfo:m],
            m.instanceLabel.length > 0 ? m.instanceLabel : @"-", m.providerType.length > 0 ? m.providerType : @"-",
            m.source ?: @"-", sid, [[CPPetProgress shared] progressSummaryForCharacter:[self charIdForInfo:m]],
            [CPPetAI describeProviderForModel:m], [self aiStepLine]];
}

- (NSString *)aiStepLine {
    NSString *step = [[NSUserDefaults standardUserDefaults] stringForKey:@"crosspet.ai.lastStep"];
    return step.length > 0 ? step : @"-";
}

#pragma mark - State machine

- (void)startTickTimer {
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    [self enterState:CPPetStateIdle at:_lastInteraction];
    __weak typeof(self) weakSelf = self;
    _tickTimer = [NSTimer timerWithTimeInterval:0.25 repeats:YES block:^(NSTimer *t) {
        [weakSelf tick];
    }];
    [[NSRunLoop mainRunLoop] addTimer:_tickTimer forMode:NSRunLoopCommonModes];
}

- (CPPetState)desiredStateAt:(NSTimeInterval)now {
    if (_sleepMode) return CPPetStateSleeping;
    if (_busyUntil > now) return CPPetStateWorking;
    if (_keyboardVisible || _typingUntil > now) return CPPetStateListening;
    if (now - _lastInteraction > 60) return CPPetStateSleeping;   // clawd-on-desk: 60 s idle → sleep sequence
    return CPPetStateIdle;
}

- (void)enterState:(CPPetState)state at:(NSTimeInterval)now {
    _state = state;
    _stateSinceTime = now;
    _tempPose = nil;
    switch (state) {
        case CPPetStateIdle:
            _nextBlink = now + 2.2 + arc4random_uniform(20) / 10.0;
            _nextFidget = now + 4.0 + arc4random_uniform(50) / 10.0;
            _nextIdleBubble = now + 30 + arc4random_uniform(45);
            _nextDaydream = now + 28 + arc4random_uniform(30);
            _nextAutoActivity = now + 100 + arc4random_uniform(140);
            _nextRoam = now + 25 + arc4random_uniform(45);
            [self setPose:@"idle"];
            break;
        case CPPetStateListening:
            _nextPoseRotate = now + 2.8;
            _peekPoseIndex = 0;
            [self setPose:@"listening"];
            if (arc4random_uniform(100) < 55) {
                NSString *l = [self lineForPose:@"listening" extraKey:@"peek"];
                if (l.length > 0) [self showBubble:l duration:2.4];
            }
            break;
        case CPPetStateWorking:
            _workPoseIndex = arc4random_uniform(2) ? 0 : 2;
            _nextPoseRotate = now + 3.5;
            [self restoreStatePose];
            if (arc4random_uniform(100) < 50) {
                NSString *l = [self lineForPose:@"thinking" extraKey:@"work"];
                if (l.length > 0) [self showBubble:l duration:2.4];
            }
            break;
        case CPPetStateSleeping: {
            // Sleep sequence (clawd-on-desk): yawn → doze → sleep, then zZz bubbles
            _sleepStage = 0;
            _nextZzz = now + 16 + arc4random_uniform(10);
            [self setPose:@"yawn"];
            __weak typeof(self) weakSelf = self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                typeof(self) s = weakSelf;
                if (s == nil || s->_state != CPPetStateSleeping || s->_tempPose != nil) return;
                s->_sleepStage = 1;
                [s setPose:@"tired"];
            });
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                typeof(self) s = weakSelf;
                if (s == nil || s->_state != CPPetStateSleeping || s->_tempPose != nil) return;
                s->_sleepStage = 2;
                [s setPose:@"sleeping"];
                if (arc4random_uniform(100) < 60) {
                    NSString *l = [s lineForPose:@"sleeping" extraKey:@"sleep"];
                    if (l.length > 0) [s showBubble:l duration:2.8];
                }
            });
            break;
        }
    }
}

- (void)wakeUp {
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    [self enterState:CPPetStateIdle at:_lastInteraction];
    NSString *l = [self lineForPose:@"idle" extraKey:@"wake"];
    [self setTempPose:@"stretch" duration:1.1 bubble:l];   // waking stretch (clawd's waking beat)
}

- (void)tick {
    if (_window == nil || _window.hidden || _menuPresented) return;
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    if (_tempPose != nil) {
        if (now < _tempPoseUntil) return;
        _tempPose = nil;
        CPPetState desired = [self desiredStateAt:now];
        if (desired != _state) [self enterState:desired at:now];
        else [self restoreStatePose];
        return;
    }
    CPPetState desired = [self desiredStateAt:now];
    if (desired != _state) [self enterState:desired at:now];
    switch (_state) {
        case CPPetStateIdle: [self tickIdle:now]; break;
        case CPPetStateListening: [self tickListening:now]; break;
        case CPPetStateWorking: [self tickWorking:now]; break;
        case CPPetStateSleeping: [self tickSleeping:now]; break;
        default: break;
    }
}

// v1.19: 自由漫步——自己挑个目标点，上下左右随机走过去
- (void)startFreeRoam {
    if (_roaming || _menuPresented || _window.hidden) return;
    if ([self isDocked] || _dockPeeked) return;
    CGRect b = [self screenBounds];
    CGRect f = _petView.frame;
    if (f.size.width < 10 || b.size.height < 100) return;
    CGFloat marginX = 6.0;
    CGFloat minY = 30.0, maxY = MAX(minY, b.size.height - f.size.height - 30.0);
    CGFloat maxX = MAX(marginX, b.size.width - f.size.width - marginX);
    CGPoint target = f.origin;
    CGFloat dist = 0;
    for (int tries = 0; tries < 6; tries++) {
        target.x = marginX + (CGFloat)arc4random_uniform((uint32_t)(MAX(1.0, maxX - marginX)));
        target.y = minY + (CGFloat)arc4random_uniform((uint32_t)(MAX(1.0, maxY - minY)));
        dist = hypot(target.x - f.origin.x, target.y - f.origin.y);
        if (dist > 55.0) break;
    }
    if (dist < 25.0) return;
    NSTimeInterval dur = MAX(0.9, MIN(5.2, dist / 130.0));
    _roaming = YES;
    CGFloat dx = target.x - f.origin.x;
    if (fabs(dx) > 6.0) {
        _facingX = (dx < 0) ? -1.0 : 1.0;
        _flipContainer.transform = CGAffineTransformMakeScale(_facingX, 1.0);
    }
    [self pauseBreathing];
    NSString *l = nil;
    if (arc4random_uniform(5) == 0) l = [self lineForPose:@"running" extraKey:@"stroll"];
    [self setTempPose:@"running" duration:dur + 0.25 bubble:l];
    __weak typeof(self) weakSelf = self;
    [UIView animateWithDuration:dur delay:0 options:UIViewAnimationOptionCurveLinear animations:^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        CGRect nf = s->_petView.frame;
        nf.origin = target;
        s->_petView.frame = nf;
    } completion:^(BOOL finished) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        if (!s->_roaming) return;
        s->_roaming = NO;
        if (finished) [s savePosition];
        [s addBreathing];
    }];
}

- (void)cancelRoamIfNeeded {
    if (!_roaming) return;
    _roaming = NO;
    CALayer *pl = _petView.layer.presentationLayer;
    if (pl != nil) {
        CGRect f = _petView.frame;
        f.origin = pl.frame.origin;
        _petView.frame = f;
    }
    [_petView.layer removeAllAnimations];
}

- (void)tickSleeping:(NSTimeInterval)now {
    if (_sleepStage < 2) return;
    if (now >= _nextZzz) {
        _nextZzz = now + 20 + arc4random_uniform(16);
        [self showBubble:@"zZz…" duration:2.0];
    }
}

- (void)onInputDidBegin:(NSNotification *)n {
    UIView *v = n.object;
    if (![v isKindOfClass:[UITextView class]] && ![v isKindOfClass:[UITextField class]]) return;
    if (v.window == _window) return;
    _activeInput = v;
}

- (void)onTextChanged:(NSNotification *)n {
    _typingUntil = CFAbsoluteTimeGetCurrent() + 2.2;
    _lastInteraction = CFAbsoluteTimeGetCurrent();
    // v1.25: 打字节奏小弹跳（BongoCat 式键击反应）
    NSTimeInterval tnow = CFAbsoluteTimeGetCurrent();
    if (_animContainer != nil && tnow - _lastTypeBounce > 0.18) {
        _lastTypeBounce = tnow;
        CABasicAnimation *b = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
        b.fromValue = @1.0;
        b.toValue = @1.04;
        b.duration = 0.08;
        b.autoreverses = YES;
        b.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        [_animContainer.layer addAnimation:b forKey:@"cp.typeBounce"];
    }
    UIView *v = n.object;
    if (([v isKindOfClass:[UITextView class]] || [v isKindOfClass:[UITextField class]]) && v.window != _window) {
        _activeInput = v;
    }
    // v1.23: 默认开启（可在菜单关掉）
    BOOL autoTipOn = YES;
    id atv = [[NSUserDefaults standardUserDefaults] objectForKey:@"crosspet.promptAutoTip"];
    if (atv != nil) autoTipOn = [atv boolValue];
    if (!autoTipOn || _promptOptimizing) return;
    [_promptDebounceTimer invalidate];
    _promptCheckGen += 1;
    NSInteger gen = _promptCheckGen;
    __weak typeof(self) weakSelf = self;
    _promptDebounceTimer = [NSTimer scheduledTimerWithTimeInterval:2.2 repeats:NO block:^(NSTimer *t) {
        [weakSelf checkPromptQualityWithGen:gen];
    }];
}

- (NSString *)cp_readTextFromInput:(UIView *)input {
    if ([input isKindOfClass:[UITextView class]]) return ((UITextView *)input).text ?: @"";
    if ([input isKindOfClass:[UITextField class]]) return ((UITextField *)input).text ?: @"";
    return @"";
}

- (void)cp_clearUndoIfIdle:(NSUndoManager *)m attempts:(NSInteger)n {
    if (m == nil || n <= 0) return;
    if (m.groupingLevel == 0) { [m removeAllActions]; return; }
    __weak typeof(self) ws = self;
    dispatch_async(dispatch_get_main_queue(), ^{ [ws cp_clearUndoIfIdle:m attempts:n - 1]; });
}

- (void)cp_writeText:(NSString *)text toInput:(UIView *)input {
    @try {
        if ([input isKindOfClass:[UITextView class]]) {
            UITextView *tv = (UITextView *)input;
            if (tv.markedTextRange != nil) [tv unmarkText];   // 结束 IME 组合，避免写回被覆盖
            tv.text = text;
            tv.selectedRange = NSMakeRange(tv.text.length, 0);
            if ([tv.delegate respondsToSelector:@selector(textViewDidChange:)]) {
                [tv.delegate textViewDidChange:tv];
            }
            [[NSNotificationCenter defaultCenter] postNotificationName:UITextViewTextDidChangeNotification object:tv];
            // 清掉旧文本留下的 undo 记录，否则按撤销会用越界 range 导致 NSRangeException（同 OpenMinis applyProgrammaticText）
            [self cp_clearUndoIfIdle:tv.undoManager attempts:8];
        } else if ([input isKindOfClass:[UITextField class]]) {
            UITextField *tf = (UITextField *)input;
            tf.text = text;
            [tf sendActionsForControlEvents:UIControlEventEditingChanged];
            [[NSNotificationCenter defaultCenter] postNotificationName:UITextFieldTextDidChangeNotification object:tf];
        }
    } @catch (id ex) {
        // ignore – 写回失败不影响用户原文本
    }
}

- (BOOL)isPetOverActiveInput {
    UIView *input = _activeInput;
    if (input == nil || input.window == nil || _window == nil || _petView == nil) return NO;
    CGRect inputInPetWin = [input convertRect:input.bounds toView:_window];
    CGRect hitZone = CGRectInset(inputInPetWin, -12.0, -12.0);
    return CGRectIntersectsRect(_petView.frame, hitZone);
}

- (void)checkPromptQualityWithGen:(NSInteger)gen {
    if (gen != _promptCheckGen || _promptOptimizing || _menuPresented) return;
    NSString *text = [[self cp_readTextFromInput:_activeInput] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (text.length < 8 || [text isEqualToString:_lastCheckedPrompt]) return;
    _lastCheckedPrompt = [text copy];
    NSString *snapshot = [text copy];
    NSString *sys = @"你是提示词评审助手。只针对用户输入里的原稿，用一句不超过28字的中文指出最值得补充的一点（目标 / 背景 / 约束 / 输出格式）。不要提出和原稿无关的新话题，不要评价、不要寒暄、不要举例。若已经很清晰，只回复：清晰。不要引号，不要 markdown。";
    __weak typeof(self) weakSelf = self;
    [CPPetAI generateLineForModel:self.currentModel system:sys user:text completion:^(NSString *tip, NSString *err) {
        typeof(self) s = weakSelf;
        if (s == nil || gen != s->_promptCheckGen || tip.length == 0) return;
        // 文字已经改了就丢弃过期建议
        NSString *nowText = [[s cp_readTextFromInput:s->_activeInput] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (![nowText isEqualToString:snapshot]) return;
        NSString *clean = [tip stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if ([clean isEqualToString:@"清晰"] || clean.length < 2) return;
        if (clean.length > 60) clean = [[clean substringToIndex:60] stringByAppendingString:@"…"];
        [s showBubble:[NSString stringWithFormat:@"小建议：%@", clean] duration:5.0 force:NO];
    }];
}

- (NSString *)cp_cleanOptimizerOutput:(NSString *)raw {
    NSString *t = [(raw ?: @"") stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    // 去掉 ``` 代码围栏
    if ([t hasPrefix:@"```"]) {
        NSRange nl = [t rangeOfString:@"\n"];
        if (nl.location != NSNotFound) t = [t substringFromIndex:nl.location + 1];
        t = [t stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if ([t hasSuffix:@"```"]) {
            t = [[t substringToIndex:t.length - 3] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        }
    }
    // 去掉「以下是优化后的提示词：」这类前言（只看第一行）
    static NSArray<NSString *> *prefixes = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        prefixes = @[@"以下是优化后的提示词", @"以下是优化后的", @"以下是优化过的提示词", @"以下是改写后的提示词",
                     @"这是优化后的提示词", @"优化后的提示词", @"优化后的prompt", @"优化后：", @"优化后:",
                     @"here is the optimized prompt", @"optimized prompt:", @"optimized prompt："];
    });
    NSString *firstTrim = t;
    NSString *rest = @"";
    NSRange nl = [t rangeOfString:@"\n"];
    if (nl.location != NSNotFound) {
        firstTrim = [t substringToIndex:nl.location];
        rest = [t substringFromIndex:nl.location + 1];
    }
    firstTrim = [firstTrim stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSCharacterSet *junk = [NSCharacterSet characterSetWithCharactersInString:@"：:。，, \t"];
    for (NSString *p in prefixes) {
        if (firstTrim.length < p.length) continue;
        NSRange r = [[firstTrim lowercaseString] rangeOfString:[p lowercaseString]];
        if (r.location != 0) continue;
        NSString *tail = [[firstTrim substringFromIndex:p.length] stringByTrimmingCharactersInSet:junk];
        NSString *restTrim = [rest stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (tail.length > 0 && restTrim.length > 0) t = [NSString stringWithFormat:@"%@\n%@", tail, restTrim];
        else if (tail.length > 0) t = tail;
        else t = restTrim;
        break;
    }
    // v1.26.1: 【待补充】最多保留 1 行，多余丢掉（防「优化完变成待补充清单」）
    NSMutableArray<NSString *> *keptLines = [NSMutableArray array];
    NSInteger phCount = 0;
    for (NSString *ln in [t componentsSeparatedByString:@"\n"]) {
        if ([ln rangeOfString:@"【待补充"].location != NSNotFound) {
            phCount += 1;
            if (phCount > 1) continue;
        }
        [keptLines addObject:ln];
    }
    return [[keptLines componentsJoinedByString:@"\n"] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

- (NSString *)cp_stripPlaceholderLines:(NSString *)text {
    NSMutableArray<NSString *> *kept = [NSMutableArray array];
    for (NSString *ln in [text componentsSeparatedByString:@"\n"]) {
        if ([ln rangeOfString:@"【待补充"].location != NSNotFound) continue;
        [kept addObject:ln];
    }
    return [[kept componentsJoinedByString:@"\n"] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

- (BOOL)handleDoubleTapPromptOptimizer {
    if (![self isPetOverActiveInput]) {
        if (_activeInput != nil) {
            [self showBubble:@"把我拖到输入框上再双击，就能帮你优化提示词～" duration:3.2 force:YES];
            return YES;
        }
        return NO;
    }
    if (_promptOptimizing) return YES;
    UIView *input = _activeInput;
    NSString *current = [self cp_readTextFromInput:input];
    if (_savedOriginalPrompt.length > 0 && _lastOptimizedPrompt.length > 0 && [current isEqualToString:_lastOptimizedPrompt]) {
        NSString *orig = _savedOriginalPrompt;
        _savedOriginalPrompt = nil;
        _lastOptimizedPrompt = nil;
        [self cp_writeText:orig toInput:input];
        [self showBubble:@"已还原成你写的原文啦" duration:3.2 force:YES];
        return YES;
    }
    NSString *trimmed = [current stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (trimmed.length < 2) {
        [self showBubble:@"输入框还是空的，先写点内容吧～" duration:2.8 force:YES];
        return YES;
    }
    _promptOptimizing = YES;
    _promptOptGen += 1;
    NSInteger ogen = _promptOptGen;
    _savedOriginalPrompt = [current copy];
    NSString *origSnapshot = [current copy];
    [self showBubble:@"正在帮你优化提示词…" duration:4.0 force:YES];
    NSString *sys = @"你是提示词优化器：把用户草稿改写成一份更清晰、可直接发送的提示词。\n"
        @"规则：\n"
        @"1. 只增不删：原稿里的目标、对象、数量、字段名、文件名、格式、约束、示例、先后顺序全部保留，不得删改、不得合并、不得用「等」概括。\n"
        @"2. 原稿里的步骤/清单按原顺序逐条编号保留，禁止合并、禁止减少步骤数。\n"
        @"3. 优化做法：把原稿没明说、但正常执行时本就该交代的东西，补成具体的一句话（例如：先定位原因再动手、给出修改后的完整文件、说明改了哪里），最多补 2–3 句，必须和原稿目标直接相关、具体可执行。\n"
        @"4. 严禁添加原稿没有涉及的内容：背景介绍、角色设定、客套话、示例答案、虚构数据/数字/库名/版本号/技术选型、注意事项、风险提示、免责声明、总结。\n"
        @"5. 禁止输出【待补充】清单：原稿虽然短但意思明确时，直接写成一句通顺的增强版就行；只有原稿完全没说做什么（例如只写了「帮我弄一下」）才写 1 个「【待补充：…】」，最多 1 个。\n"
        @"6. 语言、人称、口气跟随原稿（中文→中文，英文→英文）。\n"
        @"7. 长度贴着原稿走：原稿一句话，输出 1–3 句；通常不超过原稿的 2–3 倍，不要写成模板或长文。\n"
        @"8. 原稿是寒暄/闲聊/没有可执行任务时，原样输出，不要扩写。\n"
        @"9. 只输出最终提示词正文：不要「以下是优化后的提示词」之类的说明，不要 markdown 标题、代码块、引用；不得用省略号代替内容。";
    // v1.24: 输出上限按原文长度自适应（最低 1024，最高 4096），截断由 CPPetAI 自动加倍重试
    NSInteger optMaxTokens = (NSInteger)trimmed.length * 2 + 512;
    if (optMaxTokens < 1024) optMaxTokens = 1024;
    if (optMaxTokens > 4096) optMaxTokens = 4096;
    __weak typeof(self) weakSelf = self;
    [CPPetAI generateTextForModel:self.currentModel system:sys user:trimmed maxTokens:optMaxTokens completion:^(NSString *opt, NSString *err) {
        typeof(self) s = weakSelf;
        if (s == nil) return;
        if (ogen != s->_promptOptGen) return;   // 过期回调，丢弃
        s->_promptOptimizing = NO;
        NSString *clean = [s cp_cleanOptimizerOutput:opt];
        if (clean.length == 0) {
            s->_savedOriginalPrompt = nil;
            NSString *why = err.length > 0 ? err : @"模型没有返回内容";
            if (why.length > 40) why = [[why substringToIndex:40] stringByAppendingString:@"…"];
            [s showBubble:[NSString stringWithFormat:@"优化失败：%@", why] duration:4.0 force:YES];
            return;
        }
        if (![[s cp_readTextFromInput:input] isEqualToString:origSnapshot]) {
            s->_savedOriginalPrompt = nil;
            [s showBubble:@"你刚改了内容，先保留你的版本" duration:3.0 force:YES];
            return;
        }
        // v1.26.1: 去掉【待补充】占位后和原稿一模一样 → 等于没优化，别写回
        NSString *origTrim = [origSnapshot stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if ([[s cp_stripPlaceholderLines:clean] isEqualToString:origTrim]) {
            s->_savedOriginalPrompt = nil;
            s->_promptOptimizing = NO;
            [s showBubble:@"这句已经够清晰啦，先不动～" duration:3.4 force:YES];
            return;
        }
        s->_lastOptimizedPrompt = [clean copy];
        s->_lastCheckedPrompt = [clean copy];
        [s cp_writeText:clean toInput:input];
        [s showBubble:@"已优化 ✨ 不满意再双击我变回原文" duration:4.5 force:YES];
    }];
    return YES;
}

- (void)tickIdle:(NSTimeInterval)now {
    if (now >= _nextRoam && !_roaming && ![self isDocked] && !_dockPeeked) {
        _nextRoam = now + (_roamMode ? 8 + arc4random_uniform(12) : 45 + arc4random_uniform(70));
        [self startFreeRoam];
        return;
    }
    if (now >= _nextAutoActivity) {                 // 每 ~2–4 分钟自己找点事做（干饭/跳绳/舞狮/跳舞…）
        _nextAutoActivity = now + 120 + arc4random_uniform(180);
        NSArray<NSString *> *pool = @[@"rope", @"lion", @"dance", @"sing", @"stroll", @"drink", @"read", @"write", @"search", @"roll", @"jump", @"spin", @"wave", @"proud", @"dizzy", @"think", @"stretch", @"yawn", @"daydream", @"sulk", @"puffed"];
        [self runActivityNamed:pool[arc4random_uniform((uint32_t)pool.count)]];
        return;
    }
    if (now >= _nextBatteryCheck) {                  // v1.25: 低电量提醒（每 5 分钟检查，每小时最多提示一次）
        _nextBatteryCheck = now + 300;
        UIDevice *dev = UIDevice.currentDevice;
        dev.batteryMonitoringEnabled = YES;
        CGFloat lv = dev.batteryLevel;
        if (lv >= 0 && lv < 0.20 && now - _lastBatteryWarn > 3600) {
            _lastBatteryWarn = now;
            [self setTempPose:@"yawn" duration:1.6 bubble:[NSString stringWithFormat:@"电量只剩 %ld%% 啦，快去充电…", (long)round(lv * 100)]];
        }
    }
    if (now >= _nextHungryBubble && [self needsFeeding]) {
        _nextHungryBubble = now + 90;
        NSString *l = [self lineForPose:@"idle" extraKey:@"hungry"];
        if (l.length > 0) [self showBubble:l duration:2.6];
    }
    if (now >= _nextDaydream) {                      // v1.22: daydream 只换动作不弹气泡
        _nextDaydream = now + 45 + arc4random_uniform(45);
        NSArray<NSString *> *pool = @[@"reading", @"writing", @"searching", @"thinking", @"running", @"delegating", @"proud", @"surprised"];
        NSString *p = pool[arc4random_uniform((uint32_t)pool.count)];
        [self setTempPose:p duration:2.2 + arc4random_uniform(12) / 10.0 bubble:nil];
        return;
    }
    if (now >= _nextBlink) {
        _nextBlink = now + 2.2 + arc4random_uniform(30) / 10.0;
        [self setTempPose:@"idle-blink" duration:0.16 bubble:nil];
        return;
    }
    if (now >= _nextFidget) {
        _nextFidget = now + 4.5 + arc4random_uniform(60) / 10.0;
        NSArray<NSString *> *pool = @[@"idle-2", @"idle-3", @"hum", @"stretch", @"yawn", @"surprised", @"asking", @"listening", @"hum", @"stretch", @"yawn"];
        NSString *p = pool[arc4random_uniform((uint32_t)pool.count)];
        [self setTempPose:p duration:1.4 + arc4random_uniform(10) / 10.0 bubble:nil];
        return;
    }
    if (now >= _nextIdleBubble) {
        _nextIdleBubble = now + (90 + arc4random_uniform(90)) * [self chatterMultiplier];
        NSString *l = arc4random_uniform(2) ? [self lineForPose:@"idle" extraKey:@"idle"] : [self lineForPose:@"idle" extraKey:nil];
        if (l.length > 0) [self showBubble:l duration:3.8 force:NO];
    }
}

- (void)tickListening:(NSTimeInterval)now {
    if (now < _nextPoseRotate) return;
    _nextPoseRotate = now + 4.2 + arc4random_uniform(20) / 10.0;
    NSArray<NSString *> *pool = @[@"listening", @"asking", @"writing", @"listening", @"surprised"];
    NSString *p = pool[(NSUInteger)_peekPoseIndex++ % pool.count];
    [self setPose:p];
    if (now >= _nextPeekBubble) {
        _nextPeekBubble = now + (18 + arc4random_uniform(17)) * [self chatterMultiplier];
        NSString *l = [self lineForPose:p extraKey:arc4random_uniform(2) ? @"peek" : nil];
        if (l.length > 0) [self showBubble:l duration:3.8 force:NO];
    }
}

- (void)tickWorking:(NSTimeInterval)now {
    if (now < _nextPoseRotate) return;
    _nextPoseRotate = now + 4.5 + arc4random_uniform(25) / 10.0;
    NSArray<NSString *> *pool = @[@"thinking", @"reading", @"writing", @"running", @"searching", @"delegating"];
    _workPoseIndex = (_workPoseIndex + 1) % (NSInteger)pool.count;
    NSString *p = pool[(NSUInteger)_workPoseIndex % pool.count];
    [self setPose:p];
    if (now >= _nextWorkBubble) {
        _nextWorkBubble = now + (18 + arc4random_uniform(17)) * [self chatterMultiplier];
        NSString *l = arc4random_uniform(2) ? [self lineForPose:p extraKey:@"work"] : [self lineForPose:p extraKey:nil];
        if (l.length > 0) [self showBubble:l duration:3.8 force:NO];
    }
}

#pragma mark - App notifications

- (void)onBusy:(NSNotification *)n {
    _busyUntil = CFAbsoluteTimeGetCurrent() + 4.5;
    [self scheduleToneCheck];   // v1.27: 看看用户刚发的消息是什么语气
}

#pragma mark - v1.27 语气感知

- (void)scheduleToneCheck {
    if (_toneCheckPending) return;
    _toneCheckPending = YES;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        s->_toneCheckPending = NO;
        [s checkUserTone];
    });
}

- (void)checkUserTone {
    if (_window.hidden || _menuPresented) return;
    NSString *sid = self.currentModel.sessionId;
    if (sid.length == 0) return;
    NSString *msgId = nil;
    NSString *text = [[CPModelMonitor shared] latestUserMessageForSession:sid outId:&msgId];
    if (msgId.length == 0) return;
    if (_lastUserMsgId == nil) { _lastUserMsgId = [msgId copy]; return; }   // 启动时只记基线，不追认旧消息
    if ([msgId isEqualToString:_lastUserMsgId]) return;
    _lastUserMsgId = [msgId copy];
    [self reactToUserToneText:text];
}

static BOOL CPTextHasAny(NSString *t, NSArray<NSString *> *keys) {
    for (NSString *k in keys) {
        if (k.length > 0 && [t rangeOfString:k options:NSCaseInsensitiveSearch].location != NSNotFound) return YES;
    }
    return NO;
}

- (void)reactToUserToneText:(NSString *)text {
    if (text.length == 0) return;
    NSString *t = text.length > 500 ? [text substringToIndex:500] : text;
    static NSArray<NSString *> *happy = nil, *angry = nil, *sad = nil, *hurry = nil, *ask = nil, *cheer = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        happy = @[@"谢谢", @"感谢", @"太棒", @"好棒", @"真棒", @"厉害", @"牛", @"赞", @"喜欢", @"爱你", @"哈哈", @"好耶",
                  @"完美", @"成功", @"搞定", @"nice", @"thanks", @"thank you", @"thx", @"666", @"聪明", @"可爱", @"辛苦", @"不错", @"真好"];
        angry = @[@"气死", @"烦死", @"无语", @"垃圾", @"真烂", @"好烂", @"错了", @"不行", @"讨厌", @"怎么又", @"卧槽", @"我靠",
                  @"妈的", @"废物", @"什么鬼", @"离谱", @"服了", @"差劲", @"搞什么", @"又报错", @"又错"];
        sad   = @[@"好累", @"累死", @"难过", @"想哭", @"唉", @"emo", @"好困", @"睡不着", @"伤心", @"压力", @"难受", @"委屈",
                  @"焦虑", @"郁闷", @"心累", @"疲惫", @"撑不住", @"好烦", @"崩溃"];
        hurry = @[@"快点", @"赶紧", @"马上", @"来不及", @"急", @"deadline", @"抓紧", @"快快", @"速度"];
        ask   = @[@"？", @"?", @"怎么", @"为什么", @"是什么", @"能不能", @"可以吗", @"是不是", @"如何", @"咋", @"吗"];
        cheer = @[@"加油", @"冲", @"试试", @"开干", @"干吧", @"上吧", @"走起", @"继续"];
    });

    NSString *pose = nil;
    if (CPTextHasAny(t, angry)) { pose = @"sulk"; }
    else if (CPTextHasAny(t, sad)) { pose = @"coaxed"; }
    else if (CPTextHasAny(t, hurry)) { pose = @"running"; }
    else if (CPTextHasAny(t, cheer)) { pose = @"proud"; }
    else if (CPTextHasAny(t, happy)) { pose = @"happy"; }
    else if (CPTextHasAny(t, ask)) { pose = @"thinking"; }

    if (pose == nil) {   // 没听出情绪：一半概率随机做个小动作，一半什么都不做
        if (arc4random_uniform(2) == 0) return;
        NSArray<NSString *> *pool = @[@"hum", @"stretch", @"yawn", @"surprised", @"asking"];
        pose = pool[arc4random_uniform((uint32_t)pool.count)];
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            typeof(self) s = weakSelf;
            if (s == nil || s->_window.hidden || s->_menuPresented) return;
            [s setTempPose:pose duration:1.6 bubble:nil];
        });
        return;
    }
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil || s->_window.hidden || s->_menuPresented) return;
        NSString *line = [s lineForPose:pose extraKey:nil];
        [s setTempPose:pose duration:2.2 bubble:line];
    });
}

- (long long)consumeTokensForSession:(NSString *)sid {
    if (sid.length == 0) return 0;
    long long total = [[CPModelMonitor shared] tokenUsageForSession:sid];
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *key = [@"crosspet.tokenFeed." stringByAppendingString:sid];
    id v = [ud objectForKey:key];
    if (v == nil) {                     // 第一次见到这个会话：只记基线，不追认历史 token
        if (total > 0) [ud setObject:@(total) forKey:key];
        return 0;
    }
    long long last = [v longLongValue];
    if (total <= last) return 0;
    [ud setObject:@(total) forKey:key];
    return total - last;
}

- (void)onLoopEnded:(NSNotification *)n {
    _busyUntil = 0;
    CPPetProgress *prog = [CPPetProgress shared];
    NSString *cid = [self charIdForInfo:self.currentModel];
    NSString *sid = [n.object isKindOfClass:[NSString class]] ? (NSString *)n.object : nil;
    [prog touchTodayForCharacter:cid];
    NSArray<NSNumber *> *levelUps = [prog recordSessionForCharacter:cid];   // 含 +25 XP
    long long deltaTokens = [self consumeTokensForSession:sid];
    if (deltaTokens > 0) {
        NSArray<NSNumber *> *tl = [prog feedTokens:(NSInteger)deltaTokens forCharacter:cid];
        if (tl.count > 0) levelUps = [levelUps arrayByAddingObjectsFromArray:tl];
    }
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil || s->_state == CPPetStateSleeping || s->_window.hidden || s->_menuPresented) return;
        NSString *l = [s lineForPose:@"happy" extraKey:arc4random_uniform(2) ? @"work" : nil];
        l = [[CPPetProgress shared] applyNickname:l];

        // v1.10: 按角色升级 / 解锁成就 / 吃 token，延迟到庆祝气泡之后逐个播报
        NSArray<NSString *> *fresh = [[CPPetProgress shared] checkAchievementsForCharacter:cid];
        NSMutableArray<NSString *> *notes = [NSMutableArray array];
        if (deltaTokens >= 1000) {
            [notes addObject:[NSString stringWithFormat:@"吃掉 %lld token ～", deltaTokens]];
        }
        if (levelUps.count > 0) {
            NSString *reward = [[CPPetProgress shared] levelUpRewardTextForLevels:levelUps character:cid];
            [notes addObject:reward];
            [[CPPetExtras shared] recordDiaryEvent:[NSString stringWithFormat:@"升到 Lv.%@", levelUps.lastObject] forCharacter:cid];
            [s refreshAuraForCurrentCharacter];
        }
        if (fresh.count > 3) {
            [notes addObject:[NSString stringWithFormat:@"解锁 %lu 项成就 🏆", (unsigned long)fresh.count]];
        } else {
            for (NSString *a in fresh) [notes addObject:[NSString stringWithFormat:@"成就解锁：%@", a]];
        }
        [s setTempPose:@"happy" duration:2.2 bubble:l];
        [s refreshLevelBadge];
        if (notes.count > 0) {
            [s playFireworks];
            __weak typeof(self) weakS = s;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [weakS announceNotes:notes fromIndex:0];
            });
        }
    });
}

- (void)announceNotes:(NSArray<NSString *> *)notes fromIndex:(NSInteger)idx {
    if (idx >= (NSInteger)notes.count || _window.hidden || _menuPresented) {
        _lastInteraction = CFAbsoluteTimeGetCurrent();
        return;
    }
    [self showBubble:notes[idx] duration:2.4];
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.7 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [weakSelf announceNotes:notes fromIndex:idx + 1];
    });
}

- (void)onKeyboardShow:(NSNotification *)n {
    NSDictionary *info = [n.userInfo isKindOfClass:[NSDictionary class]] ? n.userInfo : nil;
    CGRect kf = [info[UIKeyboardFrameEndUserInfoKey] isKindOfClass:[NSValue class]]
                    ? [((NSValue *)info[UIKeyboardFrameEndUserInfoKey]) CGRectValue]
                    : CGRectZero;
    _keyboardHeight = (kf.size.height > 40 && kf.size.height < [self screenBounds].size.height * 0.7) ? kf.size.height : 320;
    _keyboardVisible = YES;
    _lastInteraction = CFAbsoluteTimeGetCurrent();
}

- (void)onKeyboardHide:(NSNotification *)n {
    _keyboardVisible = NO;
    _keyboardHeight = 0;
    _lastInteraction = CFAbsoluteTimeGetCurrent();
}

- (void)onSceneActivated:(NSNotification *)n {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil || s->_window == nil) return;
        UIWindowScene *scene = (UIWindowScene *)n.object;
        if ([scene isKindOfClass:[UIWindowScene class]] && scene.activationState == UISceneActivationStateForegroundActive) {
            if (s->_window.windowScene != scene) {
                s->_window.windowScene = scene;
                s->_window.frame = [s screenBounds];
                [s loadPosition];
            }
        }
        [s bringUp];
    });
}

- (void)onAppBackground:(NSNotification *)n {
    [self cancelCatch];
    [self stopMotion];
}

- (void)onAppForeground:(NSNotification *)n {
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        typeof(self) s = weakSelf;
        if (s == nil) return;
        if (s->_window.hidden && s->_window.superview == nil) [s bringUp];
        [s startMotion];
        [[CPModelMonitor shared] refreshNow];
        [s maybeGreetByTimeOfDay];
    });
}

@end
