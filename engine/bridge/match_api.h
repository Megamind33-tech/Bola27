// Bola27: the plain interface between the match engine and the game. Metres; x along the pitch, y across it, z up; our team attacks +x.
#pragma once
#include <cstddef>
extern "C" {
enum { M_PEOPLE = 25, M_BONES = 21, M_HEAD = 24, M_PERSON = 20 + M_BONES * 4, M_STATE = M_HEAD + M_PEOPLE * M_PERSON };
enum { M_PASS = 1, M_THROUGH = 2, M_LOFT = 4, M_SHOOT = 8, M_SPRINT = 16, M_CLOSE = 32, M_PRESS = 64, M_TEAMPRESS = 128, M_SLIDE = 256, M_SWITCH = 512, M_KEEPER = 1024, M_FLICK = 2048, M_OVER_R = 4096, M_OVER_L = 8192, M_CALL = 16384, M_DIVE = 32768 };
/// The engine's data files, packed as: name length, size, name, bytes (lengths are 32-bit).
void match_data(const unsigned char* bytes, size_t size);
/// One team's 11 players: x, y (-1..1), height, then 22 abilities (0..1) each.
void match_team(int side, const float* players);
/// Starts a match. half = seconds of play in each half.
void match_start(unsigned seed, float ours, float theirs, float half, bool played);
/// A kick when the finger lifts: one of M_PASS, M_THROUGH, M_LOFT or M_SHOOT, power 0..1.
void match_kick(unsigned button, float power);
void match_input(float x, float y, unsigned buttons);
/// Where each of our skeleton's 21 bones starts from its parent, standing at rest (x left, y up, z forward).
void match_body(const float* rest);
/// Moves the match on by this many hundredths of a second.
void match_step(int ticks);
/// Moves it on by real time and smooths what is read between two steps.
void match_run(float seconds);
void match_read(float* out);
const char* match_move(int person);
/// For training and tests: puts the ball somewhere with a speed.
/// A side's shape, before the start: x, y, role for each of 11 (x -1 own goal .. 0 halfway, y -0.25 left .. 0.25 right).
void match_shape(int side, const float* posts);
void match_only(int slot);  // before a start: the thumbs keep to this one man of side 0 (a career as a player); -1 for the whole team
/// Another man on for the one in this place: height, then 22 abilities.
void match_swap(int side, int slot, const float* man);
/// Set piece on request: 5 corner, 3 free kick, 6 penalty ... as the engine numbers them; x, y where the ball lies.
void match_piece(int piece, int side, float x, float y, float wait);
void match_toss(const float* place_and_speed);
void match_stop();
}
