// The director and the picker use the same action IDs and cover frames.
// Titles are also VoiceOver labels; never infer a tag from a page index.
#import <UIKit/UIKit.h>
#include "Rhythm.h"
typedef struct {
    int action,cover;
    __unsafe_unretained NSString *title;
    __unsafe_unretained NSString *greeting;
} MPSceneCard;
static const MPSceneCard mpPages[][16]={
    {
        {MPBubbles,21,@"吹泡泡",@"大泡泡，别破呀！"}, {MPKite,12,@"放风筝",@"风来了，放线！"},
        {MPBloom,24,@"浇花",@"看，开花啦！"}, {MPFirefly,8,@"扑流萤",@"手心里有颗星。"},
        {MPPicnic,10,@"野餐",@"给你留了半块。"}, {MPPhoto,28,@"拍立得",@"咔嚓，送你一张。"},
        {MPPlane,18,@"纸飞机",@"寄给明天的你。"}, {MPPinwheel,15,@"吹风车",@"呼——转起来了！"},
        {MPScope,18,@"看流星",@"嘘，快许个愿。"}, {MPStarLamp,17,@"点星灯",@"留盏灯等你。"},
        {MPPillow,20,@"抱枕",@"再抱一小会儿。"}, {MPScarf,13,@"织围巾",@"一针，再一针。"},
        {MPGuitar,13,@"吉他",@"这段弹给你。"}, {MPJuggle,5,@"杂耍",@"三个！接住啦！"},
        {MPBouquet,6,@"献花",@"这束花给你。"}, {MPSparkler,17,@"仙女棒",@"画个发光的圈。"}
    },{
        {MPIdle,23,@"发呆",@"我在看云。"}, {MPWalk,2,@"散步",@"去那边瞧瞧。"},
        {MPRun,1,@"小跑",@"追得上我吗？"},{MPWave,5,@"招手",@"嗨，我在这儿！"},
        {MPBored,19,@"无聊",nil},{MPYawn,15,@"哈欠",nil},{MPStretch,13,@"伸腰",nil},{MPSniff,6,@"嗅嗅",nil},
        {MPTea,16,@"喝茶",nil},{MPBook,16,@"看书",nil},{MPCook,6,@"煎蛋",@"翻个面，刚刚好。"},{MPSleep,20,@"打盹",@"就睡五分钟。"},
        {MPWork,8,@"施工",@"修好这个小角落。"},{MPLens,14,@"侦探",@"找到线索了！"},{MPSneeze,11,@"喷嚏",nil},{MPUmbrella,5,@"撑伞",nil}
    },{
        {MPRope,2,@"跳绳",@"一、二，跳高点！"},{MPJump,8,@"跳跃",nil},{MPBall,8,@"颠球",@"再来一脚！"},{MPSkate,5,@"滑板",@"看我刹车。"},
        {MPPat,6,@"击掌",nil},{MPShy,12,@"害羞",nil},{MPLove,11,@"比心",nil},{MPButterfly,14,@"追蝶",nil},
        {MPBeats,8,@"听歌",nil},{MPKeys,4,@"弹琴",nil},{MPDrum,9,@"敲鼓",nil},{MPSwish,4,@"扭扭",nil},
        {MPMagic,8,@"魔法",nil},{MPCowboy,6,@"牛仔",@"套住一朵云。"},{MPSpin,5,@"转圈",nil},{MPConfetti,10,@"撒花",nil}
    }
};
_Static_assert(sizeof(mpPages)/sizeof(MPSceneCard)==MPManualCount,"menu pages");
static const MPSceneCard *mpSceneCard(int action){
    for(int p=0;p<3;p++)for(int i=0;i<16;i++)if(mpPages[p][i].action==action)return &mpPages[p][i];
    return NULL;
}
static NSArray<NSString *> *mpPageTitles(void){return @[@"上新",@"日常",@"玩耍",@"设置",@"小家"];}

// Reuse 16 cells instead of inflating the entire catalogue and its images.
@interface MPStageCell : UIButton
@property(nonatomic,readonly) UIImageView *art;
@property(nonatomic,readonly) UILabel *nameLabel;
- (void)configure:(const MPSceneCard *)entry selected:(BOOL)on;
@end
@implementation MPStageCell
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    _art=[[UIImageView alloc]initWithFrame:CGRectZero];_art.layer.magnificationFilter=kCAFilterNearest;
    _art.layer.minificationFilter=kCAFilterNearest;_art.userInteractionEnabled=NO;[self addSubview:_art];
    _nameLabel=[UILabel new];_nameLabel.textAlignment=NSTextAlignmentCenter;
    _nameLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _nameLabel.adjustsFontSizeToFitWidth=YES;_nameLabel.minimumScaleFactor=.72;
    _nameLabel.userInteractionEnabled=NO;[self addSubview:_nameLabel];
    self.layer.cornerRadius=12.;self.layer.cornerCurve=kCACornerCurveContinuous;
    self.isAccessibilityElement=YES;self.exclusiveTouch=YES;
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];CGFloat w=self.bounds.size.width,h=self.bounds.size.height;
    CGFloat size=fmin(40.,w-4.);
    _art.frame=CGRectMake(floor((w-size)*.5),2.,size,size*.9);
    _nameLabel.frame=CGRectMake(2.,h-21,w-4.,18.);
}
- (void)setHighlighted:(BOOL)value {[super setHighlighted:value];self.alpha=value?.56:1.;}
- (void)configure:(const MPSceneCard *)entry selected:(BOOL)on {
    self.tag=entry->action;_nameLabel.text=entry->title;
    self.accessibilityLabel=entry->title;self.accessibilityHint=@"轻点切换动作";
    self.accessibilityTraits=UIAccessibilityTraitButton|(on?UIAccessibilityTraitSelected:0);
    self.backgroundColor=on?[UIColor.systemOrangeColor colorWithAlphaComponent:.16]:UIColor.tertiarySystemFillColor;
    self.layer.borderWidth=on?1.3:0.;self.layer.borderColor=UIColor.systemOrangeColor.CGColor;
}
@end
