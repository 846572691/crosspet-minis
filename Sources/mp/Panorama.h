// Full composer wallpaper, isolated from the host's layout, controls and text.
#pragma once
#include "PanoramaArt.inc"

enum { MPPanMinWidth=316, MPPanMaxWidth=700, MPPanMinHeight=76, MPPanMaxHeight=700 };
static const CGFloat MPPanLead=100., MPPanTrail=108.;
typedef struct {
    CGSize size;
    CGRect writing, floor;
    int cut, theme, sky;
    BOOL light, dark;
} MPPanoramaKey;
typedef enum { MPPanUnavailable, MPPanWaiting, MPPanShown } MPPanoramaDisplay;
static inline BOOL mpPanoramaEqual(MPPanoramaKey a, MPPanoramaKey b) {
    // Floor is a subtraction in window coordinates. Ignore only rounding
    // noise from translating the card without changing its local geometry.
    CGRect x=a.floor,y=b.floor;
    return CGSizeEqualToSize(a.size,b.size)&&CGRectEqualToRect(a.writing,b.writing)&&
        fabs(x.origin.x-y.origin.x)<1e-6&&fabs(x.origin.y-y.origin.y)<1e-6&&
        fabs(x.size.width-y.size.width)<1e-6&&fabs(x.size.height-y.size.height)<1e-6&&
        a.cut==b.cut&&a.theme==b.theme&&a.sky==b.sky&&a.light==b.light&&a.dark==b.dark;
}
typedef struct { CGFloat x,y,r; } MPPanToolDisk;
static void mpPanToolZones(CGSize s,MPPanToolDisk zones[4]) {
    // Build 16: the toolbar's 34pt disks and the border/touch animation halo.
    // Keep extra room around trailing symbols whose intrinsic width varies.
    CGFloat y=s.height-29.67;
    zones[0]=(MPPanToolDisk){29.,y,20.5};
    zones[1]=(MPPanToolDisk){75.,y,20.5};
    zones[2]=(MPPanToolDisk){s.width-81.,y,22.};
    zones[3]=(MPPanToolDisk){s.width-32.5,y,22.};
}
static CGFloat mpPanEdge(CGFloat d,CGFloat fade) {
    if(d<=0.)return 0.;if(d>=fade)return 1.;
    CGFloat u=d/fade;return u*u*(3.-2.*u);
}
static CGFloat mpPanOutside(CGRect q,CGFloat x,CGFloat y) {
    const CGFloat r=8.;
    CGFloat u=fabs(x-CGRectGetMidX(q))-.5*q.size.width+r;
    CGFloat v=fabs(y-CGRectGetMidY(q))-.5*q.size.height+r;
    return (u>0.&&v>0.?sqrt(u*u+v*v):MAX(u,v))-r;
}
static CGFloat mpPanMask(CGSize s,CGRect writing,const MPPanToolDisk tools[4],CGFloat x,CGFloat y) {
    // Upper chips are reserved by mpGallery below.
    // Clip only our own corners; never alter the host mask.
    const CGFloat inset=1.5,r=20.;
    CGFloat u=MIN(x,s.width-x),v=MIN(y,s.height-y);
    if(u<=inset||v<=inset)return 0.;
    CGFloat alpha=1.;
    if(u<r&&v<r)alpha=mpPanEdge(r-inset-hypot(r-u,r-v),1.8);
    if(alpha<=0.)return 0.;
    CGFloat writingGap=mpPanOutside(writing,x,y);
    // Only low-contrast linen behind the text. Controls retain clear centers.
    if(y<s.height-56.)return alpha*(.84+.16*mpPanEdge(writingGap,3.));
    CGFloat buttonGap=3.;
    for(int i=0;i<4;i++){
        CGFloat dx=x-tools[i].x,dy=y-tools[i].y,radius=tools[i].r;
        CGFloat squared=dx*dx+dy*dy;
        if(squared<=radius*radius)return 0.;
        if(squared<(radius+3.)*(radius+3.))buttonGap=fmin(buttonGap,sqrt(squared)-radius);
    }
    return alpha*(.84+.16*mpPanEdge(writingGap,3.))*mpPanEdge(buttonGap,1.);
}
#include "Cabin.inc"
static UIImage *mpPanoramaPicture(CGSize size,CGRect writing,CGRect band,int cut,int theme,BOOL lit,BOOL dark,int sky) {
    if(size.width<MPPanMinWidth||size.height<MPPanMinHeight||
       size.width>MPPanMaxWidth||size.height>MPPanMaxHeight)return nil;
    int w=(int)ceil(size.width),h=(int)ceil(size.height);
    const NSUInteger stride=(NSUInteger)w*4;
    NSMutableData *data=[NSMutableData dataWithLength:stride*(NSUInteger)h];
    uint8_t *p=data.mutableBytes;
    if(!p)return nil;
    // Cabin completely replaces every row above the rail. Do not shade
    // the hidden backdrop there, even on a very tall multiline editor.
    int rail=(int)CGRectGetMaxY(writing);
    mpPanoramaArt(p,w,h,theme,lit,dark,MAX(0,rail));
    RoomCanvas center={0};
    BOOL window=cut!=MPBareRoom&&band.size.width>0.;
    int previousSky=mpInlineSkyOverride;mpInlineSkyOverride=sky;
    if(window)mpInlineWall(&center,theme,lit,cut);
    mpInlineSkyOverride=previousSky;
    CGFloat unit=window?band.size.width/152.:1.;
    CGFloat xScale=size.width/w,yScale=size.height/h;
    MPPanToolDisk tools[4];mpPanToolZones(size,tools);
    int head=(int)lround(writing.origin.y+3.);
    int rows=abs(head-94)<=2?1:abs(head-166)<=2?2:0;
    for(int j=0;j<h;j++){
        CGFloat y=(j+.5)*yScale;
        int sy=(int)floor(84.+(y-CGRectGetMaxY(band))/unit);
        BOOL row=window&&sy>=cut&&sy<84;
        for(int i=0;i<w;i++,p+=4){
            CGFloat x=(i+.5)*xScale;
            CGFloat opacity=mpPanMask(size,writing,tools,x,y);
            if(opacity==0.){memset(p,0,4);continue;}
            mpCabinPixel(p,i,j,w,h,rail,tools,theme,lit,dark);
            if(head>=75&&j<head-9&&j>=3)mpGallery(p,i,j,w,rows,head);
            if(row&&x>=band.origin.x&&x<CGRectGetMaxX(band)){
                int sx=(int)((x-band.origin.x)/unit);
                if(sx>=0&&sx<152){
                    const uint8_t *src=center.rgba[sy][sx];unsigned inv=255-src[3];
                    for(int k=0;k<4;k++)p[k]=(uint8_t)(src[k]+(p[k]*inv+127)/255);
                }
            }
            if(opacity<1.)for(int k=0;k<4;k++)p[k]=(uint8_t)lround(p[k]*opacity);
        }
    }
    CGDataProviderRef src=CGDataProviderCreateWithCFData((__bridge CFDataRef)data);
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    CGImageRef cg=src&&cs?CGImageCreate(w,h,8,32,stride,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big,src,NULL,false,kCGRenderingIntentDefault):NULL;
    if(src)CGDataProviderRelease(src);if(cs)CGColorSpaceRelease(cs);
    if(!cg)return nil;
    UIImage *im=[UIImage imageWithCGImage:cg];CGImageRelease(cg);return im;
}

