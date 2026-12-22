#import "Home.h"
#include <math.h>

#ifndef MP_CLAMP
#define MP_CLAMP(v,a,b) ((v)<(a)?(a):(v)>(b)?(b):(v))
#endif

static UIColor *mpHueWarm(void){return [UIColor colorWithRed:1 green:.62 blue:.34 alpha:.95];}
static UIColor *mpHueDark(void){return [UIColor colorWithRed:.30 green:.17 blue:.11 alpha:.98];}
static UIGraphicsImageRendererFormat *mpDecorFormat(void) {
    UIGraphicsImageRendererFormat *fmt=[UIGraphicsImageRendererFormat defaultFormat];
    fmt.opaque=NO;fmt.scale=UIScreen.mainScreen.scale;
    return fmt;
}
// The roof bitmap is 64 pt wide with its anchor at hx=32 and the silhouette
// spanning hx-31 .. hx+30, so the anchor must stay inside [31, w-31] or the
// roof gets clipped. A card narrower than 62 pt has no valid range: centre it.
static CGFloat mpRoofAnchor(CGFloat x,CGFloat w) {
    if(w<62.)return w*.5;
    return MP_CLAMP(x,31.,w-31.);
}

@implementation MPComposerDecor {
    CGFloat _homeX;
    NSString *_name;
    CGSize _backSize;
    UIImage *_backImage,*_roofImage,*_plaqueImage;
    NSString *_plaqueName;
    CALayer *_roofLayer,*_plaqueLayer;
    double _sizeCheckAt;
    BOOL _settleScheduled;
    BOOL _backBunting;
    int _settleTries;
}

- (instancetype)initWithFrame:(CGRect)frame homeX:(CGFloat)x {
    return [self initWithFrame:frame homeX:x name:nil liveBunting:NO];
}
- (instancetype)initWithFrame:(CGRect)frame homeX:(CGFloat)x name:(NSString *)name liveBunting:(BOOL)liveBunting {
    self=[super initWithFrame:frame];
    if(!self)return nil;
    self.userInteractionEnabled=NO;self.opaque=NO;self.backgroundColor=UIColor.clearColor;
    self.contentMode=UIViewContentModeScaleToFill;self.clipsToBounds=YES;
    self.isAccessibilityElement=NO;self.accessibilityElementsHidden=YES;
    _homeX=x;_name=[name copy];_liveBunting=liveBunting;
    _roofLayer=[CALayer layer];_roofLayer.contentsGravity=kCAGravityResize;
    _plaqueLayer=[CALayer layer];_plaqueLayer.contentsGravity=kCAGravityResize;
    [self.layer addSublayer:_roofLayer];[self.layer addSublayer:_plaqueLayer];
    [self mpApplyDecor];
    return self;
}
- (void)setLiveBunting:(BOOL)value {
    if(_liveBunting==value)return;
    _liveBunting=value;
    // Keep the old bitmap: a bunting toggle during a height animation must
    // not force a full raster mid-transition. mpApplyDecor rebuilds when stable.
    [self mpApplyDecor];
}
- (void)setHomeX:(CGFloat)x {
    if(fabs(x-_homeX)<1.0)return;
    _homeX=x;
    const CGFloat w=CGRectGetWidth(self.bounds);
    if(_roofLayer&&w>=120.){
        [CATransaction begin];[CATransaction setDisableActions:YES];
        _roofLayer.position=CGPointMake(mpRoofAnchor(_homeX,w),24.-27.+14.);
        [CATransaction commit];
    }
}
- (void)setName:(NSString *)name {
    if(_name==name||[name isEqualToString:_name])return;
    _name=[name copy];[self mpApplyDecor]; // rebuild only if the effective caption changed
}
- (NSString *)name {return _name;}
- (void)drawBunting:(CGContextRef)ctx from:(CGFloat)x0 to:(CGFloat)x1 y:(CGFloat)y {
    (void)ctx;
    if(x1-x0<22.)return;
    const CGFloat sag=4.0;
    UIBezierPath *cord=[UIBezierPath bezierPath];
    [cord moveToPoint:CGPointMake(x0,y)];
    [cord addQuadCurveToPoint:CGPointMake(x1,y) controlPoint:CGPointMake((x0+x1)*.5,y+sag*2.)];
    cord.lineWidth=.7;[[UIColor colorWithRed:1 green:.67 blue:.42 alpha:.55] setStroke];[cord stroke];
    NSArray<UIColor *> *colors=@[
        [UIColor colorWithRed:1 green:.69 blue:.31 alpha:.95],
        [UIColor colorWithRed:.45 green:.86 blue:.79 alpha:.95],
        [UIColor colorWithRed:1 green:.84 blue:.49 alpha:.95],
        [UIColor colorWithRed:1 green:.52 blue:.55 alpha:.95]];
    int count=MAX(3,(int)floor((x1-x0)/10.));
    for(int i=0;i<count;i++){
        CGFloat t=(i+.5)/count,u=1.-t;
        CGFloat bx=u*u*x0+2*u*t*(x0+x1)*.5+t*t*x1;
        CGFloat by=u*u*y+2*u*t*(y+sag*2.)+t*t*y;
        UIColor *col=colors[(unsigned)i%colors.count];
        [col setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(bx-1.65,by+.2,3.3,3.5)] fill];
        [[UIColor colorWithWhite:1 alpha:.60] setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(bx-.65,by-.1,.9,.9)] fill];
    }
}

