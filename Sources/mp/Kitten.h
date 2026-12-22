#pragma once
#include <math.h>

// Canvas coordinates, seconds. x is the kitten's stance centre, ballY the
// centre of the wool (not height above ground). A zeroed state is a new visit.
typedef struct {
    double x,ballX,ballY,ballVX,ballVY,spin;
    double clock,stride,run,hop,swat,rest,heart,shy;
    int face,side,turn,thread;
    double trickT;
    int trick,tricks;
} MPKittenState;

static inline int mpKittenBondLevel(int bond){
    return bond>=500?5:bond>=250?4:bond>=100?3:bond>=30?2:1;
}
static inline const char *mpKittenBondTitle(int level){
    static const char *names[]={"初识","熟络","亲近","黏人","形影不离"};
    return names[level<1?0:level>5?4:level-1];
}
// Keep the kitten at 60Hz even on ProMotion: its image is a full bitmap
// rebuild, not a transform-only animation. The host display link may remain
// 120Hz for geometry, but this layer must not allocate at 120Hz. A 60Hz panel
// is painted at 30Hz, and the physics substeps (h<=1/120) keep it smooth.
// `active` is kept only for signature compatibility and never changes the
// cadence: the host passes kicks>0||lively, but the cap is unconditional.
static inline double mpKittenStep(int hz,int active){
    (void)active;
    return hz>=100?1./60.:1./30.;
}

static inline double mpKittenBound(double v,double lo,double hi){
    return v<lo?lo:v>hi?hi:v;
}

