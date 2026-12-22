#import "Borrow.h"
#import <QuartzCore/QuartzCore.h>
#include "Ink.h"

// All code here runs on the main thread and only when a foray is requested.
// Restrict lookup to the V3 list. No database, clipboard, input, message model,
// whole-screen capture or text-change/selection operations.
static BOOL mpShown(UIView *v){return v&&!v.hidden&&v.alpha>.02;}
static BOOL mpKind(UIView *v,NSString *suffix){
    return [NSStringFromClass(v.class) hasSuffix:suffix];
}
static BOOL mpUsable(CGRect r){
    return isfinite(r.origin.x)&&isfinite(r.origin.y)&&isfinite(r.size.width)&&isfinite(r.size.height)&&r.size.width>1&&r.size.height>1;
}
static UIView *mpScan(UIView *v,BOOL list,int depth,int *left){
    if(depth>65||--*left<0||!mpShown(v))return nil;
    if([v isKindOfClass:UICollectionView.class]){
        return list&&mpKind(v,@"NoAnimationCollectionView")?v:nil;
    }
    if([v isKindOfClass:UITextView.class]){
        UITextView *t=(UITextView *)v;
        return !list&&mpKind(v,@"SelectableMarkdownTextView")&&!t.editable&&!t.secureTextEntry&&
               !t.isFirstResponder&&!t.selectedRange.length?t:nil;
    }
    if([v isKindOfClass:UIControl.class]||[v isKindOfClass:UITableView.class]||[v isKindOfClass:UIImageView.class])return nil;
    for(UIView *s in v.subviews.reverseObjectEnumerator){
        UIView *r=mpScan(s,list,depth+1,left);if(r)return r;if(*left<=0)break;
    }
    return nil;
}
static UIColor *mpPaper(UIView *v){
    return [UIColor.systemBackgroundColor resolvedColorWithTraitCollection:v.traitCollection];
}
static BOOL mpFits(UIView *source,UIView *host,CGRect slot){
    if(!mpUsable(slot)||!CGRectContainsRect(host.bounds,slot))return NO;
    for(UIView *a=source;a&&a!=host;a=a.superview){
        if(!mpShown(a))return NO;
        if(a.clipsToBounds&&!CGRectContainsRect([a convertRect:a.bounds toView:host],slot))return NO;
    }
    return YES;
}
// Render only a small visible strip from the USER bubble's own cell. SwiftUI
// Text has no stable UIKit glyph index. In-memory connected ink, no OCR. A
// tightly cropped copy is made so the retained image cannot hold a whole row.
static NSData *mpPixels(UIView *v,CGRect local){
    if(!mpUsable(local)||local.size.width>300.01||local.size.height>48.01)return nil;
    size_t w=lround(local.size.width*2),h=lround(local.size.height*2);
    if(!w||!h||w>600||h>96)return nil;
    NSMutableData *d=[NSMutableData dataWithLength:w*h*4];
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx=CGBitmapContextCreate(d.mutableBytes,w,h,8,4*w,space,kCGBitmapByteOrder32Big|kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);if(!ctx)return nil;
    CGContextSetFillColorWithColor(ctx,mpPaper(v).CGColor);CGContextFillRect(ctx,CGRectMake(0,0,w,h));
    CGContextTranslateCTM(ctx,0,h);CGContextScaleCTM(ctx,2,-2);
    CGContextTranslateCTM(ctx,-local.origin.x,-local.origin.y);
    [v.layer renderInContext:ctx];CGContextRelease(ctx);return d;
}
// The ink box is always a sub-rect of the sampled band, so the same 2x render
// can serve both: crop the glyph patch instead of rasterizing the tree twice.
static NSData *mpCropPixels(NSData *pixels,int bw,int bh,int x,int y,int w,int h){
    if(!pixels||w<=0||h<=0||x<0||y<0||x+w>bw||y+h>bh)return nil;
    size_t stride=(size_t)bw*4;
    if(pixels.length<stride*(size_t)bh)return nil;
    const uint8_t *in=pixels.bytes;
    NSMutableData *out=[NSMutableData dataWithLength:(NSUInteger)((size_t)w*4*(size_t)h)];
    uint8_t *p=out.mutableBytes;if(!p)return nil;
    for(int j=0;j<h;j++)memcpy(p+(size_t)j*(size_t)w*4,in+(size_t)(y+j)*stride+(size_t)x*4,(size_t)w*4);
    return out;
}
static UIImage *mpCut(NSData *pixels,MPInk ink){
    const uint8_t *in=pixels.bytes;size_t n=(size_t)ink.w*ink.h;
    if(!in||!n||pixels.length!=n*4)return nil;
    // Make paper transparent. The original pixels under this overlay never change.
    NSMutableData *out=[pixels mutableCopy];uint8_t *p=out.mutableBytes;
    for(size_t i=0;i<n;i++,p+=4){
        int dr=abs(p[0]-ink.r),dg=abs(p[1]-ink.g),db=abs(p[2]-ink.b);
        if(dr+dg+db<32)memset(p,0,4);
    }
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    CGDataProviderRef prov=CGDataProviderCreateWithCFData((__bridge CFDataRef)out);
    CGImageRef cg=CGImageCreate(ink.w,ink.h,8,32,ink.w*4,space,kCGBitmapByteOrder32Big|kCGImageAlphaPremultipliedLast,prov,NULL,false,kCGRenderingIntentDefault);
    UIImage *im=cg?[UIImage imageWithCGImage:cg scale:2 orientation:UIImageOrientationUp]:nil;
    if(cg)CGImageRelease(cg);CGDataProviderRelease(prov);CGColorSpaceRelease(space);return im;
}

