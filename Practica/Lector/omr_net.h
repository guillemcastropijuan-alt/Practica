// Red pequeña que reconoce los símbolos de una tira de pentagrama (mismas capas que net.py)
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#define NC 32
#define NOUT 47
typedef struct { int c, h, w; float *d; } T3;
static T3 t3(int c, int h, int w) { T3 t = {c, h, w, calloc((size_t)c * h * w, sizeof(float))}; return t; }
// Convolución con relleno, sesgo y ReLU opcional
static T3 conv(T3 x, const float **wt, int o, int k, int st, int relu) {
    int H = x.h / st, W = x.w / st, p = k / 2, IW = x.w + 2; T3 y = t3(o, H, W); const float *w = *wt, *bias = w + (size_t)o * x.c * k * k; *wt = bias + o;
    float *pad = calloc((size_t)x.c * (x.h + 2) * IW, sizeof(float));
    for (int c = 0; c < x.c; c++) for (int r = 0; r < x.h; r++) memcpy(pad + ((size_t)c * (x.h + 2) + r + 1) * IW + 1, x.d + ((size_t)c * x.h + r) * x.w, sizeof(float) * x.w);
    for (int a = 0; a < o; a++) { float *Y = y.d + (size_t)a * H * W;
        for (int c = 0; c < x.c; c++) { const float *q = w + ((size_t)a * x.c + c) * k * k; const float *X = pad + (size_t)c * (x.h + 2) * IW;
            for (int r = 0; r < H; r++) { float *restrict y0 = Y + (size_t)r * W; const float *c1 = X + (size_t)(r * st + 1) * IW + 1;
                if (k == 1) { float k0 = q[0]; for (int i = 0; i < W; i++) y0[i] += k0 * c1[i]; continue; }
                const float *restrict u = c1 - IW, *restrict m = c1, *restrict d = c1 + IW; (void)p;
                float a0 = q[0], a1 = q[1], a2 = q[2], b0 = q[3], b1 = q[4], b2 = q[5], e0 = q[6], e1 = q[7], e2 = q[8];
                if (st == 1) for (int i = 0; i < W; i++) y0[i] += a0 * u[i - 1] + a1 * u[i] + a2 * u[i + 1] + b0 * m[i - 1] + b1 * m[i] + b2 * m[i + 1] + e0 * d[i - 1] + e1 * d[i] + e2 * d[i + 1];
                else for (int i = 0; i < W; i++) { int j = i * 2; y0[i] += a0 * u[j - 1] + a1 * u[j] + a2 * u[j + 1] + b0 * m[j - 1] + b1 * m[j] + b2 * m[j + 1] + e0 * d[j - 1] + e1 * d[j] + e2 * d[j + 1]; } } }
        float b = bias[a]; for (int i = 0; i < H * W; i++) { float v = Y[i] + b; Y[i] = relu && v < 0 ? 0 : v; } }
    free(pad); return y;
}
static T3 step(T3 x, const float **w, int o, int k, int s) { T3 y = conv(x, w, o, k, s, 1); free(x.d); return y; }
static T3 res(T3 x, const float **w) { T3 y = conv(x, w, x.c, 3, 1, 1); for (size_t i = 0; i < (size_t)x.c * x.h * x.w; i++) x.d[i] += y.d[i]; free(y.d); return x; }
static T3 upadd(T3 x, T3 skip) { for (int c = 0; c < x.c; c++) for (int r = 0; r < skip.h; r++) { float *s = skip.d + ((size_t)c * skip.h + r) * skip.w; const float *q = x.d + ((size_t)c * x.h + r / 2) * x.w; for (int i = 0; i < skip.w; i++) s[i] += q[i / 2]; } free(x.d); return skip; }
static T3 dup(T3 x) { T3 y = t3(x.c, x.h, x.w); memcpy(y.d, x.d, sizeof(float) * (size_t)x.c * x.h * x.w); return y; }
static T3 omr_net(const float *w, float *img, int H, int W) {
    enum { a = 16, b = 32, c = 56, d = 80 }; T3 x = {1, H, W, img}; const float *p = w;
    T3 x1 = step(x, &p, a, 3, 2); x1 = step(x1, &p, a, 3, 1);
    T3 x2 = conv(x1, &p, b, 3, 2, 1); x2 = res(res(x2, &p), &p);
    T3 x3 = conv(x2, &p, c, 3, 2, 1); x3 = res(res(res(x3, &p), &p), &p);
    T3 x4 = conv(x3, &p, d, 3, 2, 1); x4 = res(res(res(res(x4, &p), &p), &p), &p);
    T3 y = upadd(step(x4, &p, c, 1, 1), x3); y = res(res(y, &p), &p);
    y = upadd(step(y, &p, b, 1, 1), x2); y = res(res(y, &p), &p);
    y = upadd(step(y, &p, a, 1, 1), x1); y = step(y, &p, b, 3, 1);
    T3 o = conv(y, &p, NOUT, 1, 1, 0); free(y.d); return o;
}
