// Lector de partituras: localizar los pentagramas y enderezarlos
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#define OMR_H 208
#define OMR_SP 10.0f
typedef struct { float pitch; int x0, x1, step, n; float *cy; float score; } OmrStaff;
static float staff_y(const OmrStaff *s, float x) {
    float f = x / s->step - 0.5f; if (f <= 0) return s->cy[0]; if (f >= s->n - 1) return s->cy[s->n - 1];
    int i = (int)f; f -= i; return s->cy[i] * (1 - f) + s->cy[i + 1] * f;
}
// 1 = tinta. Umbral según el brillo de alrededor (vale para fotos con sombras)
static uint8_t *omr_binarize(const uint8_t *g, int w, int h, int win) {
    uint32_t *I = malloc(sizeof(uint32_t) * (size_t)(w + 1) * (h + 1)); memset(I, 0, sizeof(uint32_t) * (w + 1));
    for (int y = 0; y < h; y++) { uint32_t r = 0; I[(size_t)(y + 1) * (w + 1)] = 0; for (int x = 0; x < w; x++) { r += g[(size_t)y * w + x]; I[(size_t)(y + 1) * (w + 1) + x + 1] = I[(size_t)y * (w + 1) + x + 1] + r; } }
    uint8_t *b = malloc((size_t)w * h);
    for (int y = 0; y < h; y++) { int a = y - win < 0 ? 0 : y - win, c = y + win >= h ? h : y + win + 1;
        for (int x = 0; x < w; x++) { int l = x - win < 0 ? 0 : x - win, r = x + win >= w ? w : x + win + 1;
            uint32_t s = I[(size_t)c * (w + 1) + r] - I[(size_t)a * (w + 1) + r] - I[(size_t)c * (w + 1) + l] + I[(size_t)a * (w + 1) + l];
            float m = (float)s / ((c - a) * (r - l)); b[(size_t)y * w + x] = g[(size_t)y * w + x] < m * 0.82f - 4; } }
    free(I); return b;
}
// Distancia entre líneas: lo que más se repite al sumar una raya y el hueco que la sigue
static float omr_pitch(const uint8_t *b, int w, int h, int *thick) {
    int M = h / 8 < 200 ? h / 8 : 200; int *H = calloc(M + 2, sizeof(int)), *T = calloc(M + 2, sizeof(int));
    for (int x = w / 20; x < w - w / 20; x += 2) { int y = 0; while (y < h && !b[(size_t)y * w + x]) y++;
        while (y < h) { int a = y; while (y < h && b[(size_t)y * w + x]) y++; int k = y - a; int c = y; while (y < h && !b[(size_t)y * w + x]) y++;
            if (y < h && k + y - c <= M && k * 2 < y - c && k + y - c > 4) { H[k + y - c]++; if (k <= M) T[k]++; } } }
    int best = 5; for (int i = 5; i < M; i++) if (H[i - 1] + H[i] + H[i + 1] > H[best - 1] + H[best] + H[best + 1]) best = i;
    float s = 0, n = 0; for (int i = best - 1; i <= best + 1; i++) { s += (float)H[i] * i; n += H[i]; }
    int t = 1; for (int i = 1; i < M; i++) if (T[i] > T[t]) t = i; *thick = t; free(H); free(T); return n > 0 ? s / n : 0;
}
static int cmpf(const void *a, const void *b) { float x = *(const float *)a, y = *(const float *)b; return (x > y) - (x < y); }
static int cmps(const void *a, const void *b) { float x = ((const OmrStaff *)a)->cy[((const OmrStaff *)a)->n / 2], y = ((const OmrStaff *)b)->cy[((const OmrStaff *)b)->n / 2]; return (x > y) - (x < y); }
static int omr_staves(const uint8_t *g, int w, int h, float pitch, int thick, const uint8_t *b, OmrStaff *out, int max) {
    // Tinta fina: rayas verticales cortas = trozos de línea
    int maxt = (int)fmaxf(thick * 2.0f + 1, pitch * 0.32f), B = (int)(pitch * 2.5f), n = w / B; if (n < 4) return 0;
    float *R = calloc((size_t)n * h, sizeof(float));
    for (int x = 0; x < n * B; x++) for (int y = 0; y < h;) { if (!b[(size_t)y * w + x]) { y++; continue; } int a = y; while (y < h && b[(size_t)y * w + x]) y++;
        if (y - a <= maxt) { int m = (a + y - 1) / 2; R[(size_t)(x / B) * h + m] += 1.0f / B; if ((y - a) % 2 == 0 && m + 1 < h) { R[(size_t)(x / B) * h + m] -= .5f / B; R[(size_t)(x / B) * h + m + 1] += .5f / B; } } }
    // Pliegue: permite un píxel de inclinación dentro de cada bloque
    float *Q = calloc((size_t)n * h, sizeof(float));
    for (int i = 0; i < n; i++) for (int y = 1; y < h - 1; y++) { float *r = R + (size_t)i * h; float v = r[y] + .8f * (r[y - 1] + r[y + 1]); Q[(size_t)i * h + y] = v > 1 ? 1 : v; }
    // Peine de cinco líneas
    float *C = calloc((size_t)n * h, sizeof(float));
    for (int i = 0; i < n; i++) for (int y = (int)(2.2f * pitch); y < h - 2.2f * pitch - 1; y++) { float *q = Q + (size_t)i * h; float s = 0, mn = 9;
        for (int k = -2; k <= 2; k++) { float f = y + k * pitch; int j = (int)f; float v = q[j] * (1 - f + j) + q[j + 1] * (f - j); s += v; if (v < mn) mn = v; }
        // Si hay raya donde tocaría la sexta línea, es que está desplazado
        float up = y - 3 * pitch >= 0 ? q[(int)(y - 3 * pitch)] : 0, dn = y + 3 * pitch < h ? q[(int)(y + 3 * pitch)] : 0;
        C[(size_t)i * h + y] = s / 5 + .4f * mn - .15f * (up + dn); }
    // El mejor camino de izquierda a derecha, uno por pentagrama
    int cnt = 0; float *D = malloc(sizeof(float) * (size_t)n * h); int8_t *P = malloc((size_t)n * h); int Z = 2;
    for (int rep = 0; rep < max; rep++) {
        for (int y = 0; y < h; y++) D[y] = C[y];
        for (int i = 1; i < n; i++) for (int y = 0; y < h; y++) { float m = -1e9f; int p = 0; for (int d = -Z; d <= Z; d++) { if (y + d < 0 || y + d >= h) continue; float v = D[(size_t)(i - 1) * h + y + d] - .04f * abs(d); if (v > m) { m = v; p = d; } }
            D[(size_t)i * h + y] = m + C[(size_t)i * h + y]; P[(size_t)i * h + y] = (int8_t)p; }
        int by = 0; float bv = -1; for (int y = 0; y < h; y++) if (D[(size_t)(n - 1) * h + y] > bv) { bv = D[(size_t)(n - 1) * h + y]; by = y; }
        int *yy = malloc(sizeof(int) * n); for (int i = n - 1, y = by; i >= 0; i--) { yy[i] = y; if (i) y += P[(size_t)i * h + y]; }
        // Trozo donde de verdad hay pentagrama
        int a = -1, z = -1; float best = 0, cur = 0; int st = 0; for (int i = 0; i < n; i++) { cur += C[(size_t)i * h + yy[i]] - .42f; if (cur <= 0) { cur = 0; st = i + 1; } else if (cur > best) { best = cur; a = st; z = i; } }
        if (a < 0 || (z - a + 1) * B < pitch * 14) { int zeroed = 0; if (a < 0 || best < 1.0f) zeroed = 1; for (int i = 0; i < n; i++) for (int k = -(int)(pitch); k <= pitch; k++) { int y = yy[i] + k; if (y >= 0 && y < h) C[(size_t)i * h + y] = 0; } free(yy); if (zeroed) break; continue; }
        OmrStaff s; s.pitch = pitch; s.step = B; s.n = n; s.cy = malloc(sizeof(float) * n); s.score = best / (z - a + 1);
        // Centro fino y suavizado
        for (int i = a; i <= z; i++) { float bs = -1, bo = 0; for (float o = -1.5f; o <= 1.5f; o += .25f) { float v = 0; for (int k = -2; k <= 2; k++) { float f = yy[i] + o + k * pitch; int j = (int)f; float *r = R + (size_t)i * h; if (j < 1 || j + 2 >= h) continue; v += r[j] * (1 - f + j) + r[j + 1] * (f - j); } if (v > bs) { bs = v; bo = o; } } s.cy[i] = yy[i] + bo; }
        float *sm = malloc(sizeof(float) * n); for (int i = a; i <= z; i++) { float t[7]; int m = 0; for (int k = -3; k <= 3; k++) if (i + k >= a && i + k <= z) t[m++] = s.cy[i + k]; qsort(t, m, 4, cmpf); sm[i] = t[m / 2]; }
        for (int i = a; i <= z; i++) { float v = 0; int m = 0; for (int k = -2; k <= 2; k++) if (i + k >= a && i + k <= z) { v += sm[i + k]; m++; } s.cy[i] = v / m; }
        for (int i = 0; i < a; i++) s.cy[i] = s.cy[a]; for (int i = z + 1; i < n; i++) s.cy[i] = s.cy[z]; free(sm);
        // Extremos exactos: hasta donde siguen las líneas
        int x0 = a * B, x1 = (z + 1) * B;
        #define LINES(x) ({ int c_ = 0; for (int k = -2; k <= 2; k++) { int y0_ = (int)(staff_y(&s, x) + k * pitch + .5f); for (int o = -2; o <= 2; o++) if (y0_ + o >= 0 && y0_ + o < h && b[(size_t)(y0_ + o) * w + (x)]) { c_++; break; } } c_; })
        int miss = 0; for (int x = x0; x >= 0 && miss < pitch * .6f; x--) if (LINES(x) >= 4) { x0 = x; miss = 0; } else miss++;
        miss = 0; for (int x = x1 < w ? x1 : w - 1; x < w && miss < pitch * .6f; x++) if (LINES(x) >= 4) { x1 = x; miss = 0; } else miss++;
        while (x0 < x1 && LINES(x0) < 4) x0++; while (x1 > x0 && LINES(x1 < w ? x1 : w - 1) < 4) x1--;
        s.x0 = x0; s.x1 = x1;
        // Separación propia de este pentagrama
        float bp = pitch, bs = -1; for (float f = .93f; f <= 1.0701f; f += .005f) { float v = 0; for (int i = a; i <= z; i++) for (int k = -2; k <= 2; k++) { float q = s.cy[i] + k * pitch * f; int j = (int)q; if (j < 1 || j + 2 >= h) continue; float *r = R + (size_t)i * h; v += r[j] * (1 - q + j) + r[j + 1] * (q - j); } if (v > bs) { bs = v; bp = pitch * f; } }
        s.pitch = bp;
        for (int i = a; i <= z; i++) for (int k = -(int)(4.6f * pitch); k <= 4.6f * pitch; k++) { int y = yy[i] + k; if (y >= 0 && y < h) C[(size_t)i * h + y] = 0; }
        free(yy); out[cnt++] = s;
    }
    free(R); free(Q); free(C); free(D); free(P); qsort(out, cnt, sizeof(OmrStaff), cmps); return cnt;
}
// Tira recta: 10 píxeles por espacio, la línea central en y = 104
static int omr_strip_width(const OmrStaff *s) { float f = s->pitch / OMR_SP; int w = (int)((s->x1 - s->x0) / f + 45); return (w + 15) / 16 * 16; }
static void omr_strip_point(const OmrStaff *s, float x, float y, float *px, float *py) { float f = s->pitch / OMR_SP; *px = s->x0 - 30 * f + x * f; *py = staff_y(s, *px) + (y - 104) * f; }
static float *omr_strip(const uint8_t *g, int w, int h, const OmrStaff *s, int *W) {
    int sw = omr_strip_width(s); *W = sw; float *o = malloc(sizeof(float) * (size_t)sw * OMR_H); float f = s->pitch / OMR_SP; int k = f > 1.25f ? (int)ceilf(f) : 1; int hist[256] = {0};
    for (int y = 0; y < OMR_H; y++) for (int x = 0; x < sw; x++) { float v = 0;
        for (int a = 0; a < k; a++) for (int c = 0; c < k; c++) { float px, py; omr_strip_point(s, x + (a + .5f) / k - .5f, y + (c + .5f) / k - .5f, &px, &py); int ix = (int)floorf(px), iy = (int)floorf(py); float fx = px - ix, fy = py - iy;
            #define GP(X, Y) ((X) < 0 || (Y) < 0 || (X) >= w || (Y) >= h ? 255.0f : g[(size_t)(Y) * w + (X)])
            v += (GP(ix, iy) * (1 - fx) + GP(ix + 1, iy) * fx) * (1 - fy) + (GP(ix, iy + 1) * (1 - fx) + GP(ix + 1, iy + 1) * fx) * fy; }
        v /= k * k; o[(size_t)y * sw + x] = v; hist[(int)v]++; }
    long tot = (long)sw * OMR_H, c = 0; int lo = 0, hi = 255; for (int i = 0; i < 256; i++) { c += hist[i]; if (c > tot / 100) { lo = i; break; } } c = 0; for (int i = 0; i < 256; i++) { c += hist[i]; if (c >= tot * 95 / 100) { hi = i; break; } }
    float d = hi - lo > 20 ? hi - lo : 20; for (long i = 0; i < tot; i++) { float v = (o[i] - lo) / d; v = v < 0 ? 0 : v > 1 ? 1 : v; o[i] = 1 - v; } return o;
}
