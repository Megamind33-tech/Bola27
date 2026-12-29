// Bola27: runs the match engine for the game. Everything here is ours; the engine itself is in ../src.
#include "match_api.h"

#include <cmath>
#include <cstdint>
#include <cstring>

#include "file.h"
#include "../src/ai/ai_keyboard.hpp"
#include "../src/data/teamdata.hpp"
#include "../src/game_env.hpp"
#include "../src/gametask.hpp"
#include "../src/onthepitch/match.hpp"
#include "../src/onthepitch/officials.hpp"
#include "../src/onthepitch/player/player.hpp"
#include "../src/onthepitch/referee.hpp"
#include "../src/onthepitch/team.hpp"

using namespace blunted;

static GameEnv* env = nullptr;
static bool running = false, played = true, started = false;
static float stickX = 0, stickY = 0;
static unsigned buttons = 0;
static int heldFor[16];
static const char* moves[M_PEOPLE];
static std::string moveNames[M_PEOPLE];

// ---- step-overs. The man follows the path of a footballer who was recorded making two of them, right foot then left (or the other way round), and
// the ball rolls along inside the circles his feet draw. Paths every 0.1 s: metres to his left and ahead of where he began.
static const float WAY[11][2] = {{0.000f, 0.000f}, {-0.056f, 0.045f}, {-0.094f, 0.078f}, {-0.165f, 0.115f}, {-0.246f, 0.169f}, {-0.322f, 0.225f}, {-0.347f, 0.249f}, {-0.383f, 0.300f}, {-0.416f, 0.399f}, {-0.424f, 0.528f}, {-0.435f, 0.575f}};
static const float ROLL[11][2] = {{-0.16f, 0.31f}, {-0.20f, 0.29f}, {-0.22f, 0.28f}, {-0.25f, 0.29f}, {-0.27f, 0.34f}, {-0.28f, 0.44f}, {-0.30f, 0.53f}, {-0.33f, 0.60f}, {-0.38f, 0.66f}, {-0.40f, 0.78f}, {-0.42f, 0.98f}};
static int overAsked = 0, overSide = 1, burst = 0;
static struct { Player* man = nullptr; int side = 1; float slowing = 0, at = 0, speed = 0; Vector3 from, ahead, ball; bool looked[2]; } over;
static const float SLOW = 0.32f;  // seconds to come down from a run to the pace of the recording
static bool StepOver();
static Vector3 Hips(Player* p) { return (p->GetNodeMap()[BodyPart::body]->GetDerivedRotation() * Vector3(0, -1, 0)).Get2D().GetNormalized(p->GetBodyDirectionVec()); }
static void EndOver() { over.man = nullptr; stepOver = false; overAsked = 0; }

static void Read(float* o);
extern "C" void match_step(int);
static Match* match() { return env->context->gameTask->GetMatch(); }

void match_data(const unsigned char* b, size_t size) {
  auto& files = DataBundle(); files.clear();
  size_t at = 0;
  while (at + 8 <= size) {
    uint32_t name, bytes; memcpy(&name, b + at, 4); memcpy(&bytes, b + at + 4, 4); at += 8;
    if (at + name + bytes > size) break;
    files[std::string((const char*)b + at, name)] = std::string((const char*)b + at + name, bytes);
    at += size_t(name) + bytes;
  }
}

void match_team(int side, const float* p) {
  Bola27Team& t = Bola27Squad(side); t.set = true;
  for (int i = 0; i < 11; i++, p += 3 + player_stat_max) {
    t.place[i][0] = p[0]; t.place[i][1] = p[1]; t.height[i] = p[2];
    memcpy(t.ability[i], p + 3, sizeof(t.ability[i]));
  }
}

static float before[M_STATE], after[M_STATE], owed = 0;

