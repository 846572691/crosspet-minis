/* 36 ticks per vignette. All coordinates are local, before mirroring. */
static int dayRamp(int t,int a,int b,int d){
    if(t<=a) return 0;
    if(t>=b) return d;
    return ((t-a)*d+(b-a)/2)/(b-a);
}
static int dayLift(int t,int a,int b,int h,int z,int d){
    return dayRamp(t,a,b,d)-dayRamp(t,h,z,d);
}
static void dayLine(Canvas*c,int x,int y,int u,int v,int color){
    int dx=u-x,dy=v-y,a=dx<0?-dx:dx,b=dy<0?-dy:dy,n=a>b?a:b;
    P(x,y,color);
    for(int i=1;i<=n;i++) P(x+(dx<0?-1:1)*((a*i+n/2)/n),y+(dy<0?-1:1)*((b*i+n/2)/n),color);
}
static void dayPalm(Canvas*c,int x,int y){
    R(x-1,y-1,4,4,Shell); R(x-1,y-1,3,2,Light); R(x,y+2,3,1,Deep);
}
static void dayBubble(Canvas*c,int x,int y,int r){
    int k=r/2;
    for(int s=-1;s<=1;s+=2){
        R(x-k,y+s*r,2*k+1,1,s<0?Cloud:Lilac);
        R(x+s*r,y-k,1,2*k+1,s<0?Lagoon:Cloud);
        for(int j=1;j<r-k;j++){
            P(x+s*(k+j),y-r+j,Cloud); P(x+s*(k+j),y+r-j,s<0?Lilac:0xff94bb);
        }
    }
    R(x-k,y-r,k+1,1,Milk); P(x-k-1,y-r+1,Milk);
    if(r>2){ P(x-k,y-r+2,Milk); R(x+1,y+r-1,k,1,0xffa5bd); }
}
static void daySoap(Canvas*c,int t){
    int up=dayLift(t,3,9,19,26,4),blow=t>=8&&t<=18;
    int y=21+dayLift(t,0,4,5,9,2)-dayLift(t,17,23,28,34,2);
    int u=26-up,v=28-up;
    stance(c,14,y,16,32,4,5-up/2);
    eyes(c,15,y+(t>=20&&t<28?1:3),blow?3:t>=28&&t<33?2:0);
    if(blow){ R(17,25,2,2,Ink); R(11,26,3,1,Light); }
    else R(14,y+7,3,1,Deep);
    R(4,y+3,4,6,0x277e84); R(4,y+3,4,3,Lagoon); R(3,y+2,6,1,Milk);
    R(5,y+5,2,2,Cloud); R(6,y+4,2,1,Milk); R(7,y+6,2,2,Light);
    dayLine(c,u,v+2,24,y+7,Berry); dayPalm(c,23,y+6-up/3);
    R(u-1,v-2,3,1,Rose); R(u-1,v+2,3,1,Berry);
    R(u-2,v-1,1,3,Rose); R(u+2,v-1,1,3,Rose); P(u-1,v-2,Milk);
    if(t>=9&&t<28){
        int r=2+dayRamp(t,9,17,3);
        dayBubble(c,24+r+dayRamp(t,17,27,3),24-dayRamp(t,10,17,3)-dayRamp(t,17,27,13),r);
    }
    if(t>=16&&t<32){
        int x=25+dayLift(t,16,21,23,30,3),h=25-dayRamp(t,16,31,17);
        if(t<30) dayBubble(c,x,h,2); else glint(c,x,h,1,Cloud);
    }
    if(t>=28&&t<=31){
        int a=t-28; glint(c,29-a,6-a,1,Lagoon); glint(c,35,11+a,1,Lilac);
        P(36,6-a,Cloud); P(29-a,12+a,Rose);
    }
}
static void dayKite(Canvas*c,int t){
    int pull=dayLift(t,3,10,22,31,5),swing=dayLift(t,5,17,18,29,17);
    int x=31-swing,y=15-dayLift(t,0,10,21,32,8)+dayLift(t,13,16,17,20,2);
    int b=21-pull/2+dayLift(t,0,3,4,9,2),m=15+pull/3;
    int u=m+10,v=b+6-pull;
    dayLine(c,u,v,x+(u-x)/2+2,y+(v-y)/2+2,Cloud);
    dayLine(c,x+(u-x)/2+2,y+(v-y)/2+2,x,y,Cloud);
    int d=t<17?1:-1;
    for(int i=1;i<=7;i++){
        int q=x+d*(i/2)+((i+t/2)%6<3),p=y+5+i;
        P(q,p,Sun);
        if(i==3||i==6){ R(q-1,p,3,1,Rose); P(q+1,p+1,Berry); }
    }
    stance(c,m,b,16,32,5-pull/2,5-pull);
    eyes(c,m+(x>m+3),b+2,t>=13&&t<=16?2:0);
    R(m,b+6,2,pull>=4?2:1,pull>=4?Ink:Deep);
    R(u-1,v-2,3,5,Tan); R(u-2,v-2,5,1,Sun); R(u-2,v+2,5,1,Bark);
    R(u-2,v-1,4,2,Light); R(u,v-1,2,1,Milk);
    for(int i=-4;i<=5;i++){
        int k=i<0?4+i:5-i;
        R(x-k,y+i,k+1,1,i<0?Sun:Rose); R(x,y+i,k+1,1,i<0?Rose:Lagoon);
    }
    R(x,y-4,1,10,Milk); R(x-4,y,9,1,Milk); P(x,y,Berry);
    if(pull>=3){ int q=30-((t/2)%4); R(q,6,5,1,Cloud); R(q+3,8,5,1,Milk); P(q-2,6,Cloud); }
}
static void dayGarden(Canvas*c,int t){
    int tilt=dayLift(t,2,8,16,22,4),grow=dayLift(t,10,21,29,35,10);
    int y=21+tilt/2-dayLift(t,19,24,28,34,2),top=30-grow;
    stance(c,13,y,16,32,4-tilt/2,4-tilt/2);
    eyes(c,14,y+3-(grow>6),t>=23&&t<29?2:0);
    R(13,y+7,3,1,Deep); if(grow>=9) R(14,y+8,1,1,Rose);
    /* The spout tips as the can rises. */
    int x=19+tilt/2,v=27-tilt;
    R(x-3,v,4,1,Navy); R(x-3,v+1,1,3,Navy); R(x-2,v+4,4,1,Navy);
    for(int i=0;i<=5;i++) R(x+5+i,v+3-i+(tilt*i)/5,2,2,0x298b99);
    R(x+10,v-3+tilt,2,4,Lagoon); R(x+6,v+2,3,1,Lagoon);
    R(x,v,7,6,0x287f90); R(x,v,7,4,Lagoon); R(x-1,v,9,1,Cloud);
    R(x+2,v,3,1,Navy); R(x+1,v+1,1,2,Milk); P(x+5,v+4,Cloud);
    dayPalm(c,x-3,v+2);
    if(t>=7&&t<=20){
        for(int i=0;i<3;i++){
            int f=t-7-3*i; if(f<0||f>6) continue;
            int u=33+f/2,p=24+(f*f)/5;
            R(u,p,1,2,0x4ab8ff); P(u+1,p+1,Cloud);
        }
        if(t>=13){ P(30,29-t%3,Lagoon); P(37,28+t%3,Cloud); }
    }
    R(34,top,1,grow+2,0x308769);
    R(31,28,3,2,0x39b875); R(30,27,2,2,0x75db7c); P(32,28,Sun);
    if(grow>=3){ R(35,26,2,2,0x39b875); R(36,25,2,2,0x75db7c); P(36,25,Milk); }
    if(grow>=6){
        int s=grow-6;
        if(s>=2){
            R(34-s,top-1,2*s+1,3,0xf24a71); R(33,top-s,3,2*s+1,Rose);
            if(s==4){ R(31,top-3,7,7,Rose); R(32,top-3,2,2,0xffa4b5); R(36,top,2,2,Berry); }
        }
        R(33,top-1,3,3,s<3?Rose:Sun); P(33,top-1,Milk);
        if(t>=22&&t<27){ glint(c,28,16-(t-22)/2,1,Sun); P(37,14,Milk); }
    }
    R(31,32,7,2,Tan); R(32,34,5,2,Bark); R(32,33,4,2,0xe5914b);
    R(30,31,9,2,Tan); R(30,31,9,1,Sun); R(32,31,5,1,Bark); P(31,32,Milk);
}
static void dayFly(Canvas*c,int x,int y,int t){
    int bright=t%6<4;
    if(bright){ P(x-3,y,Sun); P(x+3,y,Sun); P(x,y+3,Sun); P(x,y-3,Sun); }
    R(x-1,y-1,3,3,bright?Sun:Tan); P(x,y,Milk); R(x-1,y-2,3,1,Navy);
    R(x-3,y-2-(t%2),2,1,Cloud); R(x+2,y-2-(t%2),2,1,Cloud);
}
static void dayCatch(Canvas*c,int t){
    int crouch=dayLift(t,3,10,11,14,4),reach=dayLift(t,11,15,19,27,6);
    int y=21+crouch-reach,w=16+2*(crouch/3)-2*(reach/4),m=18+dayLift(t,2,10,20,32,2);
    int l=4-reach,close=dayLift(t,13,17,20,25,9);
    int x=33-dayRamp(t,1,16,13)+dayRamp(t,23,35,13);
    int v=10+dayLift(t,0,7,8,14,7)-dayLift(t,21,26,27,35,5);
    stance(c,m,y,w,32,l,l);
    eyes(c,m+(x>24),y+(reach?2:3),t>=15&&t<21?3:t>=30&&t<34?2:0);
    R(m,y+6,2,reach>=3||t>=22?2:1,reach>=3||t>=22?Ink:Deep);
    if(t>=29) R(m,y+7,2,1,Rose);
    for(int s=-1;s<=1;s+=2){
        int edge=m+(s<0?-w/2-3:w/2+1),u=edge-s*close,p=y+l+1-reach/2;
        for(int i=0;i<=close;i++) R(edge-s*i-1,y+l-(i+1)*reach/(2*(close+1)),4,4,Shell);
        dayPalm(c,u,p);
        if(t>=13&&t<=16){ R(m+13*s,18,1,4,Cloud); P(m+14*s,21,Milk); }
    }
    if(t<17||t>=22) dayFly(c,x,v,t);
    else { R(19,10,2,2,Sun); P(20,10,Milk); if(t%3) glint(c,20,7,1,Sun); }
    if(t>22&&t<30){ P(x-4,v+2,Sun); P(x-5,v+4,Milk); }
}
static void dayLunch(Canvas*c,int t){
    int bite=dayLift(t,5,11,15,21,5),chew=t>=16&&t<30;
    int y=20+dayLift(t,1,4,5,9,2)+(chew&&t%5<2);
    /* A gingham-lined basket with two rolls. */
    R(30,26,8,1,Bark); R(30,27,1,4,Bark); R(37,27,1,4,Bark);
    puff(c,30,28,5,Tan,Sun); puff(c,34,29,4,Tan,Sun);
    R(30,31,8,4,Tan); R(29,31,10,1,Bark); R(31,35,6,1,Bark);
    for(int i=0;i<4;i++){ P(30+i*2,33,Sun); P(31+i*2,34,Bark); }
    R(32,31,4,3,Milk); R(33,31,1,3,Rose); R(32,32,4,1,Rose); P(33,32,Berry);
    stance(c,16,y,16,32,6-bite/2,6-bite/2);
    eyes(c,16,y+2,bite>=4?3:chew?2:0);
    if(bite>=3){ R(14,y+5,5,4,Ink); R(15,y+7,3,2,Rose); }
    else if(chew){
        R(14,y+6,4,1,Ink); R(15,y+7,2,1,Deep);
        R(9,y+5,3,2,Light); R(20,y+5,3,2,Light);
    }else R(15,y+6,2,1,Deep);
    int x=16+dayLift(t,18,24,29,35,2),v=33-bite;
    /* Toast, tomato, a folded cheese corner and scalloped lettuce. */
    R(x-6,v-1,13,2,Tan); R(x-5,v-1,11,1,Milk); R(x-6,v-2,13,1,0x318360);
    for(int i=-5;i<=5;i+=3) R(x+i,v-2,2,2,0x7bd86a);
    R(x-5,v-3,11,1,Rose); R(x+1,v-3,4,1,Sun); R(x+2,v-2,2,1,Sun);
    int cut=t>=14&&t<34;
    for(int j=0;j<(cut?3:5);j++){
        int k=6-j-(cut&&j==2?2:0);
        R(x-k,v-4-j,2*k+1,1,0xce7939); R(x-k+1,v-4-j,2*k-1,1,Milk);
    }
    if(!cut) R(x-1,v-9,3,1,0xce7939);
    P(x-2,v-5,Sun); P(x+2,v-4,Sun);
    dayPalm(c,x-7,v-3); dayPalm(c,x+6,v-3);
    if(t>=15&&t<22){ int f=t-15; P(23+f/2,22+f*2,Sun); P(10-f/2,23+f,Milk); }
    if(t>=23&&t<=29){ glint(c,27,19-(t-23)/2,1,Sun); P(30,20,Milk); }
}
static void dayPhoto(Canvas*c,int t){
    int raise=dayLift(t,3,9,13,20,6),take=dayLift(t,22,28,30,35,10);
    int y=21-dayLift(t,4,8,13,20,2)+(t==12||t==13),x=18-raise/3-take/3,v=27-raise;
    stance(c,18,y,16,32,6-raise/2,6-raise/2);
    eye(c,12,y+2,raise>=5?1:take>=6?2:0); eye(c,22,y+2,raise>=5?3:take>=6?2:0);
    R(18,y+6,2,1,Deep);
    /* The print emerges behind the top edge, then goes to the far hand. */
    if(t>=14&&t<35){
        int h=dayLift(t,14,24,30,35,13),q=18+take*13/10,p=v-h;
        if(h){
            R(q-5,p,11,h,Milk);
            for(int j=1;j<h&&j<=8;j++){
                R(q-4,p+j,9,1,0x74c9ec);
                if(j>=4) R(q-4,p+j,j-3,1,Lilac);
                if(j>=5) R(q+6-j,p+j,j-1,1,0x279179);
                if(j>=7) R(q-4,p+j,9,1,Lagoon);
            }
            if(h>=4) R(q-3,p+2,2,2,Sun);
        }
    }
    R(x-7,v,15,8,Navy); R(x-7,v,15,4,Cloud); R(x-6,v,13,3,Milk);
    R(x-6,v-1,3,1,Rose); R(x+3,v,4,3,Navy); R(x+4,v+1,2,1,Cloud);
    R(x-6,v+1,1,3,Sun); R(x-5,v+1,1,3,Rose); R(x-4,v+1,1,3,Lagoon);
    R(x-2,v+1,5,7,Cloud); R(x-3,v+2,7,5,Cloud); R(x-2,v+2,5,5,Navy);
    R(x-1,v+3,3,3,Ink); R(x-1,v+3,2,1,Milk); P(x+1,v+5,Lagoon);
    dayPalm(c,x-8,v+4); dayPalm(c,x+7+take*4/5,v+4-take*4/5);
    if(t>=10&&t<=14){
        int n=t<13?t-9:15-t;
        glint(c,x+6,v-3,n,Sun); if(n>=2) glint(c,x+11,v-7,1,Cloud);
    }
    if(t>=26&&t<31) glint(c,35,11,1,Sun);
}
static void dayPlane(Canvas*c,int t){
    /* Quarter turns around the crease at the two ends of the loop. */
    static const signed char path[][2]={
        {24,21},{24,21},{23,22},{22,23},{21,23},{21,23},{22,22},{24,20},{26,19},
        {28,17},{30,15},{32,13},{32,11},{32,9},{31,8},{29,7},{26,6},{23,6},
        {20,6},{17,6},{14,6},{11,7},{9,8},{8,9},{7,11},{7,13},{9,14},
        {11,15},{13,16},{15,17},{18,17},{20,18},{22,19},{23,20},{24,21},{24,21}
    };
    static const char wing[][14]={
        "LL...........",".LWWLL.......","..LWWWLLL....","...LWWWWWWLL.",
        "...NNNLLLLLLL","..LCCCCCL....",".LCCLNL......","LL..N........"
    };
    int x=path[t][0],v=path[t][1],wind=dayLift(t,0,4,5,8,3),up=dayLift(t,5,10,12,20,6);
    int y=21+wind-up/3,m=15+up/3;
    stance(c,m,y,16,32,4-up/3,3-up);
    eyes(c,m+(x<m?-1:1),y+2,t>=7&&t<10?3:t>=32&&t<35?2:0);
    R(m,y+6,2,t>=13&&t<=25?2:1,Ink);
    if(t>7&&t<=32){
        for(int i=3;i<=7;i+=2){ int k=t-i; P(path[k][0],path[k][1],i==3?Milk:Cloud); }
    }
    int s=t>=11&&t<=13?1:t>=14&&t<23?2:t>=23&&t<=25?3:0;
    for(int j=0;j<8;j++) for(int i=0;i<13;i++){
        char a=wing[j][i]; if(a=='.') continue;
        int dx=i-6,dy=j-4;
        int u=s==0?dx:s==1?dy:s==2?-dx:-dy,p=s==0?dy:s==1?-dx:s==2?-dy:dx;
        P(x+u,v+p,a=='L'?0x5e94e9:a=='C'?Cloud:a=='N'?Navy:Milk);
    }
    if(t<=8||t>=32) dayPalm(c,x-1,v+4);
    else if(t>=9&&t<=13) dayPalm(c,m+10,y-2);
}
static void dayRotor(Canvas*c,int x,int y,int step){
    static const int cs[]={64,62,55,45,32,17},sn[]={0,17,32,45,55,62};
    static const int face[]={Rose,Sun,Lagoon,Lilac},fold[]={Berry,0xe78732,0x278b84,0x5656ab};
    int a=cs[step%6],b=sn[step%6];
    /* Inverse sample four folded blades; no floating point or gap filling. */
    for(int i=-8;i<=8;i++) for(int j=-8;j<=8;j++){
        int u=a*i+b*j,v=a*j-b*i,k=0;
        if(!i&&!j) continue;
        while(u<=0||v<0){ int q=u; u=v; v=-q; k++; }
        if(u>440||v>360||2*v>3*u||u+v>730) continue;
        k=(k+4-step/6%4)%4;
        P(x+i,y+j,v*2>u?fold[k]:face[k]);
    }
    R(x-1,y-1,3,3,Milk); P(x,y,Berry);
}
static void dayWind(Canvas*c,int t){
    static const int spin[]={0,0,0,0,0,0,1,2,3,5,7,10,13,16,20,24,28,32,
                            36,40,44,48,52,55,58,61,63,65,67,69,70,71,71,72,72,72};
    int lift=dayLift(t,2,8,25,34,5),blow=dayLift(t,5,10,18,25,3);
    int y=21+dayLift(t,0,4,5,9,2)-blow/2,x=30-lift/3,v=21-lift;
    stance(c,14,y,16,32,5-blow,5-lift/2);
    eyes(c,15,y+3,blow>=2?3:t>=24&&t<30?2:0);
    if(blow>=2){
        R(17,y+6,2,2,Ink); R(11,y+5,3,2,Light);
        int f=(t-7)%4;
        R(20+f,y+5-f,3,1,Cloud); R(22+f,y+7-f,3,1,Milk);
        P(23+f,y+3-f,Cloud);
    }else R(14,y+7,3,1,Deep);
    dayLine(c,23,31-lift/2,x,v,Bark); dayLine(c,24,31-lift/2,x+1,v,Tan);
    dayPalm(c,24,28-lift/2); dayRotor(c,x,v,spin[t]);
    if(t>=11&&t<=26){
        int k=t%3;
        R(x-4+k,v-9,5,1,Cloud); R(x-6+k,v-8,2,1,Cloud);
        R(x+8,v+2-k,1,3,Milk); P(x+7,v+5-k,Cloud);
    }
}
static void mpDayPose(Canvas*c,int n,int t){
    switch(n){
        case 0: daySoap(c,t); break;
        case 1: dayKite(c,t); break;
        case 2: dayGarden(c,t); break;
        case 3: dayCatch(c,t); break;
        case 4: dayLunch(c,t); break;
        case 5: dayPhoto(c,t); break;
        case 6: dayPlane(c,t); break;
        case 7: dayWind(c,t); break;
    }
}