@interface MPPanoramaView : UIImageView {
    CALayer *_spark[96];
    unsigned char _sparkTile[96];
    CGFloat _sparkSize[96];
    double _nextSpark;
    BOOL _stageOn;
}
@end
@implementation MPPanoramaView
#include "Spark.inc"
- (instancetype)initWithFrame:(CGRect)frame {
    self=[super initWithFrame:frame];if(!self)return nil;
    self.userInteractionEnabled=NO;self.isAccessibilityElement=NO;self.accessibilityElementsHidden=YES;
    self.opaque=NO;self.clipsToBounds=YES;self.backgroundColor=UIColor.clearColor;
    // Never stretch the bitmap: the mask cutouts are painted per bitmap pixel,
    // so a scaled copy would slide off the controls. It is drawn 1:1 anchored
    // bottom-left (toolbar disks and mask columns are bottom-anchored) and the
    // host sets the frame explicitly, so autoresizing stays off.
    self.contentMode=UIViewContentModeBottomLeft;
    self.autoresizingMask=UIViewAutoresizingNone;
    self.layer.zPosition=-.5;
    self.layer.magnificationFilter=kCAFilterNearest;self.layer.minificationFilter=kCAFilterNearest;
    return self;
}
// The host owns this geometry (autoresizing is off) and moves the frame only
// together with a bitmap of that width, so UIKit can neither resize the view
// behind the composer's back nor stretch old cutouts over relocated controls.
- (void)setFrame:(CGRect)frame {
    // A height-only change keeps the previous bitmap until the debounced
    // replacement in presentPanoramaForBand: is rasterized.
    [super setFrame:frame];
}
- (void)setBounds:(CGRect)bounds {
    [super setBounds:bounds];
}
@end
