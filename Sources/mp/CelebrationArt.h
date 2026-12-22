#pragma once
// 152x44 non-interactive celebration strip. Frames are cached once per process.
static UIImage *mpCelebrationFrames[2][24];
// Host memory-warning handler (purgeFrames) clears this bounded strip cache;
// frames are rebuilt lazily on the next celebration.
void mpCelebrationClearCache(void);
void mpCelebrationClearCache(void){
    for(int b=0;b<2;b++)for(int i=0;i<24;i++)mpCelebrationFrames[b][i]=nil;
}
static UIImage *mpCelebrationFrame(int phase, BOOL reduced){
    int slot=reduced?0:(phase%24+24)%24;
    int bank=reduced?1:0;
    if(mpCelebrationFrames[bank][slot])return mpCelebrationFrames[bank][slot];
    RoomCanvas c={0};
    const int colors[]={0xff8ca8,0x7ff2e1,0xffd477,0xe6b3ff,0x88d8ff,0xffb477};
    if(reduced){
        for(int x=12;x<145;x+=22)mpNova(&c,x,58,colors[(x/22)%6],3);
        for(int x=0;x<152;x+=19)roomRect(&c,x,80,14,2,colors[(x/19)%6]);
    }else{
        int p=slot;
        for(int burst=0;burst<3;burst++){
            int cx=25+burst*51,cy=52+(burst%2)*10;
            int radius=3+(p+burst*3)%9;
            for(int ray=0;ray<8;ray++){
                double a=ray*M_PI/4.;
                int x=cx+(int)round(cos(a)*radius),y=cy+(int)round(sin(a)*radius);
                mpNova(&c,x,y,colors[(burst+p/4)%6],1+(p+ray)%2);
                if(radius>5)roomRect(&c,cx+(int)round(cos(a)*(radius-3)),cy+(int)round(sin(a)*(radius-3)),1,1,colors[(burst+p/4)%6]);
            }
            mpNova(&c,cx,cy,0xfff6d0,1);
        }
        for(int i=0;i<12;i++){
            int x=(i*29+p*5)%152,y=43+(i*11+p*3)%37;
            roomRect(&c,x,y,2+(i%3),1,colors[(i+p/3)%6]);
        }
        for(int x=0;x<152;x+=19)roomRect(&c,(x+p*2)%152,81,10,1,colors[(x/19+p)%6]);
    }
    return mpCelebrationFrames[bank][slot]=mpRoomSlice(&c,40);
}
