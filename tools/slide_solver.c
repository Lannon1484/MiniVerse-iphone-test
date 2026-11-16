/* Optimal sliding-tile solver (IDA* with Manhattan distance). Used by tools/gen_slide_levels.py.
 * usage: slide_solver W H node_cap t0 t1 ... t(W*H-1)      (0 = the empty space, goal = 1,2,..,n-1,0)
 * prints "OK n m1 m2 ..." where m is the cell index the player taps for each move (the tile next to the empty space),
 * or "FAIL" when node_cap nodes were not enough.  Build: gcc -O2 -o slide_solver tools/slide_solver.c
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static int W, H, N;
static int b[25], md[25][25], path[200], bound, best_len;
static long long nodes, cap;
static int nb[25][4], nbn[25];
static int h_full(void) { int h = 0; for (int i = 0; i < N; i++) if (b[i]) h += md[b[i]][i]; return h; }
static int dfs(int g, int h, int empty, int prev) {
    int f = g + h;
    if (f > bound) return f;
    if (h == 0) { best_len = g; return -1; }
    if (++nodes > cap) return -2;
    int mn = 1 << 30;
    for (int k = 0; k < nbn[empty]; k++) {
        int c = nb[empty][k];
        if (c == prev) continue;
        int t = b[c];
        int nh = h - md[t][c] + md[t][empty];
        b[empty] = t; b[c] = 0; path[g] = c;
        int r = dfs(g + 1, nh, c, empty);
        b[c] = t; b[empty] = 0;
        if (r == -1) return -1;
        if (r == -2) return -2;
        if (r < mn) mn = r;
    }
    return mn;
}
int main(int argc, char **argv) {
    if (argc < 5) return 2;
    W = atoi(argv[1]); H = atoi(argv[2]); cap = atoll(argv[3]); N = W * H;
    for (int i = 0; i < N; i++) b[i] = atoi(argv[4 + i]);
    for (int t = 1; t < N; t++) for (int p = 0; p < N; p++) {
        int gx = (t - 1) % W, gy = (t - 1) / W;
        md[t][p] = abs(p % W - gx) + abs(p / W - gy);
    }
    for (int i = 0; i < N; i++) {
        nbn[i] = 0; int x = i % W, y = i / W;
        if (y > 0) nb[i][nbn[i]++] = i - W;
        if (x > 0) nb[i][nbn[i]++] = i - 1;
        if (x < W - 1) nb[i][nbn[i]++] = i + 1;
        if (y < H - 1) nb[i][nbn[i]++] = i + W;
    }
    int empty = 0; for (int i = 0; i < N; i++) if (!b[i]) empty = i;
    int h = h_full(); bound = h;
    for (;;) {
        int r = dfs(0, h, empty, -1);
        if (r == -1) { printf("OK %d", best_len); for (int i = 0; i < best_len; i++) printf(" %d", path[i]); printf("\n"); return 0; }
        if (r == -2 || r >= (1 << 30)) { printf("FAIL\n"); return 0; }
        bound = r;
    }
}
