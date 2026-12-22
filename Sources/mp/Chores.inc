// Right-facing, 48 ticks per interaction. Keep all four feet planted.
static int choreRamp(int t,int a,int b,int n){
    return t<=a?0:t>=b?n:((t-a)*n+(b-a)/2)/(b-a);
}

static void choreBook(Canvas *c,int t){
    int dip=choreRamp(t,5,13,4)-choreRamp(t,18,27,4);
    int hug=choreRamp(t,20,30,6),reach=choreRamp(t,6,14,5)-choreRamp(t,17,22,5);
    int y=20+dip-(t==27||t==28)+(t>=36&&t<42),v=26-choreRamp(t,20,29,2)+(t>=33);
    int x=33-choreRamp(t,17,22,5)-2*hug,w=6+hug;
    stance(c,19,y,16,32+dip/3,5-dip/2,5-dip/2);
    if(t>=4&&t<14){lid(c,14,y+3,2);lid(c,24,y+3,2);}
    else eyes(c,20,y+2,t==3?1:t>=14&&t<19?3:t>=31&&t<40?2:0);
    if(t<20)R(21,y+6,2,1+(t>=14),t>=14?Ink:Deep);
    if(t>=31&&t<40)R(12,y+4,3,1,Light);
    R(27,v+2,3+reach,3,Shell);
    // The thin spine swings forward into a full cover.
    R(x,v,w,8,Navy);R(x+1,v+1,w-2,6,Lilac);
    R(x+1,v+1,w-2,1,Milk);R(x+1,v+2,2,5,Berry);
    R(x+1,v+2,1,4,Rose);R(x+1,v+5,2,1,Sun);
    if(hug>=3){glint(c,x+w-4,v+4,1,Sun);R(x+4,v+6,2,3,Lagoon);}
    if(hug){R(9,v+3,2+hug,3,Shell);R(8+hug,v+3,4,3,Light);P(11+hug,v+5,Deep);}
    R(27+reach,v+2,3,3,Light);P(27+reach,v+4,Deep);
    if(t>=15&&t<18){P(31,24,Sun);R(32,22,1,2,Sun);}
    if(t>=30&&t<36)glint(c,33,21-(t-30)/2,t==32||t==33?2:1,Sun);
}

static void choreDust(Canvas *c,int t){
    // Two quick up/down passes and a slower finishing stroke.
    int k=choreRamp(t,4,11,12)-choreRamp(t,11,17,12)+choreRamp(t,17,23,12)
         -choreRamp(t,23,29,12)+choreRamp(t,29,36,12)-choreRamp(t,39,46,12);
    int y=21-k/4,hand=27-k/2,u=33+(k>=3&&k<=10)+(k>=6&&k<=9),v=19-k;
    stance(c,19,y,16,32,4+k/4,hand-y-1);
    eyes(c,20,y+3-(k>=5)-(k>=10),t==4||t==17||t==29?1:t>=40&&t<46?2:0);
    R(21,y+6,2,1+(k>=10),k>=10?Ink:Deep);
    int h=hand-v-4;
    for(int i=0;i<=h;i++){
        int x=29+(u-31)*i/h;
        P(x,hand-i,Bark);P(x+1,hand-i,Tan);
    }
    R(28,hand-1,3,3,Light);R(28,hand+2,2,1,Deep);
    // Layered feathers, bound with a small brass ferrule.
    R(u-2,v-3,5,7,Berry);R(u-3,v-1,3,4,Rose);
    R(u-2,v-4,2,5,Rose);P(u-1,v-5,Light);
    R(u,v-5,3,7,Lilac);R(u+1,v-6,2,2,Cloud);P(u+2,v-7,Milk);
    R(u+2,v-3,3,3,Rose);R(u+1,v,2,2,Rose);P(u+4,v-4,Light);
    R(u-1,v-2,2,5,Cloud);R(u,v-4,1,3,Milk);
    R(u-3,v+3,4,2,Tan);R(u-3,v+3,3,1,Sun);
    for(int i=0;i<5;i++){
        int a=t-(9+6*i);
        if(a>=0&&a<6)glint(c,i%2?31:37,i%2?7:19,(a==2||a==3)?2:1,i%2?Cloud:Sun);
    }
    if(t>=39&&t<45)glint(c,35,8,1+(t==41),Lagoon);
}