// Static chrome (border + inner line + bunting) is prerendered once per size.
- (void)buildBackW:(CGFloat)w H:(CGFloat)H top:(CGFloat)top {
    UIGraphicsImageRenderer *rr=[[UIGraphicsImageRenderer alloc]initWithSize:CGSizeMake(w,H) format:mpDecorFormat()];
    _backImage=[rr imageWithActions:^(UIGraphicsImageRendererContext *c){
        CGContextRef ctx=c.CGContext;
        CGRect card=CGRectMake(0,top,w,H-top);
        UIColor *warm=mpHueWarm();
        UIBezierPath *border=[UIBezierPath bezierPathWithRoundedRect:CGRectInset(card,1.05,1.05) cornerRadius:19.0];
        border.lineWidth=1.9;[warm setStroke];[border stroke];
        UIBezierPath *inner=[UIBezierPath bezierPathWithRoundedRect:CGRectInset(card,4.2,4.2) cornerRadius:16.4];
        inner.lineWidth=.65;[[UIColor colorWithRed:1 green:.72 blue:.46 alpha:.22] setStroke];[inner stroke];
        if(!self->_liveBunting)[self drawBunting:ctx from:14. to:w-14. y:top+6.5];
    }];
    _backSize=CGSizeMake(w,H);_backBunting=_liveBunting;
}

// Roof + chimney + smoke + tile rows, drawn once into a 64x28 image (hx = 32, top = 27).
- (void)buildRoof {
    UIGraphicsImageRenderer *rr=[[UIGraphicsImageRenderer alloc]initWithSize:CGSizeMake(64.,28.) format:mpDecorFormat()];
    _roofImage=[rr imageWithActions:^(UIGraphicsImageRendererContext *c){
        CGContextRef ctx=c.CGContext;
        CGFloat hx=32.,top=27.;
        UIColor *warm=mpHueWarm(),*dark=mpHueDark();
        UIBezierPath *roof=[UIBezierPath bezierPath];
        [roof moveToPoint:CGPointMake(hx-31,top)];
        [roof addLineToPoint:CGPointMake(hx-25,top-8)];
        [roof addLineToPoint:CGPointMake(hx-2,top-19)];
        [roof addLineToPoint:CGPointMake(hx+23,top-8)];
        [roof addLineToPoint:CGPointMake(hx+30,top)];
        [roof closePath];
        // Chimney + smoke behind the roof silhouette.
        CGContextSaveGState(ctx);
        [[UIColor colorWithRed:.40 green:.24 blue:.18 alpha:.95] setFill];
        [[UIBezierPath bezierPathWithRoundedRect:CGRectMake(hx+12,top-22,5.5,10) cornerRadius:1.4] fill];
        [[UIColor colorWithRed:1 green:.79 blue:.60 alpha:.36] setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(hx+14,top-24,4.6,3.4)] fill];
        [[UIColor colorWithRed:1 green:.79 blue:.60 alpha:.22] setFill];
        [[UIBezierPath bezierPathWithOvalInRect:CGRectMake(hx+17,top-25.6,4.0,3.1)] fill];
        CGContextRestoreGState(ctx);
        [dark setFill];[roof fill];
        [warm setStroke];roof.lineWidth=1.45;[roof stroke];
        // Rows of tiny roof tiles, clipped to the roof itself.
        CGContextSaveGState(ctx);[roof addClip];
        [[UIColor colorWithRed:1 green:.73 blue:.48 alpha:.70] setStroke];
        for(int i=0;i<3;i++){
            CGFloat yy=top-3.-i*4.6;
            UIBezierPath *tiles=[UIBezierPath bezierPath];
            for(int j=0;j<8;j++){
                CGFloat x=hx-28.+j*8.+(i%2?3.5:0.);
                [tiles moveToPoint:CGPointMake(x,yy)];
                [tiles addQuadCurveToPoint:CGPointMake(x+4.2,yy) controlPoint:CGPointMake(x+2.1,yy+1.6)];
            }
            tiles.lineWidth=1.;[tiles stroke];
        }
        CGContextRestoreGState(ctx);
    }];
}

