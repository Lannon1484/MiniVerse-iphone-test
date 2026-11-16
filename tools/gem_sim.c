/* Gem Blocks simulator (rules mirror of scripts/gem_blocks.gd).
 *   gem_sim RUNS SEED PLAYER LAYOUT SINGLE_CHANCE BIG_BIAS MAXSCORE
 *   PLAYER: avg | good      LAYOUT: 64 chars, '#' = filled start cell, '.' = empty
 * Prints one final score per run (the game is stopped at MAXSCORE or after 2000 placements).
 * The two players are an ASSUMPTION (not measured on people):
 *   good: plans all three pieces of a set (order and place, best 4 candidates per step) with a board-shape heuristic.
 *   avg : places one piece at a time, sometimes picks a piece at random, adds noise to the heuristic, and 12% of the time places randomly.
 * Rules: a set has 3 pieces; a piece scores 5 per cell; every full row/column (cleared together) adds 40;
 * the round ends when no remaining piece of the set fits, or at the cap.
 */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <math.h>
typedef uint64_t u64;
static const int SX[9][4] = {{0},{0,1},{0,0},{0,1,0},{0,1,2},{0,0,0},{0,1,0,1},{0,1,2,1},{0,0,1}};
static const int SY[9][4] = {{0},{0,0},{0,1},{0,0,1},{0,0,0},{0,1,2},{0,0,1,1},{0,0,0,1},{0,1,1}};
static const int SN[9] = {1,2,2,3,3,3,4,4,3};
static u64 MASK[9][64], ROW[8], COL[8];
static u64 rs;
static u64 rnd(void) { rs ^= rs >> 12; rs ^= rs << 25; rs ^= rs >> 27; return rs * 2685821657736338717ULL; }
static double rf(void) { return (rnd() >> 11) * (1.0 / 9007199254740992.0); }
static double gauss(void) { double u = rf() + 1e-12, v = rf(); return sqrt(-2.0 * log(u)) * cos(6.283185307179586 * v); }
static int ri(int n) { return (int)(rf() * n); }

