import Toybox.Lang;

//! Tells a short press of a button from a long press, so long-press UP can
//! open the pause menu without also awarding a point (plan A6).
//! Pure: times are passed in (ms from System.getTimer()), no Toybox imports.
//!
//! Flow: press() on key down → a one-shot timer calls markLongPressHandled()
//! and opens the menu if the key is still held → release() on key up tells
//! the caller whether to score (SHORT_PRESS), open the menu (LONG_PRESS, if
//! the timer did not fire) or do nothing (IGNORED).
class LongPressDetector {
    enum Result {
        IGNORED = 0,
        SHORT_PRESS = 1,
        LONG_PRESS = 2
    }

    private var _thresholdMs as Number;
    private var _pressedAt as Number? = null;
    private var _handled as Boolean = false;

    function initialize(thresholdMs as Number) {
        _thresholdMs = thresholdMs;
    }

    function thresholdMs() as Number {
        return _thresholdMs;
    }

    function press(now as Number) as Void {
        _pressedAt = now;
        _handled = false;
    }

    function isPressed() as Boolean {
        return _pressedAt != null;
    }

    //! The long press was already acted on (menu opened); the release must not score.
    function markLongPressHandled() as Void {
        _handled = true;
    }

    function release(now as Number) as Result {
        var pressedAt = _pressedAt;
        _pressedAt = null;
        if (pressedAt == null || _handled) {
            _handled = false;
            return IGNORED;
        }
        return now - pressedAt >= _thresholdMs ? LONG_PRESS : SHORT_PRESS;
    }
}
