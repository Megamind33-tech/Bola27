// Bola27: takes penalties without pictures and counts what becomes of them. match_pens data.bin seed count [who dives: 0 nobody decides, 1 the user the right way, 2 the user the wrong way]
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iterator>
#include <vector>
#include "match_api.h"
int main(int n, char** a) {
  std::ifstream f(a[1], std::ios::binary); std::vector<char> d((std::istreambuf_iterator<char>(f)), {});
  match_data((unsigned char*)d.data(), d.size()); int count = atoi(a[3]), who = n > 4 ? atoi(a[4]) : 0; float worst = 0, closest = 99; int inside = 0; int goal = 0, saved = 0, off = 0, other = 0;
  match_start(atoi(a[2]), .75f, .75f, 4000, who > 0); std::vector<float> s(M_STATE); match_step(100);
  for (int k = 0; k < count; k++) {
    int side = who ? 1 : k & 1; float e = side ? -1 : 1; match_read(s.data()); int was = int(s[7] + s[8]); match_piece(6, side, 41.5f * e, 0, 1.0f);
    int state = 0; float off_line = 0, near = 99; int boxed = 0; bool dived = false, over = false; float aim = 0;
    for (int t = 0; t < 1200 && !over; t++) {
      float q[M_STATE]; match_run(0.0108f); match_read(q);
      float x = q[1], y = q[2], vx = q[4], vy = q[5];
      if (std::fabs(vx) > 6 && state == 0) { state = 1; aim = y + vy * (52.5f - std::fabs(x)) / std::fabs(vx); }
      if (state == 0 && t > 15 && int(q[11]) == 6 && q[10] > 0.5f) {  // Law 14, up to the kick
        float* gk = q + M_HEAD + (1 - side) * 11 * M_PERSON; off_line = std::fmax(off_line, std::fabs(52.5f - gk[1] * e));
        for (int p = 0; p < 22; p++) { float* m = q + M_HEAD + p * M_PERSON; if (p == (1 - side) * 11 || m[0] < .5f) continue; float d = std::hypot(m[1] - 41.5f * e, m[2]); if (d < 5) continue; near = std::fmin(near, d); if (t > 60 && m[1] * e > 36.0f && std::fabs(m[2]) < 20.1f) boxed++; }
      }
      if (getenv("TRACE") && t % 25 == 0) { float* gk = q + M_HEAD + (1 - side) * 11 * M_PERSON; printf("k%d t%d ball %.1f %.1f keeper %.1f %.1f kind %d waiting %.0f piece %.0f play %.0f\n", k, t, x, y, gk[1], gk[2], int(gk[5]), q[10], q[11], q[9]); }
      if (getenv("DIVE") && state) { float* gk = q + M_HEAD + (1 - side) * 11 * M_PERSON; static int since = 0; if (state == 1) { since = 0; state = 2; } if (since++ % 8 == 0 && since < 130) printf("k%d +%.2f ball %.1f %.1f %.1f | keeper x%.2f y%.2f kind %d frame %d/%d touch %d hip %.2f\n", k, since * .0108f, x, y, q[3], gk[1], gk[2], int(gk[5]), int(gk[6]), int(gk[7]), int(gk[8]), gk[14]); }
      if (who && state) match_input(0, who == 1 ? (std::fabs(aim) < 1.1f ? 0 : aim > 0 ? 1 : -1) : (aim > 0 ? -1 : 1), 0);
      if (state) for (int p = 0; p < 2; p++) { float* m = q + M_HEAD + p * 11 * M_PERSON; if (int(m[5]) == 9 && p != side) dived = true; }
      if (int(q[7] + q[8]) > was) { goal++; over = true; }
      else if (state && (std::fabs(x) > 52.8f)) { if (std::fabs(y) > 3.75f || q[3] > 2.5f) off++; else saved++; over = true; }
      else if (state && (vx * e < 1.0f) && dived) { saved++; over = true; }
    }
    if (!over) other++;
    if (off_line > worst) worst = off_line; if (near < closest) closest = near; inside += boxed;
    match_step(700);
  }
  printf("who %d seed %s: %d taken, %d goals, %d saved, %d off target, %d other\n", who, a[2], count, goal, saved, off, other);
  printf("until the kick: keeper at most %.2f m from his line, others never nearer than %.1f m, ticks with a man in the area %d\n", worst, closest, inside);
}
