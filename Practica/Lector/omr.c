#include "omr.h"
#include "omr_staff.h"
#include "omr_net.h"
#ifdef __APPLE__
#include <dispatch/dispatch.h>
#endif
enum { BLACK, HALF, WHOLE, GRACE, SHARP, FLAT, NAT, DS, DF, RW, RH, R4, R8, R16, R32, CG, CF, BAR, RPS, RPE, COM, CUT, D1, D2, D3, D4, D5, D6, D8, D9, TU3, TU6 };
#define NWEIGHTS 485895
typedef struct { int c, lev, stem, dots, ts, te; float s, x, y, px, py; int pos, alt, used, ev, midi, ms_alt; } Sym;   // x, y en la tira; px, py en la página
typedef struct { Sym *v; int n; } Syms;
typedef struct { int a, z, rest, lev, stem, dots; float x, len, scale, on, end; int ms, clef; } Ev;    // acorde o silencio
static float h2f(uint16_t h) { uint32_t s = (h & 0x8000u) << 16, e = (h >> 10) & 31, m = h & 1023; union { uint32_t u; float f; } v; if (e == 0) { float f = m / 16777216.0f; return s ? -f : f; } v.u = s | ((e + 112) << 23) | (m << 13); return v.f; }
static int bysx(const void *a, const void *b) { float d = ((const Sym *)a)->x - ((const Sym *)b)->x; return (d > 0) - (d < 0); }
static int byevx(const void *a, const void *b) { float d = ((const Ev *)a)->x - ((const Ev *)b)->x; return (d > 0) - (d < 0); }
static float sg(float x) { return 1 / (1 + expf(-x)); }

static Syms decode(T3 o, const OmrStaff *st) {
    int H = o.h, W = o.w, cap = 256; Syms r = {malloc(sizeof(Sym) * cap), 0};
    #define AT(c, y, x) o.d[((size_t)(c) * H + (y)) * W + (x)]
    for (int c = 0; c < NC; c++) { float th = c <= WHOLE ? -.7f : c == BAR ? -.6f : c == GRACE ? -.4f : -.5f;
        for (int y = 1; y < H - 1; y++) for (int x = 1; x < W - 1; x++) { float v = AT(c, y, x); if (v < th) continue; int ok = 1;
            for (int dy = -1; dy <= 1 && ok; dy++) for (int dx = -1; dx <= 1; dx++) { float u = AT(c, y + dy, x + dx); if (u > v || (u == v && (dy < 0 || (dy == 0 && dx < 0)))) { ok = 0; break; } }
            if (!ok) continue; if (r.n == cap) r.v = realloc(r.v, sizeof(Sym) * (cap *= 2));
            Sym s; memset(&s, 0, sizeof s); s.c = c; s.s = sg(v); s.y = (y + sg(AT(NC + 13, y, x))) * 2; s.x = (x + sg(AT(NC + 14, y, x))) * 2; s.ev = -1;
            for (int k = 1; k < 5; k++) if (AT(NC + k, y, x) > AT(NC + s.lev, y, x)) s.lev = k;
            for (int k = 1; k < 3; k++) if (AT(NC + 5 + k, y, x) > AT(NC + 5 + s.stem, y, x)) s.stem = k;
            for (int k = 1; k < 3; k++) if (AT(NC + 8 + k, y, x) > AT(NC + 8 + s.dots, y, x)) s.dots = k;
            s.ts = AT(NC + 11, y, x) > 0; s.te = AT(NC + 12, y, x) > 0; omr_strip_point(st, s.x, s.y, &s.px, &s.py); s.pos = (int)lroundf((104 - s.y) / 5); r.v[r.n++] = s; } }
    // En el mismo sitio solo puede haber un símbolo: gana el más seguro
    static const int grp[NC] = {0,0,0,0, 1,1,1,1,1, 2,2,2,2,2,2, 3,3, 4,4,4, 5,5, 5,5,5,5,5,5,5,5, 6,6};
    int n = 0; for (int i = 0; i < r.n; i++) { int keep = 1; Sym *a = &r.v[i]; for (int j = 0; j < r.n && keep; j++) { if (i == j) continue; Sym *b = &r.v[j]; if (grp[a->c] != grp[b->c]) continue; float dx = fabsf(a->x - b->x), dy = fabsf(a->y - b->y);
            float lx = grp[a->c] == 0 ? 6 : grp[a->c] == 4 ? 9 : 5, ly = grp[a->c] == 0 ? 3.2f : grp[a->c] == 4 ? 99 : grp[a->c] == 2 ? 8 : 4; if (grp[a->c] == 3) { lx = 10; ly = 30; } if (grp[a->c] == 5) ly = 6;
            if (dx < lx && dy < ly && (b->s > a->s || (b->s == a->s && j < i))) keep = 0; } a->used = !keep; }
    for (int i = 0; i < r.n; i++) if (!r.v[i].used) r.v[n++] = r.v[i]; r.n = n; qsort(r.v, r.n, sizeof(Sym), bysx); return r;
}
static float base(int rest, int c, int lev) { if (rest) return c == RW ? 4 : c == RH ? 2 : c == R4 ? 1 : c == R8 ? .5f : c == R16 ? .25f : .125f; return c == WHOLE ? 4 : c == HALF ? 2 : 1.0f / (1 << lev); }
static float dotted(float b, int d) { return d == 1 ? b * 1.5f : d == 2 ? b * 1.75f : b; }

