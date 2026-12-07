import Toybox.Lang;
import Toybox.Test;

//! Test helpers. Not tests themselves; compiled only into test builds.
(:test)
module ScoreTestUtil {

    //! Plays a sequence of points: 'U' = point to US, 'T' = point to THEM.
    function play(engine as ScoreEngine, sequence as String) as MatchState {
        var chars = sequence.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            engine.pointTo(chars[i] == 'U' ? Padel.TEAM_US : Padel.TEAM_THEM);
        }
        return engine.currentState();
    }

    function newEngine(deuceMode as Padel.DeuceMode) as ScoreEngine {
        var config = new MatchConfig();
        config.deuceMode = deuceMode;
        return new ScoreEngine(config);
    }

    function newEngineWith(deuceMode as Padel.DeuceMode, decidingSet as Padel.DecidingSet) as ScoreEngine {
        var config = new MatchConfig();
        config.deuceMode = deuceMode;
        config.decidingSet = decidingSet;
        return new ScoreEngine(config);
    }

    //! Repeats a sequence n times, e.g. repeat("UUUU", 6) = six straight US games.
    function repeat(sequence as String, times as Number) as String {
        var result = "";
        for (var i = 0; i < times; i++) {
            result += sequence;
        }
        return result;
    }

    //! Sequence for a set won `winner`-side with the loser taking `loserGames` games first.
    //! Only valid for scores that do not pass through 6–6 (e.g. 6–0..6–4, use 7–5 explicitly).
    function setTo(winner as String, loserGames as Number) as String {
        var loser = winner.equals("U") ? "T" : "U";
        return repeat(repeat(loser, 4), loserGames) + repeat(repeat(winner, 4), 6);
    }

    function assertSets(state as MatchState, expected as Array<Array<Number>>) as Void {
        var actual = state.completedSets();
        Test.assertEqualMessage(actual.size(), expected.size(), "number of completed sets");
        for (var i = 0; i < expected.size(); i++) {
            Test.assertEqualMessage(actual[i][0], expected[i][0], "set " + (i + 1) + " US");
            Test.assertEqualMessage(actual[i][1], expected[i][1], "set " + (i + 1) + " THEM");
        }
    }

    function assertScore(state as MatchState, pointsUs as Number, pointsThem as Number,
            gamesUs as Number, gamesThem as Number) as Void {
        Test.assertEqualMessage(state.pointsFor(Padel.TEAM_US), pointsUs, "points US");
        Test.assertEqualMessage(state.pointsFor(Padel.TEAM_THEM), pointsThem, "points THEM");
        Test.assertEqualMessage(state.gamesFor(Padel.TEAM_US), gamesUs, "games US");
        Test.assertEqualMessage(state.gamesFor(Padel.TEAM_THEM), gamesThem, "games THEM");
    }
}

// --- Config defaults ------------------------------------------------------

(:test)
function configDefaultsToAdvantageAndFullSet(logger as Test.Logger) as Boolean {
    var config = new MatchConfig();
    Test.assertEqual(config.deuceMode, Padel.DEUCE_ADVANTAGE);
    Test.assertEqual(config.decidingSet, Padel.DECIDING_FULL_SET);
    return true;
}

// --- Points & games -------------------------------------------------------

(:test)
function newMatchStartsAtZero(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.assertScore(engine.currentState(), 0, 0, 0, 0);
    return true;
}

(:test)
function pointsProgressWithinGame(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "U"), 1, 0, 0, 0);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "T"), 1, 1, 0, 0);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "UU"), 3, 1, 0, 0);
    return true;
}

(:test)
function fourStraightPointsWinGame(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "UUUU"), 0, 0, 1, 0);
    return true;
}

(:test)
function gameWonFrom40To30(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "TTUUUT"), 3, 3, 0, 0);
    var engine2 = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine2, "TTUUUU"), 0, 0, 1, 0);
    return true;
}

(:test)
function gamesAccumulate(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "UUUU" + "TTTT" + "TTTT"), 0, 0, 1, 2);
    return true;
}

// --- Advantage mode -------------------------------------------------------

(:test)
function advantageThenBackToDeuce(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngine(Padel.DEUCE_ADVANTAGE);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "UUUTTT"), 3, 3, 0, 0); // deuce
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "U"), 4, 3, 0, 0);      // AD US
    Test.assertEqual(engine.currentState().hasAdvantage(Padel.TEAM_US), true);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "T"), 3, 3, 0, 0);      // deuce again
    Test.assertEqual(engine.currentState().hasAdvantage(Padel.TEAM_US), false);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "T"), 3, 4, 0, 0);      // AD THEM
    Test.assertEqual(engine.currentState().hasAdvantage(Padel.TEAM_THEM), true);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "T"), 0, 0, 0, 1);      // game THEM
    return true;
}

(:test)
function advantageNeedsTwoClearPoints(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngine(Padel.DEUCE_ADVANTAGE);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "UUUTTT" + "UT" + "UT" + "UT"), 3, 3, 0, 0);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "UU"), 0, 0, 1, 0);
    return true;
}

// --- Golden point mode ----------------------------------------------------

(:test)
function goldenPointDecidesAtDeuce(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngine(Padel.DEUCE_GOLDEN_POINT);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "UUUTTT"), 3, 3, 0, 0);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "T"), 0, 0, 0, 1);
    var engine2 = ScoreTestUtil.newEngine(Padel.DEUCE_GOLDEN_POINT);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine2, "TTTUUU" + "U"), 0, 0, 1, 0);
    return true;
}

(:test)
function goldenPointNeverShowsAdvantage(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngine(Padel.DEUCE_GOLDEN_POINT);
    var state = ScoreTestUtil.play(engine, "UUUTTT");
    Test.assertEqual(state.hasAdvantage(Padel.TEAM_US), false);
    Test.assertEqual(state.hasAdvantage(Padel.TEAM_THEM), false);
    return true;
}

// --- Undo -----------------------------------------------------------------

(:test)
function undoRevertsOnePoint(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, "UUT");
    ScoreTestUtil.assertScore(engine.undo(), 2, 0, 0, 0);
    return true;
}

(:test)
function undoCrossesGameBoundary(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "UUUU"), 0, 0, 1, 0);
    ScoreTestUtil.assertScore(engine.undo(), 3, 0, 0, 0);
    return true;
}

(:test)
function undoRestoresAdvantage(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngine(Padel.DEUCE_ADVANTAGE);
    ScoreTestUtil.play(engine, "UUUTTT" + "U" + "T");
    var state = engine.undo();
    ScoreTestUtil.assertScore(state, 4, 3, 0, 0);
    Test.assertEqual(state.hasAdvantage(Padel.TEAM_US), true);
    return true;
}

(:test)
function undoAtStartIsNoop(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.assertScore(engine.undo(), 0, 0, 0, 0);
    ScoreTestUtil.assertScore(engine.undo(), 0, 0, 0, 0);
    return true;
}

(:test)
function repeatedUndoReturnsToStart(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, "UUUU" + "TTU");
    for (var i = 0; i < 7; i++) {
        engine.undo();
    }
    ScoreTestUtil.assertScore(engine.currentState(), 0, 0, 0, 0);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "T"), 0, 1, 0, 0);
    return true;
}
