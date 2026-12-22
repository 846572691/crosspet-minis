#pragma once
#include <math.h>
// One refresh callback can issue at most one paint. At full speed never
// reject a refresh for arriving a fraction of a millisecond early. At lower
// rates keep the deadline on its original phase; don't replay a backlog.
static inline BOOL mpPaintDue(double now,double step,double *next,BOOL force){
    if(step<=1./120.){*next=0.;return YES;}
    if(force||*next<=0.||now-*next>=step||*next-now>step+.001){
        *next=now+step;return YES;
    }
    if(now+.0005<*next)return NO;
    *next+=step;return YES;
}
// Main queue only. One record spans precisely the interval between callbacks.
// A callback that wins the race against a queued ping lacks that evidence;
// missing or sparse replies must never be counted as a responsive main queue.
typedef struct {double peak,last,widest;unsigned count;} MPHeartbeat;
static inline void mpBeat(MPHeartbeat *b,double from,double sent,double done){
    if(from<=0.||done<=from||sent>done)return;
    b->peak=fmax(b->peak,done-fmax(from,sent));
    b->widest=fmax(b->widest,done-(b->count?b->last:from));
    b->last=done;++b->count;
}
typedef enum { MPGapUnknown,MPGapMain,MPGapLink } MPGapKind;
// The ping source runs every 50 ms and holds a serial semaphore gate, so at
// most one ping is ever in flight. While the main thread is busy for a long
// stretch the gate is never released: the stall window sees 0 or 1 replies,
// and the single late reply is drained together with the newest vsync, which
// makes `delay` (now - link.timestamp) ~0. That pair - almost no replies over
// a stall spanning >= 4 ping beats, and a near-zero delay - is the signature
// of main-thread congestion, not of a display that stopped delivering frames:
// a responsive queue replies every 50 ms, and a delayed-frame host shows
// delay ~= stall (both were measured on 2.0.6: replies=0/1 with delay=0 for
// the 446-2221 ms stalls that were mislabelled unknown/sys).
static const double mpGapMainStall=.200;
static inline MPGapKind mpGapKind(MPHeartbeat b,double dt,double now,double delay,double vsync){
    if(dt<=0.)return MPGapUnknown;
    if(b.count<=1){
        // Missing replies only prove a busy main queue when the stall is much
        // longer than the 50 ms heartbeat and the callback was not deferred.
        if(dt>=mpGapMainStall&&delay<=.020)return MPGapMain;
        if(!b.count)return MPGapUnknown;
    }
    if(b.peak>=.4*dt)return MPGapMain;
    // A responsive queue with a matching display timestamp jump is only
    // suggestive of irregular link delivery, not proof of an OS/GPU cause.
    // The ping queue samples every 50 ms, so two consecutive replies are
    // normally ~50 ms apart; tolerate 160 ms before blaming the link.
    if(b.count>=2&&b.peak<=.020&&b.widest<=.160&&now-b.last<=.160&&
       delay>=-.002&&delay<=.020&&vsync>=.8*dt&&vsync<=1.2*dt)return MPGapLink;
    return MPGapUnknown;
}
static inline NSInteger mpNextCap(NSInteger cur,unsigned *clean,unsigned sys){
    if(sys||cur!=60)*clean=0;
    else if(++*clean>=5){*clean=0;return 0;}
    return sys>=3?60:cur;
}
