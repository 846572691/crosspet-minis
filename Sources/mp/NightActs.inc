/* Night & stage. All coordinates are texels; one loop = 36 ticks. */
static int nightBeat(int t,int a,int b,int c,int d,int h){
    if(t<=a||t>=d)return 0;
    if(t<b)return (h*(t-a)+(b-a)/2)/(b-a);
    if(t>c)return (h*(d-t)+(d-c)/2)/(d-c);
    return h;
}
static void nightLine(Canvas*c,int x,int y,int u,int v,int col){
    int dx=u-x,dy=v-y,n=dx<0?-dx:dx,m=dy<0?-dy:dy;
    if(m>n)n=m;
    if(!n){P(x,y,col);return;}
    for(int i=0;i<=n;i++)P((x*(n-i)+u*i+n/2)/n,(y*(n-i)+v*i+n/2)/n,col);
}
static void nightPaw(Canvas*c,int x,int y){
    R(x-1,y-1,3,4,Deep);R(x-2,y,5,2,Shell);R(x-1,y-1,3,3,Light);
    P(x-1,y,0xffc399);P(x+1,y+1,Shell);
}

/* Focus wheel, pivoting brass refractor and a long two-tone meteor. */
static void nightScope(Canvas*c,int t){
    int tilt=2+nightBeat(t,2,11,17,32,6),x=13+(tilt>=4);
    int v=21+(tilt+1)/2,y=v-3,look=tilt>2;
    nightLine(c,26,22,22,34,Navy);nightLine(c,26,22,33,34,Navy);
    R(26,22,2,13,Navy);R(26,24,1,9,Cloud);
    R(22,33,2,2,Navy);R(32,33,2,2,Navy);
    stance(c,x,y,16,32,5-look,4-(tilt>=6));
    eye(c,x-5,y+3,look?1:0);eye(c,x+4,y+2,t==2?1:0);
    R(x,y+6,2,1+(t>=14&&t<24),look?Ink:Deep);
    nightPaw(c,x-10,y+7-look);R(x+7,v+1,4,3,Shell);
    for(int j=0;j<16;j++){
        int a=20+j,b=21+(100+(5-j)*tilt+5)/10-10,h=j<7?1:2;
        int band=j==0||j==6||j==12||j==13;
        R(a,b-h,1,h*2+1,band?Tan:Navy);
        R(a,b-h,1,h*2-1,band?Sun:j<7?Cloud:0x5478c3);
        if(j>6&&j<12)P(a,b-1,Lagoon);
        if(j>=14){R(a,b-2,1,4,Lagoon);R(a,b-2,1,2,Milk);}
    }
    R(25,21,4,3,Navy);R(26,21,2,2,Sun);P(26,21,Milk);
    nightPaw(c,24+(tilt/2)%2,25-(tilt>=6));
    glint(c,6,12,1,tilt>=5?Sun:Lilac);P(21,10,Cloud);P(29,4,Lilac);
    if(t>=8&&t<=27){
        int age=t-8,u=10+age*4/3,w=3+age*age/44;
        int len=nightBeat(age,0,6,14,20,9);
        for(int i=1;i<=len;i++){
            int q=3+(age-i*3/4)*(age-i*3/4)/44;
            P(u-i,q,i<5?Sun:Lilac);if(i<5)P(u-i,q+1,i<3?Milk:Rose);
        }
        glint(c,u,w,age>3&&age<17?2:1,Sun);
    }
}

