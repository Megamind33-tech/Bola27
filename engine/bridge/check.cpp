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
  double t1 = now(), worst = 0; std::vector<float> s(M_STATE); int kinds[20] = {}, pieces[8] = {}, last[M_PEOPLE] = {}, piece = 0; float top = 0;
  for (int i = 0; i < int(minutes * 60 * 60); i++) {
    double b = now(); match_run(1.0f / 60); match_read(s.data()); double e = now() - b; if (e > worst) worst = e;
    if (int(s[11]) != piece) { piece = int(s[11]); pieces[piece]++; }
    for (int p = 0; p < M_PEOPLE; p++) { float* q = &s[M_HEAD + p * M_PERSON]; int k = int(q[5]); if (k != last[p] && p < 22) kinds[k]++; last[p] = k; if (p < 22) top = std::fmax(top, std::hypot(q[3], q[4])); }
  }
  double t2 = now();
  printf("seed %s  load %.1fs  %.0f:%.0f  %.2f ms a picture (worst %.1f)  fastest %.1f m/s  match clock %.0f s\n", n > 2 ? a[2] : "1", t1 - t0, s[7], s[8], (t2 - t1) / (minutes * 3600) * 1000, worst * 1000, top, s[19]);
  const char* K[] = {"none", "move", "control", "trap", "short", "through", "high", "header", "shot", "deflect", "catch", "interfere", "trip", "slide", "special"};
  for (int i = 2; i < 15; i++) printf("%s %d  ", K[i], kinds[i]); printf("\n");
  const char* M[] = {"open", "kickoff", "goalkick", "freekick", "corner", "throw", "penalty"}; for (int i = 1; i < 7; i++) printf("%s %d  ", M[i], pieces[i]); printf("\n");
}
