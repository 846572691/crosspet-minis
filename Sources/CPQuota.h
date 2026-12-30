#import <UIKit/UIKit.h>
@class CPPetModelInfo;
@interface CPQuotaCard : UIView
- (instancetype)initWithFrame:(CGRect)frame accent:(UIColor *)color;
@end
// Main thread, idempotent. CPQuotaWarning's object is a Chinese status string.
void CPQuotaStart(void);
// Count only requests made directly by the pet, never replay a chat record.
void CPRecordPetUsage(CPPetModelInfo *model,NSDictionary *response);