static inline void mpKittenTick(MPKittenState *s,double dt,double actorX,int kicks){
    const int home=actorX>=0. && actorX<=152.;
    int side=actorX<=75.5?1:-1;
    if(!s->face){
        s->face=home?-side:1;
        s->x=home?mpKittenBound(actorX+side*63.,18.,133.):35.;
        s->ballX=s->x+28.*s->face;s->ballY=74.;
        s->thread=s->face;s->rest=.13;
    }
    // Keep the current court while it fits. A little hysteresis prevents
    // flipping at the middle of the room; if crowded, hop behind the host.
    if(!home)s->side=0;
    else if(!s->side || (s->side>0?actorX>95.:actorX<56.)){
        s->side=s->x<actorX?-1:1;
        if(s->side>0?actorX>95.:actorX<56.)s->side=side;
    }
    double left=s->side>0?actorX+21.:6.,right=s->side<0?actorX-21.:145.;
    double near=s->side>0?actorX+32.:16.,far=s->side<0?actorX-32.:135.;
    if(kicks>0){
        int dir=home?s->side:(s->ballX<75.5?1:-1);
        if(home)s->ballX=actorX+dir*21.;
        s->ballY=70.;s->ballVX=dir*(80.+5.*(kicks>4?4:kicks));
        s->ballVY=-99.;s->thread=-dir;
        s->face=s->ballX<s->x?-1:1;
        s->rest=.22;s->swat=s->heart=0.;s->shy=1.2;
        s->trick=0;s->trickT=0.;
    }
    // Substep even on a dropped display frame. Kicks are consumed just once,
    // including on the first frame when no simulation time has passed yet.
    if(!(dt>0.))return;
    if(dt>.15)dt=.15;
    int steps=(int)ceil(dt*120.);
    double h=dt/steps;
    for(int i=0;i<steps;i++){
        s->clock+=h;if(s->clock>=120.)s->clock-=120.;
        s->hop=fmax(0.,s->hop-h);s->swat=fmax(0.,s->swat-h);
        s->rest=fmax(0.,s->rest-h);s->shy=fmax(0.,s->shy-h);
        s->heart=home?fmax(0.,s->heart-h):0.;
        // Six volleys make a round. Once the sixth has been batted away the
        // kitten takes a breather for one of its own tricks: 1 tail chase,
        // 2 stretch, 3 doze. Any new throw or a visit from the orange
        // companion ends the trick at once.
        if(s->trick){
            s->trickT+=h;
            if(s->trickT>=(s->trick==3?4.8:s->trick==1?2.4:2.2)){
                s->trick=0;s->trickT=0.;s->rest=.30;
            }
        }
        double old=s->ballX;
        // The play court can swap sides when the orange pet walks through
        // the middle. Roll into it instead of teleporting to its new edge.
        if(old<left || old>right){
            int into=old<left?1:-1;
            s->ballVX=into*112.;
            if(s->ballY==74.&&s->ballVY==0.)s->ballVY=-56.;
        }
        s->ballX+=s->ballVX*h;
        if((old>=left&&s->ballX<left)||(old<=right&&s->ballX>right)){
            int dir=s->ballX<left?1:-1;
            s->ballX=dir>0?left:right;
            s->ballVX=dir*fabs(s->ballVX)*.76;
            // A nudge back from the orange companion, not a sticky wall.
            if(dir==s->side && s->ballY>69. && s->ballVY>=0.){
                s->ballVX=dir*fmax(43.,fabs(s->ballVX));s->ballVY=-48.;
            }
        }
        s->spin+=(s->ballX-old)/6.;
        if(fabs(s->spin)>6.283185307)s->spin=fmod(s->spin,6.283185307);
        if(fabs(s->ballVX)>1.)s->thread=s->ballVX>0.?-1:1;
        if(s->ballY<74. || s->ballVY<0.){
            s->ballY+=(s->ballVY+123.*h)*h;s->ballVY+=246.*h;
            if(s->ballY>=74.){
                s->ballY=74.;s->ballVY=s->ballVY>19.?-.50*s->ballVY:0.;
                s->ballVX*=.85;
            }
        }else s->ballVX-=mpKittenBound(s->ballVX,-48.*h,48.*h);

        double dx=s->ballX-s->x,d=fabs(dx);
        int look=dx<0.?-1:1,crowded=s->x<near || s->x>far;
        int visit=home && s->turn==2 && s->rest>0. && !s->swat;
        if(!s->swat && !s->trick){
            if(visit || s->heart>.32)s->face=-s->side;
            else if(d>3.)s->face=look;
        }
        // Cushion an early return with the paws while still recovering.
        if(s->rest && !s->swat && d<14. && dx*s->ballVX<0. && s->ballY>=67. && s->ballVY>=0.){
            s->ballVX*=-.52;s->ballVY=-29.;
        }
        double goal=s->x;
        if(s->trick)goal=s->x;
        else if(visit)goal=actorX+s->side*32.;
        else if(!s->rest)goal=s->ballX-17.*look;
        else if(!s->swat && !s->heart && s->turn && (d>28. || d<15.))
            goal=s->ballX-(d>28.?28.:15.)*look;
        goal=mpKittenBound(goal,near,far);
        if(!s->hop && !s->trick && ((crowded && fabs(goal-s->x)>23.) ||
            (!s->rest && d>19. && d<35. && s->ballY>60.)))s->hop=.46;
        double speed=crowded?138.:s->hop?62.:visit?42.:s->rest?32.:50.;
        double move=mpKittenBound(goal-s->x,-speed*h,speed*h);
        s->x+=move;s->run=move/h;s->stride+=fabs(move);
        if(s->stride>=16.)s->stride-=16.;
        if(!s->rest && !s->trick && !crowded && d<=18. && s->ballY>=66. && s->ballVY>=0.){
            // At a dead end, hook it back overhead rather than repeatedly
            // hitting it into the same corner. Vary pace between volleys.
            int lob=(look>0?right-s->ballX:s->ballX-left)<10.;
            s->face=look;
            int lastTurn=s->turn;s->turn=(s->turn+1)%6;
            s->ballVX=look*(lob?-59.:68.+7.*(s->turn%3));
            s->ballVY=lob?-97.:-54.-9.*(s->turn%4);
            s->swat=.24;s->rest=s->turn==2?1.7:.60+.19*(s->turn%3);
            if(lastTurn==5){
                s->trick=1+(s->tricks%3);++s->tricks;s->trickT=0.;
                if(home)s->face=actorX<=s->x?-1:1;
                s->swat=0.;s->rest=0.;
            }
        }
        if(home && !s->shy && !s->swat && !s->hop && fabs(s->x-actorX)<35.){
            s->heart=1.;s->shy=4.8;s->rest=fmax(s->rest,.72);
            if(s->trick){s->trick=0;s->trickT=0.;}
        }
    }
}

#ifdef __OBJC__
// The master cels face right. Mirror the ink, not the canvas, so a turn
// leaves both the contact shadow and the loose end of the yarn in place.
static inline void mpKittenInk(RoomCanvas *c,int x,int y,int dir,const char *cel){
    static const int ink[128]={
        ['l']=0xaccef6,['s']=0x626f9f,['m']=0x383e65,['b']=0x20243e,['o']=0x111326,
        ['p']=0xffa7ac,['r']=0xb35e82,['c']=0xffefce,['w']=0xfffdf2,['t']=0xd9b9ae,
        ['a']=0xffbf42,['g']=0xffea88,['h']=0xff477a,['d']=0xaf275e,['z']=0x9fe0ff
    };
    int u=x;
    for(;*cel;cel++){
        if(*cel=='\n'){u=x;y++;continue;}
        // The cel alphabet is ASCII; clamp the index so a stray byte can
        // never read past the 128-entry table.
        unsigned char k=(unsigned char)*cel;
        if(k!='.'&&k<128)roomRect(c,u,y,1,1,ink[k]);
        u+=dir;
    }
}

