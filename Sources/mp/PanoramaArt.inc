/* Composer extension only. The caller composites the 152 x 84 room and
   owns the corner clip, placeholder/control cutouts, and image cache. */
#include <stdint.h>

typedef struct {
    unsigned wall, shade, glow, trim, wood, recess, rim;
    unsigned paper, bounce;
} MPPanoramaInk;

static inline int mpPanoramaAbs(int v) { return v < 0 ? -v : v; }

static inline int mpPanoramaMod(int v, int d)
{
    int r = v % d;
    return r < 0 ? r + d : r;
}

/* Smoothstep in Q8; all call sites have small positive spans. */
static inline int mpPanoramaEase(int v, int span)
{
    if (v <= 0) return 0;
    if (v >= span) return 256;
    int t = v * 256 / span;
    return (t * t * (768 - 2 * t) + 32768) >> 16;
}

static inline unsigned mpPanoramaMix(unsigned a, unsigned b, int weight)
{
    if (weight <= 0) return a;
    if (weight >= 256) return b;
    unsigned rgb = 0, u = (unsigned)weight;
    for (unsigned s = 0; s < 24; s += 8) {
        unsigned c = (((a >> s) & 255u) * (256u-u) + ((b >> s) & 255u) * u + 128u) >> 8;
        rgb |= c << s;
    }
    return rgb;
}

