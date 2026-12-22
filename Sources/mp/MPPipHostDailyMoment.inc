// Local daily-moment integration. The picker is date-only and the bubble is
// the existing non-interactive host bubble, so this adds no animation clock.
- (void)showDailyMoment:(UIButton *)button {
    if(!_actor.window||_actor.hidden)return;
    NSCalendar *calendar=[[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    calendar.timeZone=NSTimeZone.defaultTimeZone;
    NSDateComponents *parts=[calendar components:(NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay)
                                         fromDate:[NSDate date]];
    const MPDailyMoment *moment=mpDailyMomentPickAt(&_dailyMoment,parts.year,parts.month,parts.day,
                                                    parts.hour,parts.minute,parts.second);
    if(!moment)return;
    NSString *title=[NSString stringWithUTF8String:moment->title];
    NSString *detail=[NSString stringWithUTF8String:moment->detail];
    if(!title.length||!detail.length)return;
    [self closePanel];
    [self say:[NSString stringWithFormat:@"%@\n%@",title,detail]
          voice:MPStoryVoice now:CACurrentMediaTime()];
}
