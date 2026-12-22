/* Inline room only. Include after RoomCanvas and RR/RP are defined, before
   their #undefs. Paint into the empty canvas, then call roomFurniture(). */
typedef struct {
    unsigned wall, shade, glow, trim, plank;
    unsigned recess, frame, rim, cloth, fold, hem, brass;
} MPInlineWallInk;

static unsigned mpInlineMix(unsigned a, unsigned b, int n, int d)
{
    if (n <= 0) return a;
    if (n >= d) return b;
    unsigned rgb = 0;
    for (int s = 0; s <= 16; s += 8)
        rgb |= ((((a >> s) & 255) * (d - n) + ((b >> s) & 255) * n + d / 2) / d) << s;
    return rgb;
}

static unsigned mpInlineTone(unsigned rgb, int lit)
{
    return lit ? rgb : mpInlineMix(rgb, 0x171f33, 6, 16);
}

static int mpInlineAbs(int x) { return x < 0 ? -x : x; }

#include "Seasons.inc"
static __thread int mpInlineSkyOverride=-1;

static void mpInlineSurfaces(RoomCanvas *c, const MPInlineWallInk *p, int lit, int top)
{
    for (int y = top; y < 84; ++y) for (int x = 0; x < 152; ++x) {
        unsigned rgb;
        int dx = mpInlineAbs(x - 67);
        if (y < 72) {
            rgb = mpInlineMix(p->wall, p->shade, dx + (y - top) / 2, 174);
            /* Tight falloff centered on the existing floor lamp's shade. */
            if (lit) rgb = mpInlineMix(rgb, p->glow,
                37 - mpInlineAbs(x - 31) - 2 * mpInlineAbs(y - 51), 76);
            /* Staggered, low-contrast embossed sprigs; the negative space is deliberate. */
            int r = (y + 1) % 12;
            int u = mpInlineAbs((x + 6 * (((y + 1) / 12) % 2)) % 12 - 6);
            if ((r == 4 && u == 0) || (r == 5 && u == 1) || (r == 6 && u == 0))
                rgb = mpInlineMix(rgb, p->rim, 2, 13);
            else if (r == 7 && u == 0) rgb = mpInlineMix(rgb, p->shade, 1, 5);
        } else if (y < 76) {
            /* Baseboard: bevel and contact shadow, no bright perimeter stroke. */
            rgb = y == 73 ? mpInlineMix(p->trim, p->rim, 2, 9) : p->trim;
            rgb = mpInlineMix(rgb, p->shade, dx + (y == 75 ? 77 : y == 72 ? 42 : 0), 210);
        } else {
            int q = x + (y < 79 ? 6 : 19), u = q % 27;
            rgb = mpInlineMix(p->plank, p->shade, dx + 8 * (83 - y) + 5 * (q / 27 % 3), 220);
            if (u == 0 || y == 79) rgb = mpInlineMix(rgb, p->recess, 3, 8);
            else if ((y == 77 && u >= 3 && u <= 12) || (y == 81 && u >= 4 && u < 15))
                rgb = mpInlineMix(rgb, p->rim, 1, 11);
            else if (y == 80 + (q / 27 % 2) && u >= 18 && u <= 22)
                rgb = mpInlineMix(rgb, p->recess, 1, 4);
        }
        RP(x, y, mpInlineTone(rgb, lit));
    }
}

