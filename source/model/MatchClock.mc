import Toybox.Lang;

//! Elapsed match time computed from timestamps (epoch seconds), never by
//! counting timer ticks: elapsed = now − start − pausedTotal.
//! `now` is always passed in, which keeps this class pure and testable and
//! lets the clock survive app restarts (T12).
class MatchClock {
    private var _startedAt as Number? = null;
    private var _pausedAt as Number? = null;
    private var _pausedTotal as Number = 0;

    function initialize() {
    }

    function start(now as Number) as Void {
        _startedAt = now;
        _pausedAt = null;
        _pausedTotal = 0;
    }

    function isStarted() as Boolean {
        return _startedAt != null;
    }

    function isPaused() as Boolean {
        return _pausedAt != null;
    }

    //! Freezes elapsed time. Ignored if already paused or not started.
    function pause(now as Number) as Void {
        if (isStarted() && !isPaused()) {
            _pausedAt = now;
        }
    }

    //! Continues counting. Ignored if not paused.
    function resume(now as Number) as Void {
        var pausedAt = _pausedAt;
        if (pausedAt != null) {
            _pausedTotal += max(0, now - pausedAt);
            _pausedAt = null;
        }
    }

    //! Elapsed match seconds, excluding pauses. Never negative.
    function elapsed(now as Number) as Number {
        var startedAt = _startedAt;
        if (startedAt == null) {
            return 0;
        }
        var pausedAt = _pausedAt;
        var end = pausedAt != null ? pausedAt : now;
        return max(0, end - startedAt - _pausedTotal);
    }

    //! Clock state for persistence. A running clock is stored as paused at
    //! `now`, so time while the app was closed never counts as match time.
    function toDictionary(now as Number) as Dictionary {
        var pausedAt = _pausedAt;
        return {
            "startedAt" => _startedAt,
            "pausedAt" => pausedAt != null ? pausedAt : now,
            "pausedTotal" => _pausedTotal
        };
    }

    //! Restores a clock saved by toDictionary (always paused). Null if invalid.
    static function fromDictionary(data as Object?) as MatchClock? {
        if (!(data instanceof Dictionary)) {
            return null;
        }
        var startedAt = data.get("startedAt");
        var pausedAt = data.get("pausedAt");
        var pausedTotal = data.get("pausedTotal");
        if (!(startedAt instanceof Number) || !(pausedAt instanceof Number) || !(pausedTotal instanceof Number)) {
            return null;
        }
        var clock = new MatchClock();
        clock.restore(startedAt, pausedAt, pausedTotal);
        return clock;
    }

    function restore(startedAt as Number, pausedAt as Number, pausedTotal as Number) as Void {
        _startedAt = startedAt;
        _pausedAt = pausedAt;
        _pausedTotal = pausedTotal;
    }

    private function max(a as Number, b as Number) as Number {
        return a > b ? a : b;
    }
}
