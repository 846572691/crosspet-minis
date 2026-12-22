// Offscreen real controls. No live composer, preferences or text services.
@interface MPToyFixture : MPPipHost { int _sent; BOOL _flat; }
@property(nonatomic) BOOL flat,gallery;
- (int)play:(CGFloat)grid hz:(int)hz pictures:(NSMutableDictionary *)pictures;
@end
@implementation MPToyFixture
- (void)save {}
- (void)pulse {}
- (void)record:(NSString *)event time:(double)now {}
- (void)pressed {++_sent;}
- (int)play:(CGFloat)grid hz:(int)hz pictures:(NSMutableDictionary *)pictures {
    UIView *host=[[UIView alloc]initWithFrame:CGRectMake(0,0,393,150)];host.backgroundColor=UIColor.blackColor;
    UIView *card=[[UIView alloc]initWithFrame:CGRectMake(12,43,369,290./3.)];[host addSubview:card];
    card.backgroundColor=[UIColor colorWithWhite:.13 alpha:1];card.layer.cornerRadius=20;card.clipsToBounds=YES;
    MPPanTestEditor *edit=[[MPPanTestEditor alloc]initWithFrame:CGRectMake(16,16,337,17)];
    edit.accessibilityIdentifier= @"composerTextView";edit.clipsToBounds=NO;edit.backgroundColor=UIColor.clearColor;
    [card addSubview:edit];_field=edit;
    UILabel *hint=[[UILabel alloc]initWithFrame:CGRectMake(0,0,337,19)];hint.tag=999;hint.text=@"Minis · 小橘的玩具屋";
    hint.textColor=[UIColor colorWithWhite:.62 alpha:1];[edit addSubview:hint];
    NSMutableArray<UIView *> *buttons=[NSMutableArray array];
    for(int i=0;i<4;i++){
        UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];b.frame=CGRectMake((int[]){12,58,271,320}[i],50,34,34);
        b.layer.cornerRadius=17;b.layer.borderWidth=.6;b.layer.borderColor=UIColor.grayColor.CGColor;
        b.backgroundColor=[UIColor colorWithWhite:i==3?.51:.16 alpha:1];b.tintColor=i==3?UIColor.blackColor:UIColor.lightGrayColor;
        if(i==1){[b setTitle:@"/" forState:UIControlStateNormal];b.titleLabel.font=[UIFont boldSystemFontOfSize:21];}
        else [b setImage:[UIImage systemImageNamed:@[@"plus",@"",@"mic",@"arrow.up"][i]] forState:UIControlStateNormal];
        [b addTarget:self action:@selector(pressed) forControlEvents:UIControlEventTouchUpInside];
        if(_flat){
            UIView *disk=[[UIView alloc]initWithFrame:b.frame];disk.backgroundColor=b.backgroundColor;disk.layer.cornerRadius=17;
            [card addSubview:disk];[buttons addObject:disk];
        }else{[card addSubview:b];[buttons addObject:b];}
    }
    _actor=[MPPipActor new];[host addSubview:_actor];_home=YES;_size=28;_roam=YES;_homeX=.63;_homeName=MPHomeNameDefault;
    _art=[NSMutableDictionary dictionary];_topRows=[NSMutableDictionary dictionary];mpInit(&_pet,99);_pet.pos=.63;mpSetInterval(&_pet,30.);
    [self loadRoom:@{@"style":@0,@"lights":@YES}];[self waitForEdge:1.];
    if(_flat){
        host.frame=CGRectMake(0,0,393,852);card.frame=CGRectMake(12,411.333333,369,290./3.);
        _homeX=_pet.pos=.7808927169152305;_lightsOn=NO;
    }
    CGRect b=card.frame;MPComposerSample s={b,b,b,card.bounds};double now=1.;edit.simulatedFocus=YES;
    if(self.gallery){
        host.frame=CGRectMake(0,0,393,852);
        UIScrollView *strip=[UIScrollView new];
        [hint removeFromSuperview];edit.textColor=UIColor.whiteColor;edit.font=[UIFont systemFontOfSize:14];
        edit.textContainerInset=UIEdgeInsetsZero;edit.textContainer.lineFragmentPadding=0;
        int active=0;
        for(int step=0;step<6;step++){@autoreleasepool{
            int count=(int[]){0,1,4,6,10,0}[step];
            CGFloat extra=count>8?168:count>4?150:count?78:0,wrap=step==4?174:step>=2&&step<4?36:0;
            // Long draft expands with the keyboard dismissed; it returns after clearing.
            b=CGRectMake(12,(step==4?713.:411.)+1./3.-extra-wrap,369,290./3.+extra+wrap);card.frame=b;
            edit.frame=CGRectMake(16,16+extra,337,17+wrap);edit.text=wrap?@"小橘的相片墙\n多行草稿和键盘一起保留。":@"小橘的玩具屋";
            for(UIView *v in buttons){CGRect r=v.frame;r.origin.y=50+extra+wrap;v.frame=r;}
            [strip removeFromSuperview];strip=[UIScrollView new];
            NSMutableArray *targets=[NSMutableArray array];
            if(count){
                strip.frame=CGRectMake(0,8,369,extra-8);strip.contentSize=CGSizeMake(369,6+72*((count+3)/4)-8);[card addSubview:strip];
                for(int i=0;i<count;i++){
                    int x=16+i%4*72,y=6+i/4*72;
                    UIButton *p=[UIButton buttonWithType:UIButtonTypeCustom];p.frame=CGRectMake(x,y,64,64);p.layer.cornerRadius=7;
                    p.backgroundColor=[UIColor colorWithHue:.065+i*.17-floor(.065+i*.17) saturation:.5 brightness:.75 alpha:1];
                    [p setTitle:@[@"🌅",@"🌵",@"🌙",@"⛵️"][i%4] forState:UIControlStateNormal];p.titleLabel.font=[UIFont systemFontOfSize:38];
                    UIButton *cross=[UIButton buttonWithType:UIButtonTypeCustom];cross.frame=CGRectMake(x+50,y-4,18,18);cross.layer.cornerRadius=9;cross.backgroundColor=UIColor.whiteColor;
                    [cross setTitle:@"×" forState:UIControlStateNormal];[cross setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
                    [strip addSubview:p];[strip addSubview:cross];if(i<8)[targets addObjectsFromArray:@[p,cross]];
                }
            }
            NSString *draft=edit.text;
            if(step){
                s.model=b;[self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=1./hz)];
                if(!_panorama.image||!_furniture.superview||CGRectGetMaxY(_actor.frame)<CGRectGetMaxY(s.edge)-45)return 881;
            }
            s=(MPComposerSample){b,b,b,card.bounds};
            for(int j=0;j<2*hz;j++){
                [self followSample:s source:card viewport:host.bounds grid:grid safe:59 now:(now+=1./hz)];
#ifdef MP_CAPTURE
                if(step==3&&j%6==0)capture(_panorama,host,card,4,j/6);
#endif
                if(count&&_toyActive)active|=1<<step;
            }
            if(!_panorama.image||_panorama.superview!=card||_furniture.superview!=card||!mpPanActorHit(_actor,host)||![_field isDescendantOfView:card]||![edit.text isEqualToString:draft]||CGRectGetMaxY(_actor.frame)<CGRectGetMaxY(b)-45){printf("step%d image%d furniture%d hit%d feet%.1f card%.1f last%.2f now%.2f\n",step,!!_panorama.image,!!_furniture.superview,mpPanActorHit(_actor,host),CGRectGetMaxY(_actor.frame),_composerRect.size.height,_lastGood,now);return 882;}
            [host layoutIfNeeded];[card.layer displayIfNeeded];
            UIImage *on=mpPanTestSnapshot(card,grid);_panorama.hidden=YES;
            UIImage *off=mpPanTestSnapshot(card,grid);_panorama.hidden=NO;
            for(UIView *v in targets){
                CGRect r=[v convertRect:v.bounds toView:card];
                if([card hitTest:CGPointMake(CGRectGetMidX(r),CGRectGetMidY(r)) withEvent:nil]!=v)return 883;
                if(!mpPanCompare(on,off,r,grid,YES,0)){printf("pixel step %d x%.1f y%.1f\n",step,r.origin.x,r.origin.y);return 884;}
            }
            for(UIView *v in buttons)if(!mpPanCompare(on,off,v.frame,grid,YES,17.)||[card hitTest:v.center withEvent:nil]!=v)return 885;
            if(pictures)pictures[@(step)]=mpPanTestSnapshot(host,grid);
        }}
        printf("Gallery %gx 0/1/4/6/10/0 active=%x\n",grid,active);
        return active==0x1e&&!_sent?0:886;
    }
    for(int pass=0;pass<3;pass++){
        if(pass==1){
            [hint removeFromSuperview];edit.font=[UIFont systemFontOfSize:16];edit.textColor=UIColor.whiteColor;
            edit.textContainerInset=UIEdgeInsetsZero;edit.textContainer.lineFragmentPadding=0;
            edit.text=@"小橘在客厅玩风车。\n等我写完这行，就陪它一起玩。";edit.selectedRange=NSMakeRange(1,2);
            host.frame=CGRectMake(0,0,393,852);
            b.size.height+=36.;b.origin.y=411.;card.frame=b;
            edit.frame=CGRectMake(16,16,337,53);
            for(UIView *v in buttons)v.frame=CGRectOffset(v.frame,0,36.);
            // The card has wrapped, while the last presented height is still short.
            [self followSample:s source:card viewport:host.bounds grid:grid safe:0 now:(now+=1./hz)];
            if(_panorama.superview!=card||!_panorama.image||!CGRectEqualToRect(_panorama.frame,card.bounds)||
               _furniture.superview!=card||CGRectIntersectsRect(_furniture.frame,edit.frame))return 870;
            s=(MPComposerSample){b,b,b,card.bounds};
        }
        if(pass==2){edit.text=@"";[edit setMarkedText:@"pin" selectedRange:NSMakeRange(3,0)];edit.simulatedMarkedOnly=YES;}
        int seen=0,walked=0,life=0; UIImage *paper=nil;
        for(int j=0;j<hz*105;j++){@autoreleasepool{
            if(pass&&j%(hz/2)==0)[self typing:[NSNotification notificationWithName:UITextViewTextDidChangeNotification object:edit]];
            [self followSample:s source:card viewport:host.bounds grid:grid safe:0 now:(now+=1./hz)];
#ifdef MP_CAPTURE
            if(j%6==0&&j<(pass?24:360))capture(_panorama,host,card,pass?pass+1:(_toyActive?1:0),j/6);
#endif
            if(_flat&&!pass&&!seen&&j>=hz/2&&!_toyActive){printf("No flat prop by 500ms, sofa=%d turn=%u\n",_sofaActive,_toyTurn);return 864;}
            if(j>hz/2){
                if(_panorama.superview!=card||!_panorama.image||_furniture.superview!=card||!_furniture.image)return 866;
                if(paper&&_panorama.image!=paper)return 867;
                paper=_panorama.image;
            }
            if(_sofaActive)life++;
            if(_sent)return 850;
            if(pass==1&&(![edit.text isEqualToString:@"小橘在客厅玩风车。\n等我写完这行，就陪它一起玩。"]||!NSEqualRanges(edit.selectedRange,NSMakeRange(1,2))))return 851;
            if(pass==2&&(!edit.markedTextRange||![[edit textInRange:edit.markedTextRange] isEqualToString:@"pin"]))return 852;
            if(!_toyActive)continue;
            if(_toyArt.superview!=card||!_toyArt.image||_toyArt.userInteractionEnabled||_toyLamp.userInteractionEnabled||_toyLamp.hidden||!mpPanActorHit(_actor,host))return 853;
            if(CGRectIntersectsRect(_toyArt.frame,edit.frame)||_toyLamp.superview!=card)return 854;
            for(UIView *v in buttons){
                if(CGRectIntersectsRect(_toyArt.frame,v.frame)||CGRectIntersectsRect(_toyLamp.frame,v.frame)||CGRectIntersectsRect(_actor.frame,[v convertRect:v.bounds toView:host]))return 855;
                if([host hitTest:[v convertPoint:CGPointMake(17,17) toView:host] withEvent:nil]!=v)return 856;
            }
            if(fabs(_toyLamp.center.x-buttons[_toyKind].center.x)>(_flat?2.:.1))return 857;
            if(_toyPose==MPWalk){walked++;continue;}
            if(now-_toyAt-_toyWalk<.76)continue;
            if(!(seen&(1<<_toyKind))){
                [host layoutIfNeeded];[card.layer displayIfNeeded];
                UIImage *on=mpPanTestSnapshot(card,grid);_toyLamp.hidden=YES;_toyArt.hidden=YES;
                UIImage *off=mpPanTestSnapshot(card,grid);_toyLamp.hidden=NO;_toyArt.hidden=NO;
                if(!mpPanCompare(on,off,_toyArt.frame,grid,NO,0)||!mpPanCompare(on,off,edit.frame,grid,YES,0))return 858;
                for(UIView *v in buttons)if(!mpPanCompare(on,off,v.frame,grid,YES,0))return 859;
                UIImage *shown=mpPanTestSnapshot(host,grid);
                _actor.pictureLayer.hidden=YES;UIImage *bare=mpPanTestSnapshot(host,grid);_actor.pictureLayer.hidden=NO;
                if(!mpPanCompare(shown,bare,_actor.frame,grid,NO,0))return 865;
                if(pictures&&_toyKind==pass)pictures[@(pass)]=shown;
                seen|=1<<_toyKind;
            }
            if(seen==15)break;
        }}
        if(seen!=15||!walked||(!pass&&!life))return 860+pass;
        [self respondAt:now];if(_toyActive||_toyArt.superview||_toyLamp.superview)return 863;
        now+=1.;
    }
    // Outside, fixed and auto-life off: the house remains the card background.
    _home=NO;_roam=NO;_lifeEnabled=NO;[self finishDecor];
    for(int j=0;j<hz;j++)[self followSample:s source:card viewport:host.bounds grid:grid safe:0 now:(now+=1./hz)];
    if(!_panorama.image||_panorama.superview!=card||_furniture.superview!=card||_toyActive||_home||_roam)return 868;
#ifdef MP_CAPTURE
    for(int k=0;k<4;k++){[self followSample:s source:card viewport:host.bounds grid:grid safe:0 now:(now+=.1)];capture(_panorama,host,card,5,k);}
#endif
    if(pictures)pictures[@3]=mpPanTestSnapshot(host,grid);
    _furnished=NO;[self followSample:s source:card viewport:host.bounds grid:grid safe:0 now:(now+=1./hz)];
    if(_panorama.superview||_furniture.superview)return 869;
    [self stop:nil];return 0;
}
@end