void match_start(unsigned seed, float ours, float theirs, float half, bool human) {
  match_stop();
  if (!env) env = new GameEnv();
  if (!started) { env->start_game(); started = true; }
  played = human;
  auto c = ScenarioConfig::make();
  static const struct { float x, y; e_PlayerRole role; } shape[11] = {
      {-1.0f, 0.0f, e_PlayerRole_GK}, {-0.422f, -0.19576f, e_PlayerRole_LB}, {-0.5f, -0.06356f, e_PlayerRole_CB},
      {-0.5f, 0.06356f, e_PlayerRole_CB}, {-0.422f, 0.19576f, e_PlayerRole_RB}, {-0.184f, -0.1057f, e_PlayerRole_CM},
      {-0.2676f, 0.0f, e_PlayerRole_CM}, {-0.184f, 0.1057f, e_PlayerRole_CM}, {-0.01f, -0.216f, e_PlayerRole_LM},
      {-0.01f, 0.0f, e_PlayerRole_CF}, {-0.01f, 0.216f, e_PlayerRole_RM}};
  for (auto& s : shape) {
    bool striker = s.role == e_PlayerRole_CF, keeper = s.role == e_PlayerRole_GK;
    c->left_team.push_back(FormationEntry(striker ? 0.0f : s.x, striker ? 0.02f : s.y, s.role, false, !keeper));
    c->right_team.push_back(FormationEntry(striker ? -0.12f : (s.x > -0.1f ? -0.05f : s.x), s.y, s.role, false, !keeper));
  }
  c->left_agents = human ? 1 : 0; c->right_agents = 0;
  c->game_engine_random_seed = seed;
  c->left_team_difficulty = ours; c->right_team_difficulty = theirs;
  c->game_duration = 1 << 28;
  // The engine's clock runs 1800 units a step of 0.1 s in a match of its own length; ours is set in real seconds.
  c->second_half = int(half * 10.0f);
  c->end_episode_on_score = false;
  env->reset(*c, true);
  env->state = game_running;
  running = true; owed = 0; Read(after); memcpy(before, after, sizeof(after)); memset(heldFor, 0, sizeof(heldFor)); EndOver(); overAsked = burst = 0; for (auto& f : fooled) f = Fooled(); buttons = 0; stickX = stickY = 0;
}

void match_kick(unsigned b, float power) {
  if (!running) return;
  ContextHolder c(env);
  Player* p = match()->GetTeam(0)->MainSelectedPlayer();
  HumanController* h = p ? p->ExternalController() : nullptr;
  if (h) h->Kick(b & M_SHOOT ? e_ButtonFunction_Shot : b & M_LOFT ? e_ButtonFunction_HighPass : b & M_THROUGH ? e_ButtonFunction_LongPass : e_ButtonFunction_ShortPass, std::fmax(0.0f, std::fmin(power, 1.0f)));
}

void match_input(float x, float y, unsigned b) { stickX = x; stickY = y; buttons = b; if (b & M_FLICK) flickAsked_ms = 1200; if (b & (M_OVER_R | M_OVER_L) && !over.man) { overAsked = 70; overSide = b & M_OVER_L ? -1 : 1; } }
void match_toss(const float* v) { if (!running) return; ContextHolder c(env); Ball* b = match()->GetBall(); b->SetPosition(Vector3(v[0], v[1], v[2])); b->Touch(Vector3(v[3], v[4], v[5])); }

