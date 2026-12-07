import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

//! Translates input into engine calls. Uses raw key events (not
//! BehaviorDelegate.onSelect) so a screen tap can never be mistaken for START.
//!   UP (short)   → point to US          UP (long, held) → pause menu
//!   DOWN         → point to THEM
//!   START        → stop: pauses the clock and recording and opens the pause
//!                  menu (Resume / End & save / Discard), like a native activity
//!   BACK         → undo (never exits during a match)
//!   Tap          → point to the team whose half was tapped (follows the layout)
//!
//! UP scores on *release* and only for a short press, so holding UP to open
//! the menu never awards a stray point (plan A6, LongPressDetector).
class MatchDelegate extends WatchUi.InputDelegate {
    private const LONG_PRESS_MS = 700;

    private var _session as MatchSession;
    private var _engine as ScoreEngine;
    private var _layout as MatchLayout;
    private var _upPress as LongPressDetector;
    private var _longPressTimer as Timer.Timer?;

    function initialize(session as MatchSession, layout as MatchLayout) {
        InputDelegate.initialize();
        _session = session;
        _engine = session.engine;
        _layout = layout;
        _upPress = new LongPressDetector(LONG_PRESS_MS);
    }

    // --- UP: short vs long press ------------------------------------------

    function onKeyPressed(keyEvent as WatchUi.KeyEvent) as Boolean {
        if (keyEvent.getKey() != WatchUi.KEY_UP) {
            return false;
        }
        _upPress.press(System.getTimer());
        var timer = new Timer.Timer();
        timer.start(method(:onUpHeld), _upPress.thresholdMs(), false);
        _longPressTimer = timer;
        return true;
    }

    //! Fires while UP is still held past the threshold: open the menu right away.
    function onUpHeld() as Void {
        _longPressTimer = null;
        if (_upPress.isPressed()) {
            _upPress.markLongPressHandled();
            PauseMenu.open(_session);
        }
    }

    function onKeyReleased(keyEvent as WatchUi.KeyEvent) as Boolean {
        if (keyEvent.getKey() != WatchUi.KEY_UP) {
            return false;
        }
        stopLongPressTimer();
        var result = _upPress.release(System.getTimer());
        if (result == LongPressDetector.SHORT_PRESS) {
            score(Padel.TEAM_US);
        } else if (result == LongPressDetector.LONG_PRESS) {
            PauseMenu.open(_session);
        }
        return true;
    }

    // --- Other keys -------------------------------------------------------

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        switch (keyEvent.getKey()) {
            case WatchUi.KEY_UP:
                return true; // handled by onKeyPressed / onKeyReleased
            case WatchUi.KEY_MENU:
                // Some firmware turns a held UP into KEY_MENU; treat it as the long press.
                _upPress.markLongPressHandled();
                stopLongPressTimer();
                PauseMenu.open(_session);
                return true;
            case WatchUi.KEY_ENTER:
                PauseMenu.open(_session);
                return true;
            case WatchUi.KEY_DOWN:
                score(Padel.TEAM_THEM);
                return true;
            case WatchUi.KEY_ESC:
                _session.undo(Time.now().value());
                WatchUi.requestUpdate();
                return true;
            default:
                return false;
        }
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        var xy = clickEvent.getCoordinates();
        var settings = System.getDeviceSettings();
        score(_layout.teamAt(xy[0], xy[1], settings.screenWidth, settings.screenHeight));
        return true;
    }

    // --- Helpers ----------------------------------------------------------

    private function score(team as Padel.Team) as Void {
        var before = _engine.currentState();
        var after = _session.pointTo(team, Time.now().value());
        var kind = ScoreFeedback.kind(before, after);
        Haptics.play(kind);
        WatchUi.requestUpdate();
        if (kind == ScoreFeedback.MATCH) {
            Summary.open(_session, true); // BACK there undoes this final point
        }
    }

    private function stopLongPressTimer() as Void {
        var timer = _longPressTimer;
        if (timer != null) {
            timer.stop();
            _longPressTimer = null;
        }
    }
}
