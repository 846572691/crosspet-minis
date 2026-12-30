#import <UIKit/UIKit.h>
@class CPPetModelInfo;
@interface CPQuotaCard : UIView
- (instancetype)initWithFrame:(CGRect)frame accent:(UIColor *)color;
@end
// Count only requests made directly by the pet, never replay a chat record.
void CPRecordPetUsage(CPPetModelInfo *model,NSDictionary *response);
