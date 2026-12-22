// Deterministic, clock-driven household vignettes. One unit = one pixel of
// the 152-wide room. Shared by the inline composer, viewer and test exporter.
#pragma once
#include "Foray.h"
typedef enum { LifeWatch, LifeTea, LifeLibrary, LifeDust, LifeGarden, LifeNap,
               LifeConcert, LifePicnic, LifeCount } MPHomeJob;
enum { RoomWatch=MPCount, RoomRead, RoomNap, RoomFetch, RoomWipe, RoomWater, RoomCarry, RoomEnd };
typedef struct { double x,lift,fit; int act,tick,face; bool done; } MPHomeFrame;
static inline int houseNext(unsigned *turn,bool light){
    // Consecutive chapters visit different objects. Swap the order every
    // other round. No dependency on the normal pose RNG, no timer backlog.
    static const int order[2][LifeCount]={
        {LifeWatch,LifeTea,LifeLibrary,LifeDust,LifeGarden,LifeNap,LifeConcert,LifePicnic},
        {LifeGarden,LifeLibrary,LifeTea,LifeConcert,LifeDust,LifeWatch,LifePicnic,LifeNap}};
    for(int i=0;i<LifeCount;i++){
        unsigned k=(*turn)++;int job=order[(k/LifeCount)%2][k%LifeCount];
        if(light||job!=LifeWatch)return job;
    }
    return LifeNap;
}
static inline double houseTarget(int job){
    const double x[]={66,92,28,114,31,66,79,96};
    return x[(job>=0&&job<LifeCount)?job:0];
}
static inline double houseDuration(int job){
    const double seconds[]={8.55,4.5,9.45,4.30,4.42,8.55,6.3,6.3};
    return seconds[(job>=0&&job<LifeCount)?job:0];
}
static inline double houseApproach(int job,double from){
    return mpClamp(fabs(houseTarget(job)-from)/47.,.12,2.65);
}
static inline MPHomeFrame houseFrame(int job,double from,double age){
    if(job<0||job>=LifeCount)job=LifeWatch;
    double x=houseTarget(job),walk=houseApproach(job,from),t=fmax(0.,age)-walk;
    MPHomeFrame f={.x=x,.face=1,.act=MPIdle,.fit=mpEase(age/.26)};
    if(t<0.){
        f.face=from>x?-1:1;f.x=from+(x-from)*mpEase(age/walk);
        f.act=MPWalk;f.tick=(int)(fabs(f.x-from)*12./35.)%8;
        return f;
    }
    double end=houseDuration(job);
    f.fit*=mpEase((end-t)/.24);
    if(t>=end){f.done=true;if(job==LifeLibrary)f.x=66.;return f;}
    if(job==LifeLibrary){
        // Reach into the left shelf, hold the book, walk back and open it.
        if(t<4.){f.act=RoomFetch;f.tick=(int)(t*12.);f.face=-1;return f;}
        if(t<4.96){f.x=28.+38.*mpEase((t-4.)/.96);f.act=RoomCarry;
            f.tick=(int)((f.x-28.)*12./35.)%8;return f;}
        f.x=66.;t-=4.96;end-=4.96;
    }
    if(job==LifeWatch||job==LifeLibrary||job==LifeNap){
        double u=mpClamp(t/.26,0.,1.);
        f.lift=7.*mpEase(u)*mpEase((end-t)/.27)+3.*mpArch(u);
        if(t>=.14&&end-t>.13){
            f.act=job==LifeNap?RoomNap:job==LifeLibrary?RoomRead:RoomWatch;
            f.tick=(int)(fmax(0.,t-.20)*12.)%48;
        }
        return f;
    }
    if(job==LifeGarden)f.face=-1;
    if(t<.12||end-t<.12)return f;
    switch(job){
        case LifeDust:f.act=RoomWipe;break;
        case LifeTea:f.act=MPTea;break;
        case LifeGarden:f.act=RoomWater;break;
        case LifeConcert:f.act=MPGuitar;break;
        case LifePicnic:f.act=MPPicnic;break;
        default:break;
    }
    // Finish each sequence once or twice; never cut a cup or food mid-air.
    int frames=f.act>=MPCount?48:MPPeriod(f.act);
    f.tick=(int)((t-.12)/(end-.24)*frames*(end>=6.?2:1))%frames;
    return f;
}
