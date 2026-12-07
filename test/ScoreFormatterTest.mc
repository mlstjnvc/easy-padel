import Toybox.Lang;
import Toybox.Test;

(:test)
module FormatterTestUtil {
    function labels(sequence as String, deuceMode as Padel.DeuceMode) as Array<String> {
        var state = ScoreTestUtil.play(ScoreTestUtil.newEngine(deuceMode), sequence);
        return [
            ScoreFormatter.pointLabel(state, Padel.TEAM_US),
            ScoreFormatter.pointLabel(state, Padel.TEAM_THEM)
        ];
    }

    function assertLabels(sequence as String, deuceMode as Padel.DeuceMode,
            us as String, them as String) as Void {
        var actual = labels(sequence, deuceMode);
        Test.assertEqualMessage(actual[0], us, "US label after '" + sequence + "'");
        Test.assertEqualMessage(actual[1], them, "THEM label after '" + sequence + "'");
    }

    function assertNumbers(actual as Array<Number>, expected as Array<Number>) as Void {
        Test.assertEqualMessage(actual.size(), expected.size(), "count");
        for (var i = 0; i < expected.size(); i++) {
            Test.assertEqualMessage(actual[i], expected[i], "entry " + i);
        }
    }
}

(:test)
function pointLabelsFollowTennisCount(logger as Test.Logger) as Boolean {
    FormatterTestUtil.assertLabels("", Padel.DEUCE_ADVANTAGE, "0", "0");
    FormatterTestUtil.assertLabels("U", Padel.DEUCE_ADVANTAGE, "15", "0");
    FormatterTestUtil.assertLabels("UU", Padel.DEUCE_ADVANTAGE, "30", "0");
    FormatterTestUtil.assertLabels("UUUT", Padel.DEUCE_ADVANTAGE, "40", "15");
    return true;
}

(:test)
function pointLabelsShowDeuceAndAdvantage(logger as Test.Logger) as Boolean {
    FormatterTestUtil.assertLabels("UUUTTT", Padel.DEUCE_ADVANTAGE, "40", "40");
    FormatterTestUtil.assertLabels("UUUTTTU", Padel.DEUCE_ADVANTAGE, "AD", "40");
    FormatterTestUtil.assertLabels("UUUTTTT", Padel.DEUCE_ADVANTAGE, "40", "AD");
    FormatterTestUtil.assertLabels("UUUTTTUT", Padel.DEUCE_ADVANTAGE, "40", "40");
    return true;
}

(:test)
function pointLabelsShowRawCountInTiebreak(logger as Test.Logger) as Boolean {
    var seq = TiebreakTestUtil.toSixAll() + "UUUUT";
    FormatterTestUtil.assertLabels(seq, Padel.DEUCE_ADVANTAGE, "4", "1");
    var state = ScoreTestUtil.play(ScoreTestUtil.newEngine(Padel.DEUCE_ADVANTAGE), seq);
    Test.assertEqual(ScoreFormatter.phaseMarker(state), "TB");
    return true;
}

(:test)
function phaseMarkerForSuperTiebreakAndRegular(logger as Test.Logger) as Boolean {
    var engine = ScoreTestUtil.newEngineWith(Padel.DEUCE_ADVANTAGE, Padel.DECIDING_SUPER_TIEBREAK);
    Test.assertEqual(ScoreFormatter.phaseMarker(engine.currentState()), "");
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4) + ScoreTestUtil.setTo("T", 3));
    Test.assertEqual(ScoreFormatter.phaseMarker(state), "STB");
    return true;
}

(:test)
function scoreLineListsSetsFromUsPerspective(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    Test.assertEqual(ScoreFormatter.scoreLine(engine.currentState()), "");
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4) + ScoreTestUtil.setTo("T", 3));
    Test.assertEqual(ScoreFormatter.scoreLine(state), "6-4 3-6");
    state = ScoreTestUtil.play(engine, "UUUU" + "UUUU" + "TTTT");
    Test.assertEqual(ScoreFormatter.scoreLine(state), "6-4 3-6 2-1"); // unfinished set included
    return true;
}

(:test)
function setGamesListsFinishedSetsThenCurrentSet(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var state = engine.currentState();
    FormatterTestUtil.assertNumbers(ScoreFormatter.setGames(state, Padel.TEAM_US), [0]);

    state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4) + "UUUU" + "UUUU" + "TTTT");
    FormatterTestUtil.assertNumbers(ScoreFormatter.setGames(state, Padel.TEAM_US), [6, 2]);
    FormatterTestUtil.assertNumbers(ScoreFormatter.setGames(state, Padel.TEAM_THEM), [4, 1]);
    return true;
}

(:test)
function setGamesOmitsCurrentSetWhenMatchIsOver(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var state = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4) + ScoreTestUtil.setTo("U", 2));
    FormatterTestUtil.assertNumbers(ScoreFormatter.setGames(state, Padel.TEAM_US), [6, 6]);
    FormatterTestUtil.assertNumbers(ScoreFormatter.setGames(state, Padel.TEAM_THEM), [4, 2]);
    return true;
}

(:test)
function fitScoreFitsInFitStringField(logger as Test.Logger) as Boolean {
    // Longest realistic match: three tiebreak sets ending in a long super tiebreak.
    var engine = ScoreTestUtil.newEngineWith(Padel.DEUCE_ADVANTAGE, Padel.DECIDING_SUPER_TIEBREAK);
    var state = ScoreTestUtil.play(engine,
        TiebreakTestUtil.toSixAll() + "UUUUUUU"
        + TiebreakTestUtil.toSixAll() + "TTTTTTT"
        + ScoreTestUtil.repeat("UT", 40) + "UU");
    Test.assertEqual(ScoreFormatter.fitScore(state), "7-6 6-7 42-40");
    Test.assert(ScoreFormatter.fitScore(state).length() <= ScoreFormatter.FIT_STRING_MAX);
    return true;
}

(:test)
function fitScoreTruncatesToFieldSize(logger as Test.Logger) as Boolean {
    var long = ScoreTestUtil.repeat("1234567890", 4);
    Test.assertEqual(ScoreFormatter.truncate(long, 31).length(), 31);
    Test.assertEqual(ScoreFormatter.truncate("6-4 6-2", 31), "6-4 6-2");
    return true;
}

(:test)
function pointLabelsResetAfterGame(logger as Test.Logger) as Boolean {
    FormatterTestUtil.assertLabels("UUUU", Padel.DEUCE_ADVANTAGE, "0", "0");
    FormatterTestUtil.assertLabels("UUUTTTT", Padel.DEUCE_GOLDEN_POINT, "0", "0");
    return true;
}
