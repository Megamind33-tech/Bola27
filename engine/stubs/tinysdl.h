// Bola27: the smallest stand-in for the SDL calls the match engine makes. It holds plain 32-bit pictures in memory and draws nothing:
// the game draws the match in Godot, so textures, fonts and windows are never needed.
#pragma once
#include <cstdint>
#include <cstdlib>
#include <cstring>
typedef uint8_t Uint8; typedef uint16_t Uint16; typedef uint32_t Uint32;
#define SDL_LIL_ENDIAN 1234
#define SDL_BIG_ENDIAN 4321
#define SDL_BYTEORDER SDL_LIL_ENDIAN
#define SDL_SWSURFACE 0
#define SDL_RLEACCEL 2
#define SDL_PIXELFORMAT_ABGR8888 1
#define SDL_PIXELFORMAT_ARGB8888 2
#define SDL_PIXELFORMAT_BGR24 3
#define SDL_PIXELFORMAT_RGB24 4
#define SDL_ISPIXELFORMAT_ALPHA(f) ((f) <= 2)
#define SMOOTHING_ON 1
struct SDL_PixelFormat { Uint32 format; Uint8 BitsPerPixel, BytesPerPixel; Uint32 Rmask, Gmask, Bmask, Amask; };
struct SDL_Surface { SDL_PixelFormat* format; int w, h, pitch; void* pixels; SDL_PixelFormat own; };
struct SDL_Rect { int x, y, w, h; };
struct SDL_Color { Uint8 r, g, b, a; };
struct TTF_Font { int outline; };
struct SDL_RWops { int unused; };
inline SDL_Surface* SDL_CreateRGBSurface(Uint32, int w, int h, int, Uint32, Uint32, Uint32, Uint32) {
  SDL_Surface* s = new SDL_Surface; s->own = {SDL_PIXELFORMAT_ABGR8888, 32, 4, 0xff, 0xff00, 0xff0000, 0xff000000u};
  s->format = &s->own; s->w = w < 1 ? 1 : w; s->h = h < 1 ? 1 : h; s->pitch = s->w * 4; s->pixels = calloc(size_t(s->w) * s->h, 4); return s;
}
inline void SDL_FreeSurface(SDL_Surface* s) { if (s) { free(s->pixels); delete s; } }
inline SDL_Surface* SDL_ConvertSurface(SDL_Surface* s, const SDL_PixelFormat*, Uint32) {
  SDL_Surface* n = SDL_CreateRGBSurface(0, s->w, s->h, 32, 0, 0, 0, 0); memcpy(n->pixels, s->pixels, size_t(s->pitch) * s->h); return n;
}
inline SDL_Surface* SDL_ConvertSurfaceFormat(SDL_Surface* s, Uint32, Uint32) { return SDL_ConvertSurface(s, nullptr, 0); }
inline SDL_Surface* zoomSurface(SDL_Surface* s, double x, double y, int) { return SDL_CreateRGBSurface(0, int(s->w * x), int(s->h * y), 32, 0, 0, 0, 0); }
inline SDL_Surface* IMG_Load(const char*) { return SDL_CreateRGBSurface(0, 4, 4, 32, 0, 0, 0, 0); }
inline Uint32 SDL_MapRGBA(const SDL_PixelFormat*, Uint8 r, Uint8 g, Uint8 b, Uint8 a) { return r | g << 8 | b << 16 | Uint32(a) << 24; }
inline Uint32 SDL_MapRGB(const SDL_PixelFormat* f, Uint8 r, Uint8 g, Uint8 b) { return SDL_MapRGBA(f, r, g, b, 255); }
inline void SDL_GetRGBA(Uint32 p, const SDL_PixelFormat*, Uint8* r, Uint8* g, Uint8* b, Uint8* a) { *r = p; *g = p >> 8; *b = p >> 16; *a = p >> 24; }
inline void SDL_GetRGB(Uint32 p, const SDL_PixelFormat* f, Uint8* r, Uint8* g, Uint8* b) { Uint8 a; SDL_GetRGBA(p, f, r, g, b, &a); }
inline int SDL_LockSurface(SDL_Surface*) { return 0; }
inline void SDL_UnlockSurface(SDL_Surface*) {}
inline int SDL_FillRect(SDL_Surface*, const SDL_Rect*, Uint32) { return 0; }
inline int SDL_BlitSurface(SDL_Surface*, const SDL_Rect*, SDL_Surface*, SDL_Rect*) { return 0; }
inline SDL_RWops* SDL_RWFromConstMem(const void*, int) { static SDL_RWops r; return &r; }
inline const char* SDL_GetError() { return ""; }
inline void SDL_Quit() {}
inline int TTF_Init() { return 0; }
inline void TTF_Quit() {}
inline TTF_Font* TTF_OpenFont(const char*, int) { return new TTF_Font{0}; }
inline TTF_Font* TTF_OpenFontIndexRW(SDL_RWops*, int, int, long) { return new TTF_Font{0}; }
inline void TTF_CloseFont(TTF_Font* f) { delete f; }
inline void TTF_SetFontOutline(TTF_Font* f, int o) { f->outline = o; }
inline int TTF_GetFontOutline(const TTF_Font* f) { return f->outline; }
inline int TTF_SizeUTF8(TTF_Font*, const char* t, int* w, int* h) { if (w) *w = 16 * int(strlen(t)); if (h) *h = 32; return 0; }
inline SDL_Surface* TTF_RenderUTF8_Blended(TTF_Font*, const char* t, SDL_Color) { return SDL_CreateRGBSurface(0, 16 * int(strlen(t)), 32, 32, 0, 0, 0, 0); }
