import Toybox.Lang;

//! Pure scoring engine. Holds the history of states so undo is trivial, plus
//! the sequence of point winners so a match can be persisted and replayed (A3).
class ScoreEngine {
    private var _config as MatchConfig;
    private var _history as Array<MatchState>;
    private var _winners as Array<Number>;   // Padel.Team values, one per accepted point

    function initialize(config as MatchConfig) {
        _config = config;
        _history = [MatchState.initial(config.firstServer)];
        _winners = [] as Array<Number>;
    }

    //! Awards a point and returns the new current state.
    //! No-op (returns current state) if the match is already over.
    function pointTo(team as Padel.Team) as MatchState {
        var current = currentState();
        if (current.isFinished()) {
            return current;
        }
        var next = current.withPointTo(team, _config);
        _history.add(next);
        _winners.add(team as Number);
        return next;
    }

    //! Reverts the last point. At the start of the match this is a no-op.
    function undo() as MatchState {
        if (_history.size() > 1) {
            _history = _history.slice(0, _history.size() - 1);
            _winners = _winners.slice(0, _winners.size() - 1);
        }
        return currentState();
    }

    function currentState() as MatchState {
        return _history[_history.size() - 1];
    }

    function config() as MatchConfig {
        return _config;
    }

    //! Who won each point so far, in order (0 = US, 1 = THEM).
    function pointWinners() as Array<Number> {
        return _winners;
    }
}