static void mpInlineView(RoomCanvas *c, int theme, int y, int h)
{
    /* Sky, horizon, two receding silhouettes and the celestial motif.
       Exterior inks intentionally do not take a `lit` argument. */
    int sky=mpInlineSkyOverride>=0?mpInlineSkyOverride:mpSky(),phase=sky%4;
    theme=phase==0?3:phase-1;
    static const unsigned view[4][5] = {
        {0x54899e, 0xaccdc2, 0x729e8c, 0x477c70, 0xf3dba4},
        {0x875a82, 0xeead8d, 0xa26a7c, 0x704f68, 0xffd4a0},
        {0x162353, 0x5968aa, 0x3c4a71, 0x2d3858, 0xfff5c0},
        {0xb390d2, 0xffddae, 0xae86ae, 0x775888, 0xfff9cf},
    };
    const unsigned *v = view[theme];
    for (int j = 0; j < h; ++j) RR(47, y + j, 41, 1, mpInlineMix(v[0], v[1], j, h - 1));
    int r = h >= 13 ? 3 : 2, limit = r * r + r - 1;
    int cy = y + (theme == 1 ? h - r - 4 : h >= 13 ? 5 : 2);
    if (cy < y + r) cy = y + r;
    for (int j = -r; j <= r; ++j) for (int i = -r; i <= r; ++i) {
        if (i*i + j*j > limit) continue;
        if (theme == 2 && (i-2)*(i-2) + (j+1)*(j+1) < limit) continue;
        RP(78 + i, cy + j, j == r ? mpInlineMix(v[4], v[1], 1, 4) : v[4]);
    }
    if (theme == 2) {
        static const uint8_t stars[][2] = {{53,3},{56,10},{59,1},{61,6},{64,11},{71,3},{72,10},{83,2},{84,7}};
        for (unsigned k = 0; k < sizeof stars / sizeof stars[0]; ++k) {
            int sy = y + 1 + stars[k][1] * (h - 3) / 15;
            RP(stars[k][0], sy, k % 3 ? 0x91a3c9 : 0xd9cfba);
        }
        if (h >= 13) {
            int sy = y + h / 3;
            RR(53, sy, 3, 1, 0x8d9cbb);
            RR(54, sy - 1, 1, 3, 0x8d9cbb);
            RP(54, sy, 0xeee0ba);
        }
    } else {
        const unsigned cloud = theme == 1 ? 0xd3a1a3 : 0xd5e3d8;
        const int q = y + h / 2;
        if (theme == 0) RR(55, q - 2, 4, 1, cloud);
        RR(53, q - 1, 9, 1, cloud);
        RR(51, q, 12, 1, mpInlineMix(cloud, v[1], 1, 3));
        if (h >= 13) {
            RR(70, y + 2, theme == 1 ? 12 : 5, 1, mpInlineMix(cloud, v[0], 1, 3));
            RR(56, q + 3, 5, 1, mpInlineMix(cloud, v[1], 1, 2));
        }
    }
    static const uint8_t ridge[2][21] = {
        {2,3,4,4,5,6,5,4,4,3,2,2,3,4,4,5,7,6,4,3,2},
        {1,1,2,3,3,2,2,1,1,1,2,2,1,1,2,3,3,4,3,2,2},
    };
    for (int i = 0; i < 41; ++i) {
        int far = 1 + ridge[0][i / 2] * h / 28, near = (ridge[1][i / 2] * h + 13) / 24;
        RR(47 + i, y + h - far, 1, far, v[2]);
        if (near) RR(47 + i, y + h - near, 1, near, v[3]);
    }
    if (theme == 2 && h >= 13) {
        RP(59, y + h - 2, 0x9b8782);
        RP(76, y + h - 1, 0xae927d);
        RP(80, y + h - 2, 0x9b8782);
    }
    mpOrchard(c,y,h,sky);
}

static void mpInlineWindow(RoomCanvas *c, const MPInlineWallInk *p, int theme, int lit, int y, int sill)
{
    unsigned dark = mpInlineTone(p->recess, lit), frame = mpInlineTone(p->frame, lit);
    unsigned rim = mpInlineTone(p->rim, lit), shade = mpInlineTone(p->shade, lit);
    RR(45, y + 2, 48, sill - y, shade);
    RR(44, y, 47, sill - y, dark);
    RR(45, y + 1, 45, sill - y - 1, frame);
    mpInlineView(c, theme, y + 2, sill - y - 2);
    RR(66, y + 2, 2, sill - y - 2, dark);
    RR(67, y + 2, 1, sill - y - 2, mpInlineMix(frame, rim, 1, 3));
    RR(47, y + 1, 41, 1, mpInlineMix(frame, rim, 1, 3));

    /* Pleats taper to the brass ties, then flare towards the sill. */
    const int span = sill - y - 1, tie = span * 3 / 5;
    unsigned cloth = mpInlineTone(p->cloth, lit), fold = mpInlineTone(p->fold, lit);
    unsigned hem = mpInlineTone(p->hem, lit), brass = mpInlineTone(p->brass, lit);
    for (int s = 0; s < 2; ++s) {
        int x0 = s ? 91 : 43, dir = s ? -1 : 1;
        for (int j = 0; j < span; ++j) {
            int w = j <= tie ? 9 - 5*j/tie : 4 + 3*(j-tie)/(span-1-tie);
            for (int i = 0; i < w; ++i) {
                unsigned ink = i == 0 ? dark : i == w - 1 ? hem : i == 2 || (i == 5 && w > 7) ? fold : cloth;
                RP(x0 + dir*i, y + 1 + j, ink);
            }
        }
        RR(s ? 88 : 43, y + 1 + tie, 4, 1, brass);
        RP(x0 + dir, y + 2 + tie, mpInlineMix(brass, dark, 1, 3));
    }
    RR(42, y - 1, 51, 1, frame);
    RP(41, y, dark); RP(93, y, dark);
    RP(42, y - 1, brass); RP(92, y - 1, brass);
    RR(42, sill, 51, 1, mpInlineMix(frame, rim, 1, 2));
    RR(42, sill + 1, 51, 1, frame);
    RR(44, sill + 2, 47, 1, dark);
}