static inline void mpKittenWool(RoomCanvas *c,const MPKittenState *s){
    int x=(int)round(s->ballX),y=(int)round(s->ballY),dir=s->thread;
    int shade=3+(y-50)/7;
    roomRect(c,x-shade,81,2*shade+1,1,0x693557);
    // The trailing curl droops under the flying ball and pools at the floor.
    for(int i=0;i<16;i++){
        int v=y+3+i/2+(int)round(1.5*sin(.65*i+s->spin));
        if(v>80)v=80-(i>10 && i<15);
        roomRect(c,x+dir*i,v,1,3,0x8d2956);
        roomRect(c,x+dir*i,v,1,2,0xff6993);
    }
    // Three interleaved skeins. Rotate their weave by distance travelled;
    // keep the rim, cast shadow and specular stitch in room coordinates.
    static const int wool[]={0xa3215b,0xff638d,0xffb4b9,0xde316a,0xff82a1,
                             0xae3b50,0xffab39,0xffea89,0x405289,0x43ced4,0xa0fff1};
    double co=cos(s->spin),si=sin(s->spin);
    for(int j=-6;j<=6;j++)for(int i=-6;i<=6;i++){
        int r=i*i+j*j;
        if(r>40)continue;
        int col=0x562047;
        if(r<=30){
            int u=(int)round(i*co+j*si),v=(int)round(j*co-i*si);
            int k=u+v+(u-v)*(u-v)/22;
            int strand=(18+u-v+(u+v)*(u+v)/16)%3;
            col=wool[k<-2?5+strand:k>2?8+strand:k+2];
        }
        roomRect(c,x+i,y+j,1,1,col);
    }
    roomRect(c,x-3,y-4,2,1,0xfffce4);roomRect(c,x-4,y-3,1,1,0xfffce4);
}

