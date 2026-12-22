/* Two feet tucked up, two dangling over the seat seam. */
static void loungeSeat(Canvas*c,int t){
    R(11,28,18,4,Shell);R(12,31,16,1,Deep);
    for(int s=-1;s<=1;s+=2){
        int x=19+8*s,k=(t+(s>0?5:0))%24;
        R(x,31,2,3,Shell);R(x+(s>0?1:-2),32-(k<5),3,2,Shell);
        x=19+4*s;
        R(x,31,2,4,Shell);R(x+s*(k>=8&&k<16),34,2,2,Shell);
        R(x+(s<0?-1:0),35,3,1,Deep);
    }
}
static void loungeHand(Canvas*c,int x,int y){
    R(x-1,y-1,4,3,Deep);R(x-1,y-1,3,2,Light);P(x+2,y,Shell);
}

/* Recline to the left. The free hand takes a kernel without looking away. */
static void loungeWatch(Canvas*c,int t){
    int y=22-(t>=6&&t<26),chew=t>=24&&t<34;
    int g=19+(t>=10&&t<37),blink=(t>=7&&t<=8)||(t>=40&&t<=41);
    R(9,y,17,2,Shell);R(10,y+2,17,5,Shell);
    R(8,y+4,4,5,Shell);R(26,26,4,4,Shell);
    R(26,y+2,1,4,t>=10&&t<34?0xffcba8:Light);
    eyes(c,g,y+2,blink?1:t>=24&&t<28?2:0);
    R(g-6,y+4,2,1,Light);R(g+4,y+4,2,1,Light);
    int bite=t>=19&&t<24;
    R(g-1,26,2,1+bite,bite?Ink:Deep);
    if(chew)P(g+(t%6<3?1:-2),26,Deep);
    /* Fluted cup, buttered corn and one loose piece. */
    R(13,29,10,4,Rose);R(14,32,8,1,Berry);
    for(int i=14;i<23;i+=3)R(i,29,1,3,Milk);
    R(12,29,12,1,0xe33858);R(13,28,10,1,Sun);
    R(13,27,3,1,Milk);P(14,26,Milk);P(15,28,Milk);
    R(16,27,3,2,0xffdf83);P(17,27,Milk);P(19,28,Milk);
    loungeHand(c,12,30-(t>=13&&t<22));
    int reach=t<12?0:t<16?t-12:t<28?4:t<32?32-t:0;
    int lift=t<17?0:t<20?t-17:t<26?3:t<29?29-t:0;
    int x=24-reach,yh=31-reach/2-(lift+1)/2;
    R(x,yh,28-x,2,Shell);loungeHand(c,x,yh);
    if(t<24||t>=34){
        int a=21-lift/3,b=28-(lift+1)/2;
        if(t==23)P(a,b,Milk);
        else {R(a-1,b,3,1,Milk);P(a,b-1,Milk);P(a+1,b,Sun);}
    }
}

/* Track the print, then turn a leaf over the binding, right to left. */
static void loungeRead(Canvas*c,int t){
    int y=21+(t>=9&&t<19)+(t>=36&&t<45);
    int g=19+(t>=6&&t<32)+(t>=14&&t<26)+(t>=38&&t<46);
    R(12,y,16,8,Shell);R(8,26,5,5,Shell);R(27,26,5,5,Shell);
    eyes(c,g,y+2,t==11||t==12||t==31?1:0);
    R(g-1,26,2,1,Deep);
    R(10,27,20,5,0x277783);R(11,31,18,1,Lagoon);R(17,32,6,1,0x277783);
    R(20,32,2,2,Rose);P(21,34,Berry);
    for(int i=0;i<2;i++){
        int x=i?20:12;
        R(x,27,8,4,Milk);R(x+(i?3:0),26,5,1,Milk);
        R(x+1,28,5,1,0xb48d78);R(x+2,30,4,1,0xd8af8f);
    }
    R(19,27,2,4,0xe7ba91);
    if(t>=20&&t<=32){
        int d=26-t,w=d<0?-d:d,h=(8-w)/2;
        for(int i=0;i<=w;i++){
            int x=d<0?19-i:20+i,a=w?27-(h*i+w/2)/w:23;
            R(x,a,1,31-a,i==w?0x8ebdc4:0xfffbe8);
            if(i>1&&i<w)P(x,a+2,0xae9ccc);
        }
    }
    int pinch=t>=17&&t<26,press=t>=28&&t<36;
    loungeHand(c,10+press,30-press);loungeHand(c,28-pinch,30-pinch-(t>=19&&t<25));
}

/* The chin sinks into a mint bolster a beat after the back settles. */
static void loungeNap(Canvas*c,int t){
    int back=23-(t>=5&&t<22),y=23-(t>=10&&t<28),curl=t>=12&&t<20;
    int grip=t>=16&&t<25;
    R(9,27,23,6,0x6387bb);R(8,28,25,4,Lagoon);
    R(10,30,21,3,0x87dece);R(11,33,19,1,0x629dac);
    for(int x=8;x<=32;x+=24){
        R(x-1,27,3,6,0xdc82a3);R(x-1,27,3,3,0xffb8bd);
        R(x-1,30,3,1,Milk);P(x,27,Milk);
    }
    /* Rear tentacles curl up behind the hips; front pair spill over the edge. */
    R(7,back-1-curl,2,4,Shell);R(8,back+1-curl,5,2,Shell);
    R(6,back+4,6,2,Shell);P(6,back+3,Light);
    R(10,back,9,29-back,Shell);R(15,y,15,7,Shell);
    R(16,y+6,13,1,Deep);R(11,28,3,3,Shell);R(10,30,3,2,Shell);
    for(int x=16;x<=27;x+=11){
        R(x,28,3,6,Shell);R(x-1+grip,33,3,3,Shell);R(x,30,2,1,Light);
    }
    eyes(c,22,y+2,3);R(21,y+5,2,1,Deep);
    R(16,y+4,3,1,Light);R(26,y+4,3,1,Light);
    R(19,y+7,8,1,0xc2fbea);P(21,31,Milk);P(23,31,Milk);P(22,32,Milk);
    /* A single, slowly escaping dream bubble. */
    if(t>=6&&t<=43){
        int q=t-6,x=30+(q+2)/6,b=26-q/4;
        int r=(q>=3&&q<35)+(q>=10&&q<30);
        R(x-r,b,2*r+1,1,Cloud);R(x,b-r,1,2*r+1,Cloud);
        if(r==2){
            R(x-2,b-1,5,3,Cloud);R(x-1,b-2,3,5,Cloud);
            R(x-1,b-1,3,3,0x99c8ed);R(x-1,b+2,3,1,0x839add);
        }
        P(x-r/2,b-r/2,Milk);
    }
}
static void mpSofaPose(Canvas*c,int mode,int t){
    if(mode==2){loungeNap(c,t);return;}
    loungeSeat(c,t);
    if(mode==0)loungeWatch(c,t);else loungeRead(c,t);
}