// Home plaque above the top-left corner, prerendered for the current caption.
- (void)buildPlaque:(NSString *)caption {
    UIFont *font=[UIFont systemFontOfSize:10.5 weight:UIFontWeightBold];
    NSDictionary *attrs=@{NSFontAttributeName:font,NSForegroundColorAttributeName:mpHueDark()};
    CGSize extent=[caption sizeWithAttributes:attrs];
    CGFloat bw=ceil(extent.width)+25.,bh=17.;
    UIGraphicsImageRenderer *rr=[[UIGraphicsImageRenderer alloc]initWithSize:CGSizeMake(bw,bh) format:mpDecorFormat()];
    _plaqueImage=[rr imageWithActions:^(UIGraphicsImageRendererContext *c){
        CGContextRef ctx=c.CGContext;
        CGContextTranslateCTM(ctx,-14.5,-1.3);
        UIColor *warm=mpHueWarm(),*dark=mpHueDark();
        CGRect plaque=CGRectMake(14.5,1.3,bw,bh);
        // Inset by half the stroke so the 1 pt outline is not cut by the image edge.
        UIBezierPath *pill=[UIBezierPath bezierPathWithRoundedRect:CGRectInset(plaque,.5,.5) cornerRadius:bh*.5-.5];
        [[UIColor colorWithRed:1 green:.85 blue:.66 alpha:.96] setFill];[pill fill];
        [warm setStroke];pill.lineWidth=1.;[pill stroke];
        // Mini gabled house icon.
        UIBezierPath *mini=[UIBezierPath bezierPath];
        [mini moveToPoint:CGPointMake(20.6,8.7)];
        [mini addLineToPoint:CGPointMake(25.1,5.2)];
        [mini addLineToPoint:CGPointMake(29.6,8.7)];
        [dark setFill];[mini fill];
        [[UIBezierPath bezierPathWithRect:CGRectMake(22.2,8.4,5.8,5.0)] fill];
        [caption drawAtPoint:CGPointMake(33.0,(bh-extent.height)*.5+.2) withAttributes:attrs];
    }];
    _plaqueName=[caption copy];
}

// Below the minimum decor size nothing can be drawn: drop the stale bitmap and
// hide the chrome layers so no stretched ghost of a previous size lingers.
// The back cache is dropped too, so the next valid layout repaints at once
// instead of deferring through the settle timer with an empty card.
- (void)mpClearDecor {
    _backImage=nil;_backSize=CGSizeZero;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.layer.contents=nil;
    _roofLayer.hidden=YES;_plaqueLayer.hidden=YES;
    [CATransaction commit];
}

- (BOOL)mpEnsureBackW:(CGFloat)w H:(CGFloat)H top:(CGFloat)top {
    const CGFloat h=H-top;
    if(w<120.||h<54.)return NO;
    if(!_backImage||fabs(_backSize.width-w)>.5||fabs(_backSize.height-H)>.5||_backBunting!=_liveBunting)[self buildBackW:w H:H top:top];
    if(!_roofImage)[self buildRoof];
    NSString *caption=_name.length?_name:@"小橘的家";
    if(!_plaqueImage||![_plaqueName isEqualToString:caption])[self buildPlaque:caption];
    return _backImage&&_roofImage&&_plaqueImage;
}

// While the composer height is animating (keyboard open/close, send reflow),
// keep the previous bitmap stretched by the layer and only rasterize a fresh
// one once the size stopped changing for ~120 ms.
- (void)mpSizeSettled {
    const CGFloat w=CGRectGetWidth(self.bounds),H=CGRectGetHeight(self.bounds);
    _settleTries=0;
    if(w<120.||H-24.<54.){[self mpClearDecor];return;}
    if(!_backImage||fabs(_backSize.width-w)>.5||fabs(_backSize.height-H)>.5||_backBunting!=_liveBunting)[self buildBackW:w H:H top:24.];
    [self mpApplyDecor];
}
- (void)mpScheduleSettle {
    _sizeCheckAt=CACurrentMediaTime();
    if(_settleScheduled)return;
    _settleScheduled=YES;
    __weak MPComposerDecor *weak=self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.13*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        MPComposerDecor *me=weak;if(!me)return;
        me->_settleScheduled=NO;
        // Lifecycle guard: a decor that left its superview (porch left, room
        // closed, host torn down) must not rasterize a fresh full-size bitmap.
        if(me.superview==nil)return;
        // Bounded: a sub-pixel size jitter that never settles must not loop
        // forever without a fresh bitmap. After ~12 tries (~1.6 s) build once.
        if(CACurrentMediaTime()-me->_sizeCheckAt<.12&&me->_settleTries++<12){[me mpScheduleSettle];return;}
        [me mpSizeSettled];
    });
}