/* A pull on the chain switches the star on; a second pull dims it. */
static void nightLamp(Canvas*c,int t){
    int p=t%18,up=nightBeat(p,0,5,7,10,3),pull=nightBeat(p,6,10,11,15,4);
    int on=nightBeat(t,8,13,26,32,4),x=13+(up||pull),y=20-up+pull/2;
    int grip=23+pull,face=on==4&&p<=3?2:p==10?1:0;
    R(28,22,3,11,Navy);R(29,22,1,10,on?Sun:Lagoon);
    R(26,31,7,2,Navy);R(24,33,11,2,Navy);R(25,32,9,2,0x269f9b);
    R(26,32,6,1,Lagoon);P(32,33,Sun);
    R(22,19,1,grip-18,Tan);for(int i=20;i<grip;i+=2)P(22,i,Sun);
    R(21,grip-1,3,3,Berry);P(22,grip-1,Milk);
    stance(c,x,y,16,32,4+up,grip-y-1);
    eye(c,x-4,y+3,face);eye(c,x+5,y+2,face);R(x,y+6,3,1,Deep);
    if(on){R(x+7,y,1,7,Light);R(x+3,y,5,1,on>2?0xffcb87:Light);}
    nightPaw(c,x-10,y+6+up);
    nightPaw(c,22-(p<3||p>14),grip+1);
    /* Bevel, translucent gold points, then a white-hot centre. */
    static const int radius[]={0,1,1,2,6,6,5,4,3,4,4,4};
    static const int edge[]={Navy,0x8f5564,Tan,0xf0933c,Sun};
    static const int glass[]={0x857ac1,0xd28485,0xffae4c,Sun,0xffe990};
    for(int i=0;i<12;i++){
        int r=radius[i];R(29-r,12+i,2*r+1,1,edge[on]);
        if(r&&i<11)R(30-r,12+i,2*r-1,1,glass[on]);
    }
    R(29,21,1,3,Navy);R(27,22,5,2,Navy);R(26,23,7,1,Navy);
    if(on>=2)glint(c,29,18,on-1,on==4?Milk:Sun);
    else {R(25,17,3,1,Cloud);P(28,15,Cloud);}
    if(on>=3){
        int a=(t/3)%2;
        R(29,7+a,1,3,Sun);R(36,17,2,1,Sun);
        glint(c,21,11+a,1,Sun);glint(c,35,10-a,1,Lagoon);
        P(35,24+a,Sun);P(36,25+a,Sun);P(25,26-a,Milk);
    }
}

/* The cushion puffs up with the hug and flattens under a sleepy chin. */
static void nightDoze(Canvas*c,int t){
    int hug=nightBeat(t,2,7,24,33,2),nod=nightBeat(t,8,16,25,32,5);
    int breath=nightBeat(t,17,20,21,24,1),x=20-(nod>2),y=18+nod-breath;
    int v=26-hug+nod*2/3-breath,s=10-hug/2+(nod>=4);
    stance(c,x,y,16,32,v-y+1,v-y);
    if(t>=4&&t<10){lid(c,x-6,y+3,1);lid(c,x+4,y+3,1);}
    else eyes(c,x,y+2,t>=10&&t<31?3:t==32?1:0);
    R(x-6,y+4,3,1,Light);R(x+3,y+4,3,1,Light);
    R(x-1,y+5,2,1+(t>=6&&t<=10),t>=5&&t<12?Ink:Deep);
    R(x-s,v+1,2*s,31-v,Navy);R(x-s+1,v,2*s-2,31-v,Lilac);
    R(x-s+2,v,2*s-4,1,0xd7cfff);R(x-s+2,31,2*s-4,1,0x6157ba);
    for(int i=-1;i<=1;i+=2){
        int u=x+i*(s-1)-(i>0);
        R(u-1,v-1,3,2,0x7464d1);R(u-1,v-1,3,1,0xd7cfff);
        R(u-1,31,3,2,0x7464d1);P(u,31,Lilac);
        nightPaw(c,x+i*(s-1-hug)-(i>0),v+2+(i<0&&nod<3));
    }
    R(x-1,v+1,3,4,Sun);R(x-2,v+2,5,2,Sun);
    R(x,v+1,3,2,Lilac);P(x-2,v+2,Milk);P(x+4,v+2,Milk);P(x-4,v+3,Milk);
    for(int i=0;i<2;i++){
        int q=t-10-7*i;
        if(q>=0&&q<=15){
            int a=27+q/3,b=17-2*q/3,k=q<5?2:3;
            R(a,b,k+1,1,Lagoon);R(a,b+k,k+1,1,Lagoon);
            for(int j=1;j<k;j++)P(a+k-j,b+j,Cloud);
            P(a,b,Milk);
        }
    }
}

