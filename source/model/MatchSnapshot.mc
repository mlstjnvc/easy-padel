import Toybox.Lang;

//! A match restored from storage: rules, score (rebuilt by replay) and clock.
class RestoredMatch {
    var engine as ScoreEngine;
    var clock as MatchClock;

    function initialize(engine as ScoreEngine, clock as MatchClock) {
        self.engine = engine;
        self.clock = clock;
    }
}

//! Turns an unfinished match into a small dictionary and back (plan A3).
//! Only the inputs are stored — rules, first server, who won each point, and
//! clock timestamps — and the score is rebuilt by replaying the points, so the
//! engine stays the single source of truth for the rules. Pure; no Storage.
module MatchSnapshot {
    const VERSION = 1;

    function capture(engine as ScoreEngine, clock as MatchClock, now as Number) as Dictionary {
        var config = engine.config();
        return {
            "version" => VERSION,
            "config" => config.toDictionary(),
            "firstServer" => config.firstServer as Number,
            "points" => engine.pointWinners(),
            "clock" => clock.toDictionary(now)
        };
    }

    //! Rebuilds the match, or returns null if the data is missing or invalid.
    function restore(data as Object?) as RestoredMatch? {
        if (!(data instanceof Dictionary) || data.get("version") != VERSION) {
            return null;
        }
        var points = data.get("points");
        var clock = MatchClock.fromDictionary(data.get("clock") as Object?);
        if (!(points instanceof Array) || clock == null) {
            return null;
        }
        var config = MatchConfig.fromDictionary(data.get("config") as Object?);
        config.firstServer = data.get("firstServer") == Padel.TEAM_THEM ? Padel.TEAM_THEM : Padel.TEAM_US;

        var engine = new ScoreEngine(config);
        for (var i = 0; i < points.size(); i++) {
            var winner = points[i];
            if (winner == Padel.TEAM_US) {
                engine.pointTo(Padel.TEAM_US);
            } else if (winner == Padel.TEAM_THEM) {
                engine.pointTo(Padel.TEAM_THEM);
            } else {
                return null; // corrupt entry
            }
        }
        return new RestoredMatch(engine, clock);
    }
}
