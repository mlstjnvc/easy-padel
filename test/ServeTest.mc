import Toybox.Lang;
import Toybox.Test;

// Serve rules (SPEC: Serve Rules table).

(:test)
module ServeTestUtil {
    function newEngine(firstServer as Padel.Team, decidingSet as Padel.DecidingSet) as ScoreEngine {
        var config = new MatchConfig();
        config.firstServer = firstServer;
        config.decidingSet = decidingSet;
        return new ScoreEngine(config);
    }

    function letter(team as Padel.Team) as String {
        return team == Padel.TEAM_US ? "U" : "T";
    }

    //! Plays `winners` point by point, recording who served each point
    //! (the server shown *before* the point), and compares with `expected`.
    function assertServersWhilePlaying(engine as ScoreEngine, winners as String, expected as String) as Void {
        var actual = "";
        var chars = winners.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            actual += letter(engine.currentState().server());
            engine.pointTo(chars[i] == 'U' ? Padel.TEAM_US : Padel.TEAM_THEM);
        }
        Test.assertEqualMessage(actual, expected, "servers while playing '" + winners + "'");
    }

    function assertServer(engine as ScoreEngine, expected as Padel.Team) as Void {
        Test.assertEqualMessage(letter(engine.currentState().server()), letter(expected), "server");
    }
}

(:test)
function firstServerServesWholeFirstGame(logger as Test.Logger) as Boolean {
    var engine = ServeTestUtil.newEngine(Padel.TEAM_US, Padel.DECIDING_FULL_SET);
    ServeTestUtil.assertServersWhilePlaying(engine, "UTUTUU", "UUUUUU");
    ServeTestUtil.assertServer(engine, Padel.TEAM_THEM);
    return true;
}

(:test)
function serveAlternatesEveryGame(logger as Test.Logger) as Boolean {
    var engine = ServeTestUtil.newEngine(Padel.TEAM_THEM, Padel.DECIDING_FULL_SET);
    ServeTestUtil.assertServer(engine, Padel.TEAM_THEM);
    ScoreTestUtil.play(engine, "UUUU");
    ServeTestUtil.assertServer(engine, Padel.TEAM_US);
    ScoreTestUtil.play(engine, "UUUU");
    ServeTestUtil.assertServer(engine, Padel.TEAM_THEM);
    return true;
}

(:test)
function serveRotationCarriesAcrossSets(logger as Test.Logger) as Boolean {
    var engine = ServeTestUtil.newEngine(Padel.TEAM_US, Padel.DECIDING_FULL_SET);
    ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4)); // 10 games → US again
    ServeTestUtil.assertServer(engine, Padel.TEAM_US);
    ScoreTestUtil.play(engine, ScoreTestUtil.setTo("T", 3)); // 9 more games → THEM
    ServeTestUtil.assertServer(engine, Padel.TEAM_THEM);
    return true;
}

(:test)
function tiebreakServePatternIsABBAA(logger as Test.Logger) as Boolean {
    var engine = ServeTestUtil.newEngine(Padel.TEAM_US, Padel.DECIDING_FULL_SET);
    ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll()); // 12 games → US's turn
    ServeTestUtil.assertServersWhilePlaying(engine, "UTUTUTUTU", "UTTUUTTUU");
    return true;
}

(:test)
function receiverOfTiebreakServesNextSet(logger as Test.Logger) as Boolean {
    var engine = ServeTestUtil.newEngine(Padel.TEAM_US, Padel.DECIDING_FULL_SET);
    ScoreTestUtil.play(engine, TiebreakTestUtil.toSixAll() + "UUUUUUU"); // US served first in TB
    ServeTestUtil.assertServer(engine, Padel.TEAM_THEM);

    var engine2 = ServeTestUtil.newEngine(Padel.TEAM_THEM, Padel.DECIDING_FULL_SET);
    ScoreTestUtil.play(engine2, TiebreakTestUtil.toSixAll()); // THEM served first in TB
    ServeTestUtil.assertServersWhilePlaying(engine2, "TTTTTTT", "TUUTTUU");
    ServeTestUtil.assertServer(engine2, Padel.TEAM_US);
    return true;
}

(:test)
function superTiebreakUsesTiebreakPattern(logger as Test.Logger) as Boolean {
    var engine = ServeTestUtil.newEngine(Padel.TEAM_US, Padel.DECIDING_SUPER_TIEBREAK);
    ScoreTestUtil.play(engine, ScoreTestUtil.setTo("U", 4) + ScoreTestUtil.setTo("T", 3)); // 19 games
    Test.assertEqual(engine.currentState().isSuperTiebreak(), true);
    ServeTestUtil.assertServersWhilePlaying(engine, "UTUTU", "TUUTT");
    return true;
}

(:test)
function undoRestoresServer(logger as Test.Logger) as Boolean {
    var engine = ServeTestUtil.newEngine(Padel.TEAM_US, Padel.DECIDING_FULL_SET);
    ScoreTestUtil.play(engine, "UUUU");
    ServeTestUtil.assertServer(engine, Padel.TEAM_THEM);
    engine.undo();
    ServeTestUtil.assertServer(engine, Padel.TEAM_US);

    ScoreTestUtil.play(engine, "U" + ScoreTestUtil.repeat("TTTT", 5) + ScoreTestUtil.repeat("UUUU", 5)
        + "TTTT" + "UT"); // 12 games → tiebreak with US first; 2 points played → THEM serving
    Test.assertEqual(engine.currentState().isTiebreak(), true);
    ServeTestUtil.assertServer(engine, Padel.TEAM_THEM);
    engine.undo();
    ServeTestUtil.assertServer(engine, Padel.TEAM_THEM);
    engine.undo();
    ServeTestUtil.assertServer(engine, Padel.TEAM_US);
    return true;
}
