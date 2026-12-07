import Toybox.Lang;
import Toybox.Test;

// LongPressDetector (UP short = point, long = menu) and ScoreFeedback (vibration kind).

// --- LongPressDetector ----------------------------------------------------

(:test)
function shortPressScores(logger as Test.Logger) as Boolean {
    var detector = new LongPressDetector(700);
    detector.press(1000);
    Test.assertEqual(detector.release(1200), LongPressDetector.SHORT_PRESS);
    return true;
}

(:test)
function longPressFiredByTimerDoesNotScoreOnRelease(logger as Test.Logger) as Boolean {
    var detector = new LongPressDetector(700);
    detector.press(1000);
    detector.markLongPressHandled();
    Test.assertEqual(detector.release(2500), LongPressDetector.IGNORED);
    return true;
}

(:test)
function lateReleaseWithoutTimerCountsAsLongPress(logger as Test.Logger) as Boolean {
    var detector = new LongPressDetector(700);
    detector.press(1000);
    Test.assertEqual(detector.release(1700), LongPressDetector.LONG_PRESS);
    return true;
}

(:test)
function releaseWithoutPressIsIgnored(logger as Test.Logger) as Boolean {
    var detector = new LongPressDetector(700);
    Test.assertEqual(detector.release(1000), LongPressDetector.IGNORED);
    detector.press(2000);
    detector.release(2100);
    Test.assertEqual(detector.release(2200), LongPressDetector.IGNORED); // no double count
    return true;
}

(:test)
function systemMenuKeySuppressesPendingPress(logger as Test.Logger) as Boolean {
    var detector = new LongPressDetector(700);
    detector.press(1000);
    detector.markLongPressHandled(); // e.g. KEY_MENU delivered by the system
    Test.assertEqual(detector.release(1300), LongPressDetector.IGNORED);
    detector.press(5000);
    Test.assertEqual(detector.release(5100), LongPressDetector.SHORT_PRESS); // next press is fresh
    return true;
}

// --- ScoreFeedback --------------------------------------------------------

(:test)
function feedbackDistinguishesPointGameSetMatch(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var before = engine.currentState();
    var after = engine.pointTo(Padel.TEAM_US);
    Test.assertEqual(ScoreFeedback.kind(before, after), ScoreFeedback.POINT);

    ScoreTestUtil.play(engine, "UU");
    before = engine.currentState();
    after = engine.pointTo(Padel.TEAM_US);
    Test.assertEqual(ScoreFeedback.kind(before, after), ScoreFeedback.GAME);

    ScoreTestUtil.play(engine, ScoreTestUtil.repeat("UUUU", 4) + "UUU");
    before = engine.currentState();
    after = engine.pointTo(Padel.TEAM_US);
    Test.assertEqual(ScoreFeedback.kind(before, after), ScoreFeedback.SET);

    ScoreTestUtil.play(engine, ScoreTestUtil.repeat("UUUU", 5) + "UUU");
    before = engine.currentState();
    after = engine.pointTo(Padel.TEAM_US);
    Test.assertEqual(ScoreFeedback.kind(before, after), ScoreFeedback.MATCH);

    Test.assertEqual(ScoreFeedback.kind(after, engine.pointTo(Padel.TEAM_US)), ScoreFeedback.NONE);
    return true;
}

(:test)
function feedbackTreatsTiebreakPointsAsPoints(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll());
    var before = engine.currentState();
    var after = engine.pointTo(Padel.TEAM_THEM);
    Test.assertEqual(ScoreFeedback.kind(before, after), ScoreFeedback.POINT);
    return true;
}
