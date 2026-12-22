#ifndef MINISPIP_INK_H
#define MINISPIP_INK_H
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>

typedef struct {int x,y,w,h; uint8_t r,g,b;} MPInk;

static inline int mpInkD(const uint8_t *p,const uint8_t *q) {
    if (p[3]!=255) return 256;
    int a=abs(p[0]-q[0]), b=abs(p[1]-q[1]), c=abs(p[2]-q[2]);
    return a>b ? (a>c?a:c) : (b>c?b:c);
}

/* A close, narrow neighbour could be a separate radical of this glyph. */
static inline bool mpInkPart(const uint8_t *line,int n,int l,int r,int em) {
    for (int dir=-1;dir<=1;dir+=2) {
        int p=dir<0?l-1:r, a=p;
        while (a>=0 && a<n && !line[a]) a+=dir;
        if (a<0 || a>=n || 5*abs(p-a)>em) continue;
        int b=a;
        while (b>=0 && b<n && line[b]) b+=dir;
        if (3*abs(b-a)<em || 5*(r-l+abs(b-p))<=6*em) return true;
    }
    return false;
}

/* Opaque, flat bubble; all coordinates in pixels, origin top left. */
static inline bool mpInk(const uint8_t *rgba,int w,int h,int aimX,int aimY,MPInk *result) {
    if (!rgba || !result || w<13 || h<18 || w>600 || h>96) return false;
    const uint8_t *pal[3]={rgba,rgba,rgba};
    int n[3]={0}, opaque=0;
    /* Three heavy hitters, then count exact matches. Ignore transparent margins. */
    for (int i=0;i<w*h;i++) {
        const uint8_t *p=rgba+4*i;
        if (p[3]!=255) continue;
        opaque++;
        int k=0;
        while (k<3 && (!n[k] || mpInkD(p,pal[k]))) k++;
        if (k==3) for (k=0;k<3 && n[k];k++) {}
        if (k<3) { pal[k]=p; n[k]++; }
        else for (k=0;k<3;k++) n[k]--;
    }
    for (int k=0;k<3;k++) {
        n[k]=0;
        for (int i=0;i<w*h;i++) n[k]+=mpInkD(rgba+4*i,pal[k])==0;
    }
    int top=n[0]>n[1]?0:1;
    if (n[2]>n[top]) top=2;
    if (!opaque || 4*n[top]<=opaque) return false;
    const uint8_t *bg=pal[top];
    uint8_t row[96]={0};
    int lo[96],hi[96];
    for (int y=0;y<h;y++) {
        const uint8_t *p=rgba+4*w*y;
        int a=0,b=w;
        while (a<b && mpInkD(p+4*a,bg)>0) a++;
        while (a<b && mpInkD(p+4*(b-1),bg)>0) b--;
        lo[y]=a; hi[y]=b;
        for (int x=a;x<b;x++) if (mpInkD(p+4*x,bg)>0) { row[y]=1; break; }
    }
    aimX=aimX<0?0:(aimX>=w?w-1:aimX);
    aimY=aimY<0?0:(aimY>=h?h-1:aimY);
    int best=-1;
    for (int u=0;u<h;) {
        if (!row[u]) { u++; continue; }
        int v=u+1;
        while (v<h && row[v]) v++;
        int H=v-u, start=u;
        u=v;
        if (!start || v==h || H<16 || H>46 || mpInkPart(row,h,start,v,H)) continue;
        uint8_t col[600]={0};
        for (int y=start;y<v;y++) for (int x=lo[y];x<hi[y];x++)
            col[x]+=mpInkD(rgba+4*(w*y+x),bg)>0;
        for (int i=0;i<w;) {
            if (!col[i]) { i++; continue; }
            int l=i;
            while (i<w && col[i]) i++;
            int W=i-l, t=v, b=start, peak=0;
            if (!l || i==w || W<11 || W>45 || 10*W<5*H || 10*W>12*H) continue;
            const uint8_t *fg=bg;
            for (int y=start;y<v;y++) for (int x=l;x<i;x++) {
                const uint8_t *p=rgba+4*(w*y+x);
                int d=mpInkD(p,bg);
                if (!d) continue;
                if (y<t) t=y;
                b=y+1;
                if (d>peak) { peak=d; fg=p; }
            }
            int A=b-t;
            if (peak<55 || peak>255 || A<16 || A*5<4*H || W*10>A*12) continue;
            if (mpInkD(fg,(const uint8_t[]){fg[1],fg[2],fg[0],255})>48) continue;
            /* Reject cropped edges, mixed hues, solid icons and weak joins. */
            int ink=0, runs=0;
            if (mpInkPart(col,w,l,i,H)) continue;
            uint8_t core[45]={0};
            bool ok=true;
            for (int y=t-1;ok && y<=b;y++) for (int x=l-1;x<=i;x++) {
                const uint8_t *p=rgba+4*(w*y+x);
                int d=mpInkD(p,bg);
                if (!d) continue;
                if (x<l || x==i || y<t || y==b || d>255) { ok=false; break; }
                for (int k=0;k<3;k++)
                    if (abs((p[k]-bg[k])*peak-(fg[k]-bg[k])*d)>10*peak) ok=false;
                if (2*d<peak) continue;
                ink++; core[x-l]++;
                runs+=(2*mpInkD(p-4,bg)<peak)+(2*mpInkD(p-4*w,bg)<peak);
            }
            for (int x=2;x<W-2;x++) if (core[x]<2) ok=false;
            if (!ok || 10*ink<W*A || 3*ink>2*W*A || 4*runs<5*(W+A)) continue;
            int score=abs(l+i-2*aimX)+abs(t+b-2*aimY)+3*abs(W-A);
            if (4*W<3*A) score+=80;
            if (best<0 || score<best) {
                best=score;
                *result=(MPInk){l-1,t-1,W+2,A+2,bg[0],bg[1],bg[2]};
            }
        }
    }
    return best>=0;
}
#endif
