import Toybox.Lang;
import Toybox.Test;

// MatchConfig persistence: remembered rules, safe defaults, no remembered first server.

(:test)
function configRoundTripsThroughDictionary(logger as Test.Logger) as Boolean {
    var config = new MatchConfig();
    config.deuceMode = Padel.DEUCE_GOLDEN_POINT;
    config.decidingSet = Padel.DECIDING_SUPER_TIEBREAK;
    var restored = MatchConfig.fromDictionary(config.toDictionary());
    Test.assertEqual(restored.deuceMode, Padel.DEUCE_GOLDEN_POINT);
    Test.assertEqual(restored.decidingSet, Padel.DECIDING_SUPER_TIEBREAK);
    return true;
}

(:test)
function missingConfigFallsBackToDefaults(logger as Test.Logger) as Boolean {
    var restored = MatchConfig.fromDictionary(null);
    Test.assertEqual(restored.deuceMode, Padel.DEUCE_ADVANTAGE);
    Test.assertEqual(restored.decidingSet, Padel.DECIDING_FULL_SET);
    return true;
}

(:test)
function corruptConfigValuesFallBackToDefaults(logger as Test.Logger) as Boolean {
    var restored = MatchConfig.fromDictionary({ "deuceMode" => 7, "decidingSet" => "x" });
    Test.assertEqual(restored.deuceMode, Padel.DEUCE_ADVANTAGE);
    Test.assertEqual(restored.decidingSet, Padel.DECIDING_FULL_SET);
    return true;
}

(:test)
function firstServerIsNotRemembered(logger as Test.Logger) as Boolean {
    var config = new MatchConfig();
    config.firstServer = Padel.TEAM_THEM;
    Test.assertEqual(config.toDictionary().hasKey("firstServer"), false);
    return true;
}

(:test)
function togglesCycleBetweenBothOptions(logger as Test.Logger) as Boolean {
    var config = new MatchConfig();
    config.toggleDeuceMode();
    Test.assertEqual(config.deuceMode, Padel.DEUCE_GOLDEN_POINT);
    config.toggleDeuceMode();
    Test.assertEqual(config.deuceMode, Padel.DEUCE_ADVANTAGE);
    config.toggleDecidingSet();
    Test.assertEqual(config.decidingSet, Padel.DECIDING_SUPER_TIEBREAK);
    config.toggleDecidingSet();
    Test.assertEqual(config.decidingSet, Padel.DECIDING_FULL_SET);
    return true;
}

(:test)
function configStoreRoundTripsThroughStorage(logger as Test.Logger) as Boolean {
    var config = new MatchConfig();
    config.deuceMode = Padel.DEUCE_GOLDEN_POINT;
    ConfigStore.save(config);
    Test.assertEqual(ConfigStore.load().deuceMode, Padel.DEUCE_GOLDEN_POINT);
    ConfigStore.clear();
    Test.assertEqual(ConfigStore.load().deuceMode, Padel.DEUCE_ADVANTAGE);
    return true;
}
