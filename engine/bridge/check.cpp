// Bola27: plays matches without pictures and prints what happened, to measure the engine. match_check data.bin [seed] [minutes] [human 0/1]
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iterator>
#include <vector>
#include "match_api.h"
int main(int n, char** a) {
  std::ifstream f(a[1], std::ios::binary); std::vector<char> d((std::istreambuf_iterator<char>(f)), {});
  match_data((unsigned char*)d.data(), d.size());
  auto now = [] { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); };
  double t0 = now(); float minutes = n > 3 ? atof(a[3]) : 2;
  match_start(n > 2 ? atoi(a[2]) : 1, 1.0f, 1.0f, minutes * 30, n > 4 && atoi(a[4]));
  double t1 = now(), worst = 0; std::vector<float> s(M_STATE); int kinds[20] = {}, pieces[8] = {}, last[M_PEOPLE] = {}, piece = 0; float top = 0; float quick[22] = {}, went[22] = {}; int heads = 0, holds = 0, tripped = 0, fouls = 0, off = 0, yellow = 0, red = 0, was_goal[2] = {}, touched[M_PEOPLE] = {}, held = 0, passes = 0, reach = 0, passer = -1; std::vector<float> shots;
  for (int i = 0; i < int(minutes * 60 * 60); i++) {
    double b = now(); match_run(1.0f / 60); match_read(s.data()); double e = now() - b; if (e > worst) worst = e;
    if (int(s[11]) != piece) { piece = int(s[11]); pieces[piece]++; if (piece == 3 || piece == 6) { if (s[15] > 0) fouls++; else off++; } }
    for (int p = 0; p < M_PEOPLE; p++) { float* q = &s[M_HEAD + p * M_PERSON]; int k = int(q[5]); if (k != last[p] && p < 22) kinds[k]++; 
      if (p < 22) {
        int fr = int(q[6]), tf = int(q[8]), body = int(q[103]);
        if (tf >= 0 && fr >= tf && touched[p] == 0 && k >= 2 && k != 12) {
          touched[p] = 1; float d = std::hypot(q[1] - s[1], q[2] - s[2]);
          if (d < 1.6f) {
            if (body == 3) heads++;
            if (passer >= 0 && passer != p) { if (passer / 11 == p / 11) reach++; passer = -1; }
            if (k == 4 || k == 5 || k == 6) { passes++; passer = p; }
            if (k == 8) { float gx = (p < 11 ? 52.5f : -52.5f); shots.push_back(std::hypot(gx - s[1], s[2])); }
          }
        }
        if (fr < tf || tf < 0) touched[p] = 0;
        int h = int(q[10]) == 2 && p % 11 == 0; if (h && held != p + 1) { holds++; held = p + 1; } if (!h && held == p + 1) held = 0;
      }
      last[p] = k; if (p < 22 && s[9] > 0.5f) { float v = std::hypot(q[3], q[4]); quick[p] = std::fmax(quick[p], v); went[p] += v / 60; } if (p < 22) top = std::fmax(top, std::hypot(q[3], q[4])); }
  }
  double t2 = now();
  printf("seed %s  load %.1fs  %.0f:%.0f  %.2f ms a picture (worst %.1f)  fastest %.1f m/s  match clock %.0f s\n", n > 2 ? a[2] : "1", t1 - t0, s[7], s[8], (t2 - t1) / (minutes * 3600) * 1000, worst * 1000, top, s[19]);
  const char* K[] = {"none", "move", "control", "trap", "short", "through", "high", "header", "shot", "deflect", "catch", "interfere", "trip", "slide", "special"};
  for (int i = 2; i < 15; i++) printf("%s %d  ", K[i], kinds[i]); printf("\n");
  const char* M[] = {"open", "kickoff", "goalkick", "freekick", "corner", "throw", "penalty"}; for (int i = 1; i < 7; i++) printf("%s %d  ", M[i], pieces[i]); printf("\n");
  for (int p = 0; p < 22; p++) { int c = int(s[M_HEAD + p * M_PERSON + 11]); if (c == 1) yellow++; if (c > 1) red++; }
  float far = 0; int longs = 0; for (float d : shots) { far = std::fmax(far, d); longs += d > 18; }
  printf("fouls %d offsides %d yellow %d red %d  passes %d reached %d  headers %d  keeper holds %d  shots %d (from outside the box %d, farthest %.0f m)\n", fouls, off, yellow, red, passes, reach, heads, holds, int(shots.size()), longs, far);
  printf("top speeds"); for (float v : quick) printf(" %.1f", v); printf("\nkm per 90"); for (float v : went) printf(" %.1f", v * 5400 / (minutes * 60) / 1000); printf("\n");
}
