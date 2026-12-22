#import "Rain.h"
#import <QuartzCore/QuartzCore.h>
#include <math.h>

typedef struct {
    double cx, delay, vy, accel, drift, sway, freq, phase, rot, spin;
    double width, height, alpha, fontSize;
    uint32_t word, color;
} MPRainDrop;

static const double MPRainPi=3.14159265358979323846;
static double mpRain01(void){return (double)arc4random_uniform(1000000u)/1000000.;}
static double mpRainFade(double v){return v<0.?0.:(v>1.?1.:v);}
static NSArray<NSString *> *mpRainWords(void){
    static NSArray<NSString *> *words;static dispatch_once_t once;
    dispatch_once(&once,^{
        words=@[@"橘",@"小橘",@"字",@"雨",@"呀",@"嘿",@"嚼",@"咯",@"滴答",@"吃饱",@"开心",@"再来一口",@"偷吃",@"还你",@"啦啦",@"呼"];
    });
    return words;
}
static NSArray<UIColor *> *mpRainColors(void){
    static NSArray<UIColor *> *colors;static dispatch_once_t once;
    dispatch_once(&once,^{
        colors=@[UIColor.systemOrangeColor,UIColor.systemPinkColor,UIColor.systemTealColor,UIColor.systemPurpleColor,UIColor.labelColor];
    });
    return colors;
}

static NSCache<NSString *,UIImage *> *mpRainGlyphCache(void){
    static NSCache<NSString *,UIImage *> *cache;static dispatch_once_t once;
    dispatch_once(&once,^{cache=[NSCache new];cache.countLimit=128;});
    return cache;
}
static UIImage *mpRainGlyphImage(NSAttributedString *text,CGSize extent){
    NSDictionary *attrs=[text attributesAtIndex:0 effectiveRange:NULL];
    UIFont *font=attrs[NSFontAttributeName];UIColor *color=attrs[NSForegroundColorAttributeName];
    // Resolve dynamic (system/label) colours to concrete RGBA so a light/dark
    // change does not reuse a stale glyph, and include the render scale.
    UIColor *resolved=[color resolvedColorWithTraitCollection:UITraitCollection.currentTraitCollection];
    CGFloat r=0,g=0,b=0,a=0;
    if(![resolved getRed:&r green:&g blue:&b alpha:&a]){r=g=b=0;a=1;}
    if(!isfinite(r)||!isfinite(g)||!isfinite(b)||!isfinite(a)){r=g=b=0;a=1;}
    const CGFloat scale=UIScreen.mainScreen.scale;
    const int ow=(int)lround(ceil(extent.width)+1.),oh=(int)lround(ceil(extent.height)+1.);
    // The drop sizes are continuous (11.5..20 pt), so key on a half-point
    // bucket: a neighbour within 0.25 pt reuses the glyph instead of evicting
    // it. The text is still drawn at its own size and measured from its own
    // extent, so the reused image is at most 0.25 pt off.
    const CGFloat sizeKey=round(font.pointSize*2.)/2.;
    NSString *key=[NSString stringWithFormat:@"%@|%@|%.1f|%dx%d|%.0f,%.0f,%.0f,%.0f|%.0fx",
        text.string,font.fontName,sizeKey,ow,oh,r*255.,g*255.,b*255.,a*255.,scale];
    UIImage *cached=[mpRainGlyphCache() objectForKey:key];if(cached)return cached;
    CGSize size=CGSizeMake(ow,oh);
    UIGraphicsImageRendererFormat *fmt=[UIGraphicsImageRendererFormat defaultFormat];
    fmt.opaque=NO;fmt.scale=scale;
    UIGraphicsImageRenderer *rr=[[UIGraphicsImageRenderer alloc]initWithSize:size format:fmt];
    UIImage *image=[rr imageWithActions:^(UIGraphicsImageRendererContext *c){[text drawAtPoint:CGPointZero];}];
    if(image)[mpRainGlyphCache() setObject:image forKey:key];
    return image;
}

// _drops/_glyphs are fixed arrays. mpRainDropBudget() is capped at
// MPRainDropMax, and the assert keeps the two in step at compile time.
enum { MPRainDropSlots=128 };
_Static_assert(MPRainDropMax<=MPRainDropSlots,"rain drop budget must fit _drops/_glyphs");

@implementation MPGlyphRainView {
    double _started,_now,_ends,_height;
    NSInteger _count;
    MPRainDrop _drops[MPRainDropSlots];
    CALayer *_glyphs[MPRainDropSlots];
}