static void Drive() {
  AIControlledKeyboard* k = GetControllers()[0];
  if (!played) { k->SetDisabled(true); return; }
  k->SetDisabled(false);
  k->SetDirection(Vector3(stickX, stickY, 0));
  static const struct { unsigned bit; e_ButtonFunction f; int most; } map[] = {
      // "most": the longest press in ticks that counts, so a kick isn't repeated while the finger rests
      {M_PASS, e_ButtonFunction_ShortPass, 100}, {M_THROUGH, e_ButtonFunction_LongPass, 100}, {M_LOFT, e_ButtonFunction_HighPass, 100},
      {M_SHOOT, e_ButtonFunction_Shot, 100}, {M_SPRINT, e_ButtonFunction_Sprint, 0}, {M_CLOSE, e_ButtonFunction_Dribble, 0},
      {M_PRESS, e_ButtonFunction_Pressure, 0}, {M_TEAMPRESS, e_ButtonFunction_TeamPressure, 0}, {M_SLIDE, e_ButtonFunction_Sliding, 40},
      {M_SWITCH, e_ButtonFunction_Switch, 1}  /* one press, one man: the engine does not look for the edge */, {M_KEEPER, e_ButtonFunction_KeeperRush, 0}};
  int i = 0;
  for (auto& m : map) {
    bool down = buttons & m.bit || (burst > 0 && m.bit == M_SPRINT && std::hypot(stickX, stickY) > 0.5f);  // away from the man he has beaten
    heldFor[i] = down ? heldFor[i] + 1 : 0;
    k->SetButton(m.f, down && (m.most == 0 || heldFor[i] <= m.most));
    i++;
  }
}

static Vector3 Along(const float (*path)[2], float t) {
  float x = std::fmax(0.0f, std::fmin(t * 10.0f, 9.999f)); int i = int(x); float k = x - i;
  float l = (path[i][0] + (path[i + 1][0] - path[i][0]) * k) * over.side, f = path[i][1] + (path[i + 1][1] - path[i][1]) * k;
  return Vector3(-over.ahead.coords[1], over.ahead.coords[0], 0) * l + over.ahead * f;
}

// Before each step of the match: is he to begin, go on or break off?
static bool StepOver() {
  Match* m = match(); Player* p = m->GetTeam(0)->MainSelectedPlayer();
  if (burst > 0) burst--;
  if (over.man) {
    e_FunctionType f = over.man->GetCurrentFunctionType();
    bool touched = m->GetLastTouchTeamID() == 1;  // somebody got a foot in
    bool kick = p && p->ExternalController() && p->ExternalController()->GetActionMode() == 2;
    if (p != over.man || touched || kick || f != e_FunctionType_Movement && f != e_FunctionType_BallControl && f != e_FunctionType_Trap || !m->IsInPlay() || m->IsInSetPiece()) EndOver();
    return over.man != nullptr;
  }
  if (overAsked <= 0) return false;
  overAsked--;
  if (!p || !p->ExternalController() || !m->IsInPlay() || m->IsInSetPiece() || m->GetBallRetainer() || m->GetDesignatedPossessionPlayer() != p || !p->HasPossession() || p->TouchPending()) return false;
  e_FunctionType f = p->GetCurrentFunctionType();
  if (f != e_FunctionType_Movement && f != e_FunctionType_BallControl && f != e_FunctionType_Trap) return false;
  Vector3 ball = m->GetBall()->Predict(0), to = ball.Get2D() - p->GetPosition(), ahead = Hips(p);
  if (ball.coords[2] > 0.25f || to.GetLength() > 1.25f || to.GetDotProduct(ahead) < 0.05f) return false;
  overAsked = 0; over.man = p; over.side = overSide; over.ahead = ahead; over.from = p->GetPosition(); over.ball = ball;
  over.speed = std::fmin(p->GetMovement().GetLength(), 7.0f); over.slowing = over.at = 0; over.looked[0] = over.looked[1] = false; stepOver = true;
  return true;
}

