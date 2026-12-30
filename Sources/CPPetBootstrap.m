// CPPetBootstrap.m — entry point of the CrossPet Minis Bot dylib
#import "CPPet.h"

static BOOL CPShouldRunHere(void) {
    NSBundle *b = [NSBundle mainBundle];
    NSString *bid = b.bundleIdentifier ?: @"";
    if ([bid isEqualToString:@"app.openminis.bot"]) return YES;
    // dev hook for simulator / ad-hoc injection
    if ([[NSProcessInfo processInfo].environment[@"CROSSPET_BOT_FORCE"] isEqualToString:@"1"]) return YES;
    if ([[NSUserDefaults standardUserDefaults] boolForKey:@"crosspetbot.debugForce"]) return YES;
    return NO;
}

static void CPStartPet(void) {
    if (!CPShouldRunHere()) {
        NSLog(@"[CrossPetMinisBot] bundle %@ is not Minis Bot — idling", [NSBundle mainBundle].bundleIdentifier ?: @"?");
        return;
    }
    [CPPetController.shared start];
}

// Runs when dyld loads the dylib (app launch) or when it is dlopen()'d later.
// We hop to the main queue first: by the time that block runs, UIApplicationMain
// has created UIApplication and the run loop is alive, so windows can be made.
__attribute__((constructor)) static void CPPetBootstrap(void) {
    @autoreleasepool {
        NSLog(@"[CrossPetMinisBot] dylib loaded into %@", [NSBundle mainBundle].bundleIdentifier ?: @"?");
        dispatch_async(dispatch_get_main_queue(), ^{
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                CPStartPet();
            });
        });
    }
}
