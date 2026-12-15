// SPDX-License-Identifier: GPL-3.0-or-later
// Pandory DX cabinet: Start 1 and Start 2 pressed TOGETHER act as the Select button (coin 1).
// A cabinet may have no Select key, so the two Start keys together stand in for it.
//  * a Start press is held back kHold ms before the game sees it, so the first key of the chord does nothing in the game;
//  * a tap shorter than that still reaches the game (Start down now, up kPulse ms later);
//  * both pressed within the hold-back: neither reaches the game; "Select" is down until one is let go;
//  * the chord held kQuitHold ms leaves the game (a cabinet without Select has no other way out).
// Pure: the clock (ms) is passed in, so it can be unit-tested (ports/pandory/tests/start_chord_test.cpp).
#pragma once
#include <stdint.h>

namespace pandory {

enum StartAct { ACT_START1_DOWN, ACT_START1_UP, ACT_START2_DOWN, ACT_START2_UP, ACT_SELECT_DOWN, ACT_SELECT_UP, ACT_QUIT };

struct Acts {
    StartAct a[6];
    int n = 0;
    void add(StartAct x) { if (n < 6) a[n++] = x; }
};

class StartChord {
public:
    static const uint32_t kHold = 100, kPulse = 60, kQuitHold = 3000;

    Acts Down(int k, uint32_t now) {
        Acts r;
        if (m_down[k]) return r; // key repeat
        if (m_pendUp[k]) { r.add(UpAct(k)); m_pendUp[k] = false; }
        m_down[k] = true; m_at[k] = now; m_sent[k] = false;
        const int o = 1 - k;
        if (!m_latched && m_down[o] && !m_sent[o]) { // the chord
            m_latched = true; m_selOn = true; m_chordAt = now; m_quit = false;
            r.add(ACT_SELECT_DOWN);
        }
        return r;
    }
    Acts Up(int k, uint32_t now) {
        Acts r;
        if (!m_down[k]) return r;
        m_down[k] = false;
        if (m_latched) {
            if (m_selOn) { r.add(ACT_SELECT_UP); m_selOn = false; }
            if (!m_down[0] && !m_down[1]) m_latched = false;
            return r;
        }
        if (!m_sent[k]) { r.add(Dn(k)); m_pendUp[k] = true; m_upAt[k] = now + kPulse; } // a quick tap
        else r.add(UpAct(k));
        m_sent[k] = false;
        return r;
    }
    Acts Poll(uint32_t now) {
        Acts r;
        if (m_latched) {
            if (!m_quit && m_down[0] && m_down[1] && now - m_chordAt >= kQuitHold) { m_quit = true; r.add(ACT_QUIT); }
        } else {
            for (int k = 0; k < 2; ++k)
                if (m_down[k] && !m_sent[k] && now - m_at[k] >= kHold) { m_sent[k] = true; r.add(Dn(k)); }
        }
        for (int k = 0; k < 2; ++k)
            if (m_pendUp[k] && (int32_t)(now - m_upAt[k]) >= 0) { m_pendUp[k] = false; r.add(UpAct(k)); }
        return r;
    }

private:
    static StartAct Dn(int k) { return k ? ACT_START2_DOWN : ACT_START1_DOWN; }
    static StartAct UpAct(int k) { return k ? ACT_START2_UP : ACT_START1_UP; }
    bool m_down[2] = {false, false}, m_sent[2] = {false, false}, m_pendUp[2] = {false, false};
    uint32_t m_at[2] = {0, 0}, m_upAt[2] = {0, 0}, m_chordAt = 0;
    bool m_latched = false, m_selOn = false, m_quit = false;
};

} // namespace pandory
