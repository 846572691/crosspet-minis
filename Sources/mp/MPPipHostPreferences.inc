// MPPipHost preference fragment (Objective-C, included once inside
// @implementation MPPipHost in Pip.m, after MPPipHostLifecycle.inc).
// Contract: NSUserDefaults reads/writes only; no UIKit object or display-link
// work here. loadWorldEffectPreferences reads the six world-effect toggles
// through MPWorldEffects (a missing key yields MPEffectDefault). save writes
// the non-effect preferences; the six effect keys are written when toggled
// (Pip.m toggleWorldEffect:/reset:) and defaulted by the loader.
- (void)loadWorldEffectPreferences {
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    BOOL on[MPWorldEffectCount];
    for(int i=0;i<MPWorldEffectCount;i++){
        NSString *key=MPWorldEffects[i].key;
        on[i]=[d objectForKey:key]?[d boolForKey:key]:MPEffectDefault;
    }
    _fxRainEnabled=on[MPWorldEffectRain];
    _fxCelebrationEnabled=on[MPWorldEffectFirework];
    _fxMeteorEnabled=on[MPWorldEffectMeteor];
    _fxFireflyEnabled=on[MPWorldEffectFirefly];
    _fxHeartEnabled=on[MPWorldEffectHeart];
    _autoSkyEnabled=on[MPWorldEffectSky];
}

- (void)save {
    NSUserDefaults *d=NSUserDefaults.standardUserDefaults;
    [d setDouble:_size forKey:MPSizeKey];[d setBool:_roam forKey:MPRoamKey];
    [d setDouble:_pet.pos forKey:MPPlaceKey];
    [d setDouble:_pet.interval forKey:MPSecondsKey];[d setBool:_autoVisit forKey:MPVisitsKey];
    [d setInteger:_rainPercent forKey:MPRainKey];
    [d setBool:_home forKey:MPHomeKey];[d setDouble:_homeX forKey:MPHomeXKey];
    [d setObject:[self roomValues] forKey:MPRoomKey];
    if(_homeName)[d setObject:_homeName forKey:MPHomeNameKey];
    [d setInteger:_mischiefPercent forKey:MPMischiefKey];
}

- (NSString *)cleanHomeName:(NSString *)raw {
    if(!raw.length)return MPHomeNameDefault;
    NSString *s=[[raw componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet] componentsJoinedByString:@" "];
    s=[s stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if(!s.length)return MPHomeNameDefault;
    NSUInteger n=0,i=0;
    while(i<s.length&&n<MPHomeNameMax){
        NSRange g=[s rangeOfComposedCharacterSequenceAtIndex:i];
        if(g.length<1)break;
        i=g.location+g.length;n++;
    }
    if(i<s.length)s=[s substringToIndex:i];
    s=[s stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return s.length?s:MPHomeNameDefault;
}

- (void)setHomeName:(NSString *)raw {
    _homeName=[self cleanHomeName:raw];
    if(_decor)_decor.name=_homeName;
    [self save];[self refresh];
}
