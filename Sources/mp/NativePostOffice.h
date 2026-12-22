#pragma once

#define POSTCHECK(x) do { \
    if (!(x)) { \
        printf("post office FAILED %d: %s\n", __LINE__, #x); \
        fflush(stdout); \
        return NO; \
    } \
} while (0)

static NSString * const mpPostOfficeTestKey = @"local.minispip.postOffice." "saved.v1";

static UIView *mpPostOfficeFind(UIView *view, NSString *identifier) {
    if ([view.accessibilityIdentifier isEqualToString:identifier]) return view;
    for (UIView *child in view.subviews) {
        UIView *found = mpPostOfficeFind(child, identifier);
        if (found) return found;
    }
    return nil;
}

static UIView *mpPostOfficePart(MPPostOfficeView *post, NSString *name) {
    return mpPostOfficeFind(post, [@"MinisPip.Post." stringByAppendingString:name]);
}

static BOOL mpPostOfficeDispatch(UIButton *button, id target) {
    POSTCHECK([button isKindOfClass:UIButton.class] && button.enabled && !button.hidden);
    NSArray<NSString *> *actions = [button actionsForTarget:target forControlEvent:UIControlEventTouchUpInside];
    POSTCHECK(actions.count == 1);
    SEL action = NSSelectorFromString(actions.firstObject);
    POSTCHECK([target respondsToSelector:action]);
    // The fixture has no UIApplication to deliver registered control actions.
    IMP handler = [target methodForSelector:action];
    if ([actions.firstObject hasSuffix:@":"]) ((void (*)(id, SEL, UIButton *))handler)(target, action, button);
    else ((void (*)(id, SEL))handler)(target, action);
    return YES;
}

static BOOL mpPostOfficeTap(MPPostOfficeView *post, NSString *name) {
    return mpPostOfficeDispatch((UIButton *)mpPostOfficePart(post, name), post);
}

static BOOL mpPostOfficeGeometry(MPPostOfficeView *post) {
    [post layoutIfNeeded];
    CGRect content = CGRectInset(CGRectMake(0, 0, CGRectGetWidth(post.bounds),
                                           post.contentSize.height), -.5, -.5);
    NSArray<NSString *> *names = @[@"Previous", @"Next", @"Flip", @"Save",
                                  @"Art", @"Body", @"Title", @"Count"];
    CGRect controls[4];
    for (NSUInteger i = 0; i < names.count; ++i) {
        UIView *part = mpPostOfficePart(post, names[i]);
        Class expected = i < 4 ? UIButton.class : (i == 4 ? UIImageView.class : UILabel.class);
        POSTCHECK([part isKindOfClass:expected] && !part.hidden);
        CGRect rect = [part convertRect:part.bounds toView:post];
        POSTCHECK(!CGRectIsEmpty(rect) && CGRectContainsRect(content, rect));
        if (i < 4) {
            for (NSUInteger j = 0; j < i; ++j) {
                POSTCHECK(!CGRectIntersectsRect(rect, controls[j]));
            }
            controls[i] = rect;
        }
    }
    return YES;
}

static BOOL mpPostOfficeStored(NSUserDefaults *defaults, NSString *suite, NSUInteger mask) {
    id value = [defaults persistentDomainForName:suite][mpPostOfficeTestKey];
    POSTCHECK([value isKindOfClass:NSNumber.class] && [value isEqualToNumber:@(mask)]);
    return YES;
}

