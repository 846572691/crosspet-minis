#import "Bubble.h"
#import <QuartzCore/QuartzCore.h>
#include "Chatter.h"

@implementation MPPipBubble {
    UIView *_body;
    UILabel *_text;
    CAShapeLayer *_tail;
    CGSize _fit;
    CGFloat _tailX;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if(!(self=[super initWithFrame:frame]))return nil;
    self.hidden=YES;self.userInteractionEnabled=NO;
    self.isAccessibilityElement=NO;self.accessibilityElementsHidden=YES;
    self.accessibilityIdentifier=@"MinisPip.Bubble";
    UIColor *fill=[UIColor colorWithRed:.19 green:.125 blue:.10 alpha:.98];
    _tail=[CAShapeLayer layer];_tail.fillColor=fill.CGColor;[self.layer addSublayer:_tail];
    _body=[UIView new];_body.backgroundColor=fill;_body.layer.cornerRadius=8;
    _body.layer.borderColor=[UIColor colorWithRed:.98 green:.61 blue:.43 alpha:.55].CGColor;
    _body.layer.borderWidth=.5;[self addSubview:_body];
    _text=[UILabel new];_text.font=[UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
    _text.textColor=[UIColor colorWithRed:1 green:.94 blue:.88 alpha:1];
    _text.numberOfLines=2;_text.textAlignment=NSTextAlignmentCenter;
    _text.lineBreakMode=NSLineBreakByTruncatingTail;[_body addSubview:_text];
    return self;
}
- (void)prepareLine:(NSString *)line {
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.hidden=YES;_text.text=line;
    CGSize text=[_text sizeThatFits:CGSizeMake(MPBubbleMaxWidth-14,MPBubbleMaxBody-7)];
    _fit=CGSizeMake(fmin(MPBubbleMaxWidth,fmax(25,ceil(text.width)+14)),
                    fmin(MPBubbleMaxBody,fmax(19,ceil(text.height)+7)));
    _body.frame=(CGRect){CGPointZero,_fit};_text.frame=CGRectInset(_body.bounds,7,3);
    _tailX=-1;
    [CATransaction commit];
}
- (void)follow:(CGRect)actor inside:(CGRect)bounds safe:(UIEdgeInsets)safe offset:(CGFloat)offset grid:(CGFloat)grid {
    CGFloat left=CGRectGetMinX(bounds)+safe.left+6,right=CGRectGetMaxX(bounds)-safe.right-6;
    CGFloat mid=CGRectGetMidX(actor),y=CGRectGetMinY(actor)+offset-_fit.height-6;
    BOOL hide= !_text.text.length||right-left<_fit.width||y<CGRectGetMinY(bounds)+safe.top+4;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    if(!hide){
        CGFloat x=fmin(right-_fit.width,fmax(left,mid-_fit.width/2));
        x=round(x*grid)/grid;y=round(y*grid)/grid;
        CGRect r=CGRectMake(x,y,_fit.width,_fit.height+4);
        if(!CGRectEqualToRect(self.frame,r))self.frame=r;
        CGFloat tx=fmin(_fit.width-8,fmax(8,round((mid-x)*grid)/grid));
        if(tx!=_tailX){
            CGFloat h=_fit.height;CGMutablePathRef p=CGPathCreateMutable();
            CGPathMoveToPoint(p,NULL,tx-3.5,h-1);CGPathAddLineToPoint(p,NULL,tx+3.5,h-1);
            CGPathAddLineToPoint(p,NULL,tx,h+4);CGPathCloseSubpath(p);
            _tail.path=p;CGPathRelease(p);_tailX=tx;
        }
    }
    if(self.hidden!=hide)self.hidden=hide;
    [CATransaction commit];
}
@end