// Live appearance: three cached images assigned to layers. Moving the pet only
// moves _roofLayer.position; no drawRect:, setNeedsDisplay or image rebuild.
- (void)mpApplyDecor {
    const CGFloat w=CGRectGetWidth(self.bounds),H=CGRectGetHeight(self.bounds),top=24.;
    if(w<120.||H-top<54.){[self mpClearDecor];return;}
    if(_backImage&&(fabs(_backSize.width-w)>.5||fabs(_backSize.height-H)>.5)){
        // Height transition in progress: defer the raster, reuse old back.
        [self mpScheduleSettle];
    }else if(![self mpEnsureBackW:w H:H top:top])return;
    if(!_roofImage)[self buildRoof];
    NSString *caption=_name.length?_name:@"小橘的家";
    if(!_plaqueImage||![_plaqueName isEqualToString:caption])[self buildPlaque:caption];
    if(!_roofLayer||!_plaqueLayer||!_backImage||!_roofImage||!_plaqueImage)return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    id back=(__bridge id)_backImage.CGImage;
    if(self.layer.contents!=back)self.layer.contents=back;
    if(self.layer.contentsScale!=_backImage.scale)self.layer.contentsScale=_backImage.scale;
    if(_roofLayer.hidden)_roofLayer.hidden=NO;
    if(_plaqueLayer.hidden)_plaqueLayer.hidden=NO;
    CGRect roofBounds=CGRectMake(0,0,64.,28.);
    if(!CGRectEqualToRect(_roofLayer.bounds,roofBounds))_roofLayer.bounds=roofBounds;
    id roof=(__bridge id)_roofImage.CGImage;
    if(_roofLayer.contents!=roof)_roofLayer.contents=roof;
    if(_roofLayer.contentsScale!=_roofImage.scale)_roofLayer.contentsScale=_roofImage.scale;
    CGPoint roofPosition=CGPointMake(mpRoofAnchor(_homeX,w),top-27.+14.);
    if(!CGPointEqualToPoint(_roofLayer.position,roofPosition))_roofLayer.position=roofPosition;
    CGSize ps=_plaqueImage.size;
    CGRect plaqueBounds=CGRectMake(0,0,ps.width,ps.height);
    if(!CGRectEqualToRect(_plaqueLayer.bounds,plaqueBounds))_plaqueLayer.bounds=plaqueBounds;
    id plaque=(__bridge id)_plaqueImage.CGImage;
    if(_plaqueLayer.contents!=plaque)_plaqueLayer.contents=plaque;
    if(_plaqueLayer.contentsScale!=_plaqueImage.scale)_plaqueLayer.contentsScale=_plaqueImage.scale;
    CGPoint plaquePosition=CGPointMake(14.5+ps.width*.5,1.3+ps.height*.5);
    if(!CGPointEqualToPoint(_plaqueLayer.position,plaquePosition))_plaqueLayer.position=plaquePosition;
    [CATransaction commit];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self mpApplyDecor];
}

// TESTS/OFFSCREEN ONLY: previews, pixel tests and any manual snapshot call
// this. Production rendering never invokes drawRect: — mpApplyDecor assigns
// the three prerendered images straight to CALayer.contents, so live UIKit
// drawing stays on the layer path and this method must not be called by it.
- (void)drawRect:(CGRect)rect {
    (void)rect;
    const CGFloat w=CGRectGetWidth(self.bounds),H=CGRectGetHeight(self.bounds),top=24.;
    if(!UIGraphicsGetCurrentContext())return;
    if(![self mpEnsureBackW:w H:H top:top])return;
    [_backImage drawAtPoint:CGPointMake(0,0)];
    [_roofImage drawAtPoint:CGPointMake(mpRoofAnchor(_homeX,w)-32.,top-27.)];
    [_plaqueImage drawAtPoint:CGPointMake(14.5,1.3)];
}
@end