static void chorePlant(Canvas *c,int t){
    int h=choreRamp(t,16,34,10),x=34+(t>=39&&t<43),y=30-h;
    R(31,31,7,3,Deep);R(32,32,5,3,Tan);R(32,35,5,1,Bark);
    R(32,32,4,2,Light);R(30,30,9,2,Shell);R(31,30,7,1,Bark);P(30,30,Light);
    if(!h)return;
    R(34,y,1,h,0x287b60);P(34,y,Lagoon);
    if(h>=2){R(35,28,2,1,0x29976d);R(36,27,2,1,Lagoon);}
    if(h>=4){R(32,27,2,1,0x29976d);R(31,26,2,1,Lagoon);}
    if(h>=6){R(35,25,2,1,0x29976d);R(36,24,2,1,Lagoon);}
    if(t>=30){R(x-1,y-1,3,2,Rose);P(x,y-2,Light);}
    if(t>=34){
        int r=1+(t>=36)+(t==37||t==38);
        R(x-r,y-1,2*r+1,3,Rose);R(x-1,y-r,3,2*r+1,Rose);
        R(x-1,y+r,3,1,Berry);R(x-1,y-r,2,1,Light);
        R(x-1,y-1,2,2,Sun);P(x-1,y-1,Milk);
    }
    if(t>=36&&t<43)glint(c,30,16-(t-36)/3,1,Sun);
    if(t>=40&&t<46)glint(c,38,15,1,Cloud);
}

static void choreWater(Canvas *c,int t){
    int lift=choreRamp(t,4,11,3)-choreRamp(t,30,37,3);
    int tilt=choreRamp(t,9,13,2)-choreRamp(t,28,32,2);
    int x=19+lift,y=28-lift,body=21+(t>=2&&t<6)-(t>=30&&t<38);
    stance(c,19,body,16,32,y-1-tilt-body,y+1+tilt-body);
    eyes(c,20,body+2+(t<22),t==5||t==26?1:t>=38&&t<45?2:0);
    if(t>=30&&t<38)R(20,body+5,2,2,Ink);
    if(t>=38)R(13,body+5,3,1,Light);
    chorePlant(c,t);
    // Lift the handle first, then roll the rim and spout down together.
    R(x-4,y+1-tilt,5,1,Navy);R(x-4,y+1-tilt,1,4,Navy);R(x-4,y+5-tilt,5,1,Navy);
    for(int i=0;i<7;i++){
        int v=y+tilt*i/6;
        R(x+i,v,1,6,Navy);R(x+i,v+1,1,4,i==6?0x278f8e:Lagoon);
        if(i==1||i==2)P(x+i,v+1,Milk);
    }
    for(int i=0;i<5;i++){
        int v=y+1+tilt-(4-tilt)*i/4;
        R(x+6+i,v,1,2,0x278f8e);P(x+6+i,v,Lagoon);
    }
    R(x+9,y-4+2*tilt,3,2,Navy);R(x+9,y-4+2*tilt,2,1,Cloud);
    R(x-6,y+2-tilt,4,3,Light);P(x-3,y+4-tilt,Deep);
    R(x+5,y+4+tilt,3,2,Light);P(x+7,y+5+tilt,Deep);
    for(int i=0;i<6;i++){
        int d=t-13-3*i;
        if(d>=0&&d<4){P(33-i%2,26+d,Cloud);P(33-i%2,27+d,0x52b1df);}
        if(d==4){P(31,29,Lagoon);P(32,30,Cloud);}
    }
}

static void mpChorePose(Canvas *c,int mode,int t){
    if(mode==0)choreBook(c,t);
    else if(mode==1)choreDust(c,t);
    else choreWater(c,t);
}
