static dispatch_queue_t mpGardenBuildQueue;

static BOOL mpGardenSnapshotEqual(MPGardenSnapshot a,MPGardenSnapshot b){
    return a.sky==b.sky&&a.now==b.now&&mpGardenBloomEqual(a.bloom,b.bloom);
}

- (void)invalidateGardenPicture {
    ++_gardenBuildSerial;
    _gardenReady=NO;_gardenReadyImage=nil;
    _gardenBuildSnapshot=(MPGardenSnapshot){0};
    _gardenReadySnapshot=(MPGardenSnapshot){0};
    _gardenRetryAt=0.;
}

- (void)clearGarden {
    [self invalidateGardenPicture];
    [_garden removeFromSuperview];_garden=nil;_bloom=(MPBloomState){0};
}

- (void)requestGardenPicture:(MPGardenSnapshot)snapshot {
    if(_gardenBuildInFlight||snapshot.now<_gardenRetryAt)return;
    if(!mpGardenBuildQueue)mpGardenBuildQueue=dispatch_queue_create("local.minispip.garden-build",DISPATCH_QUEUE_SERIAL);
    _gardenBuildSnapshot=snapshot;
    uint32_t serial=++_gardenBuildSerial;
    _gardenBuildInFlight=YES;
    __weak MPPipHost *weakSelf=self;
    dispatch_async(mpGardenBuildQueue,^{@autoreleasepool{
        // The worker owns only pixel storage and the Core Graphics image.
        CGImageRef image=mpMeadow(snapshot.bloom,snapshot.now,snapshot.sky);
        dispatch_async(dispatch_get_main_queue(),^{
            MPPipHost *me=weakSelf;
            if(!me){if(image)CGImageRelease(image);return;}
            // The physical slot is released only when this completion arrives.
            me->_gardenBuildInFlight=NO;
            BOOL surface=me->_panorama&&me->_panorama.superview&&me->_panorama.image&&
                me->_furniture&&me->_furniture.superview==me->_panorama.superview;
            BOOL current=serial==me->_gardenBuildSerial&&me->_furnished&&surface&&
                me->_garden&&me->_garden.superview==me->_furniture&&
                me->_panoramaSky==snapshot.sky&&
                mpGardenBloomEqual(me->_bloom,snapshot.bloom);
            if(!current){
                if(image)CGImageRelease(image);
                if(serial==me->_gardenBuildSerial){
                    me->_gardenReady=NO;me->_gardenReadyImage=nil;
                    me->_gardenReadySnapshot=(MPGardenSnapshot){0};
                }
                return;
            }
            if(!image){
                me->_gardenRetryAt=fmax(me->_gardenRetryAt,snapshot.now+.5);
                return;
            }
            UIImage *picture=[UIImage imageWithCGImage:image];
            CGImageRelease(image);
            if(!picture){
                me->_gardenRetryAt=fmax(me->_gardenRetryAt,snapshot.now+.5);
                return;
            }
            me->_gardenRetryAt=0.;
            me->_gardenReadySnapshot=snapshot;me->_gardenReadyImage=picture;me->_gardenReady=YES;
            // UIKit is touched only by this main-queue completion.
            me->_garden.image=me->_gardenReadyImage;
        });
    }});
}

- (void)gardenAt:(double)now {
    double age=now-_bloom.last;
    if(age>=14.||!_furnished){[self clearGarden];return;}
    // Use only the validated center band, below the actor & native controls.
    if(!_panorama.superview||!_panorama.image||_furniture.superview!=_panorama.superview){
        // Drop the last 152x30 bitmap too: the strip is not merely hidden.
        [self invalidateGardenPicture];
        [_garden removeFromSuperview];_garden.image=nil;return;
    }
    // The butterfly depends on now, so keep a bounded 30 fps asynchronous
    // rebuild cadence while preserving the last ready image during the build.
    if(!mpPaintDue(now,1./30.,&_bloom.next,_garden.superview!=_furniture))return;
    if(!_garden)_garden=mpFurnishing();
    CGFloat scale=_furniture.bounds.size.width/152.;
    // _garden also hangs off the card's furniture layer: write only changes.
    CGRect strip=CGRectMake(0,14.*scale,152.*scale,30.*scale);
    if(!CGRectEqualToRect(_garden.frame,strip))_garden.frame=strip;
    // The fade only moves in the last second of the 14 s life.
    CGFloat fade=MIN(1.,14.-age);
    if(fabs(_garden.alpha-fade)>.004)_garden.alpha=fade;
    if(_garden.superview!=_furniture)[_furniture addSubview:_garden];
    if(_gardenBuildInFlight)return;
    MPGardenSnapshot snapshot={.bloom=_bloom,.now=now,.sky=_panoramaSky};
    if(_gardenReady&&mpGardenSnapshotEqual(_gardenReadySnapshot,snapshot))return;
    [self requestGardenPicture:snapshot];
}