/* Reverse the crossing needles, pull the live loop through, feed a stripe. */
static void nightKnit(Canvas*c,int t){
    static const int wool[]={Rose,Sun,Lagoon,Lilac};
    int q=t%9,side=(t/9)%2,draw=nightBeat(q,0,3,4,9,3);
    int x=17,y=18+(draw==3),v=25+(draw>=2),spin=t/3;
    int yarn=23-draw,b=24+(draw==3);
    stance(c,x,y,16,32,7-side,6+side);
    if(q==4&&side)eyes(c,x,y+2,1);
    else {lid(c,x-6,y+2,2*side);lid(c,x+4,y+2,2*side);}
    R(x-1,y+5,3,1,Deep);
    nightLine(c,yarn,b,29,27-draw,Rose);nightLine(c,29,27-draw,33,29,Rose);
    R(31,28,6,7,Berry);R(30,29,8,5,Berry);R(31,29,6,5,Rose);R(32,28,4,1,Rose);
    for(int i=0;i<4;i++){
        int a=31+i;
        if((spin+i)%4<2)nightLine(c,a,31,a+2,29,0xffa4a6);
        P(31+i,32+i/2,Berry);P(33+i,31+i/2,0xffa4a6);
    }
    P(32,29,Milk);
    R(12,v,11,8,Navy);
    for(int j=0;j<7;j++){
        int col=wool[((j+8-(t+4)/9*2)/2)%4];
        R(13,v+j,9,1,col);
        if(!(j%2))for(int i=13;i<22;i+=3)P(i+1,v+j,Milk);
    }
    for(int i=13;i<=21;i+=2)R(i,32,1,2,Lilac);
    for(int i=0;i<2;i++){
        int right=i^side,s=right?1:-1,d=i?3-draw:draw;
        int u=x+s*(11-d),a=30-i-d/2,h=x-s*(2+d),k=23-i;
        nightLine(c,u,a+1,h,k+1,Navy);nightLine(c,u,a,h,k,Cloud);
        R(u-1,a-1,3,3,Tan);R(u-1,a-1,2,2,Sun);P(u-1,a-1,Milk);
        nightPaw(c,u-2*s,a-2);
    }
    R(x-1+side,v-1,3,1,wool[(4-(t+4)/9)%4]);
}

/* The fretting hand changes chords as the pick passes over the strings. */
static void nightGuitar(Canvas*c,int t){
    static const int waist[]={2,4,5,5,5,5,4,3,3,4,4,4,4,3,2};
    static const int stroke[]={-2,-3,-2,0,2,3,2,1,0};
    int q=t%9,d=stroke[q],chord=t/9,dip=nightBeat(q,1,4,5,9,2);
    int x=18,y=17+dip,v=26+dip/2,tilt=4+nightBeat(t,3,12,21,34,4);
    int u=26+chord%3,a=v-((u-20)*tilt+6)/13;
    stance(c,x,y,16,32,5+d/2,a-y);
    eyes(c,x,y+2,(chord==1||chord==2)?2:q==4?1:0);
    if(q<6){R(x-1,y+5,3,2,Ink);R(x,y+6,2,1,Rose);}
    else R(x-1,y+5,3,1,Deep);
    for(int j=0;j<15;j++){
        int h=waist[j];
        R(7+j,v-h,1,2*h+1,Bark);R(7+j,v-h+1,1,2*h-1,Tan);
        R(7+j,v-h+1,1,2*h-2,Sun);
    }
    R(10,v-4,3,1,Milk);R(17,v-3,2,1,Milk);
    R(15,v-1,5,3,Bark);R(16,v-2,3,5,Bark);R(16,v-1,3,3,Navy);
    R(10,v-2,2,5,Bark);R(11,v,10,1,Milk);
    for(int j=0;j<=15;j++){
        int b=v-(j*tilt+6)/13;
        R(20+j,b-1,1,3,Bark);P(20+j,b,j%3?Sun:Milk);
        if(j>=12){R(20+j,b-2,1,4,Tan);P(20+j,b,Sun);}
        if(j==12||j==15){P(20+j,b-3,Cloud);P(20+j,b+2,Cloud);}
    }
    R(25,a+1,u-22,2,Shell);nightPaw(c,u,a+1);
    int pick=13-(d<0),py=v+d;
    R(8,py-1,pick-8,3,Shell);nightPaw(c,pick,py);P(pick+2,py,Milk);
    if(q==4||q==5){P(14,py+2,Milk);P(15,py+1,Milk);}
    for(int i=0;i<2;i++){
        int f=(t+9*i)%18;
        if(f<15)note(c,i?26+f/3:11-f/3,11-f/2,i?Lagoon:Lilac);
    }
}

