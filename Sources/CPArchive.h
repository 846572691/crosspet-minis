// CrossPet Minis — user-initiated, local JSON transfer.
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN
// Call after dismissing the menu. Keep the pet window modal until the single
// main-thread callback. restored == YES only for an import the user kept.
FOUNDATION_EXPORT void CPArchivePresent(UIWindow *window, BOOL importing,
    void (^result)(NSString *message, BOOL restored));
NS_ASSUME_NONNULL_END