- (instancetype)initWithArea:(CGRect)area startedAt:(double)now {
    return [self initWithArea:area startedAt:now percent:MPRainDefaultPercent];
}
- (instancetype)initWithArea:(CGRect)area startedAt:(double)now percent:(int)percent {
    if(area.size.width<120||area.size.height<80)return nil;
    self=[super initWithFrame:area];
    if(!self)return nil;
    self.userInteractionEnabled=NO;self.opaque=NO;self.backgroundColor=UIColor.clearColor;
    self.clipsToBounds=YES;
    self.isAccessibilityElement=NO;self.accessibilityElementsHidden=YES;
    _started=now;_now=now;_height=area.size.height;
    NSInteger count=(NSInteger)mpRainDropBudget(percent,area.size.height);
    if(count>MPRainDropSlots)count=MPRainDropSlots; // belt and braces: budget is already capped
    if(count<0)count=0;
    _count=count;
    // The cue frame creates a numeric timeline, not 64–74 TextKit layouts.
    uint32_t words=(uint32_t)mpRainWords().count,colors=(uint32_t)mpRainColors().count;
    for(int i=0;i<_count;i++){
        MPRainDrop d={0};
        d.fontSize=fmin(20.,11.5+mpRain01()*7.5+(i%5==0?1.5:0.));
        d.word=arc4random_uniform(words);d.color=arc4random_uniform(colors);
        d.cx=mpRain01(); // normalized until measured at birth
        d.delay=((double)i/_count)*.85+mpRain01()*.24;
        d.vy=135.+mpRain01()*110.;
        d.accel=24.+mpRain01()*14.;
        d.drift=(mpRain01()-.45)*18.;
        d.sway=3.5+mpRain01()*6.5;
        d.freq=1.2+mpRain01()*1.8;
        d.phase=mpRain01()*2.*MPRainPi;
        d.rot=(mpRain01()-.5)*.36;
        d.spin=(mpRain01()-.5)*.30;
        d.height=36.; // conservative exit envelope for a single line <=20 pt
        d.alpha=.55+mpRain01()*.36;
        double exit=(-d.vy+sqrt(d.vy*d.vy+4.*d.accel*(_height+d.height+28.)))/(2.*d.accel);
        _ends=MAX(_ends,_started+d.delay+exit);
        _drops[i]=d;
    }
    if(!_count){_ends=now;return nil;}
    return self;
}

- (double)endsAt {return _ends;}
- (NSInteger)dropCount {return _count;}

- (void)stepAt:(double)now {
    if(now<_now)return;
    _now=now;
    const double t=now-_started,bottomPad=10.;
    unsigned prep=0;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    for(NSInteger i=0;i<_count;i++){
        MPRainDrop *d=&_drops[i];
        if(t<d->delay)continue;
        CALayer *l=_glyphs[i];
        double age=t-d->delay;
        double top=-d->height-10.+d->vy*age+d->accel*age*age;
        double alpha=d->alpha*mpRainFade(age/.16)*mpRainFade((_height+bottomPad-top)/28.);
        if(alpha<.01){if(l&&!l.hidden)l.hidden=YES;continue;}
        if(!l){
            // Stagger first-use text rasterization; a slow callback must not
            // cause an entire rain curtain to be rasterized on the next one.
            if(prep>=4)continue;
            ++prep;
            UIFont *font=[UIFont systemFontOfSize:d->fontSize weight:(i%4==0?UIFontWeightHeavy:UIFontWeightBold)];
            NSDictionary *attrs=@{NSFontAttributeName:font,NSForegroundColorAttributeName:mpRainColors()[d->color]};
            NSAttributedString *text=[[NSAttributedString alloc]initWithString:mpRainWords()[d->word] attributes:attrs];
            CGSize extent=text.size;
            CGFloat width=self.bounds.size.width;
            if(extent.width>width-32.){
                text=[[NSAttributedString alloc]initWithString:@"橘" attributes:attrs];extent=text.size;
            }
            UIImage *im=mpRainGlyphImage(text,extent);
            if(!im.CGImage)continue;
            d->width=extent.width;d->height=extent.height;
            d->cx=10.+d->cx*fmax(0.,width-extent.width-20.)+.5*extent.width;
            top=-d->height-10.+d->vy*age+d->accel*age*age;
            alpha=d->alpha*mpRainFade(age/.16)*mpRainFade((_height+bottomPad-top)/28.);
            l=[CALayer layer];_glyphs[i]=l;
            l.contents=(__bridge id)im.CGImage;l.contentsScale=im.scale;
            l.bounds=(CGRect){CGPointZero,im.size};[self.layer addSublayer:l];
        }
        double x=d->cx+d->drift*age+d->sway*sin(d->freq*age+d->phase);
        l.position=CGPointMake(x,top+d->height*.5);
        [l setAffineTransform:CGAffineTransformMakeRotation(d->rot+d->spin*age)];
        l.opacity=(float)alpha;l.hidden=NO;
    }
    [CATransaction commit];
}
@end
