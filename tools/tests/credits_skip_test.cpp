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
    using Skip = Input::CreditsSkip;
    assert(skip.Buttons(false, 0.51f, true, false) == (Skip::Circle | Skip::Interact));
    assert(skip.Buttons(false, 0.5f, false, false) == 0);
    assert(skip.Buttons(false, 0, false, true) == Skip::Interact);
    assert(skip.Buttons(true, 0, false, true) == 0); // carried into credits
    for (int i = 0; i < 180; ++i) {
        assert(skip.Buttons(true, i < 60 ? 0 : 1, false, false) == 0);
    }
    assert(skip.Buttons(true, 0, true, false) == Skip::Circle);
    assert(skip.Buttons(true, 0, false, false) == 0);
    assert(skip.Buttons(true, 1, false, true) == Skip::Circle);
    assert(skip.Buttons(false, 0, false, true) == 0); // no interaction on exit
    assert(skip.Buttons(false, 0, false, false) == 0);
    assert(skip.Buttons(false, 0, true, false) == Skip::Interact);
    skip.Reset();
    assert(skip.Buttons(true, 0, true, true) == 0);
}
