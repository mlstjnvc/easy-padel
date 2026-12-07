import Toybox.Lang;
import Toybox.Test;

// Persisting an unfinished match: point sequence + config + clock, restored by replay.

(:test)
function engineTracksPointWinnersThroughUndo(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, "UTU");
    engine.undo();
    var winners = engine.pointWinners();
    Test.assertEqual(winners.size(), 2);
    Test.assertEqual(winners[0], Padel.TEAM_US as Number);
    Test.assertEqual(winners[1], Padel.TEAM_THEM as Number);
    return true;
}

(:test)
function pointsAfterMatchEndAreNotRecorded(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 0) + ScoreTestUtil.setTo("U", 0) + "TTT");
    Test.assertEqual(engine.pointWinners().size(), 48);
    return true;
}

(:test)
function snapshotRestoresScoreServerAndRules(logger as Test.Logger) as Boolean {
    var config = new MatchConfig();
    config.deuceMode = Padel.DEUCE_GOLDEN_POINT;
    config.decidingSet = Padel.DECIDING_SUPER_TIEBREAK;
    config.firstServer = Padel.TEAM_THEM;
    var engine = new ScoreEngine(config);
    ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll() + "UTU");
    var clock = new MatchClock();
    clock.start(0);

    var restored = MatchSnapshot.restore(MatchSnapshot.capture(engine, clock, 100));
    Test.assert(restored != null);
    var r = restored as RestoredMatch;
    var before = engine.currentState();
    var after = r.engine.currentState();
    ScoreTestUtil.assertScore(after, 2, 1, 6, 6);
    Test.assertEqual(after.isTiebreak(), true);
    Test.assertEqual(after.server() == before.server(), true);
    Test.assertEqual(r.engine.config().deuceMode, Padel.DEUCE_GOLDEN_POINT);
    Test.assertEqual(r.engine.config().decidingSet, Padel.DECIDING_SUPER_TIEBREAK);
    Test.assertEqual(r.engine.config().firstServer, Padel.TEAM_THEM);
    return true;
}

(:test)
function restoredMatchKeepsUndoHistory(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, "UUUU" + "T");
    var clock = new MatchClock();
    clock.start(0);
    var r = MatchSnapshot.restore(MatchSnapshot.capture(engine, clock, 10)) as RestoredMatch;
    ScoreTestUtil.assertScore(r.engine.undo(), 0, 0, 1, 0);
    ScoreTestUtil.assertScore(r.engine.undo(), 3, 0, 0, 0);
    return true;
}

(:test)
function timeWhileAppWasClosedCountsAsPaused(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var clock = new MatchClock();
    clock.start(1000);
    var r = MatchSnapshot.restore(MatchSnapshot.capture(engine, clock, 1100)) as RestoredMatch;
    Test.assertEqual(r.clock.isPaused(), true);
    Test.assertEqual(r.clock.elapsed(5000), 100); // frozen at save time
    r.clock.resume(5000);
    Test.assertEqual(r.clock.elapsed(5010), 110);
    return true;
}

(:test)
function pausedClockStaysPausedFromItsOwnPauseTime(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    var clock = new MatchClock();
    clock.start(0);
    clock.pause(60);
    clock.resume(90);
    clock.pause(120);
    var r = MatchSnapshot.restore(MatchSnapshot.capture(engine, clock, 500)) as RestoredMatch;
    Test.assertEqual(r.clock.elapsed(900), 90);
    return true;
}

(:test)
function invalidSnapshotsAreRejected(logger as Test.Logger) as Boolean {
    Test.assert(MatchSnapshot.restore(null) == null);
    Test.assert(MatchSnapshot.restore("garbage") == null);
    Test.assert(MatchSnapshot.restore({ "version" => 99 }) == null);
    Test.assert(MatchSnapshot.restore({ "version" => 1, "points" => [0, 7] }) == null);
    return true;
}

(:test)
function matchStoreRoundTripsThroughStorage(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    ScoreTestUtil.play(engine, "UUT");
    var clock = new MatchClock();
    clock.start(0);
    MatchStore.save(engine, clock, 30);
    var r = MatchStore.load();
    Test.assert(r != null);
    ScoreTestUtil.assertScore((r as RestoredMatch).engine.currentState(), 2, 1, 0, 0);
    MatchStore.clear();
    Test.assert(MatchStore.load() == null);
    return true;
}