// Does this opponent believe it? The better the dribbler and the worse the defender, the likelier.
static void Look(int which) {
  if (over.looked[which]) return;
  over.looked[which] = true;
  Match* m = match(); std::vector<Player*> men; m->GetTeam(1)->GetActivePlayers(men);
  for (size_t i = 0; i < men.size() && i < 11; i++) {
    Vector3 to = men[i]->GetPosition() * -1.0f - over.man->GetPosition();  // the other team is kept turned round
    if (men[i] == m->GetTeam(1)->GetGoalie() || to.GetLength() > 4.0f || to.GetDotProduct(over.ahead) < 0.0f) continue;
    float chance = 0.60f + over.man->GetStat(technical_dribble) * 0.40f - men[i]->GetStat(technical_standingtackle) * 0.35f - (to.GetLength() < 1.3f ? 0.25f : 0.0f);
    if (which == 0 && fooled[i].man && m->GetActualTime_ms() < fooled[i].until_ms + 10000) chance -= 0.35f;  // not twice in a row
    if (boostrandom(0.0f, 1.0f) < chance) fooled[i] = {men[i], m->GetActualTime_ms() + (which == 0 ? 850ul : 1150ul)};
  }
}

// After each step: he and the ball stand where the recording has them.
static void PlaceOver() {
  Player* p = over.man; Ball* b = match()->GetBall();
  if (match()->GetLastTouchTeamID() == 1 || !match()->IsInPlay()) { EndOver(); return; }
  Vector3 was = p->GetPosition(), at, ball;
  if (over.slowing < SLOW) {  // first he slows down, and the ball comes to his feet
    Look(0);
    over.ahead = Hips(p); float v = over.speed + (0.6f - over.speed) * over.slowing / SLOW, left = SLOW - over.slowing;
    at = over.from + over.ahead * (v * 0.01f); over.from = at; over.slowing += 0.01f;
    Vector3 end = at + over.ahead * ((v + 0.6f) * 0.5f * std::fmax(left - 0.01f, 0.0f)) + Along(ROLL, 0);
    ball = over.ball.Get2D(); ball += (end - ball) * std::fmin(1.0f, 0.02f / std::fmax(left, 0.01f));
  } else {
    over.at += 0.0112f; at = over.from + Along(WAY, over.at); ball = over.from + Along(ROLL, over.at);
    if (over.at > 0.45f) Look(1);
    if (over.at > 0.70f) { stepOver = false; burst = 60; }  // his legs may already choose their first stride away
  }
  Vector3 move = at - was; move.coords[2] = 0; p->OffsetPosition(move);
  Vector3 roll = (ball - over.ball.Get2D()) * 100.0f;
  ball.coords[2] = 0.11f; over.ball = ball; b->SetPosition(ball); b->Touch(roll);
  if (over.at >= 0.97f) { b->Touch(over.ahead * 2.9f + Vector3(-over.ahead.coords[1], over.ahead.coords[0], 0) * (1.2f * over.side)); burst = 60; EndOver(); }
}

void match_step(int ticks) {
  if (!running) return;
  ContextHolder c(env);
  while (ticks-- > 0) {
    Drive();
    bool on = StepOver();
    if (flickAsked_ms > 0) flickAsked_ms -= 10;
    env->context->gameTask->ProcessPhase();
    if (on) PlaceOver();
    env->context->step++;
  }
}

// ---- the engine's body onto ours. It has 13 parts and stands with its arms down, z up and facing -y; ours has 21 bones, y up and facing +z.
struct V { float x, y, z; };
struct Q { float x, y, z, w; };
static Q operator*(Q a, Q b) { return {a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y, a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x, a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w, a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z}; }
static Q Inv(Q a) { return {-a.x, -a.y, -a.z, a.w}; }
static Q Unit(Q a) { float l = std::sqrt(a.x * a.x + a.y * a.y + a.z * a.z + a.w * a.w); return l > 1e-6f ? Q{a.x / l, a.y / l, a.z / l, a.w / l} : Q{0, 0, 0, 1}; }
static Q Mix(Q a, Q b, float k) { float s = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -1.0f : 1.0f; return Unit({a.x + (b.x * s - a.x) * k, a.y + (b.y * s - a.y) * k, a.z + (b.z * s - a.z) * k, a.w + (b.w * s - a.w) * k}); }
static V Norm(V a) { float l = std::sqrt(a.x * a.x + a.y * a.y + a.z * a.z); return l > 1e-6f ? V{a.x / l, a.y / l, a.z / l} : V{0, 1, 0}; }
static Q Arc(V a, V b) { a = Norm(a); b = Norm(b); return Unit({a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x, 1 + a.x * b.x + a.y * b.y + a.z * b.z}); }
static V Turn(Q q, V v) { Q r = q * Q{v.x, v.y, v.z, 0} * Inv(q); return {r.x, r.y, r.z}; }