static void mpPanoramaArt(uint8_t *bytes, int w, int h, int theme, int lit, int dark, int firstRow)
{
    /* Ink anchors follow InlineWall.inc. Paper and the secondary bounce
       distinguish oat linen, dusty rose plaster and moonlit slate. */
    static const MPPanoramaInk inks[3] = {
        {0x72564b,0x3b3038,0xa07853,0x685049,0x624333,0x3e2d34,0xb89977,0xf0e8df,0xa38f72},
        {0x755363,0x412d3e,0x9c685e,0x704653,0x623e47,0x432c3b,0xba8d90,0xefe4e8,0xa88c9c},
        {0x394967,0x1c243b,0x725a59,0x3f3d57,0x483349,0x1d253b,0x7c89a9,0xe7e9f0,0x7587a3}
    };
    if (!bytes || w < 316 || w > 700 || h < 76 || h > 700) return;
    const MPPanoramaInk *p = &inks[theme >= 0 && theme < 3 ? theme : 0];
    const int origin = (w - 152) / 2, floor = h - 10;
    const int span = w - 28, lamps = span / 10;
    const unsigned neutral = dark ? mpPanoramaMix(0x212127,p->rim,68) : mpPanoramaMix(p->paper,p->rim,48);
    const unsigned wall = lit ? p->wall : mpPanoramaMix(p->wall, 0x171f33, 96);
    const unsigned shade = lit ? p->shade : mpPanoramaMix(p->shade, 0x171f33, 96);
    const unsigned rim = lit ? p->rim : mpPanoramaMix(p->rim, 0x171f33, 96);
    const unsigned trim = lit ? p->trim : mpPanoramaMix(p->trim, 0x171f33, 96);
    const unsigned wood = lit ? p->wood : mpPanoramaMix(p->wood, 0x171f33, 96);
    const unsigned recess = lit ? p->recess : mpPanoramaMix(p->recess, 0x171f33, 96);

    for (int y = firstRow; y < h; ++y) {
        int dy = y - floor, worldY = dy + 76;
        int settle = mpPanoramaEase(y-25, floor-29);
        int sprigY = mpPanoramaMod(worldY+1, 12);
        int stagger = mpPanoramaMod(worldY+1, 24) >= 12 ? 6 : 0;
        int grain = mpPanoramaEase(y-24, 18);
        int topFade = mpPanoramaEase(22-y, 14);
        for (int x = 0; x < w; ++x) {
            int v = x - origin, d = mpPanoramaAbs(v-67);
            int left = x < w/2, edge = left ? x : w-1-x;
            int outside = v < 0 ? -v : v > 151 ? v-151 : 0;
            int join = mpPanoramaEase(76-outside, 76);
            int weight = (join * settle + 128) >> 8;
            if (d > 105) d = 105;
            unsigned rgb;
            if (dy < -4) {
                int drop = worldY > 22 ? (worldY-22)/2 : 0;
                rgb = mpPanoramaMix(wall, shade, (d+drop)*256/174);
                /* Staggered embossing in the room's own x/y phase. Keep
                   the upper typing area quieter than the bottom plaster. */
                int u = mpPanoramaAbs(mpPanoramaMod(v+stagger,12)-6);
                if ((sprigY == 4 && !u) || (sprigY == 5 && u == 1) || (sprigY == 6 && !u))
                    rgb = mpPanoramaMix(rgb, rim, (25*grain+128)>>8);
                else if (sprigY == 7 && !u)
                    rgb = mpPanoramaMix(rgb, shade, (42*grain+128)>>8);
                /* Broad, very low-relief repeats between the little sprigs. */
                int fold = mpPanoramaAbs(mpPanoramaMod(v+9, 36)-18);
                rgb = mpPanoramaMix(rgb, shade, (fold*grain+256)>>9);
            } else if (dy < 0) {
                /* Four rows match y=72...75 in the inset: cap, bevel, board,
                   contact shadow. No bright line continuing around the card. */
                int rail = dy == -3 ? 50 : 0;
                int shadow = dy == -1 ? 77 : dy == -4 ? 42 : 0;
                rgb = mpPanoramaMix(mpPanoramaMix(trim,rim,rail), shade, (d+shadow)*256/210);
            } else {
                /* Two staggered courses, same joints as the center floor.
                   Growth in course thickness and a lighter front imply depth. */
                int j = dy > 7 ? 7 : dy, q = v+(j < 3 ? 6 : 19);
                int u = mpPanoramaMod(q,27), board = (q-u)/27;
                int run = mpPanoramaMod(board,3), knot = mpPanoramaMod(board,5);
                rgb = mpPanoramaMix(wood, shade, (d+8*(7-j)+5*run)*256/220);
                if (!u || j == 3 || dy >= 8)
                    rgb = mpPanoramaMix(rgb, recess, j == 3 || !u ? 92 : 64);
                else if ((j == 1 && u >= 3 && u <= 11+knot) ||
                         (j == 5 && u >= 4+knot && u < 16))
                    rgb = mpPanoramaMix(rgb, rim, 18);
                else if (j == 4+run%2 && u >= 17+knot && u <= 23)
                    rgb = mpPanoramaMix(rgb, recess, 48);
            }

            /* Matte pigment on the host, not a fully opaque replacement.
               Thickest at the lower center; controls sit in the quieter wings. */
            int material = dark ? 100 : 48;
            int depth = dark ? 132 : 108;
            int lift = dy >= -4 ? 19 : 0;
            rgb = mpPanoramaMix(neutral, rgb, material+((depth*weight+128)>>8)+lift);
            // Continuous crown molding and floor across the furniture bay.
            // The mask, not this ink, keeps native control pixels untouched.
            if(y>=3&&y<=11){
                int sheen=(y==5||y==10)?58:25;
                rgb=mpPanoramaMix(rgb,dark?p->rim:p->paper,sheen);
            }else if(y>=37&&dy<0&&outside>0){
                int wing=mpPanoramaEase(outside,22);
                int footlight=mpPanoramaEase(42-mpPanoramaAbs(y-51),42);
                int sheen=(wing*footlight+256)>>9;
                rgb=mpPanoramaMix(rgb,dark?p->rim:p->paper,sheen/3);
            }else if(dy>=0){
                rgb=mpPanoramaMix(rgb,dark?p->rim:p->paper,dy==0||dy==5?55:24);
            }
            if (lit && dy < -4) {
                /* Reflections under the existing 10 pt garland, not another
                   wire or set of bulbs. Soft return light down each jamb. */
                if (topFade) {
                    int k = x < 14 ? 0 : x > w-15 ? span : x-14;
                    int lampY = 9+(16*k*(span-k)+span*span/2)/(span*span);
                    int phase = mpPanoramaAbs((k*lamps)%span - span/2);
                    int pool = (span/2-phase)*14/(span/2);
                    int air = mpPanoramaEase(14-mpPanoramaAbs(y-lampY),14);
                    int end = mpPanoramaEase(edge,16);
                    int halo = ((17+pool)*air*end+32768)>>16;
                    rgb = mpPanoramaMix(rgb, dark ? p->glow : 0xffeedc, halo);
                }
                int reach = left ? 33 : 28, peak = left ? 18 : 22;
                int side = mpPanoramaEase(reach-edge,reach) * mpPanoramaEase(34-mpPanoramaAbs(y-peak),34);
                unsigned bounce = dark ? (left ? p->glow : p->bounce) : (left ? 0xffecda : 0xf6edf2);
                rgb = mpPanoramaMix(rgb, bounce, (side*(left ? 31 : 24)+32768)>>16);
            }

            int a = (dark ? 196 : 146) + (((dark ? 43 : 76)*weight+128)>>8);
            if (dy >= -4) a += 12;
            /* Only soften outermost paint, never punch holes or clip corners. */
            int feather = edge < 12 ? 168+7*edge : 256;
            if (y < 2) feather = (feather*(208+24*y)+128)>>8;
            if (dy >= 8) feather = (feather*(dy == 8 ? 176 : 92)+128)>>8;
            a = (a*feather+128)>>8;
            uint8_t *px = bytes + 4*(y*w+x);
            px[0] = (uint8_t)((((rgb>>16)&255u)*(unsigned)a+127u)/255u);
            px[1] = (uint8_t)((((rgb>>8)&255u)*(unsigned)a+127u)/255u);
            px[2] = (uint8_t)(((rgb&255u)*(unsigned)a+127u)/255u);
            px[3] = (uint8_t)a;
        }
    }
}