// Only the visible slice matters. No digest or quantization: an exact hit
// can reuse the previous image without allocating or invalidating the layer.
typedef struct { uint8_t rgba[44][152][4]; } MPKittenPixels;
static inline UIImage *mpKittenFrame(const MPKittenState *s,MPKittenPixels *last,UIImage *previous){
    RoomCanvas canvas={0},*c=&canvas;
    int x=(int)round(s->x),dir=s->face;
    int trick=s->trick;double tt=s->trickT;
    int chase=trick==1,stretch=trick==2,doze=trick==3;
    if(chase)dir=((int)(tt*4.5)&1)?-dir:dir;
    int walk=fabs(s->run)>1.,beat=(int)(s->stride/4.);
    int leap=(int)round(8.*sin(s->hop*3.141592654/.46));
    int paw=s->swat>0. || stretch,fly=leap>1;
    int floorY=80-leap,step=walk?(int[]){-2,0,2,0}[beat&3]:0;
    int bob=walk?(beat&1):(chase?((int)(tt*9.)&1):(sin(s->clock*3.)>.6));
    int headY=floorY-22-bob+(paw?1:0)+(stretch?3:0)+(doze?5:0);
    int headX=x+dir*((fly || paw)?3:1);
    int smile=s->heart>.28 && s->heart<.9;
    roomRect(c,x-9+leap/2,81,19-leap,1,0x482943);
    // A hooked tail, swinging from its base. Draw the blue edge first.
    int wag=(int)round(2.*sin(s->clock*4.+s->stride*.392699));
    if(chase)wag=(int)round(4.*sin(tt*20.));
    for(int rim=1;rim>=0;rim--)for(int i=0;i<14;i++){
        int u=(int[]){6,7,8,9,10,11,12,12,12,12,12,11,10,9}[i]+i*wag/13;
        int v=stretch?i<6?9+i/2:i<12?i+6:17:doze?3+i/5:(i<6?5+i/2:i<12?i+2:13);
        int color=rim?0x9fbdeb:i>=12?0x636d99:0x232840;
        roomRect(c,x-dir*u-1-rim,floorY-v-1-rim,3+2*rim,3+2*rim,color);
    }
    if(chase){
        int j=(int)(tt*14.)&1;
        roomRect(c,x-17,floorY-9-j,4,1,0x9fd6ff);roomRect(c,x+13,floorY-9-j,4,1,0x9fd6ff);
        roomRect(c,x-15,floorY-15+j,3,1,0x6f9fd6);roomRect(c,x+12,floorY-15+j,3,1,0x6f9fd6);
    }
    mpKittenInk(c,x-9*dir,floorY-10,dir,
        "...lssssbbbbbo..\n..lsmmmmbbbbbbo.\n.lsmmmbbbbbbbboo\n"
        "lmmmbbbbbbbbbbbo\nlmbbbbbbbbbbbbbo\nlmbbbbbbbbbbbbbo\n"
        "lobbbbbbbbbbbbbo\n.obbbbooooobbbo.\n..obbo.....ooo..");
    // Alternating socks and a separate reaching foreleg.
    int back=x-dir*(7+step+fly*2),front=x+dir*(3+step);
    mpKittenInk(c,back-dir,floorY-3-(walk && beat==1),dir,".bbo.\nlbcwo\nlwcco\n.ooo.");
    if(paw || fly){
        int reach=paw?6:4,low=paw && fly && s->ballY>floorY-1;
        roomRect(c,x+(dir>0?4:-4-reach),floorY-5+low,reach+1,4,0x13152a);
        roomRect(c,x+(dir>0?4:-4-reach),floorY-4+low,reach+1,2,0x343957);
        mpKittenInk(c,x+dir*(3+reach),floorY-6+2*low,dir,".lll.\nlwwwo\nlwcco\n.ooo.");
    }else mpKittenInk(c,front-dir,floorY-3-(walk && beat==3),dir,".bbo.\n.bwco\nowwco\n.ooo.");
    // Scalloped milk bib, folded over the shoulders and tapered at the chest.
    mpKittenInk(c,x-5*dir,floorY-9,dir,
        ".tttttttttt.\n.wwwwwwwccct\nwwwwcwwwwwc.\n.cccwwwwccct\n...tccwcc..\n.....tcc...\n......t....");
    // A high backhand passes behind the ears; a rolling ball crosses the toes.
    if(s->ballY<67.)mpKittenWool(c,s);
    mpKittenInk(c,headX-8*dir,headY,dir,
        "..ll..........ll..\n.lool........lool.\n.lopol......lopol.\n"
        ".loppolllllloppol.\n.lopromsmmmborpol.\n.lommmmbbbbbbbbol.\n"
        "lommbbbbbbbbbbbbol\nlombbbbbbbbbbbbbol\nlobbbbbbbbbbbbbbol\n"
        "lobbbbbbbbbbbbbbol\nlobbbbbbppbbbbbbbo\nlobrrbbobbobbrrbbo\n"
        ".obbbbbbbbbbbbbbo.\n..oobbbbbbbbbboo..\n....oooooooooo....");
    int blink=fmod(s->clock+1.4,3.6)<.16;
    for(int side=-1;side<=1;side+=2){
        int u=headX+dir*(side*4-1),v=headY+7;
        const char *eye=(stretch||doze)?"....\n....\ngggg":smile?"....\n.gg.\ng..g":blink?"....\n....\ngggg":
            s->ballY<61.?".wg.\ngoog\ngoog\n.aa.":".gg.\ngwog\ngoog\n.aa.";
        mpKittenInk(c,u,v,dir,eye);
        roomRect(c,headX+side*10-1,headY+10,3,1,0xb6c9ea);
        roomRect(c,headX+side*10,headY+12,2,1,0x8293bd);
    }
    if(doze)for(int k=0;k<3;k++){
        double f=fmod(tt*.42+k/3.,1.);
        if(f<.16)continue;
        // Inside the 44-row slice (canvas row 40..): float above the head.
        mpKittenInk(c,x+dir*(10+(int)(f*8.)),floorY-26-(int)(f*8.),dir,"zzzz\n..z.\n.z..\nzzzz");
    }
    if(s->heart>0.)mpKittenInk(c,x+dir*3,45+(int)(6.*s->heart),dir,
        ".hh..hh.\nhwphhhhh\nhphhhhhh\n.dhhhhd.\n..dhhd..\n...dd...");
    if(s->swat>.09){
        int u=x+dir*14,v=floorY-9;
        roomRect(c,u-2,v,5,1,0xffcc55);roomRect(c,u,v-2,1,5,0xffcc55);
        roomRect(c,u,v,1,1,0xfff9de);
    }
    if(s->ballY>=67.)mpKittenWool(c,s);
    if(last&&previous&&!memcmp(last->rgba,&c->rgba[40],sizeof last->rgba))return previous;
    UIImage *next=mpRoomSlice(c,40);
    if(next&&last)memcpy(last->rgba,&c->rgba[40],sizeof last->rgba);
    return next;
}
static inline UIImage *mpKittenPicture(const MPKittenState *s){
    return mpKittenFrame(s,NULL,nil);
}
#endif