static V rest[M_BONES];
static const int parent[M_BONES] = {-1, 0, 1, 2, 3, 2, 5, 6, 7, 2, 9, 10, 11, 0, 13, 14, 15, 0, 17, 18, 19};
void match_body(const float* r) { for (int i = 0; i < M_BONES; i++) rest[i] = {r[i * 3], r[i * 3 + 1], r[i * 3 + 2]}; }

static Q Part(const NodeMap& nodes, BodyPart b, bool turned) {
  Quaternion q = nodes[b]->GetDerivedRotation();
  if (turned) q = Quaternion(0, 0, 1, 0) * q;
  return Unit({float(q.elements[0]), float(q.elements[2]), float(-q.elements[1]), float(q.elements[3])});  // same turn seen in our axes
}

static void Pose(const NodeMap& n, bool turned, float* o) {
  Q g[M_BONES];
  Q hips = Part(n, BodyPart::body, turned), chest = Part(n, middle, turned), head = Part(n, neck, turned);
  g[0] = hips; g[1] = Mix(hips, chest, 0.45f); g[2] = chest; g[3] = Mix(chest, head, 0.5f); g[4] = head;
  static const BodyPart arm[2][2] = {{left_shoulder, left_elbow}, {right_shoulder, right_elbow}}, leg[2][3] = {{left_thigh, left_knee, left_ankle}, {right_thigh, right_knee, right_ankle}};
  for (int s = 0; s < 2; s++) {
    int c = 5 + s * 4, t = 13 + s * 4; const V down{0, -1, 0};
    Q up = Part(n, arm[s][0], turned) * Arc(rest[c + 2], down), low = Part(n, arm[s][1], turned) * Arc(rest[c + 3], down);
    // the collar bone carries part of a raised arm
    Q lift = Inv(chest) * up; if (lift.w < 0) lift = {-lift.x, -lift.y, -lift.z, -lift.w};
    float angle = 2 * std::acos(std::fmin(lift.w, 1.0f)), k = angle > 0.46f ? std::fmin((angle - 0.45f) * 0.40f, 0.62f) / angle : 0;
    V to = Turn(lift, rest[c + 2]); g[c] = chest * Mix(Q{0, 0, 0, 1}, Arc(rest[c + 2], to), k);
    g[c + 1] = up; g[c + 2] = low; g[c + 3] = low;
    g[t] = Part(n, leg[s][0], turned) * Arc(rest[t + 1], down); g[t + 1] = Part(n, leg[s][1], turned) * Arc(rest[t + 2], {0, -0.44f, 0.04f});
    g[t + 2] = Part(n, leg[s][2], turned); g[t + 3] = g[t + 2];
  }
  for (int i = 0; i < M_BONES; i++, o += 4) { Q l = Unit(i ? Inv(g[parent[i]]) * g[i] : g[0]); o[0] = l.x; o[1] = l.y; o[2] = l.z; o[3] = l.w; }
}