// Armadura: alteraciones seguidas que siguen el orden de siempre. Devuelve cuántas y dónde acaban
static int keysig(const Syms *s, int from, int clef, int *next, float *endx) {
    static const int sh[7] = {4, 1, 5, 2, -1, 3, 0}, fl[7] = {0, 3, -1, 2, -2, 1, -3}; int off = clef == 'F' ? -2 : 0, n = 0, kind = 0, i = from; float lx = -1; int nat = 0;
    for (; i < s->n; i++) { Sym *a = &s->v[i]; if (a->c == TU3 || a->c == TU6) continue; if (a->c != SHARP && a->c != FLAT && a->c != NAT) break; if (lx >= 0 && a->x - lx > 17) break;
        // Si va pegada a una nota a su misma altura, es de la nota
        int own = 0; for (int j = i + 1; j < s->n && s->v[j].x - a->x < 19; j++) if (s->v[j].c <= GRACE && abs(s->v[j].pos - a->pos) <= 0) own = 1; if (own) break;
        if (a->c == NAT) { nat++; lx = a->x; continue; }
        if (kind && a->c != kind) break; int want = (a->c == SHARP ? sh : fl)[n < 7 ? n : 6] + off; int d = a->pos - want; if (n >= 7 || abs(d) > 1) { if (!n) break; else break; }
        kind = a->c; n++; lx = a->x; }
    *next = i; if (lx >= 0) *endx = lx; if (!n && !nat) return 99; return kind == FLAT ? -n : n;
}
static int altof(int step7, int fifths) { static const int o[7] = {3, 0, 4, 1, 5, 2, 6}; if (fifths > 0) { for (int i = 0; i < fifths && i < 7; i++) if (o[i] == step7) return 1; } else for (int i = 0; i < -fifths && i < 7; i++) if (o[6 - i] == step7) return -1; return 0; }
static const int SEMI[7] = {0, 2, 4, 5, 7, 9, 11};

// Lee el compás (4/4, C, 6/8…) a partir de un símbolo; devuelve 1 si tiene sentido
static int timesig(const Syms *y, int *i, int stop, int *num, int *den, float *ex) {
    static const int val[] = {1, 2, 3, 4, 5, 6, 8, 9}; int up = 0, dn = 0, j = *i; float tx = -1;
    for (; j <= stop && j < y->n; j++) { Sym *t = &y->v[j]; if (t->c < COM || t->c > D9) { if (tx < 0) return 0; if (t->x - tx > 16) break; if (t->c <= R32) break; continue; } if (tx >= 0 && t->x - tx > 16) break; if (tx < 0) tx = t->x;
        if (t->c == COM) up = dn = 4; else if (t->c == CUT) up = dn = 2; else if (fabsf(t->y - 94) < 6) up = up * 10 + val[t->c - D1]; else if (fabsf(t->y - 114) < 6) dn = dn * 10 + val[t->c - D1]; *ex = t->x + 9; }
    int nu = (up >= 2 && up <= 9) || up == 12, de = dn == 2 || dn == 4 || dn == 8 || dn == 16; if (tx < 0) return 0; *i = j; if (!nu || !de) return 0; *num = up; *den = dn; return 1;
}
// Tiempos dentro de un pentagrama: cada columna empieza cuando acaba lo primero que sonaba
static float solve(Ev *e, int n, float tolx, float *xs, float *ts, int *nc) {
    float end[64]; int m = 0, c = 0; float t = 0, last = 0;
    for (int i = 0; i < n;) { int j = i + 1; while (j < n && (e[j].x - e[i].x < 7 || (e[j].x - e[i].x < tolx && !e[i].rest && !e[j].rest && e[i].stem && e[j].stem && e[i].stem != e[j].stem))) j++;
        if (i) { float b = 1e9; for (int k = 0; k < m; k++) if (end[k] > t + 1e-3f && end[k] < b) b = end[k]; if (b < 1e8) t = b; }
        int q = 0; for (int k = 0; k < m; k++) if (end[k] > t + 1e-3f) end[q++] = end[k]; m = q;
        for (int k = i; k < j; k++) { e[k].on = t; e[k].end = t + e[k].len * e[k].scale; if (e[k].end > last) last = e[k].end; if (m < 63) end[m++] = e[k].end; }
        if (xs && c < 255) { xs[c] = e[i].x; ts[c] = t; } c++; i = j; }
    if (nc) *nc = c; return last;
}
static float total(Ev *e, int n) { return solve(e, n, 14, 0, 0, 0); }
static int same(float a, float b) { return fabsf(a - b) < .02f; }