static void mpInlineDetails(RoomCanvas *c, const MPInlineWallInk *p, int lit, int top)
{
    unsigned dark = mpInlineTone(p->recess, lit), frame = mpInlineTone(p->frame, lit);
    unsigned rim = mpInlineTone(p->rim, lit);
    /* In the short crop the bookcase already meets the top. Give the little
       orange portrait the free wall over the tea table instead. */
    int x = top == 40 ? 103 : 9, y = top == 40 ? 44 : top == 30 ? 31 : 28;
    if (y >= top + 2) {
        RP(x + 5, y - 2, rim);
        RR(x + 4, y - 1, 3, 1, frame);
    }
    RR(x + 1, y + 2, 11, 8, dark);
    RR(x, y, 11, 9, frame);
    RR(x + 1, y + 1, 9, 7, rim);
    RR(x + 2, y + 2, 7, 5, mpInlineTone(mpInlineMix(p->shade, p->fold, 1, 2), lit));
    unsigned orange = mpInlineTone(0xd68b61, lit);
    RR(x + 5, y + 3, 2, 1, mpInlineTone(0x86a276, lit));
    RR(x + 3, y + 4, 5, 2, orange);
    RR(x + 4, y + 6, 3, 1, mpInlineMix(orange, dark, 1, 5));
    RP(x + 4, y + 5, dark); RP(x + 6, y + 5, dark);
    RP(x + 3, y + 4, mpInlineTone(0xe4af7c, lit));
    if (top == 40) return;

    /* A muted clock and a macramé hanger, clear of the CRT antenna. */
    int cy = top == 22 ? 34 : 39;
    unsigned dial = mpInlineMix(rim, frame, 1, 3);
    for (int j = -4; j <= 4; ++j) for (int i = -4; i <= 4; ++i) {
        int d = i*i + j*j;
        if (d <= 19) RP(107 + i, cy + j, d <= 10 ? dial : j <= 0 ? frame : dark);
    }
    RR(107, cy - 2, 1, 3, dark);
    RP(108, cy + 1, dark); RP(107, cy, mpInlineTone(p->brass, lit));

    int hook = top + 2, pot = top == 22 ? 33 : 36;
    unsigned cord = mpInlineMix(rim, frame, 1, 2);
    for (int j = hook; j <= pot + 3; ++j) {
        int spread = 5 * (j - hook) / (pot + 3 - hook);
        RP(137 - spread, j, cord); RP(137 + spread, j, cord);
    }
    unsigned leaf = mpInlineTone(0x608675, lit), vine = mpInlineTone(0x375d57, lit);
    unsigned bud = mpInlineTone(0x87a381, lit);
    RR(131, pot + 1, 13, 3, vine);
    RR(133, pot, 3, 2, leaf); RR(138, pot - 1, 3, 3, leaf);
    RR(142, pot + 1, 3, 2, leaf); RP(134, pot, bud); RP(139, pot - 1, bud);
    RR(131, pot + 3, 13, 1, rim);
    RR(132, pot + 4, 11, 1, frame);
    RR(133, pot + 5, 9, 2, frame);
    RR(134, pot + 7, 7, 1, dark);
    RR(130, pot + 3, 1, 5, vine); RP(129, pot + 5, leaf); RP(130, pot + 7, leaf);
    RR(144, pot + 3, 1, 5, vine); RP(145, pot + 4, leaf); RP(144, pot + 8, leaf);
}

static void mpInlineWall(RoomCanvas *c, int theme, int lit, int top)
{
    static const MPInlineWallInk ink[3] = {
        {0x72564b,0x3b3038,0xa07853,0x685049,0x624333,0x3e2d34,0x886558,0xb89977,0x3e665e,0x62857a,0x8ba08b,0xba986a},
        {0x755363,0x412d3e,0x9c685e,0x704653,0x623e47,0x432c3b,0x916674,0xba8d90,0x764557,0x9a596e,0xb77482,0xc8a185},
        {0x394967,0x1c243b,0x725a59,0x3f3d57,0x483349,0x1d253b,0x546286,0x7c89a9,0x343f66,0x505f8a,0x7181aa,0xa28870},
    };
    if (top != 22 && top != 30 && top != 40) return;
    if (theme < 0 || theme > 2) theme = 0;
    const MPInlineWallInk *p = &ink[theme];
    mpInlineSurfaces(c, p, lit, top);
    /* Reframe the window in world coordinates, not a taller picture's crop.
       The compact sill sits just above the back of the sofa (y=51). */
    mpInlineWindow(c, p, theme, lit, top + (top == 40 ? 1 : top == 30 ? 3 : 5),
                   top == 40 ? 50 : top == 30 ? 49 : 48);
    mpInlineDetails(c, p, lit, top);

    /* Fade into the host, never draw a border. Feather only the background:
       roomFurniture() is drawn afterwards, so every furniture pixel is crisp. */
    static const uint8_t edge[8] = {0,25,61,107,157,199,230,248};
    static const uint8_t cap[5] = {28,91,158,210,241};
    static const uint8_t shortCap[5] = {36,128,201,243,255};
    for (int y = top; y < 84; ++y) {
        int j = y - top;
        int aY = j < 5 ? (top == 40 ? shortCap[j] : cap[j]) : y == 83 ? 96 : y == 82 ? 194 : y == 81 ? 241 : 255;
        for (int x = 0; x < 152; ++x) {
            int d = (x < 76 ? x : 151 - x) - (j < 3 ? 3 - j : 0);
            int a = ((d < 0 ? 0 : d < 8 ? edge[d] : 255) * aY + 127) / 255;
            uint8_t *px = c->rgba[y][x];
            if (a != 255) {
                for (int k = 0; k < 3; ++k) px[k] = (px[k] * a + 127) / 255;
                px[3] = (uint8_t)a; /* CGImage uses PremultipliedLast. */
            }
        }
    }
}
