// Start1+Start2 = Select: unit test. g++ -std=c++11 -I../../../src/io start_chord_test.cpp && ./a.out
#include "pandory_start.h"
#include <cstdio>
using namespace pandory;
static int fails = 0;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); ++fails; } } while (0)
static bool has(const Acts &a, StartAct x) { for (int i = 0; i < a.n; ++i) if (a.a[i] == x) return true; return false; }
struct Log { bool got[7] = {}; void add(const Acts &a) { for (int i = 0; i < a.n; ++i) got[a.a[i]] = true; } };
int main() {
    { // a long press of Start 1 reaches the game after the hold-back, and ends
        StartChord c; Log l; l.add(c.Down(0, 0)); CHECK(!l.got[ACT_START1_DOWN]);
        l.add(c.Poll(50)); CHECK(!l.got[ACT_START1_DOWN]);
        l.add(c.Poll(100)); CHECK(l.got[ACT_START1_DOWN]);
        l.add(c.Up(0, 500)); CHECK(l.got[ACT_START1_UP]); CHECK(!l.got[ACT_SELECT_DOWN]);
    }
    for (int k = 0; k < 2; ++k) { // a quick tap still reaches the game, with a pulse, for each player
        StartChord c; Log l; l.add(c.Down(k, 0)); l.add(c.Up(k, 30));
        CHECK(l.got[k ? ACT_START2_DOWN : ACT_START1_DOWN]); CHECK(!l.got[k ? ACT_START2_UP : ACT_START1_UP]);
        l.add(c.Poll(100)); CHECK(l.got[k ? ACT_START2_UP : ACT_START1_UP]);
    }
    for (int gap = 0; gap < 100; gap += 7) { // the chord, keys `gap` ms apart: Select, and no Start reaches the game
        StartChord c; Log l; l.add(c.Down(0, 0)); l.add(c.Poll(gap)); l.add(c.Down(1, gap));
        CHECK(l.got[ACT_SELECT_DOWN]);
        for (int t = gap; t < 1000; t += 10) l.add(c.Poll(t));
        CHECK(!l.got[ACT_START1_DOWN]); CHECK(!l.got[ACT_START2_DOWN]);
        l.add(c.Up(1, 1000)); CHECK(l.got[ACT_SELECT_UP]); l.add(c.Up(0, 1010));
        CHECK(!l.got[ACT_START1_UP]); CHECK(!l.got[ACT_START1_DOWN]); CHECK(!l.got[ACT_QUIT]);
        // and it works again afterwards
        Log m; m.add(c.Down(0, 2000)); m.add(c.Poll(2100)); CHECK(m.got[ACT_START1_DOWN]); CHECK(!m.got[ACT_SELECT_DOWN]);
    }
    { // keys more than the hold-back apart: both reach the game, no Select
        StartChord c; Log l; l.add(c.Down(0, 0)); l.add(c.Poll(150)); l.add(c.Down(1, 200)); l.add(c.Poll(400));
        CHECK(l.got[ACT_START1_DOWN]); CHECK(l.got[ACT_START2_DOWN]); CHECK(!l.got[ACT_SELECT_DOWN]);
    }
    { // the chord held 3 s leaves the game, once
        StartChord c; Log l; int q = 0; l.add(c.Down(0, 0)); l.add(c.Down(1, 10));
        for (int t = 10; t < 6000; t += 16) { Acts a = c.Poll(t); if (has(a, ACT_QUIT)) ++q; if (t < 2900) CHECK(!has(a, ACT_QUIT)); }
        CHECK(q == 1);
        Log s; StartChord d; s.add(d.Down(0, 0)); s.add(d.Down(1, 10)); for (int t = 10; t < 2900; t += 16) s.add(d.Poll(t)); CHECK(!s.got[ACT_QUIT]);
    }
    { // a key held through the chord stays dead until let go; key repeat does nothing
        StartChord c; Log l; l.add(c.Down(0, 0)); l.add(c.Down(1, 5)); l.add(c.Up(1, 100)); l.add(c.Down(1, 120)); l.add(c.Down(1, 125));
        for (int t = 120; t < 600; t += 10) l.add(c.Poll(t));
        CHECK(!l.got[ACT_START1_DOWN]); CHECK(!l.got[ACT_START2_DOWN]);
    }
    if (fails) { printf("%d failure(s)\n", fails); return 1; }
    printf("start chord ok\n"); return 0;
}
