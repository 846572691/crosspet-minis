// MPPipBootstrap.m — MinisPip（小橘）的启动入口，与 CPPetBootstrap 并行
#import <UIKit/UIKit.h>
extern void MPPipLaunch(void);
__attribute__((constructor)) static void MPPipBootstrap(void) {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.openminis.app"]) {
            dispatch_async(dispatch_get_main_queue(), ^{ MPPipLaunch(); });
        }
    }
}
