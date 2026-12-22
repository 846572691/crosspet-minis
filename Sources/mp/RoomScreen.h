// The little CRT plays a silent aquarium; no network/media access and no
// timer. Animate just the 16 x 11 glass, leaving the background cached.
static UIImage *mpAquarium(int frame){
    static UIImage *frames[24];int n=(frame/2)%24;
    if(frames[n])return frames[n];
    uint8_t bytes[11][16][4];
    int s=n<12?1:-1,x=3+(n<12?n:23-n)*9/11,y=4+(int)round(sin(n*.5235987756));
    for(int j=0;j<11;j++)for(int i=0;i<16;i++){
        int col=j<3?0x348dbe:j<7?0x225784:0x203863;
        if((i==1||i==14)&&j>6+(i+n/4)%2)col=0x64dba3;
        if(j==10||(j==9&&(i+4)%6<2))col=0xeeab75;
        if((i==6||i==12)&&j==8-(n/2+i)%8)col=0xb5f8f3;
        int dx=(i-x)*s,dy=abs(j-y);
        if((abs(dx)<2&&dy<=1)||(abs(dx)==2&&dy==0)||(dx==-3&&dy<=1))col=0xffb544;
        if(dx==0&&dy<=1)col=0xfff0dc;
        if(dx==1&&dy==0)col=0x282034;
        uint8_t *p=bytes[j][i];p[0]=col>>16;p[1]=col>>8;p[2]=col;p[3]=255;
    }
    NSData *data=[NSData dataWithBytes:bytes length:sizeof bytes];
    CGDataProviderRef dp=CGDataProviderCreateWithCFData((__bridge CFDataRef)data);
    CGColorSpaceRef cs=CGColorSpaceCreateDeviceRGB();
    CGImageRef cg=CGImageCreate(16,11,8,32,64,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big,dp,NULL,false,kCGRenderingIntentDefault);
    CGColorSpaceRelease(cs);CGDataProviderRelease(dp);
    if(!cg)return nil;
    frames[n]=[UIImage imageWithCGImage:cg];CGImageRelease(cg);return frames[n];
}
static void mpTVFrame(UIImageView *screen,int t){
    CGRect r=screen.superview.bounds;
    CGFloat scale=r.size.width/152.;
    CGRect frame=CGRectMake(CGRectGetMinX(r)+128.*scale,CGRectGetMaxY(r)-30.*scale,16.*scale,11.*scale);
    if(!CGRectEqualToRect(frame,screen.frame))screen.frame=frame;
    UIImage *im=mpAquarium(t);if(im!=screen.image)screen.image=im;
    if(screen.hidden)screen.hidden=NO;
}
