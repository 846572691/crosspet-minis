// Four toys, 12 small cached cels each. Only the middle 152x44 band has ink.
static UIImage *mpToyImage(int kind,int phase){
    static UIImage *frames[4][12];
    // Normalise both indices before they touch the table: a negative kind or
    // phase must wrap into range instead of reading outside frames[][].
    kind=((kind%4)+4)%4;phase=((phase%12)+12)%12;
    if(frames[kind][phase])return frames[kind][phase];
    RoomCanvas a={0};RoomCanvas *c=&a;
    const unsigned ink[]={0x392845,0x76516a,0xfff7cd,0xffc44f,0xf46c59,0x59ded4,0x3785ad,0xa583db};
    const double angle=phase*M_PI/6.;
    // Transparent stage: keep the room and the selected light visible.
    int base=kind==0?7:kind==1?3:129;
    roomRect(c,base,79,kind==1?39:17,1,ink[0]);
    if(kind==0){
        // Plus sign grows into a two-tone pinwheel.
        roomRect(c,13,58,4,21,ink[0]);roomRect(c,14,59,2,19,ink[3]);
        roomRect(c,8,77,14,3,ink[0]);roomRect(c,9,77,12,1,ink[2]);
        for(int i=0;i<4;i++){
            double t=angle+i*M_PI_2;
            for(int d=10;d>=1;d--)for(int w=0;w<=d/2;w++){
                int x=14+round(cos(t)*d-sin(t)*w),y=55+round(sin(t)*d+cos(t)*w);
                roomRect(c,x-1,y-1,3,3,ink[0]);
            }
            for(int d=10;d>=1;d--)for(int w=0;w<=d/2;w++){
                int x=14+round(cos(t)*d-sin(t)*w),y=55+round(sin(t)*d+cos(t)*w);
                roomRect(c,x,y,1,1,ink[w==0?2:i%2?4:5]);
            }
        }
        roomRect(c,13,54,4,4,ink[3]);roomRect(c,14,55,2,2,ink[2]);
    }else if(kind==1){
        // A slash-shaped chute with a climbing ladder and a rolling ball.
        for(int i=0;i<2;i++)roomRect(c,29+8*i,56,3,23,ink[0]);
        for(int i=0;i<4;i++)roomRect(c,30,59+i*5,9,2,ink[3]);
        for(int i=0;i<26;i++){
            int y=75-i*3/4;
            roomRect(c,4+i,y,3,5,ink[0]);roomRect(c,4+i,y+1,2,2,ink[5]);
        }
        roomRect(c,29,56,11,2,ink[2]);
        int x=26-phase*2,y=70-(x-4)*3/4;
        furnPaint(c,ink,x,y,".000.\n04330\n04230\n04440\n.000.");
    }else if(kind==2){
        furnPaint(c,ink,132,52,"...00000...\n..0255550..\n..0566660..\n..0255550..\n..0566660..\n..0255550..\n0.0566660.0\n0..00000..0\n00.......00\n.000...000.\n...00000...");
        roomRect(c,136,63,3,15,ink[0]);roomRect(c,137,63,1,15,ink[2]);roomRect(c,131,77,13,3,ink[0]);
        for(int i=0;i<3;i++){
            int v=(phase+4*i)%12,x=117+i*10+(int)(2*sin(angle+i)),y=50-v;
            furnPaint(c,ink,x,MAX(40,y),i%2?"..4444\n..4..4\n..4..4\n444.44\n44..44":"..333\n..3.3\n..3..\n333..\n33...");
        }
    }else{
        // Up-arrow launcher sends a little folded paper plane across the room.
        furnPaint(c,ink,131,61,".....00.....\n....0330....\n...032230...\n..03222230..\n.0333223330.\n000032230000\n...032230...\n...033330...\n....0000....");
        roomRect(c,131,73,12,5,ink[0]);roomRect(c,132,74,10,2,ink[4]);
        int x=133-9*phase,y=57-(int)(14*sin(phase*M_PI/12.));
        for(int j=0;j<3;j++)roomRect(c,x+18+j*5,y+4+j,3,1,ink[3]);
        furnPaint(c,ink,x,y,"..............00\n..........000020\n......000022220.\n..000022222220..\n0022222225550...\n..0055555550....\n....0066550.....\n......0600......\n......00........");
    }
    return frames[kind][phase]=mpRoomSlice(c,40);
}
