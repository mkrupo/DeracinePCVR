// SPDX-License-Identifier: GPL-2.0-or-later
#include <cassert>
#include "input/credits_skip.h"

int main() {
    using Input::CreditsPlayback;
    assert(CreditsPlayback::IsStaffRoll("/app0/GameProject/Content/Movies/StaffRoll_NA.mp4"));
    assert(CreditsPlayback::IsStaffRoll("staffroll.mp4"));
    assert(CreditsPlayback::IsStaffRoll("Movies\\STAFFROLL_EU.MP4"));
    assert(!CreditsPlayback::IsStaffRoll("other_staffroll.mp4"));
    assert(!CreditsPlayback::IsStaffRoll("staffroll.mp4.tmp"));
    CreditsPlayback first;
    first.Start();
    first.Start();
    {
        CreditsPlayback second;
        second.Start();
        first.Stop();
        first.Stop();
        assert(CreditsPlayback::Active());
    }
    assert(!CreditsPlayback::Active());

    Input::CreditsSkip skip;
    assert(skip.Circle(false, 0.51f, 0));
    assert(!skip.Circle(false, 0.5f, 0));
    for (int i = 0; i < 120; ++i) assert(!skip.Circle(true, 1, i / 60.0));
    // Repeated turns, including the seven-frame right flick from the Index recording.
    for (int i = 120; i < 240; ++i) assert(!skip.Circle(true, i % 8 ? 1 : 0, i / 60.0));
    assert(!skip.Circle(true, 0, 4));
    for (int i = 0; i < 60; ++i) assert(!skip.Circle(true, 1, 4.1 + i / 60.0));
    assert(skip.Circle(true, 1, 5.1));
    assert(!skip.Circle(true, 0, 5.2));
    assert(!skip.Circle(true, 1, 5.3));
    assert(!skip.Circle(true, 1, 7)); // lost focus or controller tracking
    skip.Reset();
    assert(!skip.Circle(true, 1, 7.1));
    assert(skip.Circle(false, 1, 7.2));
}
