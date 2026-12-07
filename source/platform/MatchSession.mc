import Toybox.Lang;

//! One match in progress: score engine, clock and activity recording, kept in
//! step. Pausing pauses both the clock and the recording, so the saved
//! activity's duration matches the elapsed time on screen. When persistent,
//! every change is written to MatchStore so the match survives the app being
//! closed (T12). Times are passed in (epoch seconds) to keep this testable.
class MatchSession {
    //! The match currently on screen, saved once more when the app stops.
    static var active as MatchSession? = null;

    var engine as ScoreEngine;
    var clock as MatchClock;
    private var _recorder as SessionRecorder;
    private var _persistent as Boolean = false;

    function initialize(engine as ScoreEngine, clock as MatchClock, recorder as SessionRecorder) {
        self.engine = engine;
        self.clock = clock;
        _recorder = recorder;
    }

    //! A new match with the given rules.
    static function create(config as MatchConfig, recorder as SessionRecorder) as MatchSession {
        return new MatchSession(new ScoreEngine(config), new MatchClock(), recorder);
    }

    //! Turns on saving to MatchStore and makes this the active match.
    function makePersistent() as Void {
        _persistent = true;
        MatchSession.active = self;
    }

    function start(now as Number) as Void {
        clock.start(now);
        _recorder.start();
        persist(now);
    }

    //! Continues a match restored after the app was closed: a new activity
    //! recording starts (the match is split into two activities) and the clock
    //! resumes; the time the app was closed stays excluded.
    function continueRestored(now as Number) as Void {
        _recorder.start();
        clock.resume(now);
        persist(now);
    }

    function pointTo(team as Padel.Team, now as Number) as MatchState {
        var state = engine.pointTo(team);
        persist(now);
        return state;
    }

    function undo(now as Number) as MatchState {
        var state = engine.undo();
        persist(now);
        return state;
    }

    function isPaused() as Boolean {
        return clock.isPaused();
    }

    function pause(now as Number) as Void {
        if (!clock.isPaused()) {
            clock.pause(now);
            _recorder.pause();
            persist(now);
        }
    }

    function resume(now as Number) as Void {
        if (clock.isPaused()) {
            clock.resume(now);
            _recorder.resume();
            persist(now);
        }
    }

    //! Ends the match: freezes the clock, saves or discards the activity, and
    //! forgets the stored unfinished match.
    function finish(save as Boolean, now as Number) as Void {
        pause(now);
        if (save) {
            _recorder.save(engine.currentState());
        } else {
            _recorder.discard();
        }
        if (_persistent) {
            MatchStore.clear();
            MatchSession.active = null;
            _persistent = false;
        }
    }

    //! Writes the match to storage (no-op unless persistent).
    function persist(now as Number) as Void {
        if (_persistent) {
            MatchStore.save(engine, clock, now);
        }
    }
}
