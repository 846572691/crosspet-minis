// Detached UIKit geometry and image tests. No real editor/settings involved.
@interface MPWallFixture : MPPipHost
- (int)wallsAtScale:(CGFloat)scale;
@end
@implementation MPWallFixture
- (void)save {}
- (void)record:(NSString *)event time:(double)now {}
- (int)wallsAtScale:(CGFloat)scale {
    [self loadRoom:@{@"style":@2,@"lights":@NO}];_home=YES;
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,460,850)];
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(12,600,369,290./3.)];
    card.clipsToBounds=YES;card.layer.cornerRadius=20.;[host addSubview:card];
    UITextView *editor=[[UITextView alloc]initWithFrame:CGRectMake(16,16,337,17)];[card addSubview:editor];_field=editor;
    UILabel *hint=[[UILabel alloc]initWithFrame:editor.bounds];hint.tag=999;[editor addSubview:hint];
    _actor=[MPPipActor new];[host addSubview:_actor];
    host.layer.contentsScale=card.layer.contentsScale=scale;
    for(int i=0;i<4;i++){
        UIButton *control=[UIButton buttonWithType:UIButtonTypeSystem];
        control.frame=CGRectMake((int[]){12,58,271,321}[i],50,34,34);[card addSubview:control];
    }
    _composerRect=card.frame;CGRect r=[self roomRectFor:card.frame];
    const CGFloat hints[]={17,23,32,42};const int rows[]={62,54,44,0};
    for(int i=0;i<4;i++){
        hint.frame=CGRectMake(0,0,337,hints[i]);
        [self placeFurniture:r dock:card];
        UIImage *cached=_furniture.image;
        if(_wallRows!=rows[i]||!cached||_furniture.superview!=card)return 601+i;
        CGRect visual=_furniture.frame;
        if(fabs(CGRectGetMaxY(visual)-(CGRectGetHeight(card.bounds)-2.))>.001||
           fabs(CGRectGetMidX(visual)-CGRectGetMidX(card.bounds))>.001)return 605;
        if(rows[i]&&(cached.size.height!=rows[i]||CGRectGetMinY(visual)<16.+hints[i]+.749))return 606;
        if(!rows[i]&&cached!=mpRoomImage(2,NO,NO))return 607;
        if(_furniture.userInteractionEnabled||!_furniture.accessibilityElementsHidden||_furniture.isAccessibilityElement||
           [_furniture hitTest:CGPointMake(20,20) withEvent:nil])return 608;
        for(UIControl *node in card.subviews)if([node isKindOfClass:UIButton.class]){
            if(CGRectIntersectsRect(node.frame,visual)||[card hitTest:node.center withEvent:nil]!=node)return 609;
        }
        [self placeFurniture:r dock:card];if(_furniture.image!=cached)return 610;
        UIImageView *tv=mpFurnishing();[_furniture addSubview:tv];mpTVFrame(tv,14);
        CGRect out=[tv convertRect:tv.bounds toView:card];
        CGFloat u=r.size.width/152.;
        if(fabs(CGRectGetMinX(out)-CGRectGetMinX(visual)-128.*u)>.001||
           fabs(CGRectGetMinY(out)-CGRectGetMaxY(visual)+30.*u)>.001)return 611;
        [tv removeFromSuperview];
    }
    // Two-line hint can be taller than the editor. When actually hidden its
    // height cannot take away the wall. Translation and growth need no tick.
    hint.hidden=YES;[self placeFurniture:r dock:card];if(_wallRows!=62)return 612;
    CGRect shift=card.frame;shift.origin.y-=302.;[card setFrame:shift];
    shift.origin.y-=78.;shift.size.height+=78.;[card setFrame:shift];
    CGRect visual=[_furniture convertRect:_furniture.bounds toView:host];
    if(fabs(CGRectGetMaxY(visual)-(CGRectGetMaxY(shift)-2.))>.001)return 613;
    shift.size.height=80.;card.frame=shift;_composerRect=shift;
    [self placeFurniture:[self roomRectFor:shift] dock:card];if(_wallRows!=44)return 614;
    shift.size.width=315.;card.frame=shift;_composerRect=shift;
    [self placeFurniture:[self roomRectFor:shift] dock:card];if(_furniture||_wallRows)return 615;
    [self hideRoom];return 0;
}
@end
static int backdropTest(void){
    unsigned combinations=0;
    for(int theme=0;theme<3;theme++)for(int lit=0;lit<2;lit++)for(int i=0;i<3;i++){
        int top=mpWallCuts[i],h=84-top;
        RoomCanvas wall={0},furniture={0};mpInlineWall(&wall,theme,lit,top);roomFurniture(&furniture,theme,lit);
        UIImage *im=mpInlineRoomImage(theme,lit,top);
        if(!im||im.size.width!=152||im.size.height!=h||im!=mpInlineRoomImage(theme,lit,top))return 621;
        NSData *tile=CFBridgingRelease(CGDataProviderCopyData(CGImageGetDataProvider(im.CGImage)));
        if(tile.length!=(NSUInteger)(152*h*4))return 622;
        const uint8_t *bytes=tile.bytes;int visible=0,colored=0;
        for(int y=0;y<84;y++)for(int x=0;x<152;x++){
            const uint8_t *w=wall.rgba[y][x],*f=furniture.rgba[y][x];unsigned a=w[3];
            if(y<top&&a)return 623;
            if(w[0]>a||w[1]>a||w[2]>a)return 624;
            if(y<top)continue;
            if(a&&!f[3])++visible;
            if(y<51&&a&&!f[3])++colored;
            if(memcmp(bytes+((y-top)*152+x)*4,f[3]?f:w,4))return 625;
        }
        if(visible<800||colored<200)return 626;
        ++combinations;
    }
    for(int grid=2;grid<=3;grid++){int rc=[[MPWallFixture new] wallsAtScale:grid];if(rc)return rc;}
    printf("Backdrop OK: %u cached 152px variants, unchanged furniture pixels, label exclusion, 4 toolbar hits, CRT anchor, 2x/3x co-motion and compact fallbacks\n",combinations);
    return 0;
}
