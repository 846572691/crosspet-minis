// The single host display link drives only position and alpha. Five tiny
// shared sprites, never a second wallpaper or an animation on a host layer.
static UIImage *mpSpark(int index){
    static UIImage *tiles[5];
    if(!tiles[index]){
        unsigned color=(unsigned[]){0xffbb59,0x63ffdc,0xff7798,0xbda0ff,0xffefbf}[index];
        UIGraphicsImageRendererFormat *f=[UIGraphicsImageRendererFormat defaultFormat];f.scale=1;
        tiles[index]=[[[UIGraphicsImageRenderer alloc]initWithSize:CGSizeMake(9,9) format:f] imageWithActions:^(UIGraphicsImageRendererContext *ctx){
            for(int y=0;y<9;y++)for(int x=0;x<9;x++){
                int a=abs(x-4),b=abs(y-4),d=a+b;
                BOOL core=index==4?(!a||!b)&&d<=3:d<=2;
                if(!core&&d>5)continue;
                CGContextSetRGBFillColor(ctx.CGContext,(color>>16)/255.,((color>>8)&255)/255.,(color&255)/255.,core?1.:(6-d)*.085);
                CGContextFillRect(ctx.CGContext,CGRectMake(x,y,1,1));
            }
            [UIColor.whiteColor setFill];UIRectFill(CGRectMake(4,4,1,1));
        }];
    }
    return tiles[index];
}
- (void)setImage:(UIImage *)image {
    [super setImage:image];_nextSpark=0;
    if(!image)for(int i=0;i<96&&_spark[i];i++)_spark[i].hidden=YES;
}
- (void)shine:(double)now writing:(CGRect)text floor:(CGRect)floor cut:(int)cut lit:(BOOL)lit stage:(BOOL)stage {
    if(!mpPaintDue(now,mpScreenHz(self)>=120?1./60.:1./30.,&_nextSpark,stage!=_stageOn))return;
    _stageOn=stage;
    CGFloat w=self.bounds.size.width,h=self.bounds.size.height,u=floor.size.width/152.;
    CGFloat rail=CGRectGetMaxY(text),bottom=CGRectGetMaxY(floor),left=floor.origin.x;
    // Steady bulbs, row sparks, sweeps and stage glows are slow: quantize the
    // clock to 15 Hz for them. Inside one 1/15 s step every value below is
    // bit-identical, so the GLOW position/opacity guards skip the write and
    // only the drifting sparks and the moonlit window keep the full 60 Hz.
    // `floor` is the floor rect here, so truncate instead of calling floor().
    double slow=(double)((long)(now*15.))/15.;
    [CATransaction begin];[CATransaction setDisableActions:YES];
    int n=0;
    // The busiest scene fills every slot exactly once: 44 bulbs + 8 drifting
    // sparks + 2*rows (<=20) + 9 sweeps + 3 window glows + 12 stage glows = 96
    // for _spark[96]. Each branch below is already clamped to its share; the
    // macro itself refuses to touch a slot past the end, so the table can
    // never be indexed out of range even if a branch grows later.
    // Geometry and alpha are compared before writing: the layer keeps its
    // model values when nothing moved, which cuts the CA commit payload.
#define GLOW(X,Y,S,C,A) do { \
    if(n<96){ \
        CALayer *l=_spark[n];if(!l){l=_spark[n]=[CALayer layer];l.magnificationFilter=kCAFilterNearest;[self.layer addSublayer:l];} \
        if(l.hidden)l.hidden=NO; \
        if(_sparkTile[n]!=(C)+1){l.contents=(__bridge id)mpSpark(C).CGImage;_sparkTile[n]=(C)+1;} \
        if(_sparkSize[n]!=(S)){l.bounds=CGRectMake(0,0,(S),(S));_sparkSize[n]=(S);} ++n; \
        CGPoint gp=CGPointMake((X),(Y)); \
        if(!CGPointEqualToPoint(l.position,gp))l.position=gp; \
        float go=(float)((lit?1.:.61)*(A)); \
        if(l.opacity!=go)l.opacity=go; \
    } \
} while(0)
    // Match the old cord, flatten it above the gallery close targets.
    int bulbs=MAX(0,MIN(44,(int)((w-28)/11)));
    for(int i=0;i<bulbs;i++){
        double t=(i+.5)/bulbs,pulse=.56+.43*sin(slow*2.7-i*.76);
        CGFloat by=text.origin.y>50?6.:7.+13*t*(1.-t);
        GLOW(14+t*(w-28),by,text.origin.y>50?7:9,i%4,pulse);
    }
    for(int i=0;i<8;i++){
        double t=fmod(now*.082+i/8.,1.);
        GLOW(w-18-t*(w-36),h-4.5,5,4,.68+.27*sin(now*2.4+i));
    }
    int rows=MAX(0,MIN(10,1+(int)(rail/36)));
    for(int i=0;i<rows*2;i++){
        double t=fmod(slow*.19+i*.618,1.);
        GLOW(i%2?w-6.5:6.5,14+(rail-17)*t,7,4,.86*sin(M_PI*t));
    }
    // Sweep above toolbar halos, but never enter the writing rectangle.
    CGFloat y=h-54.8;
    if(y-3>=rail)for(int i=0;i<9;i++){
        double t=fmod(slow*.074+i/9.,1.);
        GLOW(9+t*(w-18),y,6,4,.56+.39*sin(slow*3+i*4));
    }
    // Moonlit window, behind the separate furniture layer.
    if(cut!=MPBareRoom)for(int i=0;i<3;i++){
        double t=fmod(now*.21+i/3.,1.);
        GLOW(left+(53+31*t)*u,bottom-(cut==40?38:43+i%2*3)*u,7*u,4,.92*sin(t*M_PI));
    }
    if(stage){
        for(int i=0;i<12;i++){
            double t=fmod(slow*.22+i*.382,1.);
            if(i%2) {GLOW(left+(6+140*t)*u,bottom-(36-i%6)*u,9*u,4,.97*sin(t*M_PI));}
            else {GLOW(left+(9+12*i)*u,bottom-39*u,8*u,(i/2)%4,.59+.38*sin(slow*3.5-i));}
        }
    }
#undef GLOW
    while(n<96&&_spark[n])_spark[n++].hidden=YES;
    [CATransaction commit];
}
