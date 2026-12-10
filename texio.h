/* the only C: image decode/encode through the vendored stb headers; all pixel work is in MFL */
#include <stdint.h>
#define STB_IMAGE_IMPLEMENTATION
#include "stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"
static int tx_wv, tx_hv;
static inline void *tx_load(const char *path) { int n; return stbi_load(path, &tx_wv, &tx_hv, &n, 3); }
static inline int tx_w(void) { return tx_wv; }
static inline int tx_h(void) { return tx_hv; }
static inline int tx_save(const char *path, void *p, int w, int h) { return stbi_write_png(path, w, h, 3, p, w * 3); }