// Tresillos y seisillos: primero los que llevan número; si aun así sobra, los que van sin él
static void tuplets(Ev *e, int n, const Syms *s, float x0, float x1, float L) {
    if (L > 0 && (same(total(e, n), L) || total(e, n) < L)) return;
    for (int i = 0; i < s->n; i++) { Sym *q = &s->v[i]; if (L > 0 && same(total(e, n), L)) return; if ((q->c != TU3 && q->c != TU6) || q->x < x0 || q->x > x1) continue; int want = q->c == TU3 ? 3 : 6, ba = -1, bz = 0; float bd = 13;
        for (int a = 0; a < n; a++) { float sum = 0, mn = 9; for (int z = a; z < n; z++) { if (z > a && e[z].x - e[z - 1].x < 7) { continue; } if (e[z].scale != 1) break; sum += e[z].len; if (e[z].len < mn) mn = e[z].len; float u = sum / want; if (sum > 6.1f) break;
                if (z == a || !(same(u, mn) || same(u, mn * 2)) || !(same(u, .5f) || same(u, .25f) || same(u, 1) || same(u, .125f) || same(u, 2))) continue; float d = fabsf((e[a].x + e[z].x) / 2 - q->x) + (same(u, mn) ? 0 : 1); if (d < bd) { bd = d; ba = a; bz = z; } } }
        if (ba >= 0) for (int k = ba; k <= bz; k++) e[k].scale = 2.0f / 3; }
    for (int pass = 0; pass < 2 && L > 0; pass++) { float t = total(e, n); if (t < L + .05f) return;
        static const float u[4] = {.5f, .25f, 1, .125f};
        for (int k = 0; k < 4; k++) { int g = 0; Ev c[256]; if (n > 256) return; memcpy(c, e, sizeof(Ev) * n);
            for (int a = 0; a + 2 < n;) { int ok = 1; for (int j = 0; j < 3; j++) if (!same(c[a + j].len, u[k]) || c[a + j].scale != 1 || (j && c[a + j].x - c[a + j - 1].x < 7)) ok = 0; if (ok) { for (int j = 0; j < 3; j++) c[a + j].scale = 2.0f / 3; a += 3; g++; } else a++; }
            if (g && same(total(c, n), L)) { memcpy(e, c, sizeof(Ev) * n); return; } }
        // Algún puntillo de más o una figura mal leída: se prueba a cambiar una sola
        break; }
}
// Lo que no casa con el otro pentagrama, que está alineado en vertical (xs en las unidades de esta tira)
static float mismatch(const Ev *e, int n, const float *xs, const float *ts, int nc) {
    float bad = 0; if (!xs) return 0; for (int i = 0; i < n; i++) for (int k = 0; k < nc; k++) { float dx = xs[k] - e[i].x, dt = ts[k] - e[i].on; if (fabsf(dx) < 6 ? fabsf(dt) > .02f : fabsf(dx) > 11 && dx * dt <= 0) { bad += 1; break; } } return bad / n;
}
// Si el compás no cuadra, se busca un único cambio pequeño que lo arregle
static int repair(Ev *e, int n, float L, const float *xs, const float *ts, int nc) {
    float t = total(e, n); if (same(t, L)) return 1; int bi = -1; float bl = 0, bc = 9;
    for (int i = 0; i < n; i++) { float o = e[i].len, raw = e[i].dots == 1 ? o / 1.5f : e[i].dots == 2 ? o / 1.75f : o; float alt[6] = {raw, raw * 1.5f, raw / 2, raw * 2, raw * .75f, raw * 3};
        for (int k = 0; k < 6; k++) { if (same(alt[k], o)) continue; e[i].len = alt[k]; float c = (k < 2 ? 1 : k == 2 ? 1.5f : 2) + (e[i].rest ? 0 : .3f); if (c < bc && same(total(e, n), L)) { c += 6 * mismatch(e, n, xs, ts, nc); if (c < bc) { bc = c; bi = i; bl = alt[k]; } } } e[i].len = o; }
    if (bi < 0) return 0; e[bi].len = bl; total(e, n); return 1;
}
// Los dos pentagramas a la vez: para figuras que empiezan en una mano y siguen en la otra
static int joint(Ev **E, const int *en, int cnt, const OmrStaff *st, float M) {
    Ev J[512]; int src[512][2], n = 0; for (int s = 0; s < cnt; s++) for (int e = 0; e < en[s] && n < 500; e++) { if (E[s][e].rest == RW && en[s] == 1) continue; J[n] = E[s][e]; J[n].scale = 1; float X, Y; omr_strip_point(&st[s], E[s][e].x, 104, &X, &Y); J[n].x = X / st[s].pitch * 10; J[n].ms = n; src[n][0] = s; src[n][1] = e; n++; }
    if (n < 2) return 0; qsort(J, n, sizeof(Ev), byevx); int ok = same(total(J, n), M); static const float u[5] = {0, .5f, .25f, 1, .125f};
    for (int k = 1; k < 5 && !ok; k++) for (int dir = 0; dir < 3 && !ok; dir++) { Ev c[512]; memcpy(c, J, sizeof(Ev) * n); int run[3], r = 0, g = 0; for (int i = 0; i < n; i++) { if (!same(c[i].len, u[k]) || (dir && !c[i].rest && c[i].stem != dir)) continue; if (r && c[i].x - c[run[r - 1]].x < 7) continue; run[r++] = i; if (r == 3) { for (int j = 0; j < 3; j++) { c[run[j]].scale = 2.0f / 3; for (int q = run[j] + 1; q < n && c[q].x - c[run[j]].x < 7; q++) if (same(c[q].len, u[k])) c[q].scale = 2.0f / 3; } r = 0; g++; } }
        if (g && same(total(c, n), M)) { memcpy(J, c, sizeof(Ev) * n); ok = 1; } }
    if (!ok) return 0; total(J, n); for (int i = 0; i < n; i++) { Ev *e = &E[src[J[i].ms][0]][src[J[i].ms][1]]; e->on = J[i].on; e->end = J[i].end; e->scale = J[i].scale; } return 1;
}