@implementation MPBorrow {
    __weak UIView *_source;
    __weak UICollectionViewCell *_cell;
    __weak UICollectionView *_list;
    NSIndexPath *_index;
    CGRect _local;
    CGPoint _offset;
    NSData *_sample;
    UIView *_cover;
    UIImageView *_piece;
    BOOL _changed;
    NSRange _one;
    NSString *_glyphText;
    double _checked;
}
- (void)changed:(NSNotification *)note {_changed=YES;}
- (void)dealloc { [NSNotificationCenter.defaultCenter removeObserver:self]; }
- (BOOL)covering {return _cover.superview!=nil;}
- (void)setup:(UIView *)source local:(CGRect)local slot:(CGRect)slot image:(UIImage *)image paper:(UIColor *)paper {
    _source=source;_local=local;_slot=slot;
    _cover=[[UIView alloc]initWithFrame:slot];_cover.backgroundColor=paper;
    _piece=[[UIImageView alloc]initWithImage:image];
    for(UIView *v in @[_cover,_piece]){
        v.userInteractionEnabled=NO;v.isAccessibilityElement=NO;v.accessibilityElementsHidden=YES;
    }
}
// Assistant content is a noneditable TextKit 1 view in build 16. Only query
// a small number of already visible glyphs. Reject links, attachments, digits,
// combining sequences and styling with a distinct background.
+ (instancetype)markdown:(UITextView *)v host:(UIView *)host zone:(CGRect)zone {
    if(!v||v.editable||v.secureTextEntry||v.selectedRange.length||v.isFirstResponder)return nil;
    CGRect available=CGRectIntersection([v convertRect:v.bounds toView:host],zone);
    if(!mpUsable(available))return nil;
    UIEdgeInsets ins=v.textContainerInset;
    CGRect local=CGRectOffset([host convertRect:available toView:v],-ins.left,-ins.top);
    NSLayoutManager *lm=v.layoutManager;NSTextContainer *tc=v.textContainer;
    NSRange span=[lm glyphRangeForBoundingRectWithoutAdditionalLayout:local inTextContainer:tc];
    if(!span.length||span.location==NSNotFound)return nil;
    NSUInteger cap=MIN((NSUInteger)16,span.length);
    NSUInteger start=span.location+arc4random_uniform((uint32_t)MIN((NSUInteger)UINT32_MAX,span.length));
    for(NSUInteger j=0;j<cap;j++){
        NSUInteger g=span.location+(start-span.location+j)%span.length;
        NSRange glyph=NSMakeRange(g,1),actual;
        NSRange one=[lm characterRangeForGlyphRange:glyph actualGlyphRange:&actual];
        if(!NSEqualRanges(glyph,actual)||one.length!=1||one.location>=v.textStorage.length)continue;
        CGRect box=[lm boundingRectForGlyphRange:glyph inTextContainer:tc];
        if(!mpUsable(box)||box.size.height<8||box.size.height>42||box.size.width<4||box.size.width>33||!CGRectContainsRect(local,box))continue;
        CGRect rect=CGRectOffset(box,ins.left,ins.top);
        CGRect slot=[v convertRect:rect toView:host];
        if(!CGRectContainsRect(zone,slot)||!mpFits(v,host,slot))continue;
        unichar c=[v.textStorage.string characterAtIndex:one.location];
        if(!((c>=0x4e00&&c<=0x9fff)||(c>='a'&&c<='z')||(c>='A'&&c<='Z')))continue;
        if([v.textStorage.string rangeOfComposedCharacterSequenceAtIndex:one.location].length!=1)continue;
        NSDictionary *attrs=[v.textStorage attributesAtIndex:one.location effectiveRange:NULL];
        if(attrs[NSAttachmentAttributeName]||attrs[NSLinkAttributeName]||attrs[NSBackgroundColorAttributeName])continue;
        UIFont *font=attrs[NSFontAttributeName];
        if(font&&(font.fontDescriptor.symbolicTraits&UIFontDescriptorTraitMonoSpace))continue;
        // Redraw just this glyph (not the cell, text view or screen).
        UIGraphicsImageRendererFormat *fmt=[UIGraphicsImageRendererFormat defaultFormat];fmt.scale=2.;fmt.opaque=NO;
        UIGraphicsImageRenderer *renderer=[[UIGraphicsImageRenderer alloc]initWithSize:box.size format:fmt];
        UIImage *im=[renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx){
            [lm drawGlyphsForGlyphRange:glyph atPoint:CGPointMake(-box.origin.x,-box.origin.y)];
        }];
        if(!im)return nil;
        MPBorrow *pick=[self new];
        pick->_one=one;pick->_glyphText=[v.textStorage.string substringWithRange:one];
        [pick setup:v local:rect slot:slot image:im paper:mpPaper(v)];
        [NSNotificationCenter.defaultCenter addObserver:pick selector:@selector(changed:) name:NSTextStorageDidProcessEditingNotification object:v.textStorage];
        return pick;
    }
    return nil;
}
+ (instancetype)userCell:(UICollectionViewCell *)cell host:(UIView *)host zone:(CGRect)zone {
    // The user bubble is right-aligned, below attachments. Bound the sample
    // to the last visible text lines. Reject known non-user rows / controls.
    UIView *v=cell.contentView;
    if([cell.accessibilityIdentifier isEqualToString:@"wholeMessage"]||[v.accessibilityIdentifier isEqualToString:@"wholeMessage"])return nil;
    CGRect r=v.bounds;
    if(!mpUsable(r)||r.size.width<158||r.size.height<32)return nil;
    double right=floor(CGRectGetMaxX(r)-21),bottom=floor(CGRectGetMaxY(r)-9);
    // Aim near the trailing edge, so the bubble (not the page) is the
    // dominant background even on a single short line of Chinese text.
    double width=fmin(104.,floor(r.size.width-94)),height=fmin(44.,floor(r.size.height-16));
    CGRect band=CGRectMake(right-width,bottom-height,width,height);
    band=CGRectIntersection(band,[host convertRect:zone toView:v]);
    if(!mpUsable(band))return nil;
    CGFloat x=ceil(band.origin.x),y=ceil(band.origin.y);
    band=CGRectMake(x,y,floor(CGRectGetMaxX(band))-x,floor(CGRectGetMaxY(band))-y);
    if(band.size.width<18||band.size.height<13)return nil;
    NSData *pixels=mpPixels(v,band);if(!pixels)return nil;
    int w=lround(band.size.width*2),h=lround(band.size.height*2);MPInk ink={0};
    int aimX=MAX(0,w-36-(int)arc4random_uniform((uint32_t)MAX(1,w/3)));
    if(!mpInk(pixels.bytes,w,h,aimX,h-22,&ink))return nil;
    if(ink.w<=0||ink.h<=0||ink.x<0||ink.y<0||ink.x+ink.w>w||ink.y+ink.h>h)return nil;
    CGRect rect=CGRectMake(x+ink.x/2.,y+ink.y/2.,ink.w/2.,ink.h/2.);
    CGRect slot=[v convertRect:rect toView:host];
    if(!CGRectContainsRect(zone,slot)||!mpFits(v,host,slot))return nil;
    // Crop the glyph out of the strip already rendered above instead of
    // rasterizing the cell subtree a second time.
    NSData *patch=mpCropPixels(pixels,w,h,ink.x,ink.y,ink.w,ink.h);
    if(!patch)patch=mpPixels(v,rect);
    UIImage *im=mpCut(patch,ink);if(!im)return nil;
    UIColor *paper=[UIColor colorWithRed:ink.r/255. green:ink.g/255. blue:ink.b/255. alpha:1];
    MPBorrow *pick=[self new];pick->_sample=patch;pick->_fromUser=YES;
    [pick setup:v local:rect slot:slot image:im paper:paper];return pick;
}
+ (instancetype)pickIn:(UIView *)host visible:(CGRect)zone preferUser:(BOOL)user {
    if(!mpUsable(zone)||!NSThread.isMainThread)return nil;
    int left=200;
    UICollectionView *list=(UICollectionView *)mpScan(host,YES,0,&left);
    if(!list||list.dragging||list.decelerating||list.tracking)return nil;
    zone=CGRectIntersection(zone,[list convertRect:list.bounds toView:host]);
    if(!mpUsable(zone))return nil;
    NSArray<UICollectionViewCell *> *cells=list.visibleCells;
    int samples=0;
    for(int pass=0;pass<2;pass++){
        BOOL users=pass?!user:user;
        for(UICollectionViewCell *cell in cells){
            if(!mpShown(cell)||!mpKind(cell,users?@"WholeMessageCellV3":@"AssistantBlockCellV3"))continue;
            CGRect frame=[cell convertRect:cell.bounds toView:host];
            if(!CGRectIntersectsRect(frame,zone))continue;
            MPBorrow *pick=nil;
            if(users){
                if(samples++>=2)break;
                pick=[self userCell:cell host:host zone:zone];
            }else{
                int budget=120;
                UITextView *v=(UITextView *)mpScan(cell.contentView,NO,0,&budget);
                if(v)pick=[self markdown:v host:host zone:zone];
            }
            if(!pick)continue;
            CGPoint mid=CGPointMake(CGRectGetMidX(pick.slot),CGRectGetMidY(pick.slot));
            UIView *hit=[host hitTest:mid withEvent:nil];
            if(hit&&hit!=cell&&hit!=list&&![hit isDescendantOfView:cell])continue;
            if([hit isKindOfClass:UIControl.class])continue;
            pick->_cell=cell;pick->_list=list;pick->_offset=list.contentOffset;
            pick->_index=[list indexPathForCell:cell];
            if(pick->_index)return pick;
        }
    }
    return nil;
}
- (BOOL)stillHere:(UIView *)host visible:(CGRect)zone at:(double)now {
    return [self stillCode:host visible:zone at:now]==0;
}
- (NSInteger)stillCode:(UIView *)host visible:(CGRect)zone at:(double)now {
    UICollectionViewCell *cell=_cell;UICollectionView *list=_list;UIView *v=_source;
    if(!v||!cell||!list||!host)return 11;
    if(list.dragging||list.decelerating||list.tracking)return 12;
    if(![v isDescendantOfView:cell])return 14;
    if(![cell isDescendantOfView:list]||![list isDescendantOfView:host])return 15;
    if(![_index isEqual:[list indexPathForCell:cell]])return 17;
    CGRect cur=[v convertRect:_local toView:host];
    if(!mpUsable(cur))return 18;
    if(!CGRectContainsRect(zone,cur))return 16;
    if(!CGPointEqualToPoint(_offset,list.contentOffset)||fabs(cur.origin.y-_slot.origin.y)>.4||
       fabs(cur.origin.x-_slot.origin.x)>.4||fabs(cur.size.width-_slot.size.width)>.4||
       fabs(cur.size.height-_slot.size.height)>.4){
        // A streaming reply makes the list auto-scroll, or a row above re-lays
        // out, without any finger touching the list. The lifted glyph is still
        // the same glyph, just at a new window position: move our anchor to
        // follow it instead of cutting the visit short (it looked like
        // "suddenly snapped back").
        _offset=list.contentOffset;_slot=cur;
    }
    if(!_fromUser && (((UITextView *)v).selectedRange.length||v.isFirstResponder))return 19;
    if(_changed&&!_fromUser){
        _changed=NO;UITextView *tv=(UITextView *)v;
        // TextKit may append text below our line or refresh attributes during
        // streaming. Those edits do not invalidate a lifted glyph unless its
        // own UTF-16 span or box changes. Never copy/modify the original.
        if(!_one.length||_one.location+_one.length>tv.textStorage.length)return 20;
        if(![[tv.textStorage.string substringWithRange:_one] isEqualToString:_glyphText])return 21;
        NSRange gr=[tv.layoutManager glyphRangeForCharacterRange:_one actualCharacterRange:NULL];
        if(gr.length!=1)return 22;
        CGRect b=[tv.layoutManager boundingRectForGlyphRange:gr inTextContainer:tv.textContainer];
        UIEdgeInsets ins=tv.textContainerInset;b.origin.x+=ins.left;b.origin.y+=ins.top;
        if(fabs(b.origin.x-_local.origin.x)>.4||fabs(b.origin.y-_local.origin.y)>.4||
           fabs(b.size.width-_local.size.width)>.4||fabs(b.size.height-_local.size.height)>.4)return 23;
    }
    if(now-_checked>.40){
        _checked=now;
        if(![list.visibleCells containsObject:cell])return 24;
        if(!mpFits(v,host,cur))return 25;
        if(_sample&&![_sample isEqualToData:mpPixels(v,_local)])return 26;
    }
    return 0;
}
- (void)paint:(MPScene)s actor:(UIView *)actor {
    UIView *parent=actor.superview;
    if(!parent||!s.mask){[self restore];return;}
    [CATransaction begin];[CATransaction setDisableActions:YES];
    if(!_cover.superview)[parent insertSubview:_cover belowSubview:actor];
    _cover.frame=_slot;
    if(s.scale>.025){
        CGFloat w=_slot.size.width*s.scale,h=_slot.size.height*s.scale;
        _piece.frame=CGRectMake(s.bit.x-w*.5,s.bit.y-h*.5,w,h);
        if(!_piece.superview)[parent insertSubview:_piece aboveSubview:actor];
    }else [_piece removeFromSuperview];
    [CATransaction commit];
}
- (void)restore {
    if(_cover.superview)[_cover removeFromSuperview];
    if(_piece.superview)[_piece removeFromSuperview];
}
@end
