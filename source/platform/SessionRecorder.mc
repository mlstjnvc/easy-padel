import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.FitContributor;
import Toybox.Lang;

//! The only place that touches ActivityRecording and FitContributor (plan A7).
//! Records the match as a Racket › Padel activity with HR/calories; paused
//! together with the match clock so the activity's timer time equals the
//! displayed elapsed time. On save, the final score is written as session-level
//! developer fields (labels in resources/fit/fitcontributions.xml).
class SessionRecorder {
    // Developer field ids — must match the fitField ids in fitcontributions.xml.
    private const FIELD_SCORE = 0;
    private const FIELD_SETS_US = 1;
    private const FIELD_SETS_THEM = 2;
    private const FIELD_RESULT = 3;
    private const RESULT_STRING_SIZE = 12; // "UNFINISHED" + terminator, with margin

    private var _session as ActivityRecording.Session?;
    private var _scoreField as FitContributor.Field?;
    private var _setsUsField as FitContributor.Field?;
    private var _setsThemField as FitContributor.Field?;
    private var _resultField as FitContributor.Field?;

    function initialize() {
    }

    function start() as Void {
        if (!(Toybox has :ActivityRecording)) {
            return;
        }
        var session = ActivityRecording.createSession({
            :name => "Padel",
            :sport => Activity.SPORT_RACKET,
            :subSport => Activity.SUB_SPORT_PADEL
        });
        createScoreFields(session);
        session.start();
        _session = session;
    }

    private function createScoreFields(session as ActivityRecording.Session) as Void {
        var sessionMesg = { :mesgType => FitContributor.MESG_TYPE_SESSION };
        _scoreField = session.createField("score", FIELD_SCORE, FitContributor.DATA_TYPE_STRING,
            { :mesgType => FitContributor.MESG_TYPE_SESSION, :count => ScoreFormatter.FIT_STRING_MAX + 1 });
        _setsUsField = session.createField("sets_us", FIELD_SETS_US, FitContributor.DATA_TYPE_UINT8, sessionMesg);
        _setsThemField = session.createField("sets_them", FIELD_SETS_THEM, FitContributor.DATA_TYPE_UINT8, sessionMesg);
        _resultField = session.createField("result", FIELD_RESULT, FitContributor.DATA_TYPE_STRING,
            { :mesgType => FitContributor.MESG_TYPE_SESSION, :count => RESULT_STRING_SIZE });
    }

    private function writeScoreFields(state as MatchState) as Void {
        var score = _scoreField;
        var setsUs = _setsUsField;
        var setsThem = _setsThemField;
        var result = _resultField;
        if (score != null) {
            score.setData(ScoreFormatter.fitScore(state));
        }
        if (setsUs != null) {
            setsUs.setData(state.setsWonFor(Padel.TEAM_US));
        }
        if (setsThem != null) {
            setsThem.setData(state.setsWonFor(Padel.TEAM_THEM));
        }
        if (result != null) {
            result.setData(ScoreFormatter.result(state));
        }
    }

    function pause() as Void {
        var session = _session;
        if (session != null && session.isRecording()) {
            session.stop();
        }
    }

    function resume() as Void {
        var session = _session;
        if (session != null && !session.isRecording()) {
            session.start();
        }
    }

    //! Writes the final score into the session fields, then saves the activity.
    function save(state as MatchState) as Void {
        var session = _session;
        if (session != null) {
            writeScoreFields(state);
            if (session.isRecording()) {
                session.stop();
            }
            session.save();
            _session = null;
        }
    }

    function discard() as Void {
        var session = _session;
        if (session != null) {
            if (session.isRecording()) {
                session.stop();
            }
            session.discard();
            _session = null;
        }
    }
}