OmrPage *omr_read(const uint8_t *g, int w, int h, const uint16_t *wt, OmrState *state) {
    OmrPage *R = calloc(1, sizeof(OmrPage)); int thick; uint8_t *b = omr_binarize(g, w, h, w / 40 > 12 ? w / 40 : 12); float pitch = omr_pitch(b, w, h, &thick); R->pitch = pitch;
    if (pitch < 5) { free(b); return R; } OmrStaff st[64]; int ns = omr_staves(g, w, h, pitch, thick, b, st, 64);
    int k = 0; for (int i = 0; i < ns; i++) if (st[i].score > .1f && fabsf(st[i].pitch - pitch) < pitch * .12f) st[k++] = st[i]; else free(st[i].cy); ns = k; R->staves = ns; if (!ns) { free(b); return R; }
    float *W = malloc(sizeof(float) * NWEIGHTS); for (int i = 0; i < NWEIGHTS; i++) W[i] = h2f(wt[i]);
    Syms *S = calloc(ns, sizeof(Syms));
#ifdef __APPLE__
    // Un pentagrama por núcleo
    const OmrStaff *sta = st; dispatch_apply((size_t)ns, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(size_t i) { int sw; float *im = omr_strip(g, w, h, &sta[i], &sw); T3 o = omr_net(W, im, OMR_H, sw); S[i] = decode(o, &sta[i]); free(o.d); });
#else
    for (int i = 0; i < ns; i++) { int sw; float *im = omr_strip(g, w, h, &st[i], &sw); T3 o = omr_net(W, im, OMR_H, sw); S[i] = decode(o, &st[i]); free(o.d); }
#endif
    free(W);
    // Una nota vista desde dos pentagramas se queda en uno: donde la red está más segura
    for (int i = 0; i + 1 < ns; i++) for (int a = 0; a < S[i].n; a++) for (int c = 0; c < S[i + 1].n; c++) { Sym *p = &S[i].v[a], *q = &S[i + 1].v[c]; if (p->used || q->used || p->c > R32 || q->c > R32 || (p->c >= SHARP) != (q->c >= SHARP)) continue; if (fabsf(p->px - q->px) < pitch * .6f && fabsf(p->py - q->py) < pitch * .4f) { if (p->s > q->s) q->used = 1; else p->used = 1; } }
    for (int i = 0; i < ns; i++) { int n = 0; for (int a = 0; a < S[i].n; a++) if (!S[i].v[a].used) S[i].v[n++] = S[i].v[a]; S[i].n = n; }
    // Sistemas: pentagramas unidos por las barras de compás
    int *join = calloc(ns + 1, sizeof(int)); int votes = 0;
    for (int i = 0; i + 1 < ns; i++) { int yes = 0, tot = 0; for (int a = 0; a < S[i].n; a++) { Sym *p = &S[i].v[a]; if (p->c < BAR || p->c > RPE) continue; for (int c = 0; c < S[i + 1].n; c++) { Sym *q = &S[i + 1].v[c]; if (q->c < BAR || q->c > RPE || fabsf(p->px - q->px) > pitch * .9f) continue; tot++;
                int bestrun = 0; for (int dx = -(int)(pitch * .7f); dx <= pitch * .7f; dx++) { int hit = 0, all = 0; float ya = p->py + 2 * pitch, yb = q->py - 2 * pitch; for (float y = ya; y < yb; y++) { int X = (int)(p->px + (q->px - p->px) * (y - ya) / (yb - ya + 1) + dx); if (X < 1 || X >= w - 1 || y >= h) continue; all++; size_t o = (size_t)(int)y * w + X; hit += b[o] | b[o - 1] | b[o + 1]; } if (all && hit * 100 / all > bestrun) bestrun = hit * 100 / all; }
                if (bestrun > 85) yes++; break; } }
        join[i] = tot && yes * 2 >= tot; votes += join[i]; }
    if (!votes && ns % 2 == 0) for (int i = 0; i < ns; i += 2) { int d = 0; for (int a = 0; a < S[i + 1].n && !d; a++) if (S[i + 1].v[a].c == CG || S[i + 1].v[a].c == CF) d = S[i + 1].v[a].c; int d0 = 0; for (int a = 0; a < S[i].n && !d0; a++) if (S[i].v[a].c == CG || S[i].v[a].c == CF) d0 = S[i].v[a].c; if (d == CF && d0 == CG) join[i] = 1; }
    // Primera pasada: leer. Si los compases dicen otra cosa que el compás escrito (o no se ha visto), segunda con lo que suman
    Syms *S0 = malloc(sizeof(Syms) * ns); for (int i = 0; i < ns; i++) { S0[i].n = S[i].n; S0[i].v = malloc(sizeof(Sym) * (S[i].n + 1)); memcpy(S0[i].v, S[i].v, sizeof(Sym) * S[i].n); }
    int force = 0, cn = 0, cl = 0, cb = 0, num = 0, den = 0, fifths = 0; float beat = 0; int hist[400] = {0}, seen = 0; int fn = 0, fd = 0;
again:
    cn = cl = cb = 0; beat = 0; num = force ? fn : state->num; den = force ? fd : state->den; fifths = state->fifths;
    { int pairs = 0; for (int i = 0; i < ns; i++) pairs += join[i];
    typedef struct { int top, cnt; } Sys; Sys sy[64]; int nsy = 0; for (int i = 0; i < ns;) { int j = i; while (j + 1 < ns && join[j] && j - i < 3) j++; if (!(j == i && pairs * 3 > ns)) sy[nsy++] = (Sys){i, j - i + 1}; i = j + 1; }
    // Los compases se guardan y se miden todos antes de decidir los que fallan
    for (int q = 0; q < nsy; q++) { int top = sy[q].top, cnt = sy[q].cnt; OmrStaff *a = &st[top], *z = &st[top + cnt - 1];
        // Barras: las que ven los dos pentagramas (o una muy clara)
        float bx[256]; int nb = 0; for (int s = 0; s < cnt; s++) for (int i = 0; i < S[top + s].n; i++) { Sym *p = &S[top + s].v[i]; if (p->c < BAR || p->c > RPE) continue; int seen = 1; for (int s2 = 0; s2 < cnt; s2++) if (s2 != s) { int f = 0; for (int j = 0; j < S[top + s2].n; j++) { Sym *u = &S[top + s2].v[j]; if (u->c >= BAR && u->c <= RPE && fabsf(u->px - p->px) < pitch) f = 1; } seen += f; }
                if (seen * 2 <= cnt && !(cnt == 2 && p->s > .8f && seen == 2)) continue; if (p->px < a->x0 + pitch * 2) continue; int d = 0; for (int j = 0; j < nb; j++) if (fabsf(bx[j] - p->px) < pitch * 1.6f) d = 1; if (!d && nb < 250) bx[nb++] = p->px; }
        qsort(bx, nb, sizeof(float), cmpf); if (!nb || bx[nb - 1] < a->x1 - pitch * 3) bx[nb++] = a->x1;
        // Clave, armadura y compás del principio
        int clef[4], key[4], from[4]; float hx = a->x0 + pitch * 2; int kv = 99, sn[4] = {0}, sd[4] = {0};
        for (int s = 0; s < cnt; s++) { Syms *y = &S[top + s]; int i = 0; clef[s] = s == cnt - 1 && cnt > 1 ? 'F' : 'G'; float ex = 0;
            for (i = 0; i < y->n && y->v[i].x < 90; i++) if (y->v[i].c == CG || y->v[i].c == CF) { clef[s] = y->v[i].c == CG ? 'G' : 'F'; ex = y->v[i].x + 14; i++; break; } if (ex == 0) i = 0;
            while (i < y->n && (y->v[i].c == BAR || y->v[i].c == RPS || y->v[i].c == TU3)) i++;
            float kx = 0; int nx = i; key[s] = keysig(y, i, clef[s], &nx, &kx);
            if (ex == 0 || key[s] == 99 || abs(key[s]) < 1) { // sin clave vista (o no encaja): la armadura también la delata
                int c0 = clef[s] == 'G' ? 'F' : 'G', n2 = i; float k2x = 0; int k2 = keysig(y, i, c0, &n2, &k2x); int now = key[s] == 99 ? 0 : abs(key[s]); if (k2 != 99 && abs(k2) >= 2 && abs(k2) > now && n2 > nx) { clef[s] = c0; key[s] = k2; nx = n2; kx = k2x; } } if (kx > 0) { ex = kx + 8; i = nx; } else key[s] = 0;
            while (i < y->n && (y->v[i].c == BAR || y->v[i].c == RPS || y->v[i].c == TU3)) i++;
            // Compás
            { int nu, de; if (timesig(y, &i, y->n - 1, &nu, &de, &ex)) { sn[s] = nu; sd[s] = de; } }
            from[s] = i; float X, Y; omr_strip_point(&st[top + s], ex, 104, &X, &Y); if (X > hx) hx = X; }
        for (int s = 0; s < cnt; s++) for (int s2 = s + 1; s2 < cnt; s2++) if (key[s] == key[s2]) kv = key[s]; if (kv == 99) { kv = key[0]; for (int s = 0; s < cnt; s++) if (key[s] == fifths) kv = fifths; } fifths = kv;
        if (!force) { int bsn = 0; for (int s = 0; s < cnt; s++) for (int s2 = s + 1; s2 < cnt; s2++) if (sn[s] && sn[s] == sn[s2] && sd[s] == sd[s2]) bsn = s + 1; if (!bsn) for (int s = 0; s < cnt; s++) if (sn[s] && num == 0) { bsn = s + 1; break; } if (bsn) { num = sn[bsn - 1]; den = sd[bsn - 1]; } }
        float ytop = staff_y(a, a->x0) - 2 * pitch, ybot = staff_y(z, z->x0) + 2 * pitch;
        OmrLine ln; memset(&ln, 0, sizeof ln); ln.x0 = a->x0 - pitch * 1.6f; ln.x1 = (a->x1 > z->x1 ? a->x1 : z->x1) + pitch * .6f; ln.prefix0 = ln.x0; ln.prefix1 = hx; ln.space = a->pitch; ln.firstBar = cb;
        float ya = ytop, yz = ybot; for (int s = 0; s < cnt; s++) for (int i = 0; i < S[top + s].n; i++) { Sym *p = &S[top + s].v[i]; if (p->c > R32) continue; float up = p->c <= WHOLE && p->stem == 1 ? 3.6f : 1, dn = p->c <= WHOLE && p->stem == 2 ? 3.6f : 1; if (p->py - up * pitch < ya) ya = p->py - up * pitch; if (p->py + dn * pitch > yz) yz = p->py + dn * pitch; }
        ln.y0 = ya - 1.1f * pitch; ln.y1 = yz + 1.1f * pitch; if (ln.y0 < 0) ln.y0 = 0; if (ln.y1 > h - 1) ln.y1 = h - 1; ln.beat = beat;
        int cf[4]; memcpy(cf, clef, sizeof cf); int8_t acc[4][64]; float left = hx - pitch * .4f; int it[4]; memcpy(it, from, sizeof it);
        // Ligadas pendientes de la barra anterior: posición y alteración
        for (int m = 0; m < nb; m++) { float right = bx[m]; if (right - left < pitch * 2.2f) { left = right; continue; }
            for (int s = 0; s < 4; s++) memset(acc[s], 99, 64);
            Ev *E[4]; int en[4] = {0}; float len[4] = {0}; int ch = 99, chn = 0, tn = 0, td = 0;
            for (int s = 0; s < cnt; s++) { Syms *y = &S[top + s]; E[s] = malloc(sizeof(Ev) * 256); float sx0 = 1e9, sx1 = 0;
                int i0 = -1, i1 = -1; for (int i = it[s]; i < y->n; i++) { if (y->v[i].px < left) continue; if (y->v[i].px >= right) break; if (i0 < 0) i0 = i; i1 = i; }
                if (i0 < 0) continue;
                // Cambio de armadura o de compás justo después de la barra
                if (m) { int i = i0, nx; float kx = 0; while (i <= i1 && (y->v[i].c == BAR || y->v[i].c == RPS || y->v[i].c == RPE)) i++; int v = keysig(y, i, cf[s], &nx, &kx); if (v != 99 && kx > 0) { int far = 1; for (int j = nx; j <= i1; j++) if (y->v[j].c <= GRACE) { if (y->v[j].x - kx < 13) far = 0; break; } if (far || abs(v) >= 3) { if (ch == 99 || ch == v) { ch = v; chn++; } for (int j = i; j < nx; j++) y->v[j].used = 2; } } }
                if (m && !force) for (int i = i0; i <= i1; i++) { if (y->v[i].c <= GRACE) break; if (y->v[i].c < COM || y->v[i].c > D9) continue; int nu, de, i3 = i; float e3; if (timesig(y, &i3, i1, &nu, &de, &e3)) { if (cnt == 1 || (tn == nu && td == de)) { num = nu; den = de; } tn = nu; td = de; } break; }
                if (s == cnt - 1 && ch != 99 && (chn * 2 >= cnt)) fifths = ch; }
            for (int s = 0; s < cnt; s++) { Syms *y = &S[top + s];
                for (int i = it[s]; i < y->n; i++) { Sym *p = &y->v[i]; if (p->px < left) continue; if (p->px >= right) break;
                    if (p->c == CG || p->c == CF) { cf[s] = p->c == CG ? 'G' : 'F'; memset(acc[s], 99, 64); continue; }
                    if (p->c >= SHARP && p->c <= DF && p->used != 2) { // la nota a la que pertenece: la primera a su altura hacia la derecha
                        int ok = 0; for (int j = i + 1; j < y->n && y->v[j].x - p->x < 60; j++) { Sym *u = &y->v[j]; if (u->c <= GRACE && abs(u->pos - p->pos) == 0) { ok = 1; break; } if (u->c <= GRACE && fabsf(u->y - p->y) < 3.6f) { p->pos = u->pos; ok = 1; break; } }
                        if (ok && p->pos + 32 >= 0 && p->pos + 32 < 64) { // vale desde su nota
                            for (int j = i + 1; j < y->n && y->v[j].px < right; j++) { Sym *u = &y->v[j]; if (u->c <= GRACE && u->pos == p->pos) u->alt = p->c == SHARP ? 101 : p->c == FLAT ? 99 : p->c == NAT ? 100 : p->c == DS ? 102 : 98; } }
                        continue; }
                    if (p->c <= WHOLE) { int st7 = (cf[s] == 'G' ? 34 : 22) + p->pos; if (st7 < 0) st7 = 0; int o = st7 / 7, d = st7 % 7, al = p->alt ? p->alt - 100 : altof(d, fifths); p->used = 0;
                        // Ligada desde antes de la barra: conserva la alteración
                        if (p->te && !p->alt) for (int j = i - 1; j >= 0 && p->x - y->v[j].x < 260; j--) if (y->v[j].c <= WHOLE && y->v[j].pos == p->pos) { if (y->v[j].px < left) al = y->v[j].ms_alt; break; }
                        p->ms_alt = al; p->midi = (o + 1) * 12 + SEMI[d] + al; }
                    if (p->c > WHOLE && !(p->c >= RW && p->c <= R32)) continue; if (en[s] >= 255) continue; int rest = p->c >= RW;
                    int f = -1; if (!rest) for (int k2 = en[s] - 1; k2 >= 0 && p->x - E[s][k2].x < 15; k2--) { Ev *e = &E[s][k2]; if (e->rest) continue; float dx = p->x - e->x; Sym *u = &y->v[e->a]; int sc = u->c == p->c && u->lev == p->lev; if ((u->stem == p->stem && sc && (dx < 6 || (dx < 15 && p->stem))) || (dx < 5 && sc && !(u->stem && p->stem))) { f = k2; break; } }
                    if (f >= 0) { p->ev = f; if (p->dots > E[s][f].dots) { E[s][f].dots = p->dots; E[s][f].len = dotted(base(0, p->c, p->lev), p->dots); } continue; }
                    Ev *e = &E[s][en[s]]; memset(e, 0, sizeof *e); e->a = i; e->rest = rest ? p->c : 0; e->lev = p->lev; e->stem = p->stem; e->dots = p->dots; e->x = p->x; e->scale = 1; e->len = dotted(base(rest, p->c, p->lev), p->dots); p->ev = en[s]++; } }
            float L = num ? num * 4.0f / den : 0; int any = 0; float mx = 0;
            for (int s = 0; s < cnt; s++) { float ax, bxx; Syms *y = &S[top + s]; ax = 1e9; bxx = 0; for (int i = 0; i < y->n; i++) if (y->v[i].px >= left && y->v[i].px < right) { if (y->v[i].x < ax) ax = y->v[i].x; if (y->v[i].x > bxx) bxx = y->v[i].x; }
                qsort(E[s], en[s], sizeof(Ev), byevx); // los índices de acorde cambian al ordenar
                for (int i = 0; i < y->n; i++) if (y->v[i].ev >= 0 && y->v[i].px >= left && y->v[i].px < right) y->v[i].ev = -2;
                for (int e = 0; e < en[s]; e++) y->v[E[s][e].a].ev = e;
                for (int i = 0; i < y->n; i++) { Sym *p = &y->v[i]; if (p->ev != -2) continue; float bd = 1e9; for (int e = 0; e < en[s]; e++) { Sym *u = &y->v[E[s][e].a]; if (E[s][e].rest || fabsf(E[s][e].x - p->x) >= 15) continue; float d = fabsf(E[s][e].x - p->x) + (u->stem != p->stem) * 20 + (u->c != p->c || u->lev != p->lev) * 40; if (d < bd) { bd = d; p->ev = e; } } if (p->ev == -2) p->ev = -1; }
                if (en[s] == 1 && E[s][0].rest == RW) { E[s][0].len = L > 0 ? L : 4; len[s] = 0; any = 1; continue; }
                tuplets(E[s], en[s], y, ax - 1, bxx + 1, L); len[s] = en[s] ? total(E[s], en[s]) : 0; if (en[s]) any = 1; if (len[s] > mx) mx = len[s]; }
            if (!any) { for (int s = 0; s < cnt; s++) free(E[s]); left = right; continue; }
            if (!force) { float f0 = 0; int same2 = 0; for (int s = 0; s < cnt; s++) if (len[s] > 0) { if (f0 == 0) { f0 = len[s]; same2 = 1; } else if (same(f0, len[s])) same2++; else if (same(f0, len[s] * 1.5f)) { f0 = len[s]; same2++; } else if (same(f0 * 1.5f, len[s])) same2++; } if (same2 >= (cnt > 1 ? 2 : 1) && f0 < 16) hist[(int)lroundf(f0 * 24)]++; }
            // Longitud del compás: la escrita, salvo anacrusas y compases cortados
            float M = L > 0 ? L : mx; int ok = 1, agree = 1; float first = 0; for (int s = 0; s < cnt; s++) if (len[s] > 0) { if (first == 0) first = len[s]; else if (!same(first, len[s])) agree = 0; }
            if (L > 0 && first > 0 && agree && first < L - .02f && (cb == 0 || m == nb - 1 || m == 0 || first >= .5f)) { int both = 0; for (int s = 0; s < cnt; s++) both += len[s] > 0; if (both == cnt || cb == 0) M = first; }
            if (L > 0 && agree && cnt > 1) for (int k = 2; k < 5; k++) { int both = 0; for (int s = 0; s < cnt; s++) both += len[s] > 0; if (both == cnt && same(first, L * k)) M = first; }
            if (M <= 0) M = 4;
            float cx[4][256], ct[4][256]; int cc[4] = {0}, good[4] = {0}, bestS = -1;
            int fits = 1, together = 0; for (int s = 0; s < cnt; s++) if (len[s] > 0 && !same(len[s], M)) fits = 0;
            if (!fits && cnt > 1) together = joint(E, en, cnt, &st[top], M);
            for (int s = 0; s < cnt; s++) { if (together) { good[s] = 1; if (en[s] && len[s] == 0) { E[s][0].len = M; E[s][0].on = 0; E[s][0].end = M; } continue; } if (!en[s]) { good[s] = 1; continue; } if (len[s] == 0) { good[s] = 1; E[s][0].len = M; E[s][0].on = 0; E[s][0].end = M; continue; } good[s] = same(total(E[s], en[s]), M); len[s] = solve(E[s], en[s], 14, cx[s], ct[s], &cc[s]); if (good[s] && (bestS < 0 || cc[s] > cc[bestS])) bestS = s; }
            if (!together) for (int s = 0; s < cnt; s++) { if (good[s] || !en[s]) continue; float rx[256]; if (bestS >= 0) for (int k = 0; k < cc[bestS]; k++) { float X, Y; omr_strip_point(&st[top + bestS], cx[bestS][k], 104, &X, &Y); rx[k] = 30 + (X - st[top + s].x0) / st[top + s].pitch * OMR_SP; }
                good[s] = repair(E[s], en[s], M, bestS >= 0 ? rx : 0, bestS >= 0 ? ct[bestS] : 0, bestS >= 0 ? cc[bestS] : 0); len[s] = solve(E[s], en[s], 14, cx[s], ct[s], &cc[s]); if (good[s] && (bestS < 0 || cc[s] > cc[bestS])) bestS = s; if (!good[s]) ok = 0; }
            // El pentagrama que no cuadra se coloca mirando al otro, que está alineado en vertical
            for (int s = 0; s < cnt; s++) if (!good[s]) { if (bestS >= 0 && cc[bestS] > 1) { float prev = -1; for (int e = 0; e < en[s]; e++) { float X = E[s][e].x, *px = cx[bestS], *pt = ct[bestS]; Sym *u = &S[top + s].v[E[s][e].a]; Sym *v = 0; float bd = 1e9; int bj = 0; (void)X;
                        for (int j = 0; j < cc[bestS]; j++) { float QX, QY; omr_strip_point(&st[top + bestS], px[j], 104, &QX, &QY); float d = fabsf(QX - u->px); if (d < bd) { bd = d; bj = j; } } (void)v; float t;
                        if (bd < pitch * 1.1f) t = pt[bj]; else { float QX, QY; omr_strip_point(&st[top + bestS], px[bj], 104, &QX, &QY); int j2 = u->px > QX ? bj + 1 : bj - 1; float X2 = right, T2 = M, X1 = QX, T1 = pt[bj]; if (j2 >= 0 && j2 < cc[bestS]) { omr_strip_point(&st[top + bestS], px[j2], 104, &X2, &QY); T2 = pt[j2]; } else if (j2 < 0) { X2 = left; T2 = 0; } t = T1 + (T2 - T1) * (u->px - X1) / (X2 - X1 + 1e-3f); t = roundf(t * 24) / 24; }
                        if (t < prev) t = prev; prev = t; E[s][e].on = t; E[s][e].end = fminf(M, t + E[s][e].len * E[s][e].scale); } }
                    else { float f = len[s] > 0 ? M / len[s] : 1; if (len[s] < M) f = 1; for (int e = 0; e < en[s]; e++) { E[s][e].on *= f; E[s][e].end *= f; } } }
            for (int s = 0; s < cnt; s++) { Syms *y = &S[top + s]; for (int i = 0; i < y->n; i++) { Sym *p = &y->v[i]; if (p->c > WHOLE || p->px < left || p->px >= right || p->ev < 0 || p->ev >= en[s]) continue; Ev *e = &E[s][p->ev]; if (e->on >= M + .01f) continue;
                    float on = beat + e->on, du = fmaxf(.05f, e->end - e->on); int hand = cnt == 1 ? 0 : s == cnt - 1; 
                    // Ligadura de unión: la nota de antes se alarga y esta no se vuelve a tocar
                    if (p->te) { int t = -1; for (int j = cn - 1; j >= 0 && j > cn - 60; j--) if (R->notes[j].hand == hand && R->notes[j].midi == p->midi && fabsf(R->notes[j].beat + R->notes[j].dur - on) < .06f) { t = j; break; } if (t >= 0) { R->notes[t].dur += du; continue; } }
                    if (cn % 256 == 0) R->notes = realloc(R->notes, sizeof(OmrNote) * (cn + 256)); OmrNote *o = &R->notes[cn++]; o->beat = on; o->dur = du; o->midi = p->midi; o->hand = hand; o->system = cl; o->bar = cb; float hw = (p->c == WHOLE ? 1.7f : 1.25f) * pitch; o->w = hw; o->h = pitch; o->x = p->px - hw / 2; o->y = p->py - pitch / 2; o->score = p->s; } free(E[s]); }
            if (cb % 64 == 0) R->bars = realloc(R->bars, sizeof(OmrBar) * (cb + 64)); R->bars[cb++] = (OmrBar){beat, M, left, right, cl, ok}; beat += M; left = right; }
        ln.bars = cb - ln.firstBar; if (ln.bars) { if (cl % 32 == 0) R->lines = realloc(R->lines, sizeof(OmrLine) * (cl + 32)); R->lines[cl++] = ln; } } }
    if (!force) { int bi = 0, tot = 0; for (int i = 1; i < 400; i++) { tot += hist[i]; if (hist[i] > hist[bi]) bi = i; } float L = num ? num * 4.0f / den : 0, md = bi / 24.0f;
        if (bi && md >= 1 && md <= 6.01f && tot >= 3 && !same(md, L) && hist[bi] * 10 >= tot * (num ? 6 : 3) && (num == 0 || cb - seen < cb)) { force = 1; if (same(md, roundf(md))) { fn = (int)roundf(md); fd = 4; } else { fn = (int)roundf(md * 2); fd = 8; } for (int i = 0; i < ns; i++) memcpy(S[i].v, S0[i].v, sizeof(Sym) * S0[i].n); goto again; } }
    if (cl) state->started = 1; for (int i = 0; i < ns; i++) free(S0[i].v); free(S0);
    state->num = num; state->den = den; state->fifths = fifths; R->num = num; R->den = den; R->fifths = fifths; R->noteCount = cn; R->lineCount = cl; R->barCount = cb;
    for (int i = 0; i < ns; i++) { free(S[i].v); free(st[i].cy); } free(S); free(join); free(b); return R;
}
void omr_free(OmrPage *p) { if (!p) return; free(p->notes); free(p->lines); free(p->bars); free(p); }
float omr_line_pitch(const uint8_t *g, int w, int h) { int t; uint8_t *b = omr_binarize(g, w, h, w / 40 > 12 ? w / 40 : 12); float p = omr_pitch(b, w, h, &t); free(b); return p; }
int omr_weight_count(void) { return NWEIGHTS; }
