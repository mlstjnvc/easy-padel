import Toybox.Lang;

//! Turns a MatchState into display strings. Pure; no UI imports.
module ScoreFormatter {

    const POINT_LABELS = ["0", "15", "30", "40"] as Array<String>;

    //! Point label for the team: "0", "15", "30", "40", "AD", or the raw
    //! count during a tiebreak.
    function pointLabel(state as MatchState, team as Padel.Team) as String {
        var points = state.pointsFor(team);
        if (state.isTiebreak()) {
            return points.toString();
        }
        if (state.hasAdvantage(team)) {
            return "AD";
        }
        return POINT_LABELS[points > 3 ? 3 : points];
    }

    //! "TB" during a tiebreak, "STB" during a super tiebreak, otherwise "".
    function phaseMarker(state as MatchState) as String {
        if (state.isSuperTiebreak()) {
            return "STB";
        }
        return state.isTiebreak() ? "TB" : "";
    }

    //! Set scores from US perspective, e.g. "6-4 3-6 7-5". An unfinished set
    //! with at least one game played is included.
    function scoreLine(state as MatchState) as String {
        var parts = [] as Array<String>;
        var sets = state.completedSets();
        for (var i = 0; i < sets.size(); i++) {
            parts.add(sets[i][0] + "-" + sets[i][1]);
        }
        var gamesUs = state.gamesFor(Padel.TEAM_US);
        var gamesThem = state.gamesFor(Padel.TEAM_THEM);
        if (!state.isFinished() && gamesUs + gamesThem > 0) {
            parts.add(gamesUs + "-" + gamesThem);
        }
        return join(parts, " ");
    }

    //! FIT string fields hold 32 bytes including the terminator.
    const FIT_STRING_MAX = 31;

    //! Final score for the FIT "score" field, e.g. "6-4 3-6 7-5", never longer
    //! than the field allows.
    function fitScore(state as MatchState) as String {
        return truncate(scoreLine(state), FIT_STRING_MAX);
    }

    function truncate(text as String, maxLength as Number) as String {
        return text.length() <= maxLength ? text : text.substring(0, maxLength) as String;
    }

    //! Match result from US perspective: "WIN", "LOSS" or "UNFINISHED".
    function result(state as MatchState) as String {
        var winner = state.winner();
        if (winner == null) {
            return "UNFINISHED";
        }
        return winner == Padel.TEAM_US ? "WIN" : "LOSS";
    }

    //! Games per set for one team: finished sets first, then the set in
    //! progress (omitted once the match is over). E.g. [6, 2] = won 6, now 2.
    function setGames(state as MatchState, team as Padel.Team) as Array<Number> {
        var result = [] as Array<Number>;
        var sets = state.completedSets();
        for (var i = 0; i < sets.size(); i++) {
            result.add(sets[i][team as Number]);
        }
        if (!state.isFinished()) {
            result.add(state.gamesFor(team));
        }
        return result;
    }

    function join(parts as Array<String>, separator as String) as String {
        var result = "";
        for (var i = 0; i < parts.size(); i++) {
            result += (i == 0 ? "" : separator) + parts[i];
        }
        return result;
    }
}
