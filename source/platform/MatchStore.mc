import Toybox.Application;
import Toybox.Lang;

//! Keeps the unfinished match in Application.Storage so it survives the app
//! being closed. Saved after every point, undo, pause/resume and on app stop;
//! cleared when the match is saved or discarded.
module MatchStore {
    const KEY = "unfinishedMatch";

    function save(engine as ScoreEngine, clock as MatchClock, now as Number) as Void {
        Application.Storage.setValue(KEY,
            MatchSnapshot.capture(engine, clock, now) as Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
    }

    function load() as RestoredMatch? {
        return MatchSnapshot.restore(Application.Storage.getValue(KEY));
    }

    function clear() as Void {
        Application.Storage.deleteValue(KEY);
    }
}
