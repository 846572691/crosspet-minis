#pragma once
// Original stamp art shared by the miniature stage and the yarn's comet trail.
// Local 152x84 canvas; no window-sized bitmap. All phases derive from display time.
static const char *const mpDreamTiles[MPAtlasCount]={
    "..aaa...aaa..\n.ahhha.aaaaa.\nahhhaaaaaaaab\nahhaaaaaaaaab\naaaaaaaaaaaab\naaaaaaaaaaabb\n.aaaaaaaaabb.\n..aaaaaaabb..\n...aaaaabb...\n....aaabb....\n.....abb.....\n......b......",
    "ab.........ba\naab.......baa\napab.....bapa\napbaaaaaaabpa\nabbbbbbbbbbba\nabbbbbbbbbbba\nabhybbbbbyhba\nabyybbbbbyyba\nabbbbbppbbbba\n.ppbbbbbbbpp.\n..abbbbbbbba.\n....aaaaa....",
    "............h\n.........hhha\n......hhhaaa.\n...hhhhaaaha.\nhhhhaaaahha..\n..baaaahhha..\n....bahhha...\n....bahhha...\n....babha....\n....ba..a....\n....b........",
    "...aaaaa.....\n..ahhaaaa....\n.ahaaaaaaa...\n.aaaaaaaaa..a\naaaaaaaaaa.aa\naabhaaaaaabaa\naabbaaaaaaaa.\nahhhaaaaabaa.\n.hhhaaaab..aa\n..hhhhhbb...a\n...bbbb......",
    "......h......\n.....hah.....\n.....hah.....\n....haaah....\nhhhhaaaaahhhh\n.haaaaaaaaah.\n..haaaaaaah..\n...haaaaah...\n...haahaah...\n..haah.haah..\n..hah...hah..\n..hh.....hh..",
    "......y..bb..\n.....yya.bb..\n....yppyaab..\n...yppppyaa..\n..yppppppya..\n.yppppppppya.\nyyyyyyyyyyyya\n.baaaaaabaab.\n.bahhaabbhab.\n.bayyaabbyab.\n.baaaaabbaab.\n.bbbbbbbbbbb."
};
static void mpDreamStamp(RoomCanvas *c,int page,int x,int y,int scale,int tilt){
    int u=-6,v=-5;
    for(const char *p=mpDreamTiles[page];*p;p++){
        if(*p=='\n'){u=-6;v++;continue;}
        if(*p!='.'){
            int tint=*p=='a'?mpCharts[page].color:*p=='b'?(page==0?0xd53977:0x2e2854):
                *p=='p'?0xff7699:*p=='y'?0xffce60:0xfff5db;
            roomRect(c,x+u*scale,y+v*scale+(tilt*u)/3,scale,scale,tint);
        }
        ++u;
    }
}
static UIImage *mpDreamStage(int page,int tick,BOOL rainbow){
    RoomCanvas canvas={0};RoomCanvas *c=&canvas;
    double f=tick/36.,a=f*2.*M_PI;
    int x=76,y=37,scale=4,tilt=0;
    for(int j=0;j<7;j++)roomRect(c,0,j*12,152,12,(int[]){0x17153c,0x1f2052,0x272862,0x343072,0x4c3f85,0x6b4a8f,0x302756}[j]);
    for(int j=0;j<44;j++){
        int px=(j*83+13)%152,py=(j*j*7+19*j+11)%69;
        if((j+tick)%9<2)mpNova(c,px,py,rainbow?mpCharts[j%6].color:0xffe4b8,1);
        else roomRect(c,px,py,1,1,0xafa2cc);
    }
    for(int j=0;j<14;j++)roomRect(c,(j*31+tick*2)%152,73+j%10,9+j%9,1,0x655289);
    switch(page){
        case 0: // two pulse peaks, rising confetti
            scale=4+(sin(a*3.)>.49);y=36+(int)(sin(2*a)*3.);
            for(int j=0;j<4;j++)mpDreamStamp(c,0,20+109*(j%2)+6*(j/2),70-(tick*2+j*17)%65,1,0);
            break;
        case 1: // the kitten leans after a firefly
            x+=round(13.*sin(a));tilt=(int)round(sin(a)*2.);
            for(int i=0;i<3;i++)mpNova(c,76+(int)(52*cos(a+i*2.1)),35+(int)(24*sin(2*a+i*2.1)),0xffdb62,4);
            break;
        case 2: // paper plane leaving a dotted ribbon
            x=30+(int)(93*f);y=43-(int)(sin(f*M_PI)*20.);tilt=(int)round(-2.*cos(a*.5));
            for(int k=0;k<9;k++)mpNova(c,x-18-7*k,y+9+(int)(7*sin(a+k*.5)),0xffcc79,k%2+1);
            break;
        case 3: // a breaching whale with a fountain and waves
            x=87-(int)(22*f);y=42+(int)(8*cos(a));
            for(int k=-3;k<=3;k++){
                double t=fmod(2*f+.13*abs(k),1.);
                roomRect(c,x-10+(int)(k*7*t),y-16-(int)(21*sin(t*M_PI)),3,4,0x9defff);
            }
            for(int i=0;i<152;i+=3){int q=68+(int)(3*sin(i*.17+a*2));roomRect(c,i,q,3,84-q,0x385b9b);roomRect(c,i,q,3,2,0x8de8fc);}
            break;
        case 4: // orbiting fragments
            tilt=(int)round(2*sin(2*a));
            for(int k=0;k<8;k++)mpNova(c,76+(int)(50*cos(a+k*M_PI/4)),37+(int)(31*sin(a+k*M_PI/4)),mpCharts[k%6].color,3);
            break;
        case 5:
            y=45;
            for(int k=0;k<4;k++){
                double t=fmod(f*1.7+k*.25,1.);
                roomRect(c,90+(int)(t*13),23-(int)(t*19),5,3,0xc6bade);
            }
            mpNova(c,26,17,0xffc056,5);mpNova(c,122,26,0xff9a56,3);break;
    }
    mpDreamStamp(c,page,x,y,scale,tilt);
    if(page==1&&tick>=18&&tick<=21){
        roomRect(c,x-16,y+4,36,9,0x2e2854);
        for(int j=-1;j<=1;j+=2)roomRect(c,x+j*12-3,y+8,8,2,0xffce60);
    }
    if(page==5){
        int warm=(tick/6)%2?0xffeb8f:0xffb356;
        roomRect(c,x-12,y+12,8,8,warm);
        roomRect(c,x-9,y+12,1,8,0xb46240);roomRect(c,x-12,y+15,8,1,0xb46240);
    }
    if(rainbow)for(int j=0;j<6;j++)roomRect(c,16+j*20,79,18,2,mpCharts[(j+tick/3)%6].color);
    return mpRoomSlice(c,0);
}
// Only the visible 44 rows can reach the kitten strip.
static UIImage *mpDreamToken(int page,int tick,const CGPoint tail[6],BOOL rainbow){
    RoomCanvas c={0};
    for(int j=5;j>0;j--){
        int col=rainbow?mpCharts[(tick+j)%6].color:mpCharts[page].color;
        int x=(int)round(tail[j].x),y=(int)round(tail[j].y)-4-j;
        mpNova(&c,x,y,col,j<3?2:1);
    }
    int x=mpClamp(round(tail[0].x),9.,142.);
    int y=mpClamp(round(tail[0].y)-16.-3.*sin(tick*.6),47.,76.);
    mpDreamStamp(&c,page,x,y,1,0);
    mpNova(&c,x-9,y-4,0xffeb86,1+tick%2);
    return mpRoomSlice(&c,40);
}
