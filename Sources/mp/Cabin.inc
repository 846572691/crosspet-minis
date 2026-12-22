// 64 pt native chips, 8 pt gutter, 16 pt inset, 6 pt close-button
// overhang. Never enumerate thumbnails. Empty bays are transparent too.
static void mpGallery(uint8_t *p,int x,int y,int w,int rows,int head){
    int edge=MIN(x,w-1-x),k=y-14,col=(x-12)/72,n=(w-24)/72;
    if(edge<10)return;
    int a=x-16-72*col,b=k>=68?k-72:k;
    unsigned c=0;
    if(!rows){ // Scrolling/mixed grid: frame only the stationary jambs.
        if(edge>=12&&y<head-15){memset(p,0,4);return;}
        c=edge<=11?0xe2ad62:y==head-15?0xffdf9b:0x854434;
    }else if(col<n&&x>=12&&k<rows*72-4){
        if((a>=-1&&a<=64&&b>=-1&&b<=64)||(a>=47&&b>=-8&&b<=17)||
           (col&&a==-4&&b>=-8&&b<=17)||(rows==2&&k>=64&&k<68&&(a>=47||(col&&a==-4)))){memset(p,0,4);return;}
        int d=MIN(MIN(a,63-a),MIN(b,63-b));
        if(d>=-4)c=d==-4?0x39202a:d==-3?0xba7047:0xffd993;
        if(b<=-2&&b>=-8&&abs(a-31)<=6)c=abs(a-31)>4?0x542332:b==-3?0xffecad:b==-5?0x833d24:0xf29a50;
        if((a==-2||a==65)&&(b==25||b==26||b==37||b==38))c=0x903d28;
    }else if(col==n&&a==-4&&b>=-8&&b<=17){memset(p,0,4);return;}
    if(rows&&y>=head-16)c=y==head-16?0xffd897:y==head-15?0xd08052:y>=head-11?0x371d2c:x%24==4?0xe2a65e:0x814132;
    if(c){p[0]=c>>16;p[1]=c>>8;p[2]=c;p[3]=255;}
}
// One pass at point resolution, below native labels, selection, IME and tools.
static void mpCabinPixel(uint8_t *px,int x,int y,int w,int h,int rail,const MPPanToolDisk tools[4],int theme,BOOL lit,BOOL dark){
    static const unsigned palette[3][6]={
        {0x382433,0x86504a,0xc48056,0xffce86,0x448583,0x9fd09b},
        {0x382334,0x794457,0xc47776,0xffc99f,0x835783,0xe6a9bd},
        {0x19213d,0x403e64,0x797ba1,0xf8cf8e,0x386589,0x9dcde0}
    };
    const unsigned *c=palette[theme>=0&&theme<3?theme:0];
    int edge=MIN(x,w-1-x),u=x%24,v=h-1-y;
    int ink=-1;
    if(y<rail){
        // Matte damask; no bright marks or furniture inside writing bounds.
        int r=(y+3)%16, d=abs((x+8*((y+3)/16%2))%16-8);
        int flower=(abs(r-7)+d==2)||(r==10&&!d);
        unsigned base=dark?mpPanoramaMix(0x161721,c[1],lit?57:34):mpPanoramaMix(0xfffaf2,c[2],28);
        unsigned rgb=mpPanoramaMix(base,dark?c[3]:c[1],flower?22:d==0?6:0);
        px[0]=rgb>>16;px[1]=rgb>>8;px[2]=rgb;px[3]=255;
        // Scalloped fabric valance, gold fringe and paired leaf stitches.
        int hem=8+MIN(u,23-u)/3;
        if(y<=hem)ink=y<=2?0:y==3?2:y==hem?3:y==hem-1?0:u%6<2?1:4;
        if(y==6&&(u==10||u==14))ink=5;
        if(y==7&&u>=11&&u<=13)ink=3;
        if(edge<10&&y>10){
            int k=(y-10)%14;
            ink=edge<4?0:edge==4?2:edge==5?1:-1;
            if((edge==6&&k<9)||(edge==7&&k>=9))ink=4;
            if((edge==8&&k>=3&&k<=5)||(edge==9&&k==3)||(edge==5&&k==9))ink=5;
            if(k==12&&edge>=6&&edge<=8)ink=3;
        }
    }else if(edge<104){
        int i=x<w/2?(x<52?0:1):(x<w-57?2:3);
        int a=x-(int)tools[i].x,b=y-(int)tools[i].y,d=abs(a),t=abs(b);
        // Each original symbol is the face of a different piece of furniture.
        ink=edge%12==0?0:edge%12==1?1:-1;
        if(i==0){ // first-aid chest: brass handle, corner straps and latch
            if(d<=22&&t<=21)ink=d==22||t==21?0:t==20?3:d>=17?2:1;
            if(b<=-22&&b>=-26&&d<=10)ink=d>=8||b<=-25?3:0;
            if(d>=15&&d<=19&&t>=14&&t<=18)ink=d==17&&t==16?0:3;
            if(d<=5&&b>=21&&b<=24)ink=d==5||b==24?0:3;
        }else if(i==1){ // diagonal slide, ladder and two wheels
            if(d<=21&&t<=21&&a+b>=-3)ink=a+b>26?4:a+b>20?5:0;
            if(a>=14&&a<=22&&t<=21)ink=a==14||a==22?3:(b+21)%5<2?5:0;
            if(b<=-17&&b>=-25&&a>=6&&a<=20)ink=((a/3+b/3)&1)?3:4;
            if(b>=10&&b<=20&&abs(a+b)<=3)ink=a+b<0?5:4;
            if(b>=20&&b<=24&&d<=20)ink=b==20?3:1;
            if(abs(d-13)+abs(b-23)<=4)ink=abs(d-13)+abs(b-23)<2?3:0;
            if(abs(a+16)+abs(b+17)<=5)ink=abs(a+16)+abs(b+17)<4?5:0;
        }else if(i==2){ // studio mic on a yoke, stereo level meters
            if(t<18&&d<=24&&d>=19)ink=(b+18)%4==0?0:b< -8?3:b<4?5:4;
            if(t<17&&d==24)ink=0;
            if(b>=-26&&b<=-16&&d>=13&&d<=21){
                if(d==17||d==18||(b<=-24&&d>=17)||(b>=-19&&d<=17))ink=a<0?5:3;
            }
            if(b>12&&b<24&&d<=21&&b+d/2>=21)ink=b+d/2<25?3:0;
            if(b>=22&&b<=26&&d<=(b<25?3:14))ink=b==26?0:2;
        }else{ // launch pod with fins, pointed nose and exhaust
            if(d<=22&&b>=-28+d/2&&b<=19)ink=b<-25+d/2?3:d>19?0:2;
            if(d>=13&&d<=23&&b>=9&&b<=23&&d-b<=7)ink=d-b>=5?3:4;
            if(b>=22&&b<=27&&abs(d-8)<=27-b)ink=b>=25?2:3;
        }
    }else if(v<10){
        int join=(x+(v<5?14:0))%31;
        ink=!join||v==4||v<2?0:v==9||v==3?2:1;
    }else if(y<=rail+4){
        ink=y==rail||y==rail+4?0:y==rail+1?2:1;
    }
    if(ink<0)return;
    unsigned rgb=lit?c[ink]:mpPanoramaMix(c[ink],0x161d34,63);
    px[0]=rgb>>16;px[1]=rgb>>8;px[2]=rgb;px[3]=255;
}
