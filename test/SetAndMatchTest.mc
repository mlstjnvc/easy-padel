import Toybox.Lang;
import Toybox.Test;

// Sets, tiebreaks, super tiebreak and match end (SPEC: Scoring Rules table).

// --- Sets -----------------------------------------------------------------

(:test)
function setWonSixFour(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4));
    ScoreTestUtil.assertSets(state, [[6, 4]]);
    ScoreTestUtil.assertScore(state, 0, 0, 0, 0);
    Test.assertEqual(state.setsWonFor(Padel.TEAM_US), 1);
    return true;
}

(:test)
function sixFiveIsNotASet(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var u = ScoreTestUtil.repeat("UUUU", 1);
    var t = ScoreTestUtil.repeat("TTTT", 1);
    var state = ScoreTestUtil.play(engine,
        ScoreTestUtil.repeat(u, 5) + ScoreTestUtil.repeat(t, 5) + u);
    ScoreTestUtil.assertSets(state, []);
    ScoreTestUtil.assertScore(state, 0, 0, 6, 5);
    state = ScoreTestUtil.play(engine, u);
    ScoreTestUtil.assertSets(state, [[7, 5]]);
    return true;
}

// --- Tiebreak -------------------------------------------------------------

(:test)
function sixAllStartsTiebreak(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var state = ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll());
    ScoreTestUtil.assertScore(state, 0, 0, 6, 6);
    Test.assertEqual(state.isTiebreak(), true);
    Test.assertEqual(state.isSuperTiebreak(), false);
    return true;
}

(:test)
function tiebreakCountsPointsToSeven(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll());
    var state = ScoreTestUtil.play(engine, "UUUUUTTTTT" + "U");
    ScoreTestUtil.assertScore(state, 6, 5, 6, 6);
    state = ScoreTestUtil.play(engine, "U");
    ScoreTestUtil.assertSets(state, [[7, 6]]);
    Test.assertEqual(state.isTiebreak(), false);
    return true;
}

(:test)
function tiebreakNeedsTwoClearPoints(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll());
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.repeat("UT", 6) + "T");
    ScoreTestUtil.assertScore(state, 6, 7, 6, 6); // 7–6 is not enough
    state = ScoreTestUtil.play(engine, "U");
    ScoreTestUtil.assertScore(state, 7, 7, 6, 6);
    state = ScoreTestUtil.play(engine, "TT");
    ScoreTestUtil.assertSets(state, [[6, 7]]); // won 9–7
    return true;
}

(:test)
function tiebreakIgnoresGoldenPoint(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngine(Padel.DEUCE_GOLDEN_POINT);
    ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll());
    var state = ScoreTestUtil.play(engine, "UUUTTTU");
    ScoreTestUtil.assertScore(state, 4, 3, 6, 6);
    Test.assertEqual(state.hasAdvantage(Padel.TEAM_US), false);
    return true;
}

// --- Match end ------------------------------------------------------------

(:test)
function matchWonTwoSetsToLove(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4) + ScoreTestUtil.setTo("U", 2));
    ScoreTestUtil.assertSets(state, [[6, 4], [6, 2]]);
    Test.assertEqual(state.isFinished(), true);
    Test.assert(state.winner() == Padel.TEAM_US);
    return true;
}

(:test)
function pointsIgnoredAfterMatchEnd(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, ScoreTestUtil.setTo("T", 0) + ScoreTestUtil.setTo("T", 0));
    var state = ScoreTestUtil.play(engine, "UUUUT");
    ScoreTestUtil.assertScore(state, 0, 0, 0, 0);
    ScoreTestUtil.assertSets(state, [[0, 6], [0, 6]]);
    Test.assert(state.winner() == Padel.TEAM_THEM);
    return true;
}

(:test)
function fullThirdSetIsARegularSet(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngineWith(Padel.DEUCE_ADVANTAGE, Padel.DECIDING_FULL_SET);
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4) + ScoreTestUtil.setTo("T", 3));
    Test.assertEqual(state.isTiebreak(), false);
    Test.assertEqual(state.isFinished(), false);
    state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 5) + ScoreTestUtil.repeat("UUUU", 1));
    ScoreTestUtil.assertSets(state, [[6, 4], [3, 6], [7, 5]]);
    Test.assert(state.winner() == Padel.TEAM_US);
    return true;
}

// --- Super tiebreak -------------------------------------------------------

(:test)
function superTiebreakReplacesThirdSet(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngineWith(Padel.DEUCE_ADVANTAGE, Padel.DECIDING_SUPER_TIEBREAK);
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4) + ScoreTestUtil.setTo("T", 3));
    Test.assertEqual(state.isSuperTiebreak(), true);
    Test.assertEqual(state.isTiebreak(), true);
    state = ScoreTestUtil.play(engine, ScoreTestUtil.repeat("UT", 9) + "U");
    ScoreTestUtil.assertScore(state, 10, 9, 0, 0); // 10–9 is not enough
    Test.assertEqual(state.isFinished(), false);
    state = ScoreTestUtil.play(engine, "TUU");
    ScoreTestUtil.assertSets(state, [[6, 4], [3, 6], [12, 10]]);
    Test.assert(state.winner() == Padel.TEAM_US);
    return true;
}

(:test)
function superTiebreakNotUsedAtOneSetToLove(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngineWith(Padel.DEUCE_ADVANTAGE, Padel.DECIDING_SUPER_TIEBREAK);
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4));
    Test.assertEqual(state.isTiebreak(), false);
    return true;
}

// --- Undo across boundaries -----------------------------------------------

(:test)
function undoCrossesSetBoundary(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4));
    var state = engine.undo();
    ScoreTestUtil.assertSets(state, []);
    ScoreTestUtil.assertScore(state, 3, 0, 5, 4);
    return true;
}

(:test)
function undoFromFinishedReturnsToPlay(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 0) + ScoreTestUtil.setTo("U", 0));
    var state = engine.undo();
    Test.assertEqual(state.isFinished(), false);
    Test.assert(state.winner() == null);
    ScoreTestUtil.assertScore(ScoreTestUtil.play(engine, "T"), 3, 1, 5, 0);
    return true;
}

(:test)
function undoReentersTiebreak(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll() + "UUUUUUU");
    var state = engine.undo();
    Test.assertEqual(state.isTiebreak(), true);
    ScoreTestUtil.assertScore(state, 6, 0, 6, 6);
    return true;
}

(:test)
module TiebreakTestUtil {
    //! Sequence reaching 6–6 in games: 5–5, then 6–5, then 6–6.
    function toSixAll() as String {
        return ScoreTestUtil.repeat("UUUU", 5) + ScoreTestUtil.repeat("TTTT", 5) + "UUUU" + "TTTT";
    }
}
