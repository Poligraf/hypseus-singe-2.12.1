// SPDX-License-Identifier: GPL-3.0-or-later
// Pandory DX cabinet keys that are not game buttons: Start 1 / Start 2 and Select. Pure: the clock (ms) is passed in.
//  * Start 2 gives its own credit (coin 2, as in the published package); Start 1 is only Start unless SetAutoCoin(true) (then coin 1 first): a press plays out "coin, then Start" (the game never needs a coin key or a Select).
//    The press is held back kHold ms first, so the first key of a chord does nothing in the game; a quick tap still reaches
//    the game (Start is held at least kPulse ms).
//  * Start 1 + Start 2 pressed together = Select (for a cabinet that has no Select key). A real Select key does the same.
//  * Select (or the chord): a tap = the game's pause, held kQuitHold ms = leave the game. The six game buttons and Start stay the game's.
// Unit test: ports/pandory/tests/start_chord_test.cpp
#pragma once
#include <stdint.h>

namespace pandory {

enum StartAct { ACT_COIN_DOWN, ACT_COIN_UP, ACT_START1_DOWN, ACT_START1_UP, ACT_START2_DOWN, ACT_START2_UP, ACT_PAUSE, ACT_QUIT, ACT_COIN2_DOWN, ACT_COIN2_UP };

struct Acts {
    StartAct a[12];
    int n = 0;
    void add(StartAct x) { if (n < 12) a[n++] = x; }
};

class StartKeys {
public:
    static const uint32_t kHold = 100, kCoin = 160, kGap = 120, kPulse = 260, kQuitHold = 3000;
    static const uint32_t kStartAt = kHold + kCoin + kGap;

    Acts Down(int k, uint32_t now) {
        Acts r;
        if (m_down[k]) return r; // key repeat
        m_down[k] = true;
        if (m_latched) return r;  // a key pressed while the chord is still held stays dead
        const int o = 1 - k;
        if (m_s[o].active && !m_s[o].cd && m_down[o]) { // the chord: nothing reaches the game
            m_s[o].active = false;
            m_latched = true;
            SelDown(now);
            return r;
        }
        Finish(k, r); // a tap still being played out
        m_s[k] = Seq(); m_s[k].active = true; m_s[k].at = now;
        return r;
    }
    Acts Up(int k, uint32_t now) {
        Acts r;
        if (!m_down[k]) return r;
        m_down[k] = false;
        if (m_latched) {
            SelUp(r);
            if (!m_down[0] && !m_down[1]) m_latched = false;
            return r;
        }
        if (m_s[k].active) { m_s[k].released = true; m_s[k].relAt = now; if (!m_s[k].cd) {} }
        return r;
    }
    void SetAutoCoin(bool on) { m_coin[0] = on; } // Start 1 puts coin 1 in first (default off: A is the coin). Start 2 always puts coin 2 in.
    Acts SelectDown(uint32_t now) { Acts r; if (!m_sel) SelDown(now); return r; }
    Acts SelectUp() { Acts r; SelUp(r); return r; }
    Acts Poll(uint32_t now) {
        Acts r;
        for (int k = 0; k < 2; ++k) {
            Seq &s = m_s[k];
            if (!s.active) continue;
            const uint32_t age = now - s.at;
            const bool coin = m_coin[k];
            const uint32_t startAt = coin ? kStartAt : kHold; // no coin: Start right after the hold-back
            if (!s.cd && age >= kHold) { s.cd = true; if (coin) r.add(k ? ACT_COIN2_DOWN : ACT_COIN_DOWN); }
            if (s.cd && !s.cu && age >= kHold + (coin ? kCoin : 0)) { s.cu = true; if (coin) r.add(k ? ACT_COIN2_UP : ACT_COIN_UP); }
            if (s.cu && !s.sd && age >= startAt) { s.sd = true; r.add(Dn(k)); }
            if (s.sd && !s.su && s.released && (int32_t)(now - (s.relAt > s.at + startAt + kPulse ? s.relAt : s.at + startAt + kPulse)) >= 0) {
                s.su = true; r.add(UpAct(k)); s.active = false;
            }
        }
        if (m_sel && !m_quitSent && now - m_selAt >= kQuitHold) { m_quitSent = true; r.add(ACT_QUIT); }
        return r;
    }

private:
    struct Seq { bool active = false, released = false, cd = false, cu = false, sd = false, su = false; uint32_t at = 0, relAt = 0; };
    static StartAct Dn(int k) { return k ? ACT_START2_DOWN : ACT_START1_DOWN; }
    static StartAct UpAct(int k) { return k ? ACT_START2_UP : ACT_START1_UP; }
    void SelDown(uint32_t now) { m_sel = true; m_selAt = now; m_quitSent = false; }
    void SelUp(Acts &r) { if (m_sel && !m_quitSent) r.add(ACT_PAUSE); m_sel = false; }
    void Finish(int k, Acts &r) { // end a sequence that is still running, in order
        Seq &s = m_s[k];
        if (!s.active) return;
        if (s.cd && !s.cu && m_coin[k]) r.add(k ? ACT_COIN2_UP : ACT_COIN_UP);
        if (s.sd && !s.su) r.add(UpAct(k));
        s.active = false;
    }
    Seq m_s[2];
    bool m_coin[2] = {false, true}, m_down[2] = {false, false}, m_latched = false, m_sel = false, m_quitSent = false;
    uint32_t m_selAt = 0;
};

} // namespace pandory
