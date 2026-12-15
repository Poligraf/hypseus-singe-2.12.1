// Start / Select keys: unit test. g++ -std=c++11 -I<repo>/src/io start_chord_test.cpp && ./a.out
#include "pandory_start.h"
#include <cstdio>
using namespace pandory;
static int fails = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); ++fails; } } while (0)
struct Log {
    int t[12]; int n[12] = {};  // first time each action happened, count
    Log() { for (int i = 0; i < 12; ++i) t[i] = -1; }
    void add(const Acts &a, int now) { for (int i = 0; i < a.n; ++i) { if (t[a.a[i]] < 0) t[a.a[i]] = now; ++n[a.a[i]]; } }
    bool got(StartAct x) const { return n[x] > 0; }
};
static void run(StartKeys &c, Log &l, int from, int to) { for (int t = from; t <= to; t += 4) l.add(c.Poll(t), t); }
int main() {
    for (int k = 0; k < 2; ++k) // every press length 1..60 frames: a coin, then Start, never together, Start up after
        for (int len = 1; len <= 60; ++len) {
            StartKeys c; Log l; const StartAct dn = k ? ACT_START2_DOWN : ACT_START1_DOWN, up = k ? ACT_START2_UP : ACT_START1_UP, cd = k ? ACT_COIN2_DOWN : ACT_COIN_DOWN, cu = k ? ACT_COIN2_UP : ACT_COIN_UP;
            c.Down(k, 0); int t = 0; const int rel = len * 16;
            for (; t < rel; t += 4) l.add(c.Poll(t), t);
            l.add(c.Up(k, rel), rel); run(c, l, rel, rel + 1200);
            CHECK(l.got(cd)); CHECK(l.got(dn)); CHECK(l.got(up)); CHECK(l.got(cu));
            CHECK(l.n[k ? ACT_COIN_DOWN : ACT_COIN2_DOWN] == 0);    // Start 1 is coin 1, Start 2 is coin 2
            CHECK(l.t[cd] >= 100);                                  // held back
            CHECK(l.t[cu] <= l.t[dn]);                              // the coin is over before Start
            CHECK(l.t[cd] < l.t[dn]);
            CHECK(l.t[up] - l.t[dn] >= 250);                        // a tap still gives Start a long pulse
            CHECK(l.n[dn] == 1 && l.n[cd] == 1);
            CHECK(!l.got(ACT_QUIT));
        }
    for (int gap = 0; gap < 100; gap += 4) { // the chord, keys `gap` ms apart: no coin, no Start; a tap = pause, nothing else
        StartKeys c; Log l; c.Down(0, 0); run(c, l, 0, gap); l.add(c.Down(1, gap), gap);
        run(c, l, gap, 1000);
        CHECK(!l.got(ACT_COIN_DOWN) && !l.got(ACT_COIN2_DOWN)); CHECK(!l.got(ACT_START1_DOWN)); CHECK(!l.got(ACT_START2_DOWN));
        l.add(c.Up(1, 1000), 1000); l.add(c.Up(0, 1010), 1010); run(c, l, 1010, 1400);
        CHECK(l.n[ACT_PAUSE] == 1); CHECK(!l.got(ACT_QUIT)); CHECK(!l.got(ACT_START1_UP));
        Log m; m.add(c.Down(0, 3000), 3000); run(c, m, 3000, 3800); CHECK(m.got(ACT_START1_DOWN) && m.got(ACT_COIN_DOWN)); // works again
    }
    { // keys further apart than the hold-back: no chord, both play out, no pause, no quit
        StartKeys c; Log l; c.Down(0, 0); run(c, l, 0, 150); c.Down(1, 200); run(c, l, 200, 900);
        CHECK(l.got(ACT_START1_DOWN)); CHECK(l.got(ACT_START2_DOWN)); CHECK(!l.got(ACT_PAUSE)); CHECK(!l.got(ACT_QUIT));
    }
    { // the chord held 3 s leaves the game, once, and no pause after
        StartKeys c; Log l; c.Down(0, 0); l.add(c.Down(1, 10), 10); run(c, l, 10, 2900); CHECK(!l.got(ACT_QUIT));
        run(c, l, 2900, 6000); CHECK(l.n[ACT_QUIT] == 1);
        l.add(c.Up(0, 6000), 6000); l.add(c.Up(1, 6004), 6004); CHECK(!l.got(ACT_PAUSE));
    }
    { // a real Select key: tap = pause; hold = quit
        StartKeys c; Log l; l.add(c.SelectDown(0), 0); l.add(c.SelectUp(), 200); CHECK(l.n[ACT_PAUSE] == 1 && !l.got(ACT_QUIT));
        StartKeys d; Log m; d.SelectDown(0); run(d, m, 0, 3500); m.add(d.SelectUp(), 3500); CHECK(m.n[ACT_QUIT] == 1 && !m.got(ACT_PAUSE));
    }
    { // default: Start 1 puts coin 1 in first and Start 2 puts coin 2 in first (the credit comes with the press)
        StartKeys c; Log l; c.Down(0, 0); run(c, l, 0, 100); l.add(c.Up(0, 100), 100); run(c, l, 100, 1200);
        CHECK(l.got(ACT_COIN_DOWN) && !l.got(ACT_COIN2_DOWN)); CHECK(l.got(ACT_START1_DOWN) && l.got(ACT_START1_UP)); CHECK(l.t[ACT_COIN_UP] <= l.t[ACT_START1_DOWN]);
        StartKeys d; Log m; d.Down(1, 0); run(d, m, 0, 100); m.add(d.Up(1, 100), 100); run(d, m, 100, 1200);
        CHECK(m.got(ACT_COIN2_DOWN) && m.got(ACT_START2_DOWN) && !m.got(ACT_COIN_DOWN)); CHECK(m.t[ACT_COIN2_UP] <= m.t[ACT_START2_DOWN]);
    }
    { // automatic coin off for Start 1: Start alone, right after the hold-back, no coin
        StartKeys c; c.SetAutoCoin(false); Log l; c.Down(0, 0); run(c, l, 0, 100); l.add(c.Up(0, 100), 100); run(c, l, 100, 1200);
        CHECK(!l.got(ACT_COIN_DOWN) && !l.got(ACT_COIN_UP)); CHECK(l.got(ACT_START1_DOWN) && l.got(ACT_START1_UP)); CHECK(l.t[ACT_START1_DOWN] <= 120);
    }
    { // a key held through the chord stays dead until let go; key repeat does nothing
        StartKeys c; Log l; c.Down(0, 0); l.add(c.Down(1, 5), 5); l.add(c.Up(1, 100), 100); l.add(c.Down(1, 120), 120); l.add(c.Down(1, 125), 125);
        run(c, l, 120, 700); CHECK(l.n[ACT_PAUSE] == 1); CHECK(!l.got(ACT_QUIT)); CHECK(!l.got(ACT_COIN_DOWN) && !l.got(ACT_COIN2_DOWN)); CHECK(!l.got(ACT_START1_DOWN)); CHECK(!l.got(ACT_START2_DOWN));
    }
    if (fails) { printf("%d failure(s)\n", fails); return 1; }
    printf("start keys ok\n"); return 0;
}