static void init(void) {
    for (int y = 0; y < 8; y++) ROW[y] = 0xFFULL << (8 * y);
    for (int x = 0; x < 8; x++) COL[x] = 0x0101010101010101ULL << x;
    for (int s = 0; s < 9; s++) for (int p = 0; p < 64; p++) {
        int ox = p % 8, oy = p / 8, ok = 1; u64 m = 0;
        for (int k = 0; k < SN[s]; k++) { int x = ox + SX[s][k], y = oy + SY[s][k]; if (x > 7 || y > 7) ok = 0; else m |= 1ULL << (y * 8 + x); }
        MASK[s][p] = ok ? m : 0;
    }
}
static int clear_lines(u64 *b) {
    u64 clr = 0; int n = 0;
    for (int y = 0; y < 8; y++) if ((*b & ROW[y]) == ROW[y]) { clr |= ROW[y]; n++; }
    for (int x = 0; x < 8; x++) if ((*b & COL[x]) == COL[x]) { clr |= COL[x]; n++; }
    *b &= ~clr; return n;
}
static double heur(u64 b) {
    int trans = 0;
    for (int y = 0; y < 8; y++) { u64 r = (b >> (8 * y)) & 0xFF; u64 x = (r << 1) | 1 | (1 << 9); trans += __builtin_popcountll((x ^ (x >> 1)) & 0x1FF); }
    for (int x = 0; x < 8; x++) { u64 c = 0; for (int y = 0; y < 8; y++) c |= ((b >> (y * 8 + x)) & 1ULL) << y; u64 v = (c << 1) | 1 | (1 << 9); trans += __builtin_popcountll((v ^ (v >> 1)) & 0x1FF); }
    u64 up = (b << 8) | 0xFFULL, dn = (b >> 8) | (0xFFULL << 56);
    u64 lf = ((b << 1) & ~COL[0]) | COL[0], rt = ((b >> 1) & ~COL[7]) | COL[7];
    int pockets = __builtin_popcountll(~b & up & dn & lf & rt);
    return -0.6 * trans - 4.0 * pockets - 0.5 * __builtin_popcountll(b);
}
typedef struct { int piece, pos; } Move;
typedef struct { double v; int piece, pos; u64 b; int gain; } Cand;
static int cmpc(const void *a, const void *b) { double d = ((const Cand *)b)->v - ((const Cand *)a)->v; return d > 0 ? 1 : (d < 0 ? -1 : 0); }
static int gather(u64 b, const int *offers, int used, int gain, Cand *out) {
    int n = 0;
    for (int i = 0; i < 3; i++) {
        if ((used >> i) & 1) continue;
        int s = offers[i];
        for (int p = 0; p < 64; p++) {
            u64 m = MASK[s][p];
            if (!m || (b & m)) continue;
            u64 nb = b | m; int lines = clear_lines(&nb);
            int g = gain + SN[s] * 5 + lines * 40;
            out[n].v = 0.6 * g + heur(nb); out[n].piece = i; out[n].pos = p; out[n].b = nb; out[n].gain = g; n++;
        }
    }
    return n;
}
static double rec(u64 b, const int *offers, int used, int gain, int depth, int K, Move *seq, int *len) {
    Cand c[200]; int n = gather(b, offers, used, gain, c);
    if (n == 0) { *len = depth; return (used == 7) ? 0 : -300.0; }
    qsort(c, n, sizeof(Cand), cmpc);
    if (n > K) n = K;
    double best = -1e18; Move bs[3]; int bl = depth;
    for (int k = 0; k < n; k++) {
        Move sub[3]; int sl; double v;
        sub[depth].piece = c[k].piece; sub[depth].pos = c[k].pos;
        int nu = used | (1 << c[k].piece);
        if (nu == 7) { v = c[k].v; sl = depth + 1; }
        else { for (int j = 0; j < depth; j++) sub[j] = seq[j]; v = rec(c[k].b, offers, nu, c[k].gain, depth + 1, K, sub, &sl); }
        if (v > best) { best = v; bl = sl; for (int j = depth; j < sl; j++) bs[j] = sub[j]; }
    }
    for (int j = depth; j < bl; j++) seq[j] = bs[j];
    *len = bl; return best;
}
static int has_moves(u64 b, const int *offers) {
    for (int i = 0; i < 3; i++) { if (offers[i] < 0) continue; for (int p = 0; p < 64; p++) { u64 m = MASK[offers[i]][p]; if (m && !(b & m)) return 1; } }
    return 0;
}
static int pick_shape(double big_bias) {
    static const int BIG[4] = {4,5,6,7}, SMALL[4] = {1,2,3,8};
    return (rf() < big_bias) ? BIG[ri(4)] : SMALL[ri(4)];
}
static int play(int good, u64 b, double single, double big, int maxscore) {
    int score = 0, placed = 0, offers[3];
    for (;;) {
        offers[0] = rf() < single ? 0 : pick_shape(big); offers[1] = pick_shape(big); offers[2] = pick_shape(big);
        for (int i = 2; i > 0; i--) { int j = ri(i + 1), t = offers[i]; offers[i] = offers[j]; offers[j] = t; }
        if (placed == 0) {   /* the game re-rolls a first set that has no legal move (up to 20 times) */
            for (int t = 0; t < 20 && !has_moves(b, offers); t++) {
                offers[0] = rf() < single ? 0 : pick_shape(big); offers[1] = pick_shape(big); offers[2] = pick_shape(big);
            }
        }
        if (!has_moves(b, offers)) return score;
        int used = 0;
        if (good) {
            Move seq[3]; int len = 0;
            rec(b, offers, 0, 0, 0, 4, seq, &len);
            if (len == 0) return score;
            for (int k = 0; k < len; k++) {
                int s = offers[seq[k].piece]; b |= MASK[s][seq[k].pos]; int lines = clear_lines(&b);
                score += SN[s] * 5 + lines * 40; placed++; offers[seq[k].piece] = -1; used |= 1 << seq[k].piece;
                if (score >= maxscore || placed > 2000) return score;
                if (used != 7 && !has_moves(b, offers)) return score;
            }
            if (used != 7) return score;      /* planned sequence ended early: stuck */
        } else {
            while (used != 7) {
                Cand c[200]; int total = 0;
                int pool[3], np = 0;
                for (int i = 0; i < 3; i++) if (!((used >> i) & 1)) pool[np++] = i;
                int only = (rf() < 0.5) ? pool[ri(np)] : -1;
                int tmp_used = used;
                if (only >= 0) tmp_used = 7 & ~(1 << only);
                int n = gather(b, offers, tmp_used, 0, c);
                if (n == 0) { tmp_used = used; n = gather(b, offers, tmp_used, 0, c); }
                if (n == 0) return score;
                int pick;
                if (rf() < 0.12) pick = ri(n);
                else { pick = 0; double bv = -1e18; for (int k = 0; k < n; k++) { double v = c[k].v + 3.0 * gauss(); if (v > bv) { bv = v; pick = k; } } }
                int i = c[pick].piece, s = offers[i]; b |= MASK[s][c[pick].pos]; int lines = clear_lines(&b);
                score += SN[s] * 5 + lines * 40; placed++; offers[i] = -1; used |= 1 << i;
                if (score >= maxscore || placed > 2000) return score;
                if (used != 7 && !has_moves(b, offers)) return score;
            }
        }
    }
}
int main(int argc, char **argv) {
    if (argc < 8) { fprintf(stderr, "usage: gem_sim RUNS SEED avg|good LAYOUT SINGLE BIG MAXSCORE\n"); return 1; }
    init();
    int runs = atoi(argv[1]); rs = (u64)atoll(argv[2]) * 2654435761ULL + 88172645463325252ULL;
    int good = strcmp(argv[3], "good") == 0; u64 start = 0;
    for (int i = 0; i < 64 && argv[4][i]; i++) if (argv[4][i] == '#') start |= 1ULL << i;
    double single = atof(argv[5]), big = atof(argv[6]); int maxscore = atoi(argv[7]);
    for (int r = 0; r < runs; r++) printf("%d\n", play(good, start, single, big, maxscore));
    return 0;
}
