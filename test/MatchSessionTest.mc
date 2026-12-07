import Toybox.Lang;
import Toybox.Test;

// MatchSession keeps clock and activity recording in step; result labels for summary/FIT.

//! Records calls instead of touching ActivityRecording.
(:test)
class FakeRecorder extends SessionRecorder {
    var calls as String = "";

    function initialize() {
        SessionRecorder.initialize();
    }

    function start() as Void { calls += "start "; }
    function pause() as Void { calls += "pause "; }
    function resume() as Void { calls += "resume "; }
    function save(state as MatchState) as Void { calls += "save "; }
    function discard() as Void { calls += "discard "; }
}

(:test)
module SessionTestUtil {
    function newSession(recorder as FakeRecorder) as MatchSession {
        return MatchSession.create(new MatchConfig(), recorder);
    }
}

(:test)
function sessionStartsClockAndRecording(logger as Test.Logger) as Boolean {
    var recorder = new FakeRecorder();
    var session = SessionTestUtil.newSession(recorder);
    session.start(1000);
    Test.assertEqual(session.clock.elapsed(1060), 60);
    Test.assertEqual(recorder.calls, "start ");
    return true;
}

(:test)
function sessionPausesAndResumesBothTogether(logger as Test.Logger) as Boolean {
    var recorder = new FakeRecorder();
    var session = SessionTestUtil.newSession(recorder);
    session.start(0);
    session.pause(100);
    session.pause(150);   // already paused: no second recorder pause
    session.resume(200);
    session.resume(250);  // already running: no second recorder resume
    Test.assertEqual(recorder.calls, "start pause resume ");
    Test.assertEqual(session.clock.elapsed(300), 200);
    return true;
}

(:test)
function sessionFinishSavesOrDiscardsAndFreezesClock(logger as Test.Logger) as Boolean {
    var recorder = new FakeRecorder();
    var session = SessionTestUtil.newSession(recorder);
    session.start(0);
    session.finish(true, 500);
    Test.assertEqual(recorder.calls, "start pause save ");
    Test.assertEqual(session.clock.elapsed(900), 500);

    var recorder2 = new FakeRecorder();
    var session2 = SessionTestUtil.newSession(recorder2);
    session2.start(0);
    session2.pause(10);
    session2.finish(false, 50);
    Test.assertEqual(recorder2.calls, "start pause discard ");
    return true;
}

(:test)
function resultLabelIsFromUsPerspective(logger as Test.Logger) as Boolean {
    var engine = new ScoreEngine(new MatchConfig());
    Test.assertEqual(ScoreFormatter.result(engine.currentState()), "UNFINISHED");
    var won = ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 0) + ScoreTestUtil.setTo("U", 0));
    Test.assertEqual(ScoreFormatter.result(won), "WIN");
    var engine2 = new ScoreEngine(new MatchConfig());
    var lost = ScoreTestUtil.play(engine2, ScoreTestUtil.setTo("T", 0) + ScoreTestUtil.setTo("T", 0));
    Test.assertEqual(ScoreFormatter.result(lost), "LOSS");
    return true;
}