/* Three phase-shifted paths. Each catch rolls inward for six ticks;
   the same path drives the palm and its ball until the next throw. */
static void nightArc(int phase,int*u,int*v){
    int q=phase%18;
    int px=q<=12?11+(23*q+6)/12:34-(q-12)*(q-12)/4;
    int py=q<=12?20-(4*q*(12-q)+4)/9:20+(q-12)*(18-q)/2;
    *u=phase<18?px:39-px;*v=py;
}
static void nightJuggle(Canvas*c,int t){
    static const int col[]={Rose,Lagoon,Sun},shade[]={Berry,0x197f89,0xbd6428};
    int q=t%6,r=t%12,down=q>=2&&q<=4,y=19+down;
    int gaze=r>=3&&r<9?-1:1;
    stance(c,20,y,16,32,4+down,4+down);
    eyes(c,20+gaze,y+2,t==11?1:0);R(19+gaze,y+6,2,1+(!down),Ink);
    for(int i=0;i<2;i++){
        int a=i?29:10,phase=(t+6*i)%12,u,v;
        if(phase>=6)nightArc((phase+6+18*(1-i))%36,&u,&v);
        else {u=a+(i?1:-1)*(phase/2);v=20+(phase>1);}
        R(u<a?u:a,v+3,(u<a?a-u:u-a)+1,2,Shell);
        nightPaw(c,u,v+3);
    }
    for(int i=0;i<3;i++){
        int phase=(t+12*i)%36,j=phase%18,u,v;
        nightArc(phase,&u,&v);
        if(j>0&&j<5){P(u,v+4,col[i]);P(u+(phase<18?-1:1),v+5,Cloud);}
        R(u-1,v-2,3,5,shade[i]);R(u-2,v-1,5,3,shade[i]);
        R(u-1,v-2,3,4,col[i]);R(u-2,v-1,1,2,col[i]);
        P(u-1,v-1,Milk);P(u+1,v+1,Cloud);
    }
}

