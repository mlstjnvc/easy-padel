import Toybox.Lang;

//! Which haptic pattern a point deserves. Pure; the vibration itself lives
//! in the view layer (Haptics).
module ScoreFeedback {
    enum Kind {
        NONE = 0,
        POINT = 1,
        GAME = 2,
        SET = 3,
        MATCH = 4
    }

    //! Compares the state before and after a point.
    function kind(before as MatchState, after as MatchState) as Kind {
        if (before == after) {
            return NONE; // point ignored (match over)
        }
        if (after.isFinished()) {
            return MATCH;
        }
        if (after.completedSets().size() != before.completedSets().size()) {
            return SET;
        }
        var gamesBefore = before.gamesFor(Padel.TEAM_US) + before.gamesFor(Padel.TEAM_THEM);
        var gamesAfter = after.gamesFor(Padel.TEAM_US) + after.gamesFor(Padel.TEAM_THEM);
        return gamesAfter != gamesBefore ? GAME : POINT;
    }
}
