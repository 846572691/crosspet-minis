// CPPetMenu.h — Minis-styled bottom sheet menu for the desk pet
#ifndef CPPetMenu_h
#define CPPetMenu_h

#import <UIKit/UIKit.h>
#import "CPPet.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^CPPetMenuCallback)(NSString *action, id _Nullable value);

@interface CPPetMenu : NSObject
+ (instancetype)shared;
@property(nonatomic) BOOL danceOn, roamOn, sleepOn;
/// Shows the sheet over `hostView`. Callback actions:
///   @"pat", @"greet", @"size", @"resetpos", @"hide30", @"diag",
///   @"char" (value = NSString charId, or @"" for auto)
- (void)presentInView:(UIView *)hostView
                 info:(nullable CPPetModelInfo *)info
               charId:(nullable NSString *)charId
               manual:(nullable NSString *)manual
             sizeText:(nullable NSString *)sizeText
          bottomInset:(CGFloat)bottomInset   // keyboard height, 0 when hidden
               hungry:(BOOL)hungry             // detail text for the feed row
            callbacks:(CPPetMenuCallback)callback
            onDismiss:(void (^_Nullable)(void))onDismiss;
- (BOOL)isVisible;
- (void)dismissAnimated:(BOOL)animated;
@end

NS_ASSUME_NONNULL_END
#endif /* CPPetMenu_h */