/* A little stage bouquet: stems tilt forward with the deep bow. */
static void nightFlower(Canvas*c,int x,int y,int col,int low){
    R(x-1,y-2,3,6,low);R(x-2,y-1,5,4,low);
    R(x-1,y-2,3,5,col);R(x-2,y-1,5,3,col);
    P(x-1,y-1,Milk);P(x,y,Sun);P(x+1,y+1,low);
}
static void nightBow(Canvas*c,int t){
    int lift=nightBeat(t,1,5,7,11,2),bow=nightBeat(t,8,16,21,31,6);
    int x=15,y=18+bow-lift/2,u=24+bow/3,v=27-lift+bow/2;
    int a=u+3+bow/3,b=v-9+bow/3;
    stance(c,x,y,16,32,4+bow/3-lift,5-lift);
    if(bow){
        R(x-8,y,16,(bow+1)/2,Light);R(x-7,y,14,1,0xffb37e);
        R(x-8,y+bow/2,16,1,Deep);
    }
    eyes(c,x,y+3+bow/4,bow>=2?3:lift?2:0);
    R(x-1,y+6,3,1,bow?Deep:Ink);
    R(x-6,y+5+bow/4,2,1,0xffad90);R(x+4,y+5+bow/4,2,1,0xffad90);
    int h=y+5+bow/3-2*lift;
    R(x-12,h,3,4+lift,Shell);nightPaw(c,x-12+bow/2,h+1);
    R(x+7,v-1,u-x-4,3,Shell);
    nightLine(c,u-1,v+4,a,b,0x22785d);nightLine(c,u-3,v+4,a-2,b,0x22785d);
    for(int i=0;i<4;i++){
        R(a-7+i,b-2+i,2+i,2,0x1e9b73);R(a+4-i,b+3+i,3,2,Lagoon);
    }
    for(int i=0;i<7;i++){
        int mid=u+(a-u)*(7-i)/7,r=6-i*5/6;
        R(mid-r,v-7+i,2*r+1,1,0x148b8c);R(mid-r+1,v-7+i,r+1,1,Lagoon);
        P(mid-r+1,v-7+i,Milk);
    }
    nightFlower(c,a-1,b-4,Rose,Berry);nightFlower(c,a+3,b-2,Lilac,0x674394);
    nightFlower(c,a-4,b,Milk,0xe7a64c);nightFlower(c,a,b+1,Rose,Berry);
    R(u-3,v-1,3,3,Berry);R(u+1,v-1,3,3,Berry);R(u-1,v,3,2,Rose);P(u,v,Milk);
    nightPaw(c,u-2,v+1);
    if(t>=3&&t<=30){
        int q=t-3;
        glint(c,8,10+q/5,q<7?2:1,Sun);
        R(14+(q/3)%3,6+q/2,2,1,Rose);P(14+(q/3)%3,7+q/2,0xff9dbd);
        if(q>8)glint(c,33,6+q/3,1,Lagoon);
    }
}

/* The tip leads the wrist. Old embers stay on the arc and cool in place. */
static void nightSpark(Canvas*c,int t){
    static const int ring[]={8,8,7,6,4,2,0,-2,-4,-6,-7,-8,-8,-8,-7,-6,-4,-2,0,2,4,6,7,8};
    int k=t<=27?t+21:t<31?51-t:21,tail=nightBeat(t,1,11,26,35,10);
    int dx=ring[k%24],dy=ring[(k+6)%24],u=26+dx,v=13+dy;
    int x=13+(dx>0),y=20+dy/4,a=25+dx/2,b=23+dy/2;
    stance(c,x,y,16,32,4-dy/4,b-y-1);
    eye(c,x-5+(dx>0),y+2+(dy>4),t==28?2:0);
    eye(c,x+4+(dx>0),y+2+(dy>4),t==28?2:0);
    R(x,y+6,2,1+(dy<0),Ink);nightPaw(c,x-10,y+6-dy/4);
    R(x+7,b-1,a-x-6,3,Shell);
    for(int i=tail;i>0;i--){
        int j=(k+24-i)%24,p=26+ring[j],q=13+ring[(j+6)%24];
        P(p,q,i<3?Milk:i<6?Sun:Rose);
        if(i<5)nightLine(c,p,q,26+ring[(j+1)%24],13+ring[(j+7)%24],i<3?Milk:Sun);
        else if(j%3==0)P(p+1,q+1,Lilac);
    }
    nightLine(c,a,b,u,v,Navy);nightLine(c,a,b-2,u,v,Cloud);
    nightPaw(c,a,b);
    int fire=nightBeat(t,0,5,27,35,3);
    if(fire>=2){
        for(int i=0;i<4;i++){
            int s=i<2?-1:1,r=i%2?1:-1,d=2+(t+i)%3;
            P(u+s*d,v+r*d,d==2?Sun:d==3?Rose:Lagoon);
        }
    }
    glint(c,u,v,1+fire/2,Sun);
    if(fire==3){P(u-1,v-1,Milk);P(u+1,v+1,Milk);}
}

static void mpNightPose(Canvas*c,int n,int t){
    switch(n){
        case 0:nightScope(c,t);break;
        case 1:nightLamp(c,t);break;
        case 2:nightDoze(c,t);break;
        case 3:nightKnit(c,t);break;
        case 4:nightGuitar(c,t);break;
        case 5:nightJuggle(c,t);break;
        case 6:nightBow(c,t);break;
        case 7:nightSpark(c,t);break;
    }
}
