// Additional cels and finishing passes, on the original 40x36 canvas.
// A skipping rope makes one easy hop then one higher hop in a two-second loop.
static int mpRopeLift(int t){
    static const int h[]={0,0,0,0,1,3,5,6,4,2,0,0, 0,0,0,0,2,5,7,8,6,3,0,0};
    return h[t%24];
}
static void mpCord(Canvas *c,int hand,int top,int col){
    // Tip traces a parabola; fill steps at steep edges so there are no holes.
    int last=hand;
    for(int x=-14;x<=14;x++){
        int y=hand+(top-hand)*(196-x*x)/196;
        R(20+x,y<last?y:last,1,1+(y<last?last-y:y-last),x%6?col:Milk);last=y;
    }
}
static void mpRopePose(Canvas *c,int t){
    int q=t%12,h=mpRopeLift(t),squat=(q==3||q==10?2:q==2||q==11?1:0);
    int top=(int[]){9,6,5,8,14,23,31,34,31,24,17,12}[q];
    int y=20-h+squat,by=32-h,hand=y+(int[]){3,3,3,4,5,6,8,8,7,6,5,4}[q];
    int front=q>=4&&q<=7;
    if(!front)mpCord(c,hand,top,0x228782);
    if(h){R(14+h/2,35,12-h,1,0x99594a);}
    for(int i=0;i<4;i++){
        int x=12+(int[]){0,4,10,14}[i],tuck=(i==0||i==3)&&h>3;
        R(x,by-1,2,5-tuck,Shell);R(x+(i<2?-1:0),by+3-tuck,3,1,Light);
    }
    R(12-squat/2,y,16+squat,by-y,Shell);R(12,by-1,16,1,Deep);
    for(int i=-1;i<=1;i+=2){
        R(i<0?8:28,hand-2,4,4,Shell);R(19+i*13,hand-1,3,3,Lilac);P(20+i*13,hand,Milk);
    }
    eyes(c,20,y+2,squat>1?3:h>=4?2:0);R(19,y+6,3,1+(h>=4),Ink);
    if(h>=4){P(20,y+7,Rose);R(13,y+5,2,1,0xffa188);R(25,y+5,2,1,0xffa188);}
    if(front)mpCord(c,hand,top,Lagoon);
    if(q==10||q==11){int v=q-10;R(6-v,34-v,3,1,Cloud);R(31+v,34-v,3,1,Cloud);}
    if(h>=6)glint(c,32,10-(h-6),1,Sun);
}
// Non-uniform silhouette highlights. Only body-colour pixels are touched;
// no halo is added, and the floor, props and hit-test alpha remain unchanged.
static void mpShellFinish(Canvas *c){
    for(int y=0;y<MPH;y++)for(int x=0;x<MPW;x++){
        uint8_t *v=c->rgba[y][x];
        if(v[3]!=255||v[0]!=0xe8||v[1]!=0x7e||v[2]!=0x5b)continue;
        int bright=(!y||!c->rgba[y-1][x][3]);
        int shade=(y==MPH-1||!c->rgba[y+1][x][3]);
        if(bright){v[0]=255;v[1]=158;v[2]=109;}
        else if(shade){v[0]=201;v[1]=87;v[2]=65;}
        else if(x>0&&!c->rgba[y][x-1][3]){v[0]=245;v[1]=141;v[2]=94;}
        else if(x==MPW-1||!c->rgba[y][x+1][3]){v[0]=220;v[1]=104;v[2]=79;}
    }
}
// Accent the action beat, not every frame. These effects stay in local space.
static void mpActDetails(Canvas *c,int a,int t){
    switch(a){
    case MPWalk:case MPRun:{
        int step=a==MPRun?3:4,beat=t%step;
        if(beat==0){R(6,34,3,1,0xe5b284);if(a==MPRun)P(4,33,Cloud);}
        if(beat==1&&a==MPRun){R(3,31,3,1,Cloud);P(6,32,0xe5b284);}
        break;}
    case MPJump:
        if(t==3||t==4||t==12||t==13){
            int i=t==3||t==12?0:1;
            for(int d=-1;d<=1;d+=2){R(19+d*(11+2*i),34-i*2,3-i,1,Cloud);P(20+d*(13+2*i),31-i,Sun);}
        }
        if(t==7||t==8){glint(c,34,8-(t-7),1,Sun);P(6,16,Lagoon);}break;
    case MPGrab:if(t==5||t==6){R(31,13,1,3,Cloud);R(30,16,3,2,Lagoon);P(31,16,Milk);}break;
    case MPBored:if(t>=16&&t<24){int x=30+(t-16)/4;R(x,14,3,1,Cloud);R(x+2,15,1,2,Cloud);P(x+1,17,Milk);P(x+1,19,Milk);}break;
    case MPStun:if(t>6&&t<12)P(6+(t-7),27-(t-7)/2,Milk);break;
    case MPRise:if(t>=7&&t<9)glint(c,31,16-(t-7),1,Lagoon);break;
    case MPTea:if(t>=14&&t<=18){int y=14-(t-14)/2;R(14,y,2,1,Rose);R(17,y,2,1,Rose);R(15,y+1,3,1,Rose);P(16,y+2,Rose);}break;
    case MPBook:if(t>=5&&t<=13){int x=12+(t-5)/2;P(x,27,Sun);P(x+1,27,Sun);}break;
    case MPStretch:if(t==15||t==16)glint(c,5,18,1,Lagoon);break;
    case MPPat:if(t==6||t==10){R(4,17,3,1,Lagoon);P(6,15,Sun);}break;
    default:break;
    }
    mpShellFinish(c);
}