static bool slow[M_PEOPLE];
static float* Person(float* o, PlayerBase* p, Player* player, bool turned, Player* selected, Player* owner, int index) {
  memset(o, 0, sizeof(float) * M_PERSON);
  if (!p || !p->IsActive() || !p->GetHumanoidNode()) { moves[index] = ""; return o + M_PERSON; }
  float s = turned ? -1.0f : 1.0f;
  const Anim* a = p->GetCurrentAnim();
  Vector3 at = p->GetPosition(), go = p->GetMovement();
  o[0] = 1; o[1] = at.coords[0] * s; o[2] = at.coords[1] * s; o[3] = go.coords[0] * s; o[4] = go.coords[1] * s;
  o[5] = float(p->GetCurrentFunctionType()); o[6] = float(a->frameNum); o[7] = float(a->anim ? a->anim->GetFrameCount() : 0); o[8] = float(a->touchFrame);
  o[9] = p == selected; o[10] = p == match()->GetBallRetainer() ? 2.0f : p == owner ? 1.0f : 0.0f; o[11] = player ? player->HasCards() : 0; o[12] = p->GetFatigueFactorInv();
  slow[index] = p->Slowed(); moveNames[index] = a->anim ? a->anim->GetName() : ""; moves[index] = moveNames[index].c_str();
  const NodeMap& nodes = p->GetNodeMap();
  Vector3 hips = nodes[BodyPart::body]->GetDerivedPosition();
  o[13] = hips.coords[0] * s - o[1]; o[14] = hips.coords[2]; o[15] = hips.coords[1] * s - o[2];
  Pose(nodes, turned, o + 16);
  // where the ball will be when he touches it, and with what: 1 left foot, 2 right foot, 3 head, 4 hands or body
  float* t = o + 16 + M_BONES * 4; t[0] = a->touchPos.coords[0] * s; t[1] = a->touchPos.coords[1] * s; t[2] = a->touchPos.coords[2];
  if (a->anim && a->touchFrame >= 0) { const std::string& b = a->anim->GetVariable("touch_bodypart"); t[3] = b.find("left_foot") != std::string::npos || b.find("left_leg") != std::string::npos ? 1.0f : b.find("right_foot") != std::string::npos || b.find("right_leg") != std::string::npos ? 2.0f : b.find("head") != std::string::npos ? 3.0f : 4.0f; if (t[3] == 3.0f && moveNames[index].find("chest") != std::string::npos) t[3] = 4.0f; }
  if (p == over.man && over.slowing >= SLOW) { o[5] = 20; o[6] = over.at * 60.0f; o[7] = over.side > 0 ? 1.0f : 2.0f; o[8] = -1; o[10] = 1; t[0] = over.ahead.coords[0]; t[1] = over.ahead.coords[1]; }
  return o + M_PERSON;
}

// Our match runs a little slower than the engine's own, which is hurried next to real football.
static const float PACE = 0.93f;
static void Read(float* o) {
  memset(o, 0, sizeof(float) * M_STATE);
  if (!running) return;
  ContextHolder c(env);
  Match* m = match(); Ball* ball = m->GetBall();
  Vector3 b = ball->Predict(0), v = ball->GetMovement();
  const RefereeBuffer& ref = m->GetReferee()->GetBuffer();
  Player* owner = m->GetDesignatedPossessionPlayer(); if (owner && !owner->HasPossession()) owner = nullptr;
  o[0] = float(m->GetActualTime_ms()) * 0.001f; o[1] = b.coords[0]; o[2] = b.coords[1]; o[3] = b.coords[2];
  o[4] = v.coords[0]; o[5] = v.coords[1]; o[6] = v.coords[2];
  o[7] = float(m->GetScore(0)); o[8] = float(m->GetScore(1));
  o[9] = m->IsInPlay(); o[10] = m->IsInSetPiece();
  o[11] = ref.active ? float(ref.desiredSetPiece) : 0; o[12] = float(ref.teamID);
  o[13] = float(ref.prepareTime) * 0.001f; o[14] = float(ref.startTime) * 0.001f;
  o[15] = float(m->GetReferee()->GetCurrentFoulType()); o[16] = float(m->GetMatchPhase());
  o[17] = float(m->GetLastTouchTeamID()); o[18] = m->IsGoalScored(); o[19] = float(m->GetMatchTime_ms()) * 0.001f;
  o[20] = ball->BallTouchesNet();
  Vector3 spin = ball->GetRotation(); o[21] = spin.coords[0]; o[22] = spin.coords[1]; o[23] = spin.coords[2];
  for (int i = 4; i < 7; i++) o[i] *= PACE;
  float* p = o + M_HEAD; int index = 0;
  for (int t = 0; t < 2; t++) {
    std::vector<Player*> all; m->GetTeam(t)->GetAllPlayers(all);
    Player* chosen = t == 0 && played ? m->GetTeam(0)->MainSelectedPlayer() : nullptr;
    for (int i = 0; i < 11; i++, index++) p = Person(p, i < int(all.size()) ? all[i] : nullptr, i < int(all.size()) ? all[i] : nullptr, t == 1, chosen, owner, index);
  }
  std::vector<PlayerBase*> men; m->GetOfficialPlayers(men);
  for (int i = 0; i < 3; i++, index++) p = Person(p, i < int(men.size()) ? men[i] : nullptr, nullptr, false, nullptr, nullptr, index);
  for (int i = 0; i < M_PEOPLE; i++) { o[M_HEAD + i * M_PERSON + 3] *= PACE; o[M_HEAD + i * M_PERSON + 4] *= PACE; }
}

