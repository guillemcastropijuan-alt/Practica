// Lector de partituras de Práctica: de una imagen en gris a notas con su sitio y su momento
#ifndef OMR_H_
#define OMR_H_
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct { float beat, dur; int midi, hand, system, bar; float x, y, w, h, score; } OmrNote;
typedef struct { float x0, y0, x1, y1, prefix0, prefix1, space, beat; int firstBar, bars; } OmrLine;
typedef struct { float beat, length, x0, x1; int line, ok; } OmrBar;
typedef struct { OmrNote *notes; int noteCount; OmrLine *lines; int lineCount; OmrBar *bars; int barCount; int fifths, num, den, staves; float pitch; } OmrPage;
// Estado que pasa de una página a la siguiente
typedef struct { int num, den, fifths, started; } OmrState;
OmrPage *omr_read(const uint8_t *gray, int width, int height, const uint16_t *weights, OmrState *state);
void omr_free(OmrPage *page);
int omr_weight_count(void);
// Distancia entre líneas del pentagrama en píxeles (0 si no hay): para elegir la escala
float omr_line_pitch(const uint8_t *gray, int width, int height);
#ifdef __cplusplus
}
#endif
#endif