static BOOL mpPostOfficeExercise(CGRect frame, NSUserDefaults *defaults, NSString *suite) {
    MPPostOfficeView *post = [[MPPostOfficeView alloc] initWithFrame:frame defaults:defaults];
    POSTCHECK(post && post.page == 0 && post.savedMask == 0);
    POSTCHECK(mpPostOfficeGeometry(post));
    POSTCHECK(mpPostOfficeTap(post, @"Previous") && post.page == 5);
    POSTCHECK(mpPostOfficeTap(post, @"Next") && post.page == 0);

    UILabel *body = (UILabel *)mpPostOfficePart(post, @"Body");
    UILabel *title = (UILabel *)mpPostOfficePart(post, @"Title");
    UILabel *count = (UILabel *)mpPostOfficePart(post, @"Count");
    UIImageView *art = (UIImageView *)mpPostOfficePart(post, @"Art");
    NSString *emptyCount = count.text;
    POSTCHECK(emptyCount.length);
    NSMutableArray<NSString *> *fronts = [NSMutableArray array];
    NSMutableSet<NSString *> *titles = [NSMutableSet set];
    for (NSUInteger page = 0; page < 6; ++page) {
        POSTCHECK(post.page == page && art.image && body.text.length && title.text.length);
        POSTCHECK(![titles containsObject:title.text]);
        [titles addObject:title.text];
        [fronts addObject:body.text];
        POSTCHECK(mpPostOfficeGeometry(post));
        POSTCHECK(mpPostOfficeTap(post, @"Next"));
    }
    POSTCHECK(post.page == 0);
    POSTCHECK(mpPostOfficeTap(post, @"Flip") && ![body.text isEqualToString:fronts[0]]);
    POSTCHECK(mpPostOfficeTap(post, @"Previous") && post.page == 5);
    POSTCHECK([body.text isEqualToString:fronts[5]]);
    POSTCHECK(mpPostOfficeTap(post, @"Next") && post.page == 0);

    for (NSUInteger page = 0; page < 6; ++page) {
        NSString *front = fronts[page];
        POSTCHECK(post.page == page && [body.text isEqualToString:front]);
        POSTCHECK(mpPostOfficeTap(post, @"Flip") && post.page == page);
        POSTCHECK(body.text.length && ![body.text isEqualToString:front]);
        POSTCHECK(mpPostOfficeGeometry(post));
        POSTCHECK(mpPostOfficeTap(post, @"Flip") && [body.text isEqualToString:front]);
        POSTCHECK(mpPostOfficeTap(post, @"Flip") && ![body.text isEqualToString:front]);
        NSUInteger next = (page + 1) % 6;
        POSTCHECK(mpPostOfficeTap(post, @"Next") && post.page == next);
        POSTCHECK([body.text isEqualToString:fronts[next]]);
    }
    POSTCHECK(post.page == 0 && post.savedMask == 0 && [count.text isEqualToString:emptyCount]);
    POSTCHECK(![defaults persistentDomainForName:suite][mpPostOfficeTestKey]);

    NSUInteger mask = 0;
    NSString *lastCount = emptyCount;
    for (NSUInteger page = 0; page < 6; ++page) {
        POSTCHECK(post.page == page && mpPostOfficeTap(post, @"Save"));
        mask |= 1u << page;
        POSTCHECK(post.savedMask == mask && mpPostOfficeStored(defaults, suite, mask));
        POSTCHECK(count.text.length && ![count.text isEqualToString:lastCount]);
        lastCount = count.text;
        if (page < 5) POSTCHECK(mpPostOfficeTap(post, @"Next"));
    }

    NSUserDefaults *reopened = [[NSUserDefaults alloc] initWithSuiteName:suite];
    MPPostOfficeView *copy = [[MPPostOfficeView alloc] initWithFrame:frame defaults:reopened];
    POSTCHECK(reopened && copy.page == 0 && copy.savedMask == 0x3f);
    POSTCHECK(mpPostOfficeTap(copy, @"Previous") && copy.page == 5);
    POSTCHECK(mpPostOfficeTap(copy, @"Save") && copy.savedMask == 0x1f);
    POSTCHECK(mpPostOfficeStored(reopened, suite, 0x1f));
    MPPostOfficeView *afterRemoval = [[MPPostOfficeView alloc] initWithFrame:frame defaults:defaults];
    POSTCHECK(afterRemoval.page == 0 && afterRemoval.savedMask == 0x1f);

    for (id invalid in @[@"33", @(-1), @1.5, @65]) {
        [defaults setObject:invalid forKey:mpPostOfficeTestKey];
        MPPostOfficeView *probe = [[MPPostOfficeView alloc] initWithFrame:frame defaults:defaults];
        POSTCHECK(probe && probe.page == 0 && probe.savedMask == 0);
    }
    return YES;
}

@interface MPPostOfficeHostFixture : MPPipHost
- (BOOL)exercisePostOfficeMenu:(CGFloat)width;
@end

@implementation MPPostOfficeHostFixture
- (void)save {}
- (BOOL)exercisePostOfficeMenu:(CGFloat)width {
    UIView *menu = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 354)];
    mpInit(&_pet, 2);
    [self buildStageIn:menu];
    _sections.selectedSegmentIndex = 4;
    [self showSection:_sections];
    UIButton *entry = (UIButton *)mpPostOfficeFind(_roomPane, @"MinisPip.OpenPostOffice");
    POSTCHECK([entry isKindOfClass:UIButton.class] && entry.enabled);
    POSTCHECK(CGRectGetMaxY(entry.frame) <= _sheet.contentSize.height);
    POSTCHECK(CGRectGetMinY(entry.frame) > CGRectGetMaxY(_sitButton.frame));
    POSTCHECK(mpPostOfficeDispatch(entry, self));
    POSTCHECK(_postOffice.superview == menu && _sections.hidden && _sheet.hidden && _roomPane.hidden);
    POSTCHECK(_atlasButton.hidden && [_measure.text isEqualToString:@"小橘邮局"]);
    [self refresh];
    POSTCHECK([_measure.text isEqualToString:@"小橘邮局"]);
    POSTCHECK(mpPostOfficeDispatch(_postReturn, self));
    POSTCHECK(!_postOffice && !_postReturn && !_atlasButton.hidden && !_sections.hidden && !_sheet.hidden && !_roomPane.hidden);
    POSTCHECK(_sections.selectedSegmentIndex == 4);
    POSTCHECK(mpPostOfficeDispatch(entry, self));
    POSTCHECK(_postOffice && _postReturn);
    [self closePanel];
    POSTCHECK(!_postOffice && !_postReturn && !_sheet);
    POSTCHECK(!mpPostOfficeFind(menu, @"MinisPip.PostOffice"));
    return YES;
}
@end

static BOOL mpPostOfficeTest(void) {
    for (NSNumber *width in @[@240, @324]) {
        @autoreleasepool {
            NSString *suite = [@"local.minispip.postOffice.test." stringByAppendingString:NSUUID.UUID.UUIDString];
            NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:suite];
            POSTCHECK(defaults);
            CGRect frame = CGRectMake(0, 0, width.doubleValue, width.intValue == 240 ? 176 : 354);
            @try {
                POSTCHECK(mpPostOfficeExercise(frame, defaults, suite));
            } @finally {
                [defaults removePersistentDomainForName:suite];
            }
            MPPostOfficeHostFixture *host = [MPPostOfficeHostFixture new];
            POSTCHECK([host exercisePostOfficeMenu:width.doubleValue]);
            printf("Post office %dpt OK: six letters, wraps, flip, collection, reopen, invalid defaults, menu return and close\n",
                   width.intValue);
        }
    }
    fflush(stdout);
    return YES;
}

#undef POSTCHECK
