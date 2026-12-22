#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import "Bubble.h"
#import "Borrow.h"
#import "Rain.h"
#import "Home.h"
#include "Mischief.h"
#include "Rhythm.h"
#include "Stunt.h"
#include "Chatter.h"
#import "StageBook.h"
#import "RoomArt.h"
#import "Garden.h"
#import "Kitten.h"
#import "MPHostConstants.h"
#include "DailyMoment.h"
#include "FrameTiming.h"
#import "ToyArt.h"
#import "Panorama.h"
#include "HouseLife.h"
#import "RoomScreen.h"
// Anticipate, tug once, release into a damped rebound. No 41 rad/s buzz.
// Both the card and the sprite use this one envelope; the draw runs only
// on the existing link and never retimes the draft operation at 0.30 s.
static CGFloat mpPullAt(double t,CGFloat size){
    if(t<=0.||t>=1.0)return 0.;
    double a=3.4+size*.08;
    if(t<.30){double u=sin(M_PI*t/.30);return (CGFloat)(-a*u*u);}
    double u=t-.30;
    return (CGFloat)(a*.90*sin(2.*M_PI*u/.34)*exp(-5.8*u)*(1.-u/.70));
}

// Only small numeric state transitions; never text, images or character offsets.
// file work on the display link; the worker never touches UIKit objects.
static void mpDiagFile(NSString *line,BOOL toys){
    static dispatch_queue_t io;static dispatch_once_t once;
    dispatch_once(&once,^{io=dispatch_queue_create("local.minispip.geometry",DISPATCH_QUEUE_SERIAL);});
    dispatch_async(io,^{
        @autoreleasepool {
            NSString *path=[NSTemporaryDirectory() stringByAppendingPathComponent:(toys?@"minispip-toys.log":@"minispip-panorama.log")];
            NSData *data=[[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
            FILE *fp=fopen(path.fileSystemRepresentation,"ab");if(!fp)return;
            if(!fseek(fp,0,SEEK_END)){
                long size=ftell(fp);
                unsigned long cap=toys?16384:131072;
                if(size>=0&&data.length<=cap){
                    if((unsigned long)size+data.length>cap){
                        fclose(fp);fp=fopen(path.fileSystemRepresentation,"wb");if(!fp)return;
                    }
                    fwrite(data.bytes,1,data.length,fp);
                }
            }
            fclose(fp);
        }
    });
}
static void mpDiag(NSString *line){mpDiagFile(line,NO);}
static UIColor *mpOrange(void){return [UIColor colorWithRed:.94 green:.46 blue:.30 alpha:1];}
static MPBox mpBox(CGRect r){return (MPBox){r.origin.x,r.origin.y,r.size.width,r.size.height};}
static bool mpVisible(UIView *v){return v && !v.hidden && v.alpha>.01;}
static bool mpField(UIView *v){
    return [v isKindOfClass:UITextView.class] &&
        ([v.accessibilityIdentifier isEqualToString:@"composerTextView"] ||
         [NSStringFromClass(v.class) hasSuffix:@"PastableUITextView"]);
}
static BOOL mpDraftEditing(UIView *field){
    if(![field isKindOfClass:UITextView.class])return NO;
    UITextView *editor=(UITextView *)field;
    return editor.isFirstResponder||editor.markedTextRange!=nil;
}
// Grapheme (composed character) ranges of the visible UTF-16 string, in order.
static NSArray<NSValue *> *mpGlyphRanges(NSString *s) {
    NSMutableArray<NSValue *> *out=[NSMutableArray array];
    NSUInteger i=0,n=s.length;
    while(i<n){
        NSRange r=[s rangeOfComposedCharacterSequenceAtIndex:i];
        if(r.length<1)break;
        [out addObject:[NSValue valueWithRange:r]];
        i=r.location+r.length;
    }
    return out;
}
// Search only the visible tree. Never inspect the editor's string, selection or pasteboard.
static UIView *mpFind(UIView *v,UIWindow *w,int depth){
    if(!mpVisible(v)||depth>80)return nil;
    if(mpField(v)){
        CGRect r=[v convertRect:v.bounds toView:w];
        if(r.size.width>=100 && r.size.height>4 && CGRectContainsPoint(w.bounds,CGPointMake(CGRectGetMidX(r),CGRectGetMidY(r))))return v;
    }
    if([v isKindOfClass:UICollectionView.class]||[v isKindOfClass:UITableView.class]||[v isKindOfClass:UITextView.class])return nil;
    for(UIView *child in v.subviews.reverseObjectEnumerator){
        UIView *f=mpFind(child,w,depth+1); if(f)return f;
    }
    return nil;
}
static BOOL mpUncovered(UIView *f,UIWindow *w){
    if(!f||f.window!=w||!w.isKeyWindow||!mpVisible(w))return NO;
    for(UIView *v=f;v;v=v.superview)if(!mpVisible(v))return NO;
    UIViewController *vc=w.rootViewController;
    while(vc.presentedViewController){vc=vc.presentedViewController;
        if(!vc.isBeingDismissed&&![f isDescendantOfView:vc.viewIfLoaded])return NO;}
    return YES;
}
// Geometry-only fallback for the SwiftUI layout flattened into its hosting view.
// A flattened page can hold hundreds of views, so the walk carries a node
// budget: the inset only seeds a top margin and must never cost an unbounded
// sweep of the host tree. 250 nodes covers any real composer row.
#define MPRowsBudget 250
static void mpRows(UIView *v,UIView *field,UIWindow *w,MPBox box,MPBox *out,int *n,int *budget,int depth){
    if(*n>=12||depth>64||!mpVisible(v)||v==field)return;
    if(*budget<=0)return;
    --*budget;
    if([v isKindOfClass:UIScrollView.class]){
        if([v isKindOfClass:UITextView.class]||[v isKindOfClass:UICollectionView.class]||[v isKindOfClass:UITableView.class])return;
        MPBox r=mpBox([v convertRect:v.bounds toView:w]);
        if(r.h>=28&&r.h<=162&&r.y<box.y&&r.y>=box.y-320&&mpNear(box,r))out[(*n)++]=r;
        if(![field isDescendantOfView:v])return;
    }
    for(UIView *s in v.subviews)mpRows(s,field,w,box,out,n,budget,depth+1);
}
// Use geometry, not unstable SwiftUI class names or a fixed ancestor index.
// Measure in a single local space, so a sheet transform cannot change the match.
static UIView *mpCard(UIView *f,UIWindow *w){
    for(UIView *p=f.superview;p&&p!=w;p=p.superview){
        if(p.bounds.size.width<=f.bounds.size.width+24)continue;
        if(mpSurface(mpBox([f convertRect:f.bounds toView:p]),mpBox(p.bounds)))return p;
    }
    return nil;
}
// Used only when SwiftUI did not materialise a distinct card.
static double mpInset(UIView *f,UIWindow *w,MPBox field){
    int n=0,budget=MPRowsBudget;MPBox rows[12];mpRows(w,f,w,field,rows,&n,&budget,0);
    return field.y-mpRoof(field,rows,n);
}
static BOOL mpFiniteRect(CGRect r){
    return isfinite(r.origin.x)&&isfinite(r.origin.y)&&isfinite(r.size.width)&&isfinite(r.size.height)&&r.size.width>1&&r.size.height>1;
}
// Never mix a model window and a presentation layer or vice versa. For a
// stationary layer without a render copy, use the *whole* model tree only once
// the hierarchy is quiet. Uncommitted/moving samples cannot reveal the pet.
typedef struct { CGRect edge,model,shown,bounds; } MPComposerSample;
typedef struct {
    double from,last,gap,work,lastWork,contactAt;
    unsigned frames,intervals,late,held,docked,wrapped,eligible,clip,scale,detached;
    unsigned moving,paired,movingPaired,guided,resizing,heightChanges,far;
    double errMax,errSum;
} MPFrameStats;
// ProMotion: ask the screen, never assume a device model. The host app also
// needs CADisableMinimumFrameDurationOnPhone, otherwise iOS caps it at 60.
// Low Power Mode keeps 60; ordinary screens stay at their own maximum.
static NSInteger mpRefreshMax(NSInteger screenHz,BOOL lowPower){
    NSInteger top=screenHz>=120?120:screenHz>=60?screenHz:60;
    if(lowPower&&top>60)top=60;
    return top;
}
static void mpApplyRefresh(CADisplayLink *link,NSInteger screenHz,NSInteger cap){
    if(!link)return;
    NSInteger top=mpRefreshMax(screenHz,NSProcessInfo.processInfo.lowPowerModeEnabled);
    if(cap>=60&&cap<top)top=cap;
    CAFrameRateRange r=link.preferredFrameRateRange;
    if((NSInteger)r.maximum!=top||(NSInteger)r.preferred!=top||r.minimum>30.)
        link.preferredFrameRateRange=CAFrameRateRangeMake(30.,(float)top,(float)top);
}
static void mpFrameSample(MPFrameStats *p,double now,double finished,double stamp,double deadline){
    if(p->frames||p->last>0.){p->gap=fmax(p->gap,now-p->last);++p->intervals;}
    else p->from=now;
    p->last=now;++p->frames;
    double period=deadline-stamp;
    if(stamp>0.&&period>0.&&period<=.25&&finished>deadline)++p->late;
    p->lastWork=fmax(0.,finished-now);
    p->work=fmax(p->work,p->lastWork);
}
static MPFrameStats mpNextWindow(double now,double lastWork){
    // Preserve the preceding callback's cost across the log-window boundary.
    return (MPFrameStats){.from=now,.last=now,.lastWork=lastWork};
}
// All users in one display-link callback share the same presentation reads.
// Cache nil too. Do not retain these layer objects across callbacks; only the
// numeric composer geometry below can survive the callback. Each dock caller
// still checks its own area, corner clipping and permitted transforms.
typedef struct { CALayer *model,*shown; } MPPresentationRead;
enum { MPPresentationReadLimit=8 };
typedef struct {
    MPPresentationRead items[MPPresentationReadLimit];
    unsigned count;
    BOOL fresh;
} MPPresentationFrame;
static CALayer *mpReadPresentation(MPPresentationFrame *frame,CALayer *layer){
    if(!layer)return nil;
    if(!frame)return layer.presentationLayer;
    for(unsigned i=0;i<frame->count;i++)
        if(frame->items[i].model==layer)return frame->items[i].shown;
    CALayer *shown=layer.presentationLayer;
    if(frame->count<MPPresentationReadLimit)
        frame->items[frame->count++]=(MPPresentationRead){layer,shown};
    return shown;
}
// While stationary reuse numeric geometry until a periodic correction. Cold
// attach, model changes and scaling still get uninterrupted sampling.
#define MPPresentedEvery 12
#define MPPresentedHold .40
typedef struct {
    CGRect shown,bounds,target;
    double at,hold;
    unsigned gap;
    __weak UIView *source;
} MPPresentedCache;
static MPPresentedCache mpPresented;
// YES when the cached sample must be replaced by a fresh render-server read.
static BOOL mpPresentedDue(MPPresentedCache *c,UIView *source,CGRect target,double now,BOOL cold,BOOL scaled){
    ++c->gap;
    BOOL moved=!CGRectEqualToRect(target,c->target);
    if(cold||scaled||moved){c->target=target;c->hold=now+MPPresentedHold;return YES;}
    if(c->source!=source||c->at<=0.||now<c->at)return YES;
    if(now<c->hold||c->gap>=MPPresentedEvery)return YES;
    return NO;
}
static BOOL mpPresentedRect(UIView *v,UIWindow *w,MPPresentationFrame *frame,CGRect *out,CGRect *bounds,BOOL allowStatic,BOOL cold){
    CALayer *pw=mpReadPresentation(frame,w.layer),*pv=mpReadPresentation(frame,v.layer);
    if(!pv||!pw){
        if(!allowStatic)return NO;
        for(UIView *a=v;a;a=a.superview)if(a.layer.animationKeys.count)return NO;
        *bounds=v.bounds;*out=[v convertRect:*bounds toView:w];return mpFiniteRect(*out);
    }
    if(pv.hidden||pv.opacity<.01f)return NO;
    if(cold){
        // The pet must not precede the host page fade.
        for(CALayer *a=pv;a;a=a.superlayer)if(a.hidden||a.opacity<.90f)return NO;
    }
    *bounds=pv.bounds;*out=[pv convertRect:*bounds toLayer:pw];
    return mpFiniteRect(*out);
}
// Deferred edit yield (see editingBegan:/typing:/update:). Only one host is
// ever attached (a single _screen), so a file-static replaces any new ivar and
// the ivar inventory in MPPipHostPrivate.h stays untouched.
#define MPQuietDeadline .25
static double mpQuietRequestAt;
static CGRect mpOutline(CGRect anchor,BOOL card,CGFloat inset){
    if(card)return anchor;
    return CGRectMake(anchor.origin.x-16,anchor.origin.y-inset,
                      anchor.size.width+32,anchor.size.height+inset);
}
static BOOL mpTranslation(CATransform3D t){
    return CATransform3DIsAffine(t)&&t.m11==1.&&t.m22==1.&&t.m12==0.&&t.m21==0.;
}
// Dock only our own visual layer. The UIKit hit target stays in the window so
// the pet can be grabbed even when it is outside the composer's hit-test rect.
// If an ancestor would clip it or uses a non-translational transform, use the
// window overlay instead. Do not change any of the host's clipping or layout.
// A rounded rect is not a rectangle inset by radius on *all* sides. The
// central horizontal and vertical strips remain safe to the very edge. At a
// corner we deliberately decline to guess at continuous-corner geometry.
static BOOL mpClearOfCorners(CALayer *layer,CGRect r){
    CGRect b=layer.bounds;
    if(!CGRectContainsRect(b,r))return NO;
    CGFloat c=fmin(layer.cornerRadius,.5*fmin(b.size.width,b.size.height));
    return c<=0||CGRectContainsRect(CGRectInset(b,c,0),r)||CGRectContainsRect(CGRectInset(b,0,c),r);
}
// Only select a parent with the same footprint as the real card. The same
// window, a full-screen hosting view, or a static scroll container is not a
// shared motion anchor. Never flatten or alter the app's mask or transforms.
typedef enum { MPWindowOnly=0, MPOnCard, MPOnWrapper, MPScale, MPClip, MPDetached } MPPlacement;
static MPPlacement mpDockFrame(UIView *source,UIView *host,CGRect shown,CGRect bounds,CGRect area,
                              BOOL tug,MPPresentationFrame *reads,UIView **dockOut,CGRect *out){
    *dockOut=nil;
    if(!source||!host||source==host||!mpFiniteRect(shown)||!mpFiniteRect(bounds)||!mpFiniteRect(area))return MPWindowOnly;
    if(fabs(shown.size.width-bounds.size.width)>.5||fabs(shown.size.height-bounds.size.height)>.5)return MPScale;
    CALayer *leaf=source.layer,*root=host.layer,*l=leaf;
    CGRect local=CGRectOffset(area,bounds.origin.x-shown.origin.x,bounds.origin.y-shown.origin.y);
    UIView *candidate=source;
    for(;l&&l!=root;l=l.superlayer){
        if(!mpTranslation(l.transform)||!mpTranslation(l.sublayerTransform)||
           !mpTranslation(l.superlayer.sublayerTransform))return MPScale;
        if(!l.mask&&(!l.masksToBounds||mpClearOfCorners(l,[leaf convertRect:local toLayer:l])))continue;
        // Step over only contiguous, identical composer wrappers. Require a
        // match at both the end of the layout and on the visible layer tree.
        UIView *v=candidate;
        for(int i=0;i<5&&v&&v!=host;i++){
            BOOL passed=(v.layer==l);
            v=v.superview;
            if(!v||v==host||[v isKindOfClass:UIScrollView.class])return MPClip;
            CGRect f=[source convertRect:source.bounds toView:v],b=v.bounds;
            if(tug&&fabs(f.origin.x-b.origin.x)<12.)f.origin.x=b.origin.x;
            if(!mpMatches(mpBox(f),mpBox(b),.5))return MPClip;
            if(passed){candidate=v;break;}
        }
        if(v!=candidate||!v||v==host)return MPClip;
    }
    if(l!=root)return MPDetached;
    if(candidate!=source){
        CALayer *src=mpReadPresentation(reads,leaf),*dst=mpReadPresentation(reads,candidate.layer);
        if((src==nil)!=(dst==nil))return MPClip;
        if(src){
            CGRect f=[src convertRect:src.bounds toLayer:dst],b=dst.bounds;
            if(tug&&fabs(f.origin.x-b.origin.x)<12.)f.origin.x=b.origin.x;
            if(!mpMatches(mpBox(f),mpBox(b),.5))return MPClip;
        }
        // Use the local rect, never the model endpoint in window space. A
        // deliberate horizontal tug is already committed to the inner card.
        CGRect f=[source convertRect:source.bounds toView:candidate];
        local=CGRectOffset(area,f.origin.x-shown.origin.x,f.origin.y-shown.origin.y);
    }
    *out=local;*dockOut=candidate;
    return candidate==source?MPOnCard:MPOnWrapper;
}
static UIImage *mpSprite(int a,int t,int dir,int *top){
    MPImage data;
    if(a>=MPCount&&a<RoomEnd)MPHouseRender(&data,a-MPCount,t,dir);
    else MPRender(&data,a,t,dir);
    if(top){
        *top=0;
        for(int y=0;y<MPH;y++){
            bool row=false;
            for(int x=0;x<MPW;x++)if(data.rgba[y][x][3]){row=true;break;}
            if(row){*top=y;break;}
        }
    }
    NSData *raw=[NSData dataWithBytes:&data length:sizeof data];
    CGDataProviderRef provider=CGDataProviderCreateWithCFData((__bridge CFDataRef)raw);
    CGColorSpaceRef space=CGColorSpaceCreateDeviceRGB();
    CGImageRef cg=CGImageCreate(MPW,MPH,8,32,MPW*4,space,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big,provider,NULL,false,kCGRenderingIntentDefault);
    UIImage *im=cg?[UIImage imageWithCGImage:cg]:nil;
    if(cg)CGImageRelease(cg);CGColorSpaceRelease(space);CGDataProviderRelease(provider);
    return im;
}
@interface MPPipActor : UIView
@property(nonatomic,readonly) BOOL fingerDown;
@property(nonatomic,readonly) CALayer *pictureLayer;
@property(nonatomic,readonly) UIView *footGuide;
@property(nonatomic) BOOL onFloor;
@property(nonatomic) CGFloat cushionLift;
@property(nonatomic,strong) UIImage *image;
@property(nonatomic) CGRect hitArea;
@property(nonatomic,copy) void (^press)(BOOL);
- (void)park;
- (void)paint:(UIImage *)image frame:(CGRect)frame hit:(CGRect)hit dock:(UIView *)dock local:(CGRect)local;
@end
@implementation MPPipActor
- (void)dealloc {[_pictureLayer removeFromSuperlayer];[_footGuide removeFromSuperview];}
- (CALayer *)paintParent {
    CALayer *p=_pictureLayer.superlayer;
    return _footGuide&&p==_footGuide.layer?p.superlayer:p;
}
- (void)park {
    [CATransaction begin];[CATransaction setDisableActions:YES];
    self.hidden=YES;[self.layer removeAllAnimations];
    [_pictureLayer removeFromSuperlayer];_pictureLayer.contents=nil;
    [_footGuide removeFromSuperview];_footGuide=nil;_onFloor=NO;
    self.image=nil;self.hitArea=CGRectZero;_fingerDown=NO;
    [CATransaction commit];
}
- (void)paint:(UIImage *)image frame:(CGRect)frame hit:(CGRect)hit dock:(UIView *)dock local:(CGRect)local {
    if(!image || !mpFiniteRect(frame))return;
    // For a bottom anchor, let UIKit resize the top margin in the same
    // layout transaction. A transparent 1-pt baseline carries only our ink;
    // the window actor remains the sole gesture receiver. Outside the card
    // (or when the parent opts out of autoresizing) keep the direct path.
    BOOL guided=dock&&_onFloor&&dock.autoresizesSubviews;
    CGRect baseline=guided?CGRectMake(CGRectGetMinX(dock.bounds),CGRectGetMaxY(dock.bounds)-6.,1.,1.):CGRectZero;
    CGRect pictureFrame=guided?CGRectMake(local.origin.x-baseline.origin.x,-frame.size.height-_cushionLift,frame.size.width,frame.size.height):
                        dock?local:(CGRect){CGPointZero,frame.size};
    BOOL first=self.hidden;
    BOOL sameSupport=guided?(_footGuide.superview==dock&&CGRectEqualToRect(_footGuide.frame,baseline)&&_pictureLayer.superlayer==_footGuide.layer):
                            (!_footGuide.superview&&_pictureLayer.superlayer==(dock?:self).layer);
    if(!first&&sameSupport&&self.image==image&&CGRectEqualToRect(_pictureLayer.frame,pictureFrame)&&
       CGRectEqualToRect(self.frame,frame)&&CGRectEqualToRect(self.hitArea,hit))return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    CALayer *parent=(dock?:self).layer;
    if(guided){
        if(!_footGuide){
            _footGuide=[[UIView alloc]initWithFrame:baseline];_footGuide.backgroundColor=UIColor.clearColor;
            _footGuide.opaque=NO;_footGuide.userInteractionEnabled=NO;_footGuide.accessibilityElementsHidden=YES;
            _footGuide.layer.zPosition=2.;_footGuide.autoresizingMask=UIViewAutoresizingFlexibleTopMargin;
        }
        if(_footGuide.superview!=dock)[dock addSubview:_footGuide];
        if(!CGRectEqualToRect(_footGuide.frame,baseline))_footGuide.frame=baseline;
        parent=_footGuide.layer;
    }else if(_footGuide.superview)[_footGuide removeFromSuperview];
    if(!_pictureLayer){
        _pictureLayer=[CALayer layer];_pictureLayer.zPosition=2.;
        _pictureLayer.magnificationFilter=kCAFilterNearest;_pictureLayer.minificationFilter=kCAFilterNearest;
    }
    if(first)[self.layer removeAllAnimations];
    if(!CGRectEqualToRect(self.frame,frame))self.frame=frame;
    if(_pictureLayer.superlayer!=parent)[parent addSublayer:_pictureLayer];
    if(!CGRectEqualToRect(_pictureLayer.frame,pictureFrame))_pictureLayer.frame=pictureFrame;
    if(_pictureLayer.contents!=(__bridge id)image.CGImage)_pictureLayer.contents=(__bridge id)image.CGImage;
    self.image=image;self.hitArea=hit;
    if(first)self.hidden=NO; // Last: no visible intermediate frame at the old position.
    [CATransaction commit];
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {_fingerDown=YES;}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {_fingerDown=NO;}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {_fingerDown=NO;}
- (void)didMoveToWindow {[super didMoveToWindow];_fingerDown=NO;}
- (BOOL)pointInside:(CGPoint)p withEvent:(UIEvent *)event{return CGRectContainsPoint(self.hitArea,p)&&CGRectContainsPoint(self.bounds,p);}
- (BOOL)accessibilityActivate{if(self.press)self.press(NO);return YES;}
- (BOOL)accessibilityPerformMagicTap{if(self.press)self.press(YES);return YES;}
- (BOOL)accessibilityShowMenu{if(self.press)self.press(YES);return YES;}
@end

// Fixed-size RGBA frames never affect intrinsic size. Publish only contents
// so UIKit does not have to re-evaluate image layout on every ball movement.
@interface MPKittenPlane : UIView
@property(nonatomic,strong) UIImage *image;
@end
@implementation MPKittenPlane
- (instancetype)initWithFrame:(CGRect)frame {
    if((self=[super initWithFrame:frame])){
        self.opaque=NO;self.userInteractionEnabled=NO;
        self.isAccessibilityElement=NO;self.accessibilityElementsHidden=YES;
        self.layer.magnificationFilter=kCAFilterNearest;
        self.layer.minificationFilter=kCAFilterNearest;
    }
    return self;
}
- (void)setImage:(UIImage *)image {
    if(_image==image)return;
    _image=image;
    self.layer.contents=(__bridge id)image.CGImage;
}
@end

#import "Starlake.h"
#import "DreamArt.h"
#import "CelebrationArt.h"
#import "FullScreenArt.h"
#import "PostOffice.h"
#import "MPPipHostPrivate.h"
@implementation MPPipHost
#include "Paws.inc"
#include "Cheers.inc"
#include "PanoramaHost.inc"
#include "GardenHost.inc"
#include "DreamHost.inc"
#include "CelebrationHost.inc"
#include "FullScreenHost.inc"
#include "KittenHost.inc"
#include "RoomHost.inc"
#include "ToyHost.inc"
#include "AtlasHost.inc"
#include "MPPipHostLifecycle.inc"
#include "MPPipHostPreferences.inc"
#include "MPPipHostDailyMoment.inc"
- (void)record:(NSString *)event time:(double)now {
    CALayer *ink=_actor.pictureLayer;
    mpDiag([NSString stringWithFormat:MP_RELEASE @" pid=%d t=%.3f %@ card=%d roof=%.3f edgeGap=%.3f feet=%.3f stage=%d samples=%u guide=%u resizeFallback=%u height=%u over2=%u wall=%d pan=%d trim=%d ink=%d home=%d guest=%d",(int)getpid(),now,event,(int)(_card!=nil),_roof,_gap,CGRectGetMaxY(_actor.frame),(int)_stunt.stage,_gate.count,_perf.guided,_perf.resizing,_perf.heightChanges,_perf.far,_wallRows,(int)(_panorama.superview&&_panorama.image),(int)(_decor.superview!=nil),(int)(ink.superlayer&&ink.contents&&!ink.hidden&&!_actor.hidden),(int)_home,(int)(_kittenView.superview&&_kittenView.image)]);
}
- (void)finishDecor {
    [self hideRoom];_sofaAfter=0.;_lastSeatLift=0.;
    [_decor removeFromSuperview];_decor=nil;
}
- (void)leavePorch {
    // Only the trim belongs to the orange resident. The panorama, kitten
    // and any ball in flight remain on the same measured surface.
    if(![self kittenRoomAvailable]){[self finishDecor];return;}
    [self endSeat];_sofaAfter=0.;_lastSeatLift=0.;
    [_decor removeFromSuperview];_decor=nil;
}
- (void)syncDecor {
    UIView *host=_actor.superview;
    if(!_home||!host||_actor.hidden){[self finishDecor];return;}
    const CGFloat topPad=24.;
    CGRect frame=CGRectMake(CGRectGetMinX(_composerRect),CGRectGetMinY(_composerRect)-topPad,
                            CGRectGetWidth(_composerRect),CGRectGetHeight(_composerRect)+topPad);
    if(frame.size.width<120.||frame.size.height<78.){[self finishDecor];return;}
    CGFloat localHome=mpClamp(_anchorLeft+_homeX*_range-CGRectGetMinX(frame),0,CGRectGetWidth(frame));
    UIView *dock=nil;CGRect local=CGRectZero;
    mpDockFrame(_dockSource,host,_dockShown,_dockBounds,frame,_mischiefActive&&!_mischiefAutomatic,_presentationFrame,&dock,&local);
    BOOL shared=dock!=nil&&fabs(dock.bounds.size.height-_dockBounds.size.height)<=.5;
    if(shared)frame=local;
    if(!_decor){
        BOOL liveBunting=_panorama.superview&&_panorama.image;
        _decor=[[MPComposerDecor alloc]initWithFrame:frame homeX:localHome name:_homeName liveBunting:liveBunting];
    }else{
        if(!CGRectEqualToRect(_decor.frame,frame))_decor.frame=frame;
        _decor.homeX=localHome;_decor.name=_homeName;
    }
    UIView *parent=shared?dock:host;
    if(_decor.superview!=parent){
        _decor.autoresizingMask=shared?(UIViewAutoresizingFlexibleHeight|UIViewAutoresizingFlexibleWidth):UIViewAutoresizingNone;
        _decor.layer.zPosition=shared?1.:0.;
        if(shared)[parent addSubview:_decor];
        else [parent insertSubview:_decor belowSubview:_actor];
    }
}
- (void)applyFieldPull:(CGFloat)dx {
    UIView *v=_mischiefView;if(!v)return;
    CATransform3D t=_mischiefOriginal;
    if(fabs(dx)>.001)t=CATransform3DConcat(t,CATransform3DMakeTranslation(dx,0,0));
    if(CATransform3DEqualToTransform(v.layer.transform,t))return;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    v.layer.transform=t;
    [CATransaction commit];
}
- (void)startMischief:(double)now {
    if(_mischiefActive||_actor.hidden||_stunt.stage!=MPGrounded||mpDraftEditing(_field))return;
    if(![_field isKindOfClass:UITextView.class])return;
    UITextView *tv=(UITextView *)_field;
    if(tv.window!=_actor.window||!mpVisible(tv))return;
    [self endVisit:now completed:NO];[self hush];
    _mischiefActive=YES;_mischiefRolled=NO;_mischiefDeleted=NO;
    _mischiefStart=now;_mischiefUntil=now+mpMischiefDuration(NO);
    UIView *shake=_mischiefAutomatic?nil:((_card&&_card.window==_actor.window)?_card:tv);
    _mischiefView=shake;_mischiefOriginal=shake.layer.transform;
    _touch.end=0;_typingUntil=0;_cueRainAt=0;
    [self applyFieldPull:0];
    [self record:@"tug" time:now];
    [self record:[NSString stringWithFormat:@"tugInfo mark=%d fr=%d",tv.markedTextRange?1:0,tv.isFirstResponder?1:0] time:now];
    if(!_mischiefAutomatic)[self say:tv.text.length?@"扯一下你的字！":@"借你的框晃晃！" voice:MPStoryVoice now:now];
}

- (void)finishMischief:(BOOL)cancelled now:(double)now {
    if(!_mischiefActive)return;
    UIView *v=_mischiefView;
    if(v){
        [CATransaction begin];[CATransaction setDisableActions:YES];
        v.layer.transform=_mischiefOriginal;
        [CATransaction commit];
    }
    _mischiefActive=NO;_mischiefView=nil;_mischiefRolled=NO;_mischiefAutomatic=NO;
    [self record:cancelled?@"tugCancel":(_mischiefDeleted?@"tugAte":@"tugEnd") time:now];
}
- (BOOL)runTrick:(int)trick now:(double)now {
    _trickLine=nil;
    if(![_field isKindOfClass:UITextView.class])return NO;
    UITextView *tv=(UITextView *)_field;
    if(tv.window!=_actor.window||!mpVisible(tv)||tv.markedTextRange)return NO;
    // Tricks play with copies only. No editor mutations or typing suppression.
    NSString *before=tv.text;
    if(before.length>4096)return NO;
    NSArray<NSValue *> *gs=mpGlyphRanges(before);
    NSUInteger g=gs.count;
    if(!g)return NO;
    NSString *glyph=[before substringWithRange:gs.lastObject.rangeValue];
    if(trick==MPTrickShuffle&&g>=2){
        NSUInteger i=arc4random_uniform((uint32_t)(g-1));
        glyph=[[before substringWithRange:gs[i+1].rangeValue] stringByAppendingString:[before substringWithRange:gs[i].rangeValue]];
        _trickLine=@"影子换位！";
    }else if(trick==MPTrickFeast){
        NSUInteger k=MIN(g,3u);
        glyph=[before substringFromIndex:gs[g-k].rangeValue.location];
        _trickLine=@"一口一串！";
    }else if(trick==MPTrickCarry){
        _trickLine=@"把影子搬到左边！";
    }else _trickLine=trick==MPTrickSnatch?@"叼个影子，扔！":@"嚼嚼影子。";
    [self spitGlyph:glyph at:now];
    if(trick==MPTrickCarry)_spitVx=-fabs(_spitVx);
    _typed=now;mpChatActivity(&_chat,now);
    return YES;
}
- (void)spitGlyph:(NSString *)glyph at:(double)now {
    [self finishSpit];
    UIView *parent=_actor.superview;
    if(!parent||!glyph.length)return;
    UILabel *l=[[UILabel alloc] init];
    l.text=glyph;
    l.font=[UIFont systemFontOfSize:MAX(18.,_size*.70) weight:UIFontWeightHeavy];
    l.textColor=mpOrange();
    l.backgroundColor=UIColor.clearColor;
    l.userInteractionEnabled=NO;
    l.isAccessibilityElement=NO;
    l.accessibilityElementsHidden=YES;
    [l sizeToFit];
    CGRect fr=_actor.frame;
    CGPoint p=CGPointMake(CGRectGetMidX(fr),CGRectGetMinY(fr)+fr.size.height*.28);
    l.center=p;
    [parent insertSubview:l aboveSubview:_actor];
    _spit=l;_spitFrom=p;_spitAt=now;
    double dir=arc4random_uniform(2)?1.:-1.;
    _spitVx=dir*(90.+arc4random_uniform(90));
    _spitVy=-(300.+arc4random_uniform(160));
    _spitSpin=(arc4random_uniform(2)?1.:-1.)*(2.4+arc4random_uniform(20)/10.);
    [self record:@"spit" time:now];
}
- (void)finishSpit {
    if(_spit){[_spit removeFromSuperview];_spit=nil;}
}
- (void)stepSpit:(double)now {
    UILabel *l=_spit;
    if(!l)return;
    double dt=now-_spitAt;
    if(dt<0.)return;
    if(dt>1.05){[self finishSpit];return;}
    double x=_spitFrom.x+_spitVx*dt,y=_spitFrom.y+_spitVy*dt+.5*1100.*dt*dt;
    l.center=CGPointMake((CGFloat)x,(CGFloat)y);
    l.transform=CGAffineTransformMakeRotation((CGFloat)(_spitSpin*dt));
    l.alpha=dt>.86?(CGFloat)fmax(0.,1.-(dt-.86)/.19):1.;
}
- (void)mischiefTick:(double)now {
    if(!_mischiefActive)return;
    if(mpDraftEditing(_field)||(_mischiefAutomatic&&[self roomBusy])){[self finishMischief:YES now:now];return;}
    double t=fmax(0.,now-_mischiefStart);
    // Automatic play has no host transform, glyph roll or speech.
    if(_mischiefAutomatic)return;
    [self applyFieldPull:mpPullAt(t,_size)];
    if(!_mischiefRolled&&t>=.30){
        _mischiefRolled=YES;
        BOOL hit=mpMischiefRoll(arc4random_uniform(100),_mischiefPercent);
        [self record:[NSString stringWithFormat:@"roll=%d pct=%d",hit?1:0,_mischiefPercent] time:now];
        if(hit)[self mischiefRollAt:now];
    }
}
- (void)mischiefRollAt:(double)now {
    if(![_field isKindOfClass:UITextView.class])return;
    UITextView *tv=(UITextView *)_field;
    if(tv.window!=_actor.window||!mpVisible(tv))return;
    if(tv.text.length>4096){_trickForce=-1;return;}
    int g=(int)mpGlyphRanges(tv.text).count;
    int trick=_trickForce;
    _trickForce=-1;
    if(trick<0||trick>=MPTrickCount)trick=mpMischiefTrick(arc4random_uniform((uint32_t)MPTrickCount),g);
    [self record:[NSString stringWithFormat:@"trick=%d g=%d",trick,g] time:now];
    if([self runTrick:trick now:now]){
        _mischiefDeleted=YES;_mischiefUntil=now+mpMischiefDuration(YES);
        [self say:_trickLine.length?_trickLine:@"捣了一下乱！" voice:MPStoryVoice now:now];
    }else [self say:@"这次没咬到。" voice:MPStoryVoice now:now];
}
- (void)finishRain {
    _cueRainAt=0;_cueExpires=0;
    [_rain removeFromSuperview];_rain=nil;
}
// Background weather gets one short cue, never a timer or a backlog. Actions
// own the downbeat. After a tug, let the card settle before rain starts.
- (void)cueWeather:(double)now {
    if(_rain||_rainPercent<=0||now<_rainNextAt||_actor.hidden||_drag||_panel)return;
    _cueRainAt=now+.38;_cueExpires=now+2.60;
}
- (void)stepWeather:(double)now {
    if(!_cueRainAt)return;
    if(now>_cueExpires||_drag||_panel||_holding||_actor.fingerDown||_actor.hidden||_borrow||
       _stunt.stage!=MPGrounded||_rain||_rainPercent<=0||now<_touch.end||now<_typingUntil){
        _cueRainAt=0;return;
    }
    if(_mischiefActive){_cueRainAt=fmax(_cueRainAt,now+.22);return;}
    if(now<_cueRainAt||now<_quietUntil)return;
    _cueRainAt=0;
    [self maybeRainAt:now];
}
// Paint deadline of the rain curtain on the existing display link (see below).
static double mpRainPaintNext;
- (void)stepRainAt:(double)now {
    if(!_rain)return;
    if(now>=_rain.endsAt){[self finishRain];return;}
    // A curtain rewrites up to 128 layers three times per paint. The drops
    // fall 135-245 pt/s, so 60 Hz steps of 2-4 pt are visually identical to the
    // 120 Hz link and halve the model writes and CA commits. No new timer: the
    // existing link still drives it, and the deadline keeps the old phase.
    if(!mpPaintDue(now,1./60.,&mpRainPaintNext,NO))return;
    [_rain stepAt:now];
}
- (void)maybeRainAt:(double)now {
    _cueRainAt=0; // a direct tap or menu choice supersedes any pending cue
    if(_rain||_panel||_drag||_mischiefActive||_actor.hidden||_stunt.stage!=MPGrounded||_rainPercent<=0)return;
    if(now<_rainNextAt)return;
    if(!mpRainHits(arc4random_uniform(100),_rainPercent))return;
    UIView *host=_actor.superview;if(!host)return;
    CGFloat top=_safeTop+4.,height=_roof-top;
    if(host.bounds.size.width<180||height<120)return;
    MPGlyphRainView *rain=[[MPGlyphRainView alloc]initWithArea:CGRectMake(host.bounds.origin.x,top,host.bounds.size.width,height) startedAt:now percent:_rainPercent];
    if(!rain)return;
    if(_actor.superview!=host)return;
    _rain=rain;
    [host insertSubview:_rain belowSubview:_actor];
    _rainNextAt=mpRainReadyAt(_rain.endsAt);
    [self record:@"rain" time:now];
}
- (void)maybeMischiefAt:(double)now {
    if(_mischiefActive||_panel||_drag||_actor.hidden||_stunt.stage!=MPGrounded||_mischiefPercent<=0)return;
    // Automatic play requires an empty, unfocused box, never an existing draft.
    if(mpDraftEditing(_field)||[self roomBusy])return;
    if(!mpRainHits(arc4random_uniform(100),_mischiefPercent))return;
    [self record:@"autoTug" time:now];
    _mischiefAutomatic=YES;[self startMischief:now];
    if(!_mischiefActive)_mischiefAutomatic=NO;
}
- (void)hush {
    mpChatSilence(&_chat);
    if(_bubble.superview)[_bubble removeFromSuperview];
}
- (BOOL)say:(NSString *)line voice:(MPVoice)voice now:(double)now {
    UIView *parent=_actor.superview;
    if(!line.length||!parent||_panel||_drag||!mpChatSpeak(&_chat,now,voice))return NO;
    if(!_bubble)_bubble=[[MPPipBubble alloc]initWithFrame:CGRectZero];
    [_bubble prepareLine:line];
    if(_bubble.superview!=parent)[parent insertSubview:_bubble aboveSubview:_actor];
    return YES;
}
- (void)sayFor:(int)action voice:(MPVoice)voice now:(double)now {
    const MPSceneCard *entry=mpSceneCard(action);
    NSString *line=entry?entry->greeting:nil;
    switch(action){
        case MPBored:{
            static NSString *const lines[]={@"好无聊呀…",@"我在数像素。",@"你忙，我发呆。",@"发呆也算上班。",@"今天也很橘。",@"想长一格身高。",@"我刚刚在等我。",@"要不…眨个眼？"};
            int accepted=_chat.lastIdle;
            line=lines[mpIdleLine(&_chat,sizeof(lines)/sizeof(*lines))];
            if(![self say:line voice:voice now:now])_chat.lastIdle=accepted;
            return;
        }
        case MPPat:line=@"击个掌！";break;
        case MPShy:line=@"耳朵都热了。";break;
        case MPSpin:line=@"转晕也要转！";break;
        case MPConfetti:line=@"给你撒花！";break;
        case MPSwish:line=@"跟我扭扭。";break;
        case MPJump:if(voice==MPDirectVoice)line=@"差点够到啦！";break;
        case MPMagic:if(voice==MPDirectVoice)line=@"变个橘子！";break;
        case MPBall:if(voice==MPDirectVoice)line=@"接住啦！";break;
        case MPBeats:if(voice==MPDirectVoice)line=@"咚哒咚哒。";break;
        case MPStretch:if(voice==MPDirectVoice)line=@"长高一格！";break;
        case MPLove:if(voice==MPDirectVoice)line=@"收到一个摸摸。";break;
        case MPYawn:line=@"我先困一下。";break;
        case MPSniff:line=@"闻到橘子了。";break;
        case MPTea:line=@"这杯是空气。";break;
        case MPBook:line=@"翻到空白页了。";break;
        case MPDrum:line=@"咚。咚咚。";break;
        case MPSneeze:line=@"阿嚏！";break;
        case MPUmbrella:line=@"晴天，打个伞。";break;
        case MPButterfly:line=@"等我一下！";break;
        default:break;
    }
    [self say:line voice:voice now:now];
}
- (CGFloat)homeFloor {
    // When the input box is its home, the pet lives inside the box: its feet
    // rest on the inner bottom edge instead of the outside rim above it.
    if(_home&&!CGRectIsEmpty(_composerRect)){
        CGFloat inside=CGRectGetMaxY(_composerRect)-6.;
        if(inside>_roof+2.)return inside;
    }
    return _roof;
}
- (CGRect)playZone:(UIView *)host {
    UIEdgeInsets safe=host.safeAreaInsets;
    CGFloat k=_size/MPSpan;
    CGFloat top=safe.top+52+MAX(24*k,38), bottom=_roof-65;
    CGFloat pad=MAX(safe.left,safe.right)+14;
    if(bottom<=top||host.bounds.size.width<=2*pad)return CGRectZero;
    return CGRectMake(pad,top,host.bounds.size.width-2*pad,bottom-top);
}
- (void)endVisit:(double)now completed:(BOOL)completed {
    if(!_borrow)return;
    [_borrow restore];_borrow=nil;[self hush];_gap=0;
    _touch.end=0;_touch.chain=0;_pet.elapsed=0;_lastTime=now;
    if(completed){mpAuto(&_pet,_roam,_range);[self cueWeather:now];}
    mpChatActivity(&_chat,now);
    [self record:completed?@"home":@"restore" time:now];
}
- (BOOL)beginVisit:(double)now direct:(BOOL)direct {
    UIView *host=_actor.superview;
    if(!host||_actor.hidden||_borrow||_drag||_panel||_stunt.stage!=MPGrounded)return NO;
    // No screenshot of the window. The only search starts with this explicit
    // interaction or an idle turn when automatic visits are enabled.
    MPBorrow *pick=[MPBorrow pickIn:host visible:[self playZone:host] preferUser:!_tryAssistant];
    if(!pick){
        if(direct){
            mpReact(&_touch,MPShy,now);
            [self say:@"停在正文再试试" voice:MPStoryVoice now:now];
            [self record:@"noTarget" time:now];
        }
        return NO;
    }
    _borrow=pick;_tryAssistant=pick.fromUser;_touch.end=0;_typingUntil=0;
    CGRect slot=pick.slot;_visitRoof=_roof;_beat=MPUp;_gap=0;
    _route=mpRoute((MPPoint){_actor.center.x,CGRectGetMaxY(_actor.frame)},(MPPoint){CGRectGetMidX(slot),CGRectGetMidY(slot)},slot.size.height,host.bounds.size.width,_size/MPSpan,now);
    [self hush];[self record:@"climb" time:now];return YES;
}
- (void)visitNow {
    [self closePanel];[self pulse];[self beginVisit:CACurrentMediaTime() direct:YES];
}
- (void)waitForEdge:(double)now {
    [self clearPaws];
    [self clearCheers];[self endProjection];[self endCelebration];[self endFullEffect];[self clearComet];[self removeKitten];_autoSkyDue=0.;_fxRainDue=0.;_fxCelebDue=0.;_worldEvent=0;_worldNextAt=0.;_worldCooldownUntil=0.;_worldHeartRequest=NO;_worldBondSeen=0;[self endToy];_toyDue=0.;
    [self clearGarden];
    [self endVisit:now completed:NO];[_spark removeFromSuperview];_typingUntil=0;[self finishRain];[self finishSpit];
    [self finishMischief:YES now:now];[self finishDecor];
    _grabStreak=-1;_composerRect=CGRectZero;_dockSource=nil;
    _measureContact=NO;_quietUntil=0;
    _lastEditorBusy=NO;_effectsQuietUntil=0.;
    _insetsWindow=nil;
    mpQuietRequestAt=0.;mpPresented=(MPPresentedCache){0};
    _touch.chain=0;_touch.end=0;_turns=0;
    if(_drag)_pet.pos=_startX;
    if(_drag||_stunt.stage!=MPGrounded||_pet.act==MPJump)mpPlay(&_pet,MPIdle,_pet.interval);
    _drag=NO;_holding=NO;_holdMoved=NO;[_actor park];[self closePanel];[self hush];
    _stunt=(MPStunt){0};_gap=0;_lastTime=0;_lastGood=0;_lastA=-1;
    mpChatReset(&_chat,now,_chat.seed?:arc4random());
    mpBeginReveal(&_gate,now);
}
// The worker never waits or reads host state. The gate is also a session
// token: a delayed reply after stop/re-attach cannot enter the new session.
- (UIImage *)cachedPicture:(int)act tick:(int)t dir:(int)dir top:(int *)top {
    NSNumber *key=@(act*10000+t*2+(dir<0));
    UIImage *im=_art[key];
    if(im){if(top)*top=[_topRows[key] intValue];return im;}
    int first=0;im=mpSprite(act,t,dir,&first);
    if(im){
        NSNumber *old=_cacheRing[_cacheNext];
        if(old){[_art removeObjectForKey:old];[_topRows removeObjectForKey:old];}
        _cacheRing[_cacheNext]=key;_cacheNext=(_cacheNext+1)%MPArtCapacity;
        _art[key]=im;_topRows[key]=@(first);if(top)*top=first;
    }
    return im;
}
- (UIImage *)picture:(int)act tick:(int)t dir:(int)dir {
    return [self cachedPicture:act tick:t dir:dir top:&_topRow];
}
- (BOOL)followSample:(MPComposerSample)s source:(UIView *)source viewport:(CGRect)viewport
                grid:(CGFloat)grid safe:(CGFloat)safe now:(double)now {
    CGRect edge=s.edge;
    // The model endpoint can already be off screen while the composer is
    // sliding in/out. Only the visible sample decides whether to follow it.
    if(!mpFiniteRect(edge)||edge.size.width<100||edge.size.width>viewport.size.width*1.12||
       !CGRectIntersectsRect(viewport,edge)||edge.origin.y<=safe+22||edge.origin.y>=CGRectGetMaxY(viewport)){
        _gate.count=0;++_perf.held;
        if(!_invalidSince)_invalidSince=now;
        if(_gate.visible&&now-_lastGood>MPEdgeGrace)[self waitForEdge:now];
        return now-_invalidSince<MPEdgeLost;
    }
    _invalidSince=0;
    // Measure *previously presented* ink against the presented card. Neither
    // the new proxy frame nor the model endpoint can prove visible alignment.
    BOOL moving=_lastGood>0&&now>_lastGood&&
        (fabs(edge.origin.y-_composerRect.origin.y)>.35||fabs(CGRectGetMaxY(edge)-CGRectGetMaxY(_composerRect))>.35);
    if(moving){++_perf.moving;_quietUntil=now+.12;}
    if(_lastGood>0&&fabs(edge.size.height-_composerRect.size.height)>.5)++_perf.heightChanges;
    // Never pair freshly read ink with a reused numeric card sample. When
    // stationary, pair at most every 90 ms without depending on frame phase.
    MPPresentationFrame *reads=_presentationFrame;
    BOOL pair=reads?(reads->fresh&&(moving||now-_perf.contactAt>=.09)):(moving||_perf.frames%12==0);
    if(pair&&_measureContact&&_home==_measuredHome&&source&&source==_dockSource&&_gate.visible&&
       !_actor.hidden&&!_drag&&!_borrow&&_stunt.stage!=MPFreefall){
        _perf.contactAt=now;
        CALayer *ink=mpReadPresentation(reads,_actor.pictureLayer);
        CALayer *win=mpReadPresentation(reads,_actor.superview.layer);
        if(ink&&win&&mpReadPresentation(reads,source.layer)&&!ink.hidden){
            CGPoint foot=[ink convertPoint:CGPointMake(CGRectGetMidX(ink.bounds),CGRectGetMaxY(ink.bounds)) toLayer:win];
            double offset=fabs(foot.y-(_home?CGRectGetMaxY(edge)-6.-_lastSeatLift:edge.origin.y));
            if(isfinite(offset)){
                ++_perf.paired;if(moving)++_perf.movingPaired;
                if(offset>2.)++_perf.far;
                _perf.errSum+=offset;_perf.errMax=fmax(_perf.errMax,offset);
            }
        }
    }
    if(_dockSource!=source)[self suspendPanorama];
    _dockSource=source;_dockShown=s.shown;_dockBounds=s.bounds;
    [self drawEdge:edge target:s.model grid:grid safe:safe now:now];
    if(_lastGood!=now)++_perf.held;
    return YES;
}
// Keep live reads while the card is moving or the pet can approach the top.
// A stationary footer still rechecks system-only inset changes within 80 ms.
- (UIEdgeInsets)frameInsetsForWindow:(UIWindow *)window bounds:(CGRect)bounds edge:(CGRect)edge now:(double)now {
    if(!window)return UIEdgeInsetsZero;
    if(window!=_insetsWindow||!CGRectEqualToRect(bounds,_insetsBounds)||
       !CGRectEqualToRect(edge,_insetsEdge)||now<_insetsAt||now-_insetsAt>=.08||
       _drag||_rain||_panel||_bubble.superview||_stunt.stage!=MPGrounded||
       CGRectGetMinY(edge)<_frameInsets.top+180.||_gap>80.){
        _frameInsets=window.safeAreaInsets;
        _insetsAt=now;_insetsWindow=window;_insetsBounds=bounds;_insetsEdge=edge;
    }
    return _frameInsets;
}
- (void)update:(CADisplayLink *)screen {
    double now=CACurrentMediaTime();
    // A deferred edit clean-up (see editingBegan:/typing:) runs here, before
    // anything else and before the detach test, so a request is never lost.
    if(mpQuietRequestAt>0.){
        double asked=mpQuietRequestAt;mpQuietRequestAt=0.;
        if(now>=asked&&now-asked<MPQuietDeadline)[self quietForComposerEdit];
    }
    UIView *f=_field;UIWindow *w=_actor.window;
    if(!f||!w||!mpUncovered(f,w)||w.windowScene.activationState!=UISceneActivationStateForegroundActive){[self detach];return;}
    UIView *card=_card;
    if(card&&(card.window!=w||![f isDescendantOfView:card])){card=nil;_card=nil;_lastProbe=0;}
    if(!card&&(!_lastProbe||now-_lastProbe>=.18)){
        _lastProbe=now;card=mpCard(f,w);_card=card;
    }
    UIView *source=card?:f;
    if(_lastSource!=source){
        // The same editor can move between SwiftUI wrappers during a layout.
        // Reseed only a cold attach; do not restart visible gameplay.
        _lastSource=source;_lastScan=0;_panoramaLaneFrame=0;if(!_gate.visible)_gate.count=0;
    }
    CGRect target=[source convertRect:source.bounds toView:w];
    if(!card&&mpFiniteRect(target)){
        // The inset only seeds the top margin of the pet's box, never a
        // horizontal position, so a slower cadence is invisible and keeps the
        // flattened-tree walk (mpInset -> mpRows) well below 1 Hz per corner.
        double age=now-_lastScan;
        if(!_lastScan||age>=.75||(age>=.50&&!CGRectEqualToRect(target,_lastRect))){
            _inset=mpInset(f,w,mpBox(target));_lastRect=target;_lastScan=now;
        }
    }
    MPPresentationFrame reads={0};
    MPPresentationFrame *outer=_presentationFrame;_presentationFrame=&reads;
    MPComposerSample s={.model=mpOutline(target,card!=nil,_inset)};
    BOOL cold=!_gate.visible;
    BOOL scaled=fabs(target.size.width-source.bounds.size.width)>1.;
    if(!(cold&&scaled)){
        if(mpPresentedDue(&mpPresented,source,target,now,cold,scaled)){
            mpPresented.gap=0;
            if(mpPresentedRect(source,w,&reads,&mpPresented.shown,&mpPresented.bounds,now-_gate.attached>.35,cold)){
                reads.fresh=YES;mpPresented.source=source;mpPresented.at=now;
                s.shown=mpPresented.shown;s.bounds=mpPresented.bounds;
                s.edge=mpOutline(s.shown,card!=nil,_inset);
            }else{
                // Keep sampling until the tree resolves; never reuse a stale
                // sample after a refusal, and leave edge empty (parks the pet).
                mpPresented.at=0.;mpPresented.gap=MPPresentedEvery;
            }
        }else{
            s.shown=mpPresented.shown;s.bounds=mpPresented.bounds;
            s.edge=mpOutline(s.shown,card!=nil,_inset);
        }
    }
    CGRect viewport=w.bounds;
    CGFloat safe=[self frameInsetsForWindow:w bounds:viewport edge:s.edge now:now].top;
    BOOL following=[self followSample:s source:card viewport:viewport grid:w.screen.scale safe:safe now:now];
    if(!following){_presentationFrame=outer;[self detach];return;}
    [self tickPerf:screen from:now];
    _presentationFrame=outer;
}
- (void)drawEdge:(CGRect)edge target:(CGRect)target grid:(double)grid safe:(double)safe now:(double)now {
    if(!mpReady(&_gate,mpBox(edge),mpBox(target),now,grid))return;
    double dt=_lastTime?now-_lastTime:0;_lastTime=now;
    double k=_size/(double)MPSpan,margin=MAX(20+9*k,19*k);
    CGFloat a=CGRectGetMinX(edge)+margin,z=CGRectGetMaxX(edge)-margin;
    if(z<=a){[self waitForEdge:now];return;}
    _lastGood=now;_anchorLeft=a;_range=z-a;_roof=CGRectGetMinY(edge);_safeTop=safe;
    _composerRect=edge;
    // A negative editing check rules out marked text for this frame. Keep
    // gesture/notification checks live and never carry text state across frames.
    UITextView *editor=mpField(_field)?(UITextView *)_field:nil;
    BOOL guardedEditor=editor!=nil;
    BOOL effectsBusy=guardedEditor&&mpDraftEditing(editor);
    BOOL editorBusy=effectsBusy||(guardedEditor&&(editor.hasText||!mpVisible(editor)));
    // Full-screen easter eggs yield only while the composer is actually being
    // edited (focus / IME). A draft left in an unfocused box no longer
    // suppresses them forever; the 1.25 s quiet window starts once, on the
    // transition into editing, and absorbs the send/keyboard reflow after it.
    if(editorBusy){
        _cueRainAt=0;
        if(_mischiefActive)[self finishMischief:YES now:now];
    }
    if(effectsBusy&&!_lastEditorBusy)_effectsQuietUntil=now+1.25;
    if(_fxActive&&(effectsBusy||now<_effectsQuietUntil))[self endFullEffect];
    BOOL effectsAllowed=!effectsBusy&&now>=_effectsQuietUntil;
    // Keep the screen's full refresh rate while typing/sending. The earlier
    // 60 Hz override made the pet and wallpaper visibly stutter for 1.25 s
    // after every send; heavy raster work is instead deferred by debouncing.
    _lastEditorBusy=effectsBusy;
    if(_rain){
        if(fabs(_rain.frame.origin.y-(safe+4.))>1.||fabs(_rain.frame.size.height-(_roof-safe-4.))>2.)[self finishRain];
        else [self stepRainAt:now];
    }
    if(_mischiefActive&&now>=_mischiefUntil)[self finishMischief:NO now:now];
    BOOL first=_actor.hidden;
    double maxHeight=mpHighLift(_roof,safe,MPH*k);
    CGFloat ground=[self homeFloor];
    MPStuntFrame stunt={.feet=ground,.stage=MPGrounded};
    CGFloat base=0.;
    if(_drag){
        if(!CGRectIsEmpty(_composerRect)&&_fingerBase>_roof+1.){
            // Follow the finger inside the composer while held. On release
            // this drop zone makes the input box its home.
            _gap=0.;
            base=round(fmin(_fingerBase,CGRectGetMaxY(_composerRect)-4.)*grid)/grid;
        }else{
            _gap=mpClamp(_roof-_fingerBase,0,maxHeight);
            base=mpFloor(_roof,_gap,grid);
        }
    }else{
        stunt=mpStuntAt(&_stunt,ground,now);
        _gap=fmax(0.,ground-stunt.feet);
        base=mpFloor(ground,_gap,grid);
    }
    if(_mischiefActive)[self mischiefTick:now];
    [self stepSpit:now];
    [self stepWeather:now];
    if(stunt.entered&&stunt.stage==MPGrounded)mpPlay(&_pet,MPIdle,_pet.interval);
    if(_borrow){
        NSInteger why=fabs(_roof-_visitRoof)>1.?90:[_borrow stillCode:_actor.superview visible:[self playZone:_actor.superview] at:now];
        if(why!=0){
            [self record:[NSString stringWithFormat:@"restoreWhy=%ld",(long)why] time:now];
            BOOL air=NO;CGFloat fy=0.;
            if(!CGRectIsEmpty(_actor.frame)&&_actor.frame.size.height>0.){
                fy=CGRectGetMaxY(_actor.frame);air=fy<ground-12.;
            }
            if(air){
                CGFloat ax=CGRectGetMinX(edge)+MAX(20.+9.*k,19.*k),zx=CGRectGetMaxX(edge)-MAX(20.+9.*k,19.*k);
                _pet.pos=mpClamp((CGRectGetMidX(_actor.frame)-ax)/MAX(1.,zx-ax),0,1);
            }
            [self endVisit:now completed:NO];
            if(air){
                // Don't teleport to the floor: let him fall from where he was.
                _stunt=(MPStunt){.stage=MPFreefall,.since=now,.origin=fy,.height=fmax(.5,ground-fy)};
                stunt=mpStuntAt(&_stunt,ground,now);
                _gap=fmax(0.,ground-stunt.feet);
                base=mpFloor(ground,_gap,grid);
            }
        }else{
            // Streaming replies auto-scroll the chat. stillCode already moved
            // the glyph anchor; keep the route (perch, letter, path top) glued
            // to it so the pet eats and returns at the right spot.
            CGRect sl=_borrow.slot;double mx=CGRectGetMidX(sl),my=CGRectGetMidY(sl);
            double dx=mx-_route.letter.x,dy=my-_route.letter.y;
            if(fabs(dx)>.01||fabs(dy)>.01){
                _route.letter.x=mx;_route.letter.y=my;
                _route.perch.x+=dx;_route.perch.y+=dy;_route.top+=dy;
            }
        }
    }
    CGRect room=[self inlineRoomAt:now];
    // The room belongs to the composer, not the pet's current location.
    CGRect band=[self roomRectFor:_composerRect];
    // Wallpaper uses model geometry; the pet tracks the same footer in
    // presentation coordinates during keyboard and attachment animations.
    CGFloat writingY=0.;
    CGRect wallLane=guardedEditor&&(_home||_furnished)?[self panoramaLane:band writingY:&writingY verifiedEditor:editor]:CGRectZero;
    CGRect lane=wallLane;
    if(!CGRectIsEmpty(lane)){
        CGFloat delta=edge.size.height-_dockSource.bounds.size.height;
        lane=CGRectOffset(lane,0,delta);
        band=CGRectOffset(band,0,-delta);
    }
    BOOL homeLane=!CGRectIsEmpty(lane);
    if(guardedEditor&&!homeLane)room=CGRectZero;
    // Even when a draft occupies the interior, the perimeter can follow the
    // real card, exactly as before the full-width backdrop was introduced.
    BOOL writingShell=editorBusy&&mpVisible(_field)&&_dockSource&&[_field isDescendantOfView:_dockSource];
    BOOL wantsDecor=_home&&(!guardedEditor||homeLane||writingShell);
    // First mount waits until the panorama result is known; existing trim
    // and all teardown paths keep their original order.
    BOOL firstDecor=wantsDecor&&!_decor&&!_actor.hidden;
    if(wantsDecor){if(!firstDecor)[self syncDecor];}
    else if(_decor)[self leavePorch];
    // Automatic full-screen easter eggs: star wish, pixel theatre, star rain
    // and fireworks. All use the same display link and interrupt on input.
    if(effectsAllowed){
        // Automatic full-screen effects are intentionally gated during the
        // first stable frames after send/layout completion.
        [self autoSkyAt:now clear:homeLane&&!CGRectIsEmpty(room)];
    }else if(_fxActive){
        [self endFullEffect];
    }
    if(!_autoSky){
        [self toyAt:now lane:lane];
        if(!_toyActive)[self loungeAt:now room:room];
    }
    if(_atlas)[self atlasFrame:now];
    else if(_roomPane&&!_roomPane.hidden){
        BOOL fits=!CGRectIsEmpty([self roomRectFor:_composerRect]);
        if(_sitButton.enabled!=(fits&&![self roomBusy])||!_diorama.image)[self updateRoomPane];
        [self previewSeat:now];
    }
    // A roaming outdoor pet greets once, not for an entire 30 s turn.
    // A manual selection, pinned stance or home session owns its own timing.
    if(!_greetingDone&&(!_roam||_home||_pet.act!=MPWave||now<_manualUntil))_greetingDone=YES;
    // Editing disables effects and hit testing, not the pet's visual clock.
    // Finite reactions still own the pose, e.g. MPKeys during actual typing.
    BOOL active=_autoSky||now<_touch.end||now<_typingUntil||(_sofaActive&&_manualSeat);
    if(!_drag&&!_holding&&!_actor.fingerDown&&stunt.stage==MPGrounded&&!stunt.entered&&!_panel&&!_borrow&&!active&&!_mischiefActive){
        int previous=_pet.act;
        BOOL due=_pet.elapsed+dt+1e-8>=_pet.limit;
        // Only an interactive turn needs to wait for a settled card. During
        // editing the turn is visual only: no chatter, visits or deferred cues.
        if(!editorBusy&&due&&now<_quietUntil){dt=fmax(0.,_pet.limit-_pet.elapsed-.0001);due=NO;}
        if(!editorBusy&&!_sofaActive&&!due&&now>=_quietUntil&&now>=_chat.boredAt&&mpChatIdle(&_chat,now))
            [self sayFor:MPBored voice:MPAmbientVoice now:now];
        if(!editorBusy&&due&&_roam&&_autoVisit&&((++_turns)%3==1)&&now-_typed>5)
            [self beginVisit:now direct:NO];
        if(!_borrow){
            // Keep the normal 5–120 second clock and its due events, but never
            // run two unrelated position integrators on the same actor.
            if((_toyActive||(_sofaActive&&!_manualSeat))&&!due)_pet.elapsed+=fmax(0.,dt);
            else mpStep(&_pet,dt,_roam,_range);
            if(!_greetingDone&&!due&&_pet.elapsed+1e-8>=(double)MPPeriod(MPWave)/MPFPS){
                _greetingDone=YES;_pet.act=MPWalk;
                mpLeg(&_pet,MPWalk,_range); // preserve elapsed, limit and due-event phase
            }else if(!editorBusy&&_pet.act!=previous){
                [self maybeMischiefAt:now];
                if(!_mischiefActive&&!_sofaActive&&mpChatRandom(&_chat)<.33)[self sayFor:_pet.act voice:MPAmbientVoice now:now];
                [self cueWeather:now];
            }
        }
    }
    int t=mpTick(&_pet),act=_pet.act,dir=_pet.face;
    CGFloat cx=round((a+_pet.pos*_range)*grid)/grid;
    if(_drag){
        act=MPGrab;t=(int)(fmax(0.,now-_grabAt)*MPFPS)%MPPeriod(act);
    }else if(stunt.stage!=MPGrounded){
        static const int pose[]={MPIdle,MPTumble,MPThud,MPStun,MPRise};
        act=pose[stunt.stage];int count=MPPeriod(act);
        t=MIN(count-1,(int)(stunt.progress*count));
    }else if(_borrow){
        MPScene scene=mpAt(_route,now);
        if(scene.beat==MPDone){[self endVisit:now completed:YES];}
        else {
            if(scene.beat!=_beat){
                _beat=scene.beat;
                if(_beat==MPPerch)[self say:@"借一口！" voice:MPStoryVoice now:now];
                if(_beat==MPMunch)[self say:@"嚼嚼…" voice:MPStoryVoice now:now];
                if(_beat==MPDown){[self record:@"returned" time:now];[self say:@"还给你啦" voice:MPStoryVoice now:now];}
            }
            cx=round(scene.pet.x*grid)/grid;base=round(scene.pet.y*grid)/grid;
            dir=scene.face;act=scene.act;
            t=MIN(MPPeriod(act)-1,(int)(MPPeriod(act)*scene.phase));
            [_borrow paint:scene actor:_actor];
        }
    }else if(_mischiefActive){
        double moment=now-_mischiefStart;
        CGFloat pull=mpPullAt(moment,_size);
        // Move ink and hit area together. Only manual tugs move the card.
        CGFloat delta=_mischiefAutomatic?pull*.76:-pull*.24;
        cx=round((cx+delta)*grid)/grid;
    // Read from the last stage of this pass using its own phase instead of
    // truncating a 12-cel bite to four cels and a chew to its first half.
        if(moment<.30){act=MPGrab;t=(int)(moment*MPFPS)%MPPeriod(act);}
        else if(moment<.64){act=MPBite;t=MIN(MPPeriod(act)-1,(int)((moment-.30)*MPPeriod(act)/.34));}
        else {
            act=_mischiefDeleted?MPChew:MPShy;
            double tail=fmax(.01,_mischiefUntil-_mischiefStart-.64);
            t=MIN(MPPeriod(act)-1,(int)((moment-.64)*MPPeriod(act)/tail));
        }
    }else if(now<_touch.end){
        act=_touch.reaction;
        t=MIN(MPPeriod(act)-1,(int)(MPPeriod(act)*mpClamp((now-_touch.from)/(_touch.end-_touch.from),0,1)));
    }else if(now<_typingUntil){
        act=MPKeys;t=(int)(now*MPFPS)%MPPeriod(act);
    }
    if(_autoSky){
        act=mpCharts[_skyShow].action;
        t=(int)fmod(fmax(0.,now-_projectAt)*MPFPS,(double)MPPeriod(act));
        dir=_pet.pos<.5?1:-1;
    }
    CGFloat seatLift=0.;
    if(_sofaActive&&(_borrow||_mischiefActive))[self endSeat];
    if(_sofaActive&&!_manualSeat){
        MPHomeFrame f=_lifeFrame;
        act=f.act;t=f.tick;dir=f.face;
        double scale=room.size.width/152.;
        k+=(fmin(k,scale*1.22)-k)*f.fit;
        seatLift=round(f.lift*fmax(0.,13.*scale-4.)/7.*grid)/grid;
        base-=seatLift;
    }else if(_sofaActive&&!_borrow&&!_mischiefActive&&stunt.stage==MPGrounded&&!_drag){
        double local=now-_seatAt-_seatWalk;
        if(local<0.){
            act=MPWalk;dir=_seatDistance<0?-1:1;
            double travel=fabs(_pet.pos-_seatFrom)*_range;
            t=(int)(travel*MPFPS/35.)%MPPeriod(MPWalk);
        }else{
            // Mount, settle and step off. The backrest and the cushion are
            // painted at y=51 and 67 of the 84-row scene. Feet reach y=71.
            double f=mpEase(local/.26)*mpEase((8.54-local)/.27);
            double scale=room.size.width/152.;
            k=k+(fmin(k,scale*1.28)-k)*f;
            double lift=fmax(0.,13.*scale-4.);
            double up=mpClamp(local/.26,0.,1.);
            seatLift=round((lift*f+3.*mpArch(up))*grid)/grid;
            base-=seatLift;dir=1;
            if(local<.14||local>=8.42){act=MPIdle;t=0;}
            else {act=MPCount+_seatMode;t=(int)(fmax(0.,local-.2)*12.)%48;}
        }
    }
    if(_toyActive&&(_borrow||_mischiefActive))[self endToy];
    if(_toyActive){
        act=_toyPose;dir=_toyFace;t=_toyTick;
        double fit=[self roomRectFor:_composerRect].size.width/152.;
        k=fmin(k,fit*1.1);
        if(_toyKind==1){
            double slide=now-_toyAt-_toyWalk;
            seatLift=round(21.*fit*mpEase(slide/.75)*(1.-mpEase((slide-.85)/.9))*grid)/grid;
            base-=seatLift;
        }
    }
    BOOL groundedHome=_home&&(!guardedEditor||homeLane);
    if(guardedEditor&&_home&&!_drag&&!_borrow&&stunt.stage==MPGrounded){
        if(homeLane){
            // Constrain the entire sprite, including its transparent hit
            // proxy, not just its feet. User-selected size stays unchanged.
            k=fmin(k,fmin((lane.size.width-1.)/MPW,fmax(1.,base-CGRectGetMinY(lane)-1.)/MPH));
            cx=mpClamp(cx,CGRectGetMinX(lane)+MPW*k*.5,CGRectGetMaxX(lane)-MPW*k*.5);
        }else base=fmin(base,_roof);
    }
    // Nearest-pixel snapping can put an outside foot a fraction below the
    // live rim. Cap the ordinary outside stance at the same sampled edge;
    // a deliberate drag into the editor still uses its real finger position.
    if(!_home&&!_drag&&!_borrow)base=fmin(base,_roof);
    CGRect area=CGRectMake(cx-MPW*k*.5,base-MPH*k,MPW*k,MPH*k);
    UIImage *picture=_actor.image;
    if(!picture||act!=_lastA||t!=_lastT||dir!=_lastD){
        picture=[self picture:act tick:t dir:dir];
        if(!picture)return;
        _lastA=act;_lastT=t;_lastD=dir;
    }
    double lift=MAX(0,MPLift(act,t))*k;
    double hitW=MIN(area.size.width,MAX(44,k*(act>=MPMenuCount?30:25))),hitH=MAX(44,k*(act>=MPMenuCount?29:21));
    CGRect hit=CGRectMake((area.size.width-hitW)*.5,area.size.height-hitH-lift,hitW,hitH+MIN(5,lift));
    UIView *dock=nil;CGRect local=CGRectZero;
    // Use the bottom anchor directly: reconstructing it as origin+height
    // can reintroduce a tiny positive intersection even at exact contact.
    BOOL safeInk=!editorBusy||base<=_roof||CGRectIsEmpty(CGRectIntersection(area,edge))||
                 (homeLane&&CGRectContainsRect(CGRectInset(lane,-.01,-.01),area));
    _measureContact=safeInk&&!_drag&&!_borrow&&stunt.stage!=MPFreefall&&_gap<=.01;
    _measuredHome=groundedHome;
    if(_measureContact&&_dockSource){
        ++_perf.eligible;
        MPPlacement place=mpDockFrame(_dockSource,_actor.superview,_dockShown,_dockBounds,area,_mischiefActive&&!_mischiefAutomatic,_presentationFrame,&dock,&local);
        if(place==MPClip)++_perf.clip;
        if(place==MPScale)++_perf.scale;
        if(place==MPDetached)++_perf.detached;
    }
    // Do not jump to the layout endpoint in an animated bounds transition.
    if(_home&&dock&&fabs(dock.bounds.size.height-_dockBounds.size.height)>.5){dock=nil;++_perf.resizing;}
    _lastSeatLift=seatLift;
    _actor.cushionLift=seatLift;
    // Keep the activity scheduler's room separate from the visual layer.
    if(guardedEditor){
        room=!CGRectIsEmpty(wallLane)&&_furnished&&!_actor.hidden?band:CGRectZero;
    }
    MPPanoramaDisplay panorama=MPPanUnavailable;
    if(!CGRectIsEmpty(room)||_panoramaWantsPicture||_panorama.superview){
        panorama=[self presentPanoramaForBand:room lane:CGRectIsEmpty(room)?CGRectZero:wallLane writingY:writingY time:now];
        if(guardedEditor&&panorama!=MPPanShown)room=CGRectZero;
    }
    if(firstDecor){
        // Do not rasterize fallback bunting only to redraw it as soon as the
        // first wall is ready. A failed or ineligible wall still uses trim.
        if(panorama!=MPPanWaiting)[self syncDecor];
    }else if(panorama!=MPPanWaiting)_decor.liveBunting=_panorama.superview&&_panorama.image;
    if(!CGRectIsEmpty(room))[self placeFurniture:room dock:dock];
    else if(_furniture)[self hideRoomKeepingPanoramaRequest:_panoramaWantsPicture];
    if(_bloom.count)[self gardenAt:now];
    if(_kittenEnabled||_kittenView)[self kittenAt:now actorX:cx feet:base band:band];
    if(_yarnButton&&!_roomPane.hidden&&_yarnButton.enabled!=(_kittenEnabled&&[self kittenRoomAvailable]))[self refreshGuestButtons];
    if(_lightsOn&&act==RoomWatch&&_furniture.superview){
        if(!_inlineScreen){_inlineScreen=mpFurnishing();[_furniture addSubview:_inlineScreen];}
        mpTVFrame(_inlineScreen,t);
    }else if(_inlineScreen&&!_inlineScreen.hidden)_inlineScreen.hidden=YES;
    _actor.onFloor=(groundedHome&&_measureContact);
    [_actor paint:picture frame:area hit:hit dock:dock local:local];
    [self paintPaws:now];
    [self paintCheers:now];
    if(_projection)[self projectAt:now];
    if(_celebration)[self celebrationAt:now];
    if(_fxActive)[self fullEffectAt:now];
    // Input focus must not hide or disable the pet. It stays visible and keeps
    // its gestures even when dragged across a draft, selection or IME text.
    BOOL showInk=safeInk||editorBusy;
    if(_actor.pictureLayer.hidden==showInk)_actor.pictureLayer.hidden=!showInk;
    if(dock&&_actor.paintParent==dock.layer){
        if(_actor.footGuide.superview==dock)++_perf.guided;
        ++_perf.docked;if(dock!=_dockSource)++_perf.wrapped;
    }
    if(first)[self record:@"show" time:now];
    if(stunt.entered){
        switch(stunt.stage){
            case MPImpact:
                [self record:@"impact" time:now];
                if(_stunt.height>70)[self say:@"哎哟！" voice:MPStoryVoice now:now];
                break;
            case MPWoozy:[self record:@"dizzy" time:now];break;
            case MPRecovery:[self record:@"rise" time:now];[self hush];break;
            case MPGrounded:
                [self record:@"stand" time:now];mpChatActivity(&_chat,now);
                [self say:@"我又可以了。" voice:MPStoryVoice now:now];break;
            default:break;
        }
    }
    if(editorBusy){[self hush];[_spark removeFromSuperview];}
    UIView *bubbleHost=_bubble.superview;
    if(bubbleHost){
        if(now>=_chat.until||_panel||_drag||stunt.stage==MPFreefall)[self hush];
        else {
            UIWindow *w=_actor.window;UIEdgeInsets pads=w?w.safeAreaInsets:UIEdgeInsetsZero;pads.top=safe;
            // Do not make the caption bounce with the kite, a juggling ball or
            // every fleck of confetti. Only move the anchor with the actor.
            [_bubble follow:area inside:bubbleHost.bounds safe:pads offset:MIN(_topRow,MPTop(act))*k grid:grid];
        }
    }
    if(_spark.superview){
        double u=mpClamp((now-_sparkAt)/.50,0,1);
        if(u>=1.)[_spark removeFromSuperview];
        else {
            CGFloat sx=mpClamp(cx+dir*(_size*.45+6),13,_spark.superview.bounds.size.width-13);
            _spark.center=CGPointMake(sx,MAX(safe+10,base-MIN(64,_size*.65)-18*u));
            _spark.alpha=1.-u*u;
        }
    }
    if(_panel)[self positionPanel];
}
// The light half of the edit yield: a cancelled tug and a dropped rain cue.
// No window, no hierarchy and no render-server work, so it stays available to
// the notification callbacks (the fixtures read it back in the same frame).
- (void)markComposerEdit {
    double now=CACurrentMediaTime();
    [self finishMischief:YES now:now];
    _cueRainAt=0;
}
- (void)quietForComposerEdit {
    [self markComposerEdit];
    // Keep the old roof and garland. An empty focused editor can even keep
    // the whole room. Do not interrupt an active tap, drag or long press:
    // the pet must remain directly movable and tappable while input is active.
    if(_autoSky)[self endProjection];
    [self endFullEffect];
    [self endCelebration];
    if([self roomBusy]&&_sofaActive)[self endSeat];
    [self hush];[_spark removeFromSuperview];
}
// A text notification is delivered inside the host's own text-update stack
// frame. The heavy half above hides an Alert-level window and detaches our
// views from the host card, so running it there rewrites the host's
// transactions for every keystroke. The handler only marks (markComposerEdit
// plus this stamp); update: consumes it at the top of the next display-link
// callback, at most one frame later (8-16 ms). A stamp older than a quarter
// second is dropped: a paused link or a torn-down observer has already been
// cleaned by stop:/waitForEdge:, and a stale request must never fire into a
// later session. Only one host is ever attached, so a file-static replaces any
// new ivar (the ivar inventory in MPPipHostPrivate.h stays untouched).
- (void)editingBegan:(NSNotification *)n {
    if(!NSThread.isMainThread||n.object!=_field||!mpField(_field))return;
    [self markComposerEdit];mpQuietRequestAt=CACurrentMediaTime();
    [self record:[self roomBusy]?@"focusDraft":@"focusEmpty" time:CACurrentMediaTime()];
}
- (void)typing:(NSNotification *)n {
    if(!NSThread.isMainThread||!_field||n.object!=_field)return;
    if(mpField(_field)){
        double stamp=CACurrentMediaTime();
        if(_field.isFirstResponder&&_furnished)mpSeed(&_bloom,stamp);
        BOOL occupied=[self roomBusy];
        // Light marking only; the heavy part runs on the next link frame.
        if(occupied||mpDraftEditing(_field)){[self markComposerEdit];mpQuietRequestAt=stamp;}
        if(!occupied){_typingUntil=0.;return;}
    }
    if(_drag||_panel||_stunt.stage!=MPGrounded)return;
    [self typedAt:CACurrentMediaTime()];
}
- (void)typedAt:(double)now {
    if(_mischiefActive)[self finishMischief:YES now:now];
    if(_borrow){
        // The letter is in a chat bubble, not this composer. Typing doesn't
        // break its read. If the keyboard resizes the layout, the roof/glyph
        // guard stops the trip safely rather than drawing it at stale coords.
        _typed=now;mpChatActivity(&_chat,now);[self record:@"typingKeep" time:now];return;
    }
    [self endVisit:now completed:NO];mpChatActivity(&_chat,now);[self hush];
    if(_roam)_typingUntil=now+1.35;
    _typed=now;
}
- (void)pulse {[[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];}
- (void)tap:(UITapGestureRecognizer *)g {if(g.state==UIGestureRecognizerStateEnded)[self greet];}
- (void)greet {[self respondAt:CACurrentMediaTime()];}
- (void)respondAt:(double)now {
    if(_actor.hidden||_drag)return;
    if(_panel){[self closePanel];return;}
    if(_projection)[self endProjection];
    [self endCelebration];
    [self kickYarn];
    if(_mischiefActive){[self finishMischief:YES now:now];return;}
    [self pulse];
    if(_toyActive)[self endToy];
    mpTapBeat(&_touch,now);
    [self cheerAt:now];
    if(!_spark){
        _spark=[[UILabel alloc] initWithFrame:CGRectMake(0,0,24,22)];_spark.userInteractionEnabled=NO;
        _spark.accessibilityElementsHidden=YES;_spark.isAccessibilityElement=NO;
        _spark.textAlignment=NSTextAlignmentCenter;_spark.font=[UIFont boldSystemFontOfSize:15];
    }
    NSArray *pops=@[@"♥",@"✦",@"♪",@"✿",@"!"];
    _spark.text=pops[(_touch.taps-1)%pops.count];_spark.textColor=_touch.taps%2?mpOrange():UIColor.systemYellowColor;
    _spark.alpha=1;_spark.center=_actor.center;_sparkAt=now;[_actor.superview addSubview:_spark];
    _typed=now;_typingUntil=0;mpChatActivity(&_chat,now);
    if(_stunt.stage!=MPGrounded)return;
    if(_borrow){
        [self record:@"tapRestore" time:now];
        [self endVisit:now completed:NO];
        [self say:@"还给你啦！" voice:MPStoryVoice now:now];
        mpReact(&_touch,MPPat,now);return;
    }
    if(_touch.chain==3){[self beginVisit:now direct:YES];return;}
    [self maybeRainAt:now];
    [self hush];
    int next;
    if(_touch.chain==2)next=_lastA==MPSpin?MPSwish:MPSpin;
    else if(_touch.chain>=4&&_touch.chain%2==0)next=_lastA==MPConfetti?MPShy:MPConfetti;
    else next=mpDrawReaction(&_touch,_lastA);
    mpReact(&_touch,next,now);
    [self sayFor:next voice:MPDirectVoice now:now];
}
- (void)pan:(UIPanGestureRecognizer *)g {
    UIWindow *w=_actor.window;if(!w)return;
    [self track:g.state delta:[g translationInView:w] safe:w.safeAreaInsets.top now:CACurrentMediaTime()];
}
- (void)track:(UIGestureRecognizerState)state delta:(CGPoint)d safe:(double)safe now:(double)now {
    if(state==UIGestureRecognizerStateBegan && !_actor.hidden &&
       (_stunt.stage==MPGrounded||_stunt.stage==MPFreefall)){
        // Catch a falling pet where it was just drawn. After impact it must
        // finish the faint/recover sequence before another grab can start.
        CGFloat currentX=_actor.center.x;
        BOOL wasVisiting=(_borrow!=nil);
        if(_mischiefActive)[self finishMischief:YES now:now];
        if(!_home)[self leavePorch];
        [self endVisit:now completed:NO];
        _grabStreak=mpGrabAgain(_grabStreak,_grabLastTime,now);_grabLastTime=now;
        _yarnGrab=NO;_yarnHit=NO;
        if(_autoSky)[self endProjection];
        [self endFullEffect];
        [self endCelebration];
        _drag=YES;_holdMoved=YES;_startX=_pet.pos;_grabBase=CGRectGetMaxY(_actor.frame);_grabAt=now;
        if(_toyActive)[self endToy];
        _pawOrigin=_actor.center;
        if(wasVisiting)_startX=mpClamp((currentX-_anchorLeft)/MAX(1,_range),0,1);
        _touch.end=0;_touch.chain=0;_typingUntil=0;
        _stunt=(MPStunt){0};[self closePanel];[self hush];
        mpPlay(&_pet,MPIdle,_pet.interval);mpChatActivity(&_chat,now);
    }
    if(!_drag)return;
    BOOL cancel=state==UIGestureRecognizerStateCancelled||state==UIGestureRecognizerStateFailed;
    if(cancel)_pet.pos=_startX;
    else {
        _pet.pos=mpClamp(_startX+d.x/MAX(1,_range),0,1);
        _fingerBase=_grabBase+d.y;
        _gap=mpClamp(_roof-_fingerBase,0,mpHighLift(_roof,safe,MPH*_size/MPSpan));
    }
    if(cancel||state==UIGestureRecognizerStateEnded){
        _drag=NO;
        BOOL droppedHome=NO;
        if(!cancel&&!CGRectIsEmpty(_composerRect)){
            CGFloat cx=round(_actor.center.x);
            // Judge where the pet was actually drawn: inside the box the drag
            // base is clamped to MaxY-4, so a drop near the bottom edge still
            // counts as home instead of silently failing the test.
            CGFloat foot=fmin(_fingerBase,CGRectGetMaxY(_composerRect)-4.);
            droppedHome=foot>CGRectGetMinY(_composerRect)+5.&&foot<CGRectGetMaxY(_composerRect)-1.&&
                        cx>CGRectGetMinX(_composerRect)+9.&&cx<CGRectGetMaxX(_composerRect)-9.;
        }
        BOOL wasHome=_home;
        BOOL leaving=!cancel&&wasHome&&_gap>14.;
        if(cancel){
            [self clearPaws];
            _grabStreak=0;_grabLastTime=0;
            _stunt=mpLetGo(_roof,_gap,now);
            [self record:@"cancel" time:now];
        }else{
            if(droppedHome){
                _home=YES;_homeX=_pet.pos;_stunt=(MPStunt){0};_gap=0;
                mpPlay(&_pet,MPIdle,_pet.interval);
                [self say:@"到家啦！" voice:MPStoryVoice now:now];
                [self record:@"homeSet" time:now];
            }else if(leaving){
                _home=NO;_stunt=mpLetGo(_roof,_gap,now);
                [self leavePorch];
                [self say:@"出门晃晃。" voice:MPStoryVoice now:now];
                [self record:@"leaveHome" time:now];
            }else{
                _stunt=mpLetGo(_roof,_gap,now);
                [self record:@"release" time:now];
            }
            BOOL trigger=_grabStreak>=MPMischiefGrabs&&[_field isKindOfClass:UITextView.class]&&_field.window==_actor.window;
            if(trigger){
                _grabStreak=0;_grabLastTime=0;
                _stunt=(MPStunt){0};_gap=0;_pet.face=_pet.pos>.5?-1:1;
            }
            [self save];
            if(trigger)[self startMischief:now];
            else if(droppedHome&&wasHome&&_furniture.superview){
                // The sofa is a drop target, never a new button on top of the
                // composer. Three-grab mischief keeps its existing priority.
                CGRect r=[self inlineRoomAt:now];CGFloat unit=r.size.width/152.;
                CGRect seat=CGRectMake(r.origin.x+39.*unit,r.origin.y+10.*unit,56.*unit,32.*unit);
                if(CGRectContainsPoint(seat,CGPointMake(_anchorLeft+_pet.pos*_range,MIN(_fingerBase,CGRectGetMaxY(_composerRect)-4.)))){
                    int mode=_lightsOn?_autoMode:2;_autoMode=(mode+1)%3;
                    [self startSeat:mode room:r now:now manual:YES];
                }
            }
        }
    }
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    if(g.view!=_actor||other.view!=_actor)return NO;
    return ([g isKindOfClass:UIPanGestureRecognizer.class] && [other isKindOfClass:UILongPressGestureRecognizer.class]) ||
           ([other isKindOfClass:UIPanGestureRecognizer.class] && [g isKindOfClass:UILongPressGestureRecognizer.class]);
}
- (void)trackHold:(UIGestureRecognizerState)state {
    if(state==UIGestureRecognizerStateBegan){
        _holding=!_actor.hidden;_holdMoved=_drag;
    }else if(state==UIGestureRecognizerStateEnded||state==UIGestureRecognizerStateCancelled||state==UIGestureRecognizerStateFailed){
        BOOL show=state==UIGestureRecognizerStateEnded&&_holding&&!_holdMoved&&!_drag&&_stunt.stage==MPGrounded;
        _holding=NO;_holdMoved=NO;
        if(show){[self pulse];[self togglePanel];}
    }
}
- (void)hold:(UILongPressGestureRecognizer *)g {[self trackHold:g.state];}
- (void)changeMischief:(UIButton *)button {
    _mischiefPercent=mpMischiefNext(_mischiefPercent);
    [self refresh];[self save];
}
- (void)toggleHome:(UIButton *)button {
    double now=CACurrentMediaTime();[self finishMischief:YES now:now];
    if(!_home){
        _home=YES;_homeX=_pet.pos;_stunt=(MPStunt){0};_gap=0;
        mpPlay(&_pet,MPIdle,_pet.interval);[self say:@"到家啦！" voice:MPStoryVoice now:now];
    }else{
        _home=NO;[self leavePorch];[self say:@"出门晃晃。" voice:MPStoryVoice now:now];
    }
    [self save];[self refresh];
}
- (void)renameHome:(UIButton *)button {
    UIWindow *w=_actor.window;if(!w)return;
    UIViewController *vc=w.rootViewController;
    while(vc.presentedViewController)vc=vc.presentedViewController;
    if(!vc||vc.isBeingDismissed||vc.isBeingPresented)return;
    [self closePanel];
    UIAlertController *alert=[UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"%@ · 改名字",MPHomeNameDefault] message:[NSString stringWithFormat:@"最多 %d 个字，留空保存恢复「%@」，取消则不改。",MPHomeNameMax,MPHomeNameDefault] preferredStyle:UIAlertControllerStyleAlert];
    __weak MPPipHost *weak=self;
    [alert addTextFieldWithConfigurationHandler:^(UITextField *tf){
        MPPipHost *me=weak;if(!me)return;
        tf.text=me->_homeName;tf.placeholder=MPHomeNameDefault;
        tf.clearButtonMode=UITextFieldViewModeWhileEditing;
        tf.accessibilityLabel=@"家的名称";
    }];
    __weak UIAlertController *weakAlert=alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){
        MPPipHost *me=weak;if(!me)return;
        [me setHomeName:weakAlert.textFields.firstObject.text];
    }]];
    [vc presentViewController:alert animated:YES completion:nil];
}
- (void)changePace:(UISlider *)slider {
    mpSetInterval(&_pet,slider.value);_turns=0;
    [self refresh];[self save];
}
- (void)toggleVisits:(UIButton *)b {
    _autoVisit=!_autoVisit;_turns=0;
    [self refresh];[self save];
}
- (void)changeRain:(UIButton *)button {
    _rainPercent=mpRainNext(_rainPercent);_rainNextAt=0;
    [self refresh];[self save];
}
- (void)resize:(UISlider *)slider {
    _size=round(slider.value);[self refresh];[self save];
}
- (void)pin:(UIButton *)button {
    _roam=!_roam;mpPlay(&_pet,MPIdle,_pet.interval);[self save];[self refresh];
}
- (void)reset:(UIButton *)button {
    double now=CACurrentMediaTime();
    [self finishMischief:YES now:now];
    _size=MPSizeDefault;_gap=0;_drag=NO;_stunt=(MPStunt){0};[self hush];[self finishRain];[self finishSpit];
    _rainPercent=MPRainDefaultPercent;_rainNextAt=0;
    _mischiefPercent=MPMischiefDefault;_home=MPHomeDefault;_homeX=MPHomeXDefault;_grabStreak=-1;_grabLastTime=0;
    _homeName=MPHomeNameDefault;[self loadRoom:nil];_autoMode=0;
    _fxRainEnabled=MPEffectDefault;_fxCelebrationEnabled=MPEffectDefault;_fxMeteorEnabled=MPEffectDefault;
    _fxFireflyEnabled=MPEffectDefault;_fxHeartEnabled=MPEffectDefault;_autoSkyEnabled=MPEffectDefault;
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    for(NSString *key in mpWorldEffectKeys())
        [d setBool:MPEffectDefault forKey:key];
    [self finishDecor];
    _pet.pos=MPHomeXDefault;_pet.face=-1;_roam=MPRoamDefault;_autoVisit=MPAutoVisitDefault;_turns=0;
    mpSetInterval(&_pet,MPIntervalDefault);mpPlay(&_pet,MPWave,_pet.interval);_greetingDone=NO;
    [self save];[self refresh];[self refreshWorldButtons];
}
- (void)refresh {
    _speed.value=_pet.interval;
    _seconds.text=[NSString stringWithFormat:@"换动作 %.0f 秒",_pet.interval];
    _speed.accessibilityValue=[NSString stringWithFormat:@"%.0f 秒",_pet.interval];
    [_autoButton setTitle:_autoVisit?@"自动玩字 · 开":@"自动玩字 · 关" forState:UIControlStateNormal];
    [_rainButton setTitle:[NSString stringWithFormat:@"文字雨 %d%%",_rainPercent] forState:UIControlStateNormal];
    _rainButton.accessibilityValue=[NSString stringWithFormat:@"%d%%",_rainPercent];
    [_mischiefButton setTitle:[NSString stringWithFormat:@"捣乱 %d%%",_mischiefPercent] forState:UIControlStateNormal];
    _mischiefButton.accessibilityValue=[NSString stringWithFormat:@"%d%%",_mischiefPercent];
    [_homeButton setTitle:_home?@"让它出门":@"送它进窝" forState:UIControlStateNormal];
    [_homeNameButton setTitle:[NSString stringWithFormat:@"家名：%@",_homeName] forState:UIControlStateNormal];
    _slider.value=_size;
    const MPSceneCard *current=mpSceneCard(_pet.act);
    if(!_postOffice)_measure.text=_sections.selectedSegmentIndex==4?(_homeName.length?_homeName:MPHomeNameDefault):
        _sections.selectedSegmentIndex==3?[NSString stringWithFormat:@"小橘大小  ·  %.0f pt",(double)_size]:
        [NSString stringWithFormat:@"小橘  ·  %@  ·  %.0f pt",current?current->title:@"休息",(double)_size];
    [_walk setTitle:_roam?@"漫游中 · 点按固定":@"已固定 · 点按漫游" forState:UIControlStateNormal];
}
- (void)choose:(UIButton *)button {
    int a=(int)button.tag;
    if(!mpManualAction(a)||_drag||_stunt.stage!=MPGrounded)return;
    double chosenAt=CACurrentMediaTime();[self finishMischief:YES now:chosenAt];
    [self closePanel];_touch.end=0;_typingUntil=0;_turns=0;
    _greetingDone=YES;
    if(_roam&&(a==MPWalk||a==MPRun||a==MPSkate))mpTravel(&_pet,a,_range);
    else mpPlay(&_pet,a,_pet.interval);
    _typed=CACurrentMediaTime();mpChatActivity(&_chat,_typed);
    [self endSeat];_manualUntil=chosenAt+_pet.interval;_sofaAfter=_manualUntil;
    [self sayFor:a voice:MPDirectVoice now:_typed];[self maybeRainAt:_typed];[self pulse];
}
- (void)positionPanel {
    UIWindow *w=_actor.window;if(!w)return;
    CGFloat upper=w.safeAreaInsets.top+6,edge=MAX(w.safeAreaInsets.left,w.safeAreaInsets.right)+8;
    CGFloat width=MIN(324,w.bounds.size.width-2*edge);
    CGFloat bottom=_roof-_gap-MIN(86,_size*1.6)-7;
    if(bottom-upper<160)bottom=_roof-4;
    CGFloat height=MIN(354,bottom-upper);
    if(width<240||height<145){[self closePanel];return;}
    CGFloat left=mpClamp(_actor.center.x-width/2,edge,w.bounds.size.width-width-edge);
    CGRect r=CGRectMake(round(left),floor(bottom-height),width,height);
    if(_panel&&_sheet&&fabs(width-_grid.bounds.size.width)>.5){[self closePanel];return;}
    if(!CGRectEqualToRect(_panel.frame,r))_panel.frame=r;
}
- (void)openPostOffice:(UIButton *)sender {
    if(!_roomPane||_roomPane.hidden||_sections.hidden||_atlas||_postOffice)return;
    UIView *base=_sheet.superview;
    _postOffice=[[MPPostOfficeView alloc] initWithFrame:CGRectMake(0,44,base.bounds.size.width,MAX(1.,base.bounds.size.height-44))
                                             defaults:NSUserDefaults.standardUserDefaults];
    _postReturn=[self button:@"返回" rect:_atlasButton.frame action:@selector(returnFromPostOffice) in:base];
    _postReturn.accessibilityIdentifier=@"MinisPip.ReturnFromPostOffice";
    _postReturn.accessibilityLabel=@"返回小家";
    _atlasButton.hidden=YES;_sections.hidden=YES;_sheet.hidden=YES;_roomPane.hidden=YES;
    _measure.text=@"小橘邮局";
    [base addSubview:_postOffice];
    if(UIAccessibilityIsVoiceOverRunning())UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification,_measure);
}
- (void)discardPostOffice {
    [_postOffice removeFromSuperview];_postOffice=nil;
    [_postReturn removeFromSuperview];_postReturn=nil;
}
- (void)returnFromPostOffice {
    if(!_postOffice)return;
    [self discardPostOffice];
    _atlasButton.hidden=NO;_sections.hidden=NO;_sheet.hidden=NO;_roomPane.hidden=NO;
    [self updateRoomPane];[self refresh];
    if(UIAccessibilityIsVoiceOverRunning())UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification,_measure);
}
- (void)closePanel {
    BOOL wasOpen=_panel!=nil;
    [self discardPostOffice];
    [self discardAtlas];_atlasButton=nil;
    [_panel removeFromSuperview];_panel=nil;_measure=nil;_walk=nil;_slider=nil;
    _speed=nil;_seconds=nil;_autoButton=nil;_rainButton=nil;
    _mischiefButton=nil;_homeButton=nil;_homeNameButton=nil;_dailyMomentButton=nil;
    _sections=nil;_sheet=nil;_grid=nil;_prefs=nil;_cells=nil;
    _roomPane=nil;_diorama=nil;_samplePet=nil;_stylePicker=nil;_activityPicker=nil;
    _previewScreen=nil;_lifeButton=nil;_pickedActivity=NO;_sampleStart=0.;
    _kittenButton=nil;_yarnButton=nil;_kittenSample=nil;_bondLabel=nil;
    _lampButton=nil;_roomButton=nil;_sitButton=nil;_worldButtons=nil;
    if(wasOpen)[self save];
}
- (void)showSection:(UISegmentedControl *)tabs {
    NSInteger page=tabs.selectedSegmentIndex;
    if(page<0||page>4||!_sheet||_postOffice)return;
    _prefs.hidden=page!=3;_grid.hidden=page>=3;
    if(page==4&&!_roomPane)[self makeRoomPane];
    _roomPane.hidden=page!=4;
    if(page==4)[self updateRoomPane];
    if(page<3){
        _pickedPage=page;
        for(int i=0;i<16;i++){
            const MPSceneCard *entry=&mpPages[page][i];
            MPStageCell *b=_cells[i];[b configure:entry selected:entry->action==_pet.act];
            b.art.image=[self cachedPicture:entry->action tick:entry->cover dir:1 top:NULL];
        }
    }
    _sheet.contentSize=CGSizeMake(_sheet.bounds.size.width,page==4?_roomPane.frame.size.height:page==3?400.:272.);
    [_sheet setContentOffset:CGPointZero animated:NO];[self refresh];
}
- (UIButton *)button:(NSString *)title rect:(CGRect)r action:(SEL)sel in:(UIView *)v {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];b.frame=r;
    [b setTitle:title forState:UIControlStateNormal];b.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [b setTitleColor:UIColor.labelColor forState:UIControlStateNormal];
    b.backgroundColor=UIColor.tertiarySystemFillColor;b.layer.cornerRadius=10;
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];[v addSubview:b];return b;
}
- (void)refreshWorldButtons {
    BOOL on[MPWorldEffectCount]={_fxRainEnabled,_fxCelebrationEnabled,_fxMeteorEnabled,_fxFireflyEnabled,_fxHeartEnabled,_autoSkyEnabled};
    for(NSUInteger i=0;i<_worldButtons.count&&i<MPWorldEffectCount;i++){
        UIButton *b=_worldButtons[i];[b setTitle:[NSString stringWithFormat:@"%@ · %@",MPWorldEffects[i].title,on[i]?@"开":@"关"] forState:UIControlStateNormal];
        b.accessibilityValue=on[i]?@"开启":@"关闭";b.alpha=on[i]?1.:.58;
    }
}
- (void)toggleWorldEffect:(UIButton *)button {
    BOOL *slot=NULL;switch(button.tag){case 1:slot=&_fxRainEnabled;break;case 2:slot=&_fxCelebrationEnabled;break;case 3:slot=&_fxMeteorEnabled;break;case 4:slot=&_fxFireflyEnabled;break;case 5:slot=&_fxHeartEnabled;break;case 6:slot=&_autoSkyEnabled;break;default:return;}
    NSUInteger index=(NSUInteger)button.tag-1;
    if(index>=MPWorldEffectCount)return;
    *slot=!*slot;NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    // button.tag 1..6 indexes MPWorldEffects (星雨/烟花/流星/萤火/心云/自动星愿);
    // its `kind` is the _fxKind value for the same effect (1=自动星愿 .. 6=心云).
    [d setBool:*slot forKey:MPWorldEffects[index].key];
    if(_fxActive&&!(*slot)&&_fxKind==MPWorldEffects[index].kind)[self endFullEffect];
    [self refreshWorldButtons];
}
- (void)togglePanel {
    if(_panel){[self closePanel];return;}
    UIWindow *w=_actor.window;if(!w||_actor.hidden||_drag||_stunt.stage!=MPGrounded)return;
    double now=CACurrentMediaTime();[self endVisit:now completed:NO];[self finishRain];[self finishSpit];[self endCelebration];
    [self finishMischief:YES now:now];
    [self hush];mpChatActivity(&_chat,now);
    _panel=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial]];
    _panel.clipsToBounds=YES;_panel.layer.cornerRadius=20;_panel.layer.cornerCurve=kCACornerCurveContinuous;
    _panel.accessibilityIdentifier=@"MinisPip.Menu";
    [w addSubview:_panel];[self positionPanel];if(!_panel)return;
    [_panel layoutIfNeeded];[self buildStageIn:_panel.contentView];
}
- (void)buildStageIn:(UIView *)base {
    CGFloat width=base.bounds.size.width;
    _sections=[[UISegmentedControl alloc]initWithItems:mpPageTitles()];
    _sections.frame=CGRectMake(12,45,width-24,31);
    _sections.autoresizingMask=UIViewAutoresizingFlexibleWidth;
    _sections.accessibilityIdentifier=@"MinisPip.Sections";
    _sections.selectedSegmentIndex=_pickedPage;
    [_sections addTarget:self action:@selector(showSection:) forControlEvents:UIControlEventValueChanged];
    [base addSubview:_sections];
    _sheet=[[UIScrollView alloc]initWithFrame:CGRectMake(0,82,width,MAX(1.,base.bounds.size.height-82))];
    _sheet.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
    _sheet.scrollsToTop=NO;_sheet.contentInsetAdjustmentBehavior=UIScrollViewContentInsetAdjustmentNever;
    _sheet.delaysContentTouches=NO;[base addSubview:_sheet];
    _grid=[[UIView alloc]initWithFrame:CGRectMake(0,0,width,380.)];[_sheet addSubview:_grid];
    CGFloat cw=(width-18)/4.;NSMutableArray *buttons=[NSMutableArray arrayWithCapacity:16];
    for(int i=0;i<16;i++){
        MPStageCell *cell=[[MPStageCell alloc]initWithFrame:CGRectMake(12+i%4*cw,2+i/4*66,cw-6.,60.)];
        [cell addTarget:self action:@selector(choose:) forControlEvents:UIControlEventTouchUpInside];
        [_grid addSubview:cell];[buttons addObject:cell];
    }
    _cells=[buttons copy];
    _prefs=[[UIView alloc]initWithFrame:CGRectMake(0,0,width,380.)];
    _prefs.bounds=CGRectMake(0,40,width,380.);[_sheet addSubview:_prefs];UIView *v=_prefs;
    _measure=[[UILabel alloc]initWithFrame:CGRectMake(14,8,width-154,32)];
    _measure.font=[UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightBold];
    _measure.adjustsFontSizeToFitWidth=YES;_measure.minimumScaleFactor=.78;[base addSubview:_measure];
    _atlasButton=[self button:@"✦ 星愿" rect:CGRectMake(width-134,6,60,34) action:@selector(toggleAtlas:) in:base];
    _atlasButton.accessibilityIdentifier=@"MinisPip.Stars";
    _atlasButton.accessibilityLabel=@"星愿馆";
    _atlasButton.backgroundColor=[UIColor colorWithRed:.19 green:.18 blue:.39 alpha:1.];
    [_atlasButton setTitleColor:[UIColor colorWithRed:1. green:.88 blue:.60 alpha:1.] forState:UIControlStateNormal];
    UIButton *close=[self button:@"完成" rect:CGRectMake(width-68,6,56,34) action:@selector(closePanel) in:base];
    close.autoresizingMask=UIViewAutoresizingFlexibleLeftMargin;
    close.backgroundColor=mpOrange();[close setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    _slider=[[UISlider alloc]initWithFrame:CGRectMake(17,46,width-34,30)];_slider.minimumValue=MPSizeMin;_slider.maximumValue=MPSizeMax;
    _slider.continuous=NO;
    _slider.minimumTrackTintColor=mpOrange();_slider.accessibilityLabel=@"小橘大小";
    [_slider addTarget:self action:@selector(resize:) forControlEvents:UIControlEventValueChanged];[v addSubview:_slider];
    _seconds=[[UILabel alloc]initWithFrame:CGRectMake(14,82,102,32)];
    _seconds.font=[UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
    _seconds.adjustsFontSizeToFitWidth=YES;[v addSubview:_seconds];
    _speed=[[UISlider alloc]initWithFrame:CGRectMake(114,82,width-132,32)];
    _speed.minimumValue=5;_speed.maximumValue=120;_speed.minimumTrackTintColor=mpOrange();
    _speed.continuous=NO;
    _speed.accessibilityLabel=@"自动切换动作间隔";
    [_speed addTarget:self action:@selector(changePace:) forControlEvents:UIControlEventValueChanged];[v addSubview:_speed];
    CGFloat third=(width-24-8)/3.0;
    UIButton *visit=[self button:@"爬上去玩字" rect:CGRectMake(12,121,third,36) action:@selector(visitNow) in:v];
    visit.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _autoButton=[self button:@"" rect:CGRectMake(16+third,121,third,36) action:@selector(toggleVisits:) in:v];
    _autoButton.titleLabel.font=[UIFont systemFontOfSize:11.5 weight:UIFontWeightSemibold];
    _autoButton.titleLabel.adjustsFontSizeToFitWidth=YES;_autoButton.titleLabel.minimumScaleFactor=.80;
    _rainButton=[self button:@"" rect:CGRectMake(20+2*third,121,third,36) action:@selector(changeRain:) in:v];
    _rainButton.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _rainButton.titleLabel.adjustsFontSizeToFitWidth=YES;_rainButton.titleLabel.minimumScaleFactor=.80;
    _rainButton.accessibilityLabel=@"文字雨概率";
    CGFloat half=(width-30)*.5;
    _mischiefButton=[self button:@"" rect:CGRectMake(12,161,half,34) action:@selector(changeMischief:) in:v];
    _mischiefButton.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _mischiefButton.titleLabel.adjustsFontSizeToFitWidth=YES;_mischiefButton.titleLabel.minimumScaleFactor=.80;
    _mischiefButton.accessibilityLabel=@"捣乱字影概率";
    _homeButton=[self button:@"" rect:CGRectMake(18+half,161,half,34) action:@selector(toggleHome:) in:v];
    _homeButton.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _homeButton.titleLabel.adjustsFontSizeToFitWidth=YES;_homeButton.titleLabel.minimumScaleFactor=.80;
    _homeNameButton=[self button:[NSString stringWithFormat:@"家名：%@",MPHomeNameDefault] rect:CGRectMake(12,242,half,34) action:@selector(renameHome:) in:v];
    _homeNameButton.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _homeNameButton.titleLabel.adjustsFontSizeToFitWidth=YES;_homeNameButton.titleLabel.minimumScaleFactor=.80;
    _homeNameButton.accessibilityLabel=@"家的名称";
    _dailyMomentButton=[self button:@"今日小事" rect:CGRectMake(18+half,242,half,34) action:@selector(showDailyMoment:) in:v];
    _dailyMomentButton.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    _dailyMomentButton.accessibilityLabel=@"查看今日小事";
    _walk=[self button:@"" rect:CGRectMake(12,199,width-111,34) action:@selector(pin:) in:v];
    [self button:@"恢复默认" rect:CGRectMake(width-92,199,80,34) action:@selector(reset:) in:v];
    NSArray *worldActions=@[@1,@2,@3,@4,@5,@6];NSMutableArray *worldButtons=[NSMutableArray arrayWithCapacity:6];
    for(int i=0;i<6;i++){
        CGFloat bw=(width-30.)/3.;UIButton *b=[self button:@"" rect:CGRectMake(12+i%3*(bw+3.),282+i/3*40.,bw,34.) action:@selector(toggleWorldEffect:) in:v];
        b.tag=[worldActions[i] intValue];b.titleLabel.font=[UIFont systemFontOfSize:11 weight:UIFontWeightSemibold];b.titleLabel.adjustsFontSizeToFitWidth=YES;b.titleLabel.minimumScaleFactor=.72;
        [worldButtons addObject:b];
    }
    _worldButtons=[worldButtons copy];[self refreshWorldButtons];
    [self showSection:_sections];
}
@end
static MPPipHost *mpSharedHost;
void MPPipLaunch(void){
    static dispatch_once_t once;
    dispatch_once(&once, ^{mpSharedHost=[MPPipHost new];[mpSharedHost start];});
}
// 供 CrossPet Minis 的菜单调用：打开/关闭小橘的设置面板
void MPPipTogglePanel(void){
    if(mpSharedHost && NSThread.isMainThread)[mpSharedHost togglePanel];
}