void match_read(float* o) {
  if (owed < 0) { Read(o); return; }
  float k = std::fmin(owed * 100.0f, 1.0f); memcpy(o, after, sizeof(after));
  auto lerp = [&](int i) { o[i] = before[i] + (after[i] - before[i]) * k; };
  if (std::fabs(after[1] - before[1]) + std::fabs(after[2] - before[2]) < 1.5f) for (int i = 0; i < 7; i++) lerp(i);
  for (int p = 0; p < M_PEOPLE; p++) {
    int b = M_HEAD + p * M_PERSON;
    if (before[b] != after[b] || std::fabs(after[b + 1] - before[b + 1]) + std::fabs(after[b + 2] - before[b + 2]) > 0.6f) continue;
    for (int i = 1; i < 5; i++) lerp(b + i);
    for (int i = 13; i < 16; i++) lerp(b + i);
    for (int i = 0; i < M_BONES; i++) { int at = b + 16 + i * 4; Q q = Mix({before[at], before[at + 1], before[at + 2], before[at + 3]}, {after[at], after[at + 1], after[at + 2], after[at + 3]}, k); o[at] = q.x; o[at + 1] = q.y; o[at + 2] = q.z; o[at + 3] = q.w; }
  }
}

// A slowed move stands still for some ticks; this spreads the steps out again.
static void Ease() {
  for (int p = 0; p < M_PEOPLE; p++) {
    if (!slow[p]) continue;
    float *a = after + M_HEAD + p * M_PERSON, *b = before + M_HEAD + p * M_PERSON; const float k = 0.30f;
    if (std::fabs(a[1] - b[1]) + std::fabs(a[2] - b[2]) > 0.6f) continue;
    for (int i : {1, 2, 13, 14, 15}) a[i] = b[i] + (a[i] - b[i]) * k;
    for (int i = 0; i < M_BONES; i++) { float *x = a + 16 + i * 4, *y = b + 16 + i * 4; Q q = Mix({y[0], y[1], y[2], y[3]}, {x[0], x[1], x[2], x[3]}, k); x[0] = q.x; x[1] = q.y; x[2] = q.z; x[3] = q.w; }
  }
}

void match_run(float seconds) {
  if (!running) return;
  owed += std::fmin(seconds, 0.1f) * PACE;
  while (owed >= 0.01f) { owed -= 0.01f; memcpy(before, after, sizeof(after)); match_step(1); Read(after); Ease(); }
}

const char* match_move(int person) { return person >= 0 && person < M_PEOPLE && moves[person] ? moves[person] : ""; }

void match_stop() { running = false; }
