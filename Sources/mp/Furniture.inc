/* 152 x 84, one character per pixel. Dots leave the background untouched. */
static void furnPaint(RoomCanvas *c, const unsigned *ink, int x, int y, const char *s)
{
    int col = x;
    for (; *s; ++s) {
        int ch = *s;
        if (ch == '\n') { col = x; ++y; continue; }
        if (ch != '.') {
            int n = ch <= '9' ? ch - '0' : ch <= 'Z' ? ch - 'A' + 10 : ch - 'a' + 36;
            RP(col, y, ink[n]);
        }
        ++col;
    }
}

static void roomFurniture(RoomCanvas *c, int theme, int lit)
{
    /* 0-9 timber, A-G upholstery, H-S fruit & honey, T-Z leaves & sky,
       a-h glass & ceramics, i contact shadow, j-n rug, o-s lamp, t-x cushion. */
    static const unsigned colors[3][60] = {
        {
            0x402639, 0x563044, 0x7d4350, 0x9e5352, 0xc57251, 0xe5955d, 0xf7bc77, 0xffdf9c, 0x995237, 0xffc94b,
            0x195056, 0x206165, 0x288279, 0x42ad92, 0x62c9a4, 0x90e4bc, 0xc6ffcf,
            0x85354c, 0xae414f, 0xd85857, 0xf37863, 0xffab82, 0xffd5a6,
            0x9e5033, 0xc97332, 0xe99735, 0xffbf44, 0xffe479, 0xfff4c3,
            0x1d5344, 0x327448, 0x68ad4a, 0xb1d959,
            0x316190, 0x50acce, 0x9ae2ed,
            0x312840, 0x584b68, 0x83758b, 0xd3bbaf, 0xfffbe3, 0x694a83, 0x9e74ba, 0xe9b9dd,
            0x80505a, 0x813e45, 0xb15244, 0xdc6b48, 0xff9c5c, 0xffdb88,
            0xac5433, 0xe88430, 0xffbd3d, 0xffe666, 0xfffcc7,
            0x974733, 0xdf732c, 0xffa231, 0xffcf51, 0xfff5c3,
        },
        {
            0x382137, 0x502437, 0x682d3f, 0x883748, 0xa3454a, 0xc45b50, 0xe5825b, 0xffbd84, 0x8a4139, 0xffc455,
            0x762c4f, 0x933753, 0xb44865, 0xd7627c, 0xf58c9c, 0xffadac, 0xffddc4,
            0x6c344c, 0x9a3a5a, 0xcd4860, 0xf46b76, 0xff9e92, 0xffd2b4,
            0x995539, 0xbe783a, 0xe89b49, 0xffc35a, 0xffe98a, 0xfff4d1,
            0x1b554b, 0x27816c, 0x61b987, 0xa1dda3,
            0x356a87, 0x56bccb, 0xb8f4e7,
            0x352239, 0x5e415e, 0x93728e, 0xd6b8b3, 0xfff8e4, 0x734476, 0xb077bc, 0xedc1ea,
            0x774155, 0x593448, 0x80445e, 0xb75d75, 0xe1787c, 0xffd393,
            0xac493e, 0xd96542, 0xffab4a, 0xffda7c, 0xfff5c4,
            0xa85445, 0xe49869, 0xffd693, 0xffecb5, 0xfff8da,
        },
        {
            0x211d3b, 0x302141, 0x453053, 0x593759, 0x784963, 0xa35f68, 0xd78470, 0xffb783, 0x994c47, 0xffc252,
            0x262353, 0x343274, 0x424899, 0x5262bb, 0x7189e0, 0x96b2ff, 0xc1dfff,
            0x793d67, 0x9a4668, 0xc0546c, 0xf57776, 0xffaf8c, 0xffd5ab,
            0xa25b40, 0xc1773f, 0xe89b45, 0xffc04d, 0xffe185, 0xfff3c2,
            0x1a4158, 0x1e6372, 0x349d8d, 0x8dd993,
            0x32579c, 0x519bde, 0x99def7,
            0x221f41, 0x3b355f, 0x655f97, 0xb4b5db, 0xfff7e0, 0x704898, 0xab77d7, 0xdfb7f6,
            0x48345a, 0x37274d, 0x5a386e, 0x815296, 0xac75bb, 0xffb379,
            0x9d4f56, 0xd9714a, 0xffaa50, 0xffd876, 0xfff9bb,
            0x3f295e, 0x6a408b, 0x9162bf, 0xc18be2, 0xe9b9ff,
        },
    };
    static const unsigned unlit[3][5] = {
        {0x824646, 0xb36b55, 0xd0966d, 0xe1ad80, 0xf9cf98},
        {0x73334c, 0xa64a5b, 0xc87b78, 0xe39984, 0xffc39c},
        {0x503564, 0x6e4d77, 0x926b91, 0xad86a0, 0xdeb2b2}
    };
    if (theme < 0 || theme > 2) theme = 0;
    unsigned p[60];
    for (int k = 0; k < 60; ++k) {
        unsigned rgb = colors[theme][k];
        if (!lit) {
            /* Cooler ambient light, without moving any silhouettes. */
            unsigned red = (rgb >> 16) * 13 / 16;
            unsigned green = ((rgb >> 8) & 255) * 14 / 16;
            unsigned blue = ((rgb & 255) * 15 + 128) / 16;
            rgb = (red << 16) | (green << 8) | blue;
            if (k >= 50 && k < 55) rgb = unlit[theme][k - 50];
        }
        p[k] = rgb;
    }

    /* Contact shadows, then a woven runner with knotted ends. */
    RR(2, 78, 21, 1, p[44]);
    RR(25, 78, 12, 1, p[44]);
    RR(98, 78, 21, 1, p[44]);
    RR(124, 78, 27, 1, p[44]);
    furnPaint(c, p, 32, 78,
        "....jjjjkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkjjjj....\n"
        "..jkmmmnmmnnmmmmnnmmmmnnmmmmnnmmmmnnmmmmnnmmmmnnmmmmnnmmmmnnmmnmmmkj..\n"
        "nnklmnnllnmmnllnmmnllnmmnllnmmnllnmmnllnmmnllnmmnllnmmnllnmmnllnnmlknn\n"
        ".jmlnnllnlmmlnnlmmlnnlmmlnnlmmlnnlmmlnnlmmlnnlmmlnnlmmlnnlmmlnllnnlmj.\n"
        "nnklmllkllnnllllnnllllnnllllnnllllnnllllnnllllnnllllnnllllnnllkllmlknn\n"
        "...jjjkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkjjj...");

    /* Bookcase: cloth spines, leaning volume, potted cutting, drawer. */
    furnPaint(c, p, 1, 40,
        ".000000000000000000000.\n"
        "07666667666666666666540\n"
        "05555555555555555555430\n"
        ".022222222222222222220.\n"
        ".063111111111111111530.\n"
        ".0631111WW111111111530.\n"
        ".0631KJ1VU111111111530.\n"
        ".0631KI1VU1ZYY11f11530.\n"
        ".0631MI1WU1YX11ghf1530.\n"
        ".0631KI1VU1ZY11gf11530.\n"
        ".0631JI1VU1YX1hg111530.\n"
        ".0631LI1VU1YX1gf111530.\n"
        ".0631KI1WU1ZYhg1111530.\n"
        ".0631IH1UT1XXgf1111530.\n"
        ".057666666666666666650.\n"
        ".042333333333333333330.\n"
        ".063111111111111111530.\n"
        ".0631111WV111111111530.\n"
        ".0631WV1VU111111111530.\n"
        ".0631UVTVU111111111530.\n"
        ".06311UTVWU11111111530.\n"
        ".063111TU1111LLLLK1530.\n"
        ".0631SSSSS111SSSSJ1530.\n"
        ".06311LLL1111JJJJJ1530.\n"
        ".06311KLK111ZZZZY11530.\n"
        ".06311IKI111S77YX11530.\n"
        ".057666666666666666650.\n"
        ".042222222222222222230.\n"
        ".063566666666666665530.\n"
        ".063645555555555544530.\n"
        ".063655555555555554530.\n"
        ".063655552222255554530.\n"
        ".063655529979925554530.\n"
        ".063544442888244443530.\n"
        ".042333333333333332430.\n"
        ".000000000000000000000.\n"
        "..0420...........0420..\n"
        "..0000...........0000..");

    /* Pleated floor lamp with a pull chain. */
    furnPaint(c, p, 24, 42,
        "......000......\n"
        "......090......\n"
        "....0000000....\n"
        "...0psssssr0...\n"
        "...0qsrsrrq0...\n"
        "..0pqsrsrrqp0..\n"
        "..0qssrsrrqq0..\n"
        "..0rsrrsrrqq0..\n"
        ".0prsrssrrqqp0.\n"
        ".0qssrssrrqpq0.\n"
        ".0rsrrssrrqpq0.\n"
        "0oqqpqrrqqpqpo0\n"
        "0prrssssssrrqp0\n"
        ".00000qqq00000.\n"
        "...3.00000.....\n"
        "...8..090......\n"
        "...3..080......\n"
        "...9..090......\n"
        "..090.030......\n"
        "...0..050......\n"
        "......050......\n"
        "......050......\n"
        "......050......\n"
        "......050......\n"
        "......050......\n"
        "......050......\n"
        "......050......\n"
        "......050......\n"
        "......050......\n"
        "......050......\n"
        "......030......\n"
        ".....00900.....\n"
        ".....09530.....\n"
        "...005554300...\n"
        "..06555544320..\n"
        "..00000000000..");

    /* Buttoned two-seat settee. The middle is left clear for the pet. */
    furnPaint(c, p, 41, 51,
        "....00000000000000000000....00000000000000000000....\n"
        "..00FFFFFFFFFFFFFFFFFFFE0000FFFFFFFFFFFFFFFFFFFE00..\n"
        ".0FFGGGGGGGGGGGGGGGFFFFFEDDFFFFFGGGGGGGGGGGGGGFFFE0.\n"
        "0FFEEEEEEEEEEEEEEEEEEEEEDCBDEEEEEEEEEEEEEEEEEEEEEED0\n"
        "0FEEEEEEEEEEEEEEEEEEEEEDDCBDDEEEEEEEEEEEEEEEEEEEEED0\n"
        "0FEDDEDDDDDDDDDDDDDDDDDDDCBDDDDDDDDDDDDDDDDDDDDDDDC0\n"
        "0EEDDDDDDDDDDDDDDDCDDDDDDCBDDDDDDCDDDDDDDDDDDDDDDDC0\n"
        "0EDDDDDCDDDDDDDDDCBCDDDDDCBDDDDDCBCDDDDDDDDDCDDDDDC0\n"
        "0EDDDDDBDDDDDDDDDCACDDDDDCBDDDDDCACDDDDDDDDDBDDDDDC0\n"
        "0EDDDDDEDDDDDDDDDDEDDDDDDBBDDDDDDEDDDDDDDDDDEDDDDDC0\n"
        "0EDDDDDDDDDDDDDDDDDDDDDDDBBDDDDDDDDDDDDDDDDDDDDDDDC0\n"
        "0EDDDDDDDDDDDDDDDDDDDDDDCBBCDDDDDDDDDDDDDDDDDDDDDDC0\n"
        "0DDDDDDDDDDDDDDDDDDDDDDCCBBCCDDDDDDDDDDDDDDDDDDDDDC0\n"
        "0DCCCCCCCCCCCCCCCCCCCCCCBBBBCCCCCCCCCCCCCCCCCCCCCCC0\n"
        "0CBBBBBBBBBBBBBBBBBBBBBBBAABBBBBBBBBBBBBBBBBBBBBBBB0\n"
        "0BAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA0");
    furnPaint(c, p, 42, 67,
        "0BBDEEEEEEEEEEEEEEEEEEEEDDEEEEEEEEEEEEEEEEEEEEDBB0\n"
        "0BBFFGGGGGGGGGGGGGGGGGFFEEFFFFFFFFFFFFFFFFFFFFEBB0\n"
        "0BBEEEEEEEEEEEEEEEEEEEEEDDEEEEEEEEEEEEEEEEEEEEEBB0\n"
        "0BBDDDDDDDDDDDDDDDDDDDDDCCDDDDDDDDDDDDDDDDDDDDDBB0\n"
        "0BBCCCCCCCCCCCCCCCCCCCCCBBCCCCCCCCCCCCCCCCCCCCCBB0\n"
        "0BBBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABBB0\n"
        "0BBCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCBB0\n"
        "0AABBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBAA0\n"
        "00000000000000000000000000000000000000000000000000\n"
        ".06530......................................05420.\n"
        ".0000........................................0000.");

    /* Piped cushions: honey, blossom and moon motifs. */
    furnPaint(c, p, 45, 58,
        ".ttt........\n"
        ".txxtttt....\n"
        ".txwwwwwttt.\n"
        ".twwwwwvvvt.\n"
        ".twvvvvvvvt.\n"
        "tvwvvvvvvvt.\n"
        "tvwvvvvvvut.\n"
        "twvvvvvvvut.\n"
        "tvvvvvvvuut.\n"
        "tuuuuvvvut..\n"
        ".ttttuuuut..\n"
        ".....ttttt..");
    furnPaint(c, p, 77, 58,
        "........HHH.\n"
        "....HHHHMLH.\n"
        ".HHHLLLLLKH.\n"
        ".HLKKKKKKKH.\n"
        ".HLKKKKKKKH.\n"
        ".HLKKKKKKKJH\n"
        ".HKKKKKKKKJH\n"
        ".HKKKKKKKJJH\n"
        ".HJKKKKKJJJH\n"
        "..HJJKKKJJJH\n"
        "..HIIJJHHHH.\n"
        "..HHHHH.....");
    if (theme == 0)
        furnPaint(c, p, 48, 61,
            "..e..\n"
            ".eee.\n"
            "eeOee\n"
            ".eee.\n"
            "..e..");
    if (theme == 1)
        furnPaint(c, p, 48, 61,
            ".J.J.\n"
            "JJJJJ\n"
            "JJJJJ\n"
            ".JJJ.\n"
            "..J..");
    if (theme == 2)
        furnPaint(c, p, 48, 61,
            "..RS.\n"
            ".RS..\n"
            "RS...\n"
            "RS..R\n"
            ".RSR.");
    furnPaint(c, p, 81, 61,
        "..M..\n"
        "..S..\n"
        "MSSSM\n"
        "..S..\n"
        "..M..");

    /* Rolled arms overlap the front corners of the throw pillows. */
    furnPaint(c, p, 39, 63,
        "..00000..\n"
        ".0FFFFF0.\n"
        "0FGGGFEFA\n"
        "0FEEDDDEA\n"
        "0EDDDDDCA\n"
        "0EDDDDDCA\n"
        "0EDDDDDCA\n"
        "0EDDDDDCA\n"
        "0DDDDDDCA\n"
        "0DCCCCCCA\n"
        ".0CCCCBBA\n"
        ".0BBBBBAA\n"
        "..0000000");
    furnPaint(c, p, 86, 63,
        "..00000..\n"
        ".0FFFFF0.\n"
        "AEFGGFFE0\n"
        "ADEEEEED0\n"
        "ACDDDDDC0\n"
        "ACDDDDDC0\n"
        "ACDDDDDC0\n"
        "ACDDDDDC0\n"
        "ACDDDDDC0\n"
        "ABCCCDCC0\n"
        "ABBCCCC0.\n"
        "AABBBBB0.\n"
        "0000000..");

    /* Low tea table with a porcelain service and a curl of steam. */
    furnPaint(c, p, 96, 68,
        "..000000000000000000000..\n"
        ".07666666666666666666650.\n"
        "0777777777666666676666550\n"
        "0655555445555555555444430\n"
        ".02222333333333333222220.\n"
        "..053000000000000000350..\n"
        "..0520.............0250..\n"
        "..0420.............0240..\n"
        "..0420.............0240..\n"
        "..0000.............0000..");
    furnPaint(c, p, 97, 58,
        ".....00.......\n"
        ".....09.......\n"
        "...00SS00.....\n"
        "..0eSSSSS0....\n"
        ".00PPPPPP00.00\n"
        "0S0eeSSSSS00S0\n"
        "0S0eSKSKSSSS0.\n"
        ".00eSSKSSSM0..\n"
        "..0SSSSSSM0...\n"
        "...0M777M0....\n"
        "....00000.....");
    furnPaint(c, p, 111, 57,
        "...S.....\n"
        "..S......\n"
        "..S......\n"
        "...S.....\n"
        ".........\n"
        ".00000...\n"
        "0e333S00.\n"
        "0SeSSM0S0\n"
        "0SSKSM00.\n"
        ".0MMM0...\n"
        "0eeSSSM0.\n"
        ".000000..");

    /* Rabbit ears and walnut CRT case. */
    furnPaint(c, p, 125, 45,
        ".....b.............b.....\n"
        "......c...........c......\n"
        ".......c.........c.......\n"
        "........c.......c........\n"
        ".........cb...bc.........\n"
        "..........00000..........\n"
        "..000000000000000000000..\n"
        ".07666666666666666666650.\n"
        "0650000000000000000655540\n"
        "050aaaaaaaaaaaaaaaa035540\n"
        "050aaaaaaaaaaaaaaaa039930\n"
        "050aaaaaaaaaaaaaaaa038830\n"
        "050aaaaaaaaaaaaaaaa035530\n"
        "050aaaaaaaaaaaaaaaa03dd30\n"
        "050aaaaaaaaaaaaaaaa03bb30\n"
        "050aaaaaaaaaaaaaaaa035530\n"
        "050aaaaaaaaaaaaaaaa030030\n"
        "050aaaaaaaaaaaaaaaa035530\n"
        "050aaaaaaaaaaaaaaaa030030\n"
        "040aaaaaaaaaaaaaaaa034430\n"
        ".02222222222222222222220.\n"
        "..000000000000000000000..");
    if (!lit)
        furnPaint(c, p, 128, 54,
            ".bcccbbbbbbbbbb.\n"
            "bccbbbbbbbbbbbab\n"
            "bcbbbbbbbbbbbaab\n"
            "bbbbbbbbbbbbaabb\n"
            "bbbbbbbbbbbaabbb\n"
            "bbbbbbbbbbaabbbb\n"
            "bbbbbbbbbaabbbbb\n"
            "bbbbbbbbaabbbbbb\n"
            "bbbbbbbaabbbbbbb\n"
            "bbbbbbbaabbbbbbb\n"
            ".bbbbbbbbbbbbbb.");
    else if (theme == 0)
        furnPaint(c, p, 128, 54,
            ".YYYYYYYYYYYYYY.\n"
            "YYYRRYYYYYeeYYYY\n"
            "YYRSSRYYYeeeeYYY\n"
            "YYRSSRYYYYYYYYYY\n"
            "YYYRRYYYYYYTTYZZ\n"
            "ZZZZZZZZZZTWWTZZ\n"
            "ZZZTTTZZZTWVVVTZ\n"
            "ZTTWWVTTTWVVVUVT\n"
            "TWVVVVVUVVVUUUUV\n"
            "WWWWWWWWWWWWWWWW\n"
            ".VVWWVVVVWWVVVV.");
    else if (theme == 1)
        furnPaint(c, p, 128, 54,
            ".gggggggggggggg.\n"
            "gghhhhhhhhhhhhhh\n"
            "hhhhhKKKKKKKhhhh\n"
            "KKKKKKKSSSKKKKKK\n"
            "KKKKKKSSSSSKKKKK\n"
            "LLLLLLSSSSSLLLLL\n"
            "fffLLLLSSSLLLLff\n"
            "bbffLLL777LLffbb\n"
            "YYYYYYSSSSYYYYYY\n"
            "XXYYYYY77YYYYYXX\n"
            ".XXXXYSSSYYXXXX.");
    else
        furnPaint(c, p, 128, 54,
            ".aaaaaaaaaaaaaa.\n"
            "aaeaaaaaaaRRaaaa\n"
            "aaaaaeaaaRSaaaaa\n"
            "aaaaaaaeaRSaaaea\n"
            "aaaaaaaaaRSRaRaa\n"
            "aaaXaaaaaaRRRaaa\n"
            "aaXGXaaagaaaaaga\n"
            "aXGXXXaagggggggg\n"
            "XXXYXXXYXXXaXXXX\n"
            "aXXYXXXXYaaaaXXa\n"
            ".aaaaaaaaaaaaaa.");

    /* Console: sliding door, receiver and a few tapes. */
    furnPaint(c, p, 123, 67,
        ".000000000000000000000000000.\n"
        "07666666666666666666666666550\n"
        "05555555555445555555555554430\n"
        ".022222222222222222222222220.\n"
        ".053566666665301111111111350.\n"
        ".05364555555430dbbbbbb1hY350.\n"
        ".05365555579530aaaaqaa1gX350.\n"
        ".0534444444433000000001fX350.\n"
        ".043333333333334444444444340.\n"
        ".000000000000000000000000000.\n"
        "..040...................040..");
}
