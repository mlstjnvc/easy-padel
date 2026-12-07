import Toybox.Lang;

//! Immutable snapshot of the score. Every point produces a new MatchState,
//! which is what makes undo a simple pop of the engine's history.
//!
//! Points are raw counts within the current game. In a regular game 0..3 map
//! to 0/15/30/40; in Advantage mode 4 against 3 means "AD" and deuce is
//! normalised back to 3–3. In a tiebreak the counts are shown as-is.
class MatchState {
    //! Tiebreak targets; 0 means a regular game.
    static const NO_TIEBREAK = 0;
    static const TIEBREAK_TARGET = 7;
    static const SUPER_TIEBREAK_TARGET = 10;

    private static const GAMES_PER_SET = 6;
    private static const SETS_TO_WIN = 2;

    private var _points as Array<Number>;
    private var _games as Array<Number>;
    private var _sets as Array<Array<Number>>;   // completed sets, [us, them] each
    private var _tiebreakTarget as Number;
    private var _winner as Padel.Team?;
    //! Team serving the first point of the current game or tiebreak. Flips
    //! every time a game, tiebreak or super tiebreak ends, so the team that
    //! received first in a tiebreak serves the next set.
    private var _serveAnchor as Padel.Team;

    function initialize(points as Array<Number>, games as Array<Number>,
            sets as Array<Array<Number>>, tiebreakTarget as Number, winner as Padel.Team?,
            serveAnchor as Padel.Team) {
        _points = points;
        _games = games;
        _sets = sets;
        _tiebreakTarget = tiebreakTarget;
        _winner = winner;
        _serveAnchor = serveAnchor;
    }

    //! The score before the first point.
    static function initial(firstServer as Padel.Team) as MatchState {
        return new MatchState([0, 0], [0, 0], [], NO_TIEBREAK, null, firstServer);
    }

    // --- Queries ----------------------------------------------------------

    //! Raw point count for the team in the current game or tiebreak.
    function pointsFor(team as Padel.Team) as Number {
        return _points[team as Number];
    }

    //! Games won by the team in the current set.
    function gamesFor(team as Padel.Team) as Number {
        return _games[team as Number];
    }

    //! Completed sets in order, each as [gamesUs, gamesThem]. A super
    //! tiebreak is recorded with its point score, e.g. [10, 8].
    function completedSets() as Array<Array<Number>> {
        return _sets;
    }

    function setsWonFor(team as Padel.Team) as Number {
        var t = team as Number;
        var o = Padel.other(team) as Number;
        var won = 0;
        for (var i = 0; i < _sets.size(); i++) {
            if (_sets[i][t] > _sets[i][o]) {
                won += 1;
            }
        }
        return won;
    }

    //! True during a 7-point tiebreak or a super tiebreak.
    function isTiebreak() as Boolean {
        return _tiebreakTarget != NO_TIEBREAK;
    }

    function isSuperTiebreak() as Boolean {
        return _tiebreakTarget == SUPER_TIEBREAK_TARGET;
    }

    //! True when the team has advantage after deuce (regular games, Advantage mode).
    function hasAdvantage(team as Padel.Team) as Boolean {
        if (isTiebreak()) {
            return false;
        }
        var mine = pointsFor(team);
        return mine >= 4 && mine - pointsFor(Padel.other(team)) == 1;
    }

    //! The team serving the next point. In a tiebreak the first point is served
    //! by the anchor team, then serve alternates every two points (A, BB, AA, …).
    function server() as Padel.Team {
        if (!isTiebreak()) {
            return _serveAnchor;
        }
        var played = _points[0] + _points[1];
        return ((played + 1) / 2) % 2 == 0 ? _serveAnchor : Padel.other(_serveAnchor);
    }

    function isFinished() as Boolean {
        return _winner != null;
    }

    //! The match winner, or null while the match is in progress.
    function winner() as Padel.Team? {
        return _winner;
    }

    // --- Transition -------------------------------------------------------

    //! Returns the state after `team` wins a point. Does not modify this state.
    function withPointTo(team as Padel.Team, config as MatchConfig) as MatchState {
        var t = team as Number;
        var o = Padel.other(team) as Number;
        var points = [_points[0], _points[1]];
        points[t] += 1;

        if (isTiebreak()) {
            if (points[t] >= _tiebreakTarget && points[t] - points[o] >= 2) {
                var setScore = isSuperTiebreak()
                    ? points
                    : (t == 0 ? [_games[0] + 1, _games[1]] : [_games[0], _games[1] + 1]);
                return afterSetWon(team, setScore, config);
            }
            return new MatchState(points, _games, _sets, _tiebreakTarget, null, _serveAnchor);
        }

        if (!isGameWon(points[t], points[o], config)) {
            if (points[t] == points[o] && points[t] > 3) {
                points = [3, 3]; // back to deuce
            }
            return new MatchState(points, _games, _sets, NO_TIEBREAK, null, _serveAnchor);
        }

        var games = [_games[0], _games[1]];
        games[t] += 1;
        if (games[t] >= GAMES_PER_SET && games[t] - games[o] >= 2) {
            return afterSetWon(team, games, config);
        }
        var tiebreak = (games[0] == GAMES_PER_SET && games[1] == GAMES_PER_SET)
            ? TIEBREAK_TARGET : NO_TIEBREAK;
        return new MatchState([0, 0], games, _sets, tiebreak, null, Padel.other(_serveAnchor));
    }

    private function afterSetWon(team as Padel.Team, setScore as Array<Number>,
            config as MatchConfig) as MatchState {
        var sets = _sets.slice(0, null);
        sets.add(setScore);
        var nextAnchor = Padel.other(_serveAnchor);
        var next = new MatchState([0, 0], [0, 0], sets, NO_TIEBREAK, null, nextAnchor);
        if (next.setsWonFor(team) >= SETS_TO_WIN) {
            return new MatchState([0, 0], [0, 0], sets, NO_TIEBREAK, team, nextAnchor);
        }
        var oneSetAll = next.setsWonFor(Padel.TEAM_US) == 1 && next.setsWonFor(Padel.TEAM_THEM) == 1;
        if (oneSetAll && config.decidingSet == Padel.DECIDING_SUPER_TIEBREAK) {
            return new MatchState([0, 0], [0, 0], sets, SUPER_TIEBREAK_TARGET, null, nextAnchor);
        }
        return next;
    }

    private function isGameWon(mine as Number, theirs as Number, config as MatchConfig) as Boolean {
        if (mine < 4) {
            return false;
        }
        if (config.deuceMode == Padel.DEUCE_GOLDEN_POINT) {
            return true; // at 3–3 the next point decides
        }
        return mine - theirs >= 2;
    }
}
