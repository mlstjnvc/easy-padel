import Toybox.Lang;

//! Shared domain enums and helpers.
module Padel {

    enum Team {
        TEAM_US = 0,
        TEAM_THEM = 1
    }

    enum DeuceMode {
        DEUCE_ADVANTAGE = 0,
        DEUCE_GOLDEN_POINT = 1
    }

    enum DecidingSet {
        DECIDING_FULL_SET = 0,
        DECIDING_SUPER_TIEBREAK = 1
    }

    //! Returns the opposing team.
    function other(team as Team) as Team {
        return team == TEAM_US ? TEAM_THEM : TEAM_US;
    }
}

//! Rules chosen before the match. Defaults per spec: Advantage + Full third set.
class MatchConfig {
    var deuceMode as Padel.DeuceMode = Padel.DEUCE_ADVANTAGE;
    var decidingSet as Padel.DecidingSet = Padel.DECIDING_FULL_SET;
    //! Chosen by the player as the last setup step (T9); US until then.
    var firstServer as Padel.Team = Padel.TEAM_US;

    function initialize() {
    }

    function toggleDeuceMode() as Void {
        deuceMode = deuceMode == Padel.DEUCE_ADVANTAGE ? Padel.DEUCE_GOLDEN_POINT : Padel.DEUCE_ADVANTAGE;
    }

    function toggleDecidingSet() as Void {
        decidingSet = decidingSet == Padel.DECIDING_FULL_SET
            ? Padel.DECIDING_SUPER_TIEBREAK : Padel.DECIDING_FULL_SET;
    }

    //! Rules to remember between matches. The first server is deliberately
    //! not stored: the player picks it fresh before every match.
    function toDictionary() as Dictionary {
        return {
            "deuceMode" => deuceMode as Number,
            "decidingSet" => decidingSet as Number
        };
    }

    //! Restores remembered rules. Missing or invalid values (including data
    //! that is not a dictionary at all) fall back to the defaults.
    static function fromDictionary(data as Object?) as MatchConfig {
        var config = new MatchConfig();
        if (!(data instanceof Dictionary)) {
            return config;
        }
        var deuce = data.get("deuceMode");
        if (deuce == Padel.DEUCE_GOLDEN_POINT) {
            config.deuceMode = Padel.DEUCE_GOLDEN_POINT;
        }
        var deciding = data.get("decidingSet");
        if (deciding == Padel.DECIDING_SUPER_TIEBREAK) {
            config.decidingSet = Padel.DECIDING_SUPER_TIEBREAK;
        }
        return config;
    }
}
