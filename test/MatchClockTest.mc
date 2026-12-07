import Toybox.Lang;
import Toybox.Test;

// MatchClock: elapsed = now − start − pausedTotal, with `now` injected (epoch seconds).

(:test)
function clockIsZeroBeforeStart(logger as Test.Logger) as Boolean {
    var clock = new MatchClock();
    Test.assertEqual(clock.elapsed(1000), 0);
    Test.assertEqual(clock.isStarted(), false);
    return true;
}

(:test)
function clockCountsFromStart(logger as Test.Logger) as Boolean {
    var clock = new MatchClock();
    clock.start(1000);
    Test.assertEqual(clock.elapsed(1000), 0);
    Test.assertEqual(clock.elapsed(1065), 65);
    return true;
}

(:test)
function clockExcludesPausedTime(logger as Test.Logger) as Boolean {
    var clock = new MatchClock();
    clock.start(1000);
    clock.pause(1100);
    Test.assertEqual(clock.isPaused(), true);
    Test.assertEqual(clock.elapsed(1500), 100); // frozen while paused
    clock.resume(1500);
    Test.assertEqual(clock.isPaused(), false);
    Test.assertEqual(clock.elapsed(1510), 110);
    return true;
}

(:test)
function clockHandlesRepeatedPauses(logger as Test.Logger) as Boolean {
    var clock = new MatchClock();
    clock.start(0);
    clock.pause(60);
    clock.resume(120);
    clock.pause(180);
    clock.pause(200);  // second pause is ignored
    clock.resume(300);
    clock.resume(400); // resume when running is ignored
    Test.assertEqual(clock.elapsed(360), 180);
    return true;
}

(:test)
function clockNeverGoesNegative(logger as Test.Logger) as Boolean {
    var clock = new MatchClock();
    clock.start(1000);
    Test.assertEqual(clock.elapsed(990), 0); // device clock moved backwards
    return true;
}

(:test)
function elapsedFormatsAsHoursMinutesSeconds(logger as Test.Logger) as Boolean {
    Test.assertEqual(ClockFormatter.elapsed(0), "0:00:00");
    Test.assertEqual(ClockFormatter.elapsed(59), "0:00:59");
    Test.assertEqual(ClockFormatter.elapsed(47 * 60 + 12), "0:47:12");
    Test.assertEqual(ClockFormatter.elapsed(3600 + 47 * 60 + 12), "1:47:12");
    Test.assertEqual(ClockFormatter.elapsed(10 * 3600 + 5), "10:00:05");
    return true;
}

(:test)
function timeOfDayRespects24HourSetting(logger as Test.Logger) as Boolean {
    Test.assertEqual(ClockFormatter.timeOfDay(14, 32, true), "14:32");
    Test.assertEqual(ClockFormatter.timeOfDay(9, 5, true), "09:05");
    Test.assertEqual(ClockFormatter.timeOfDay(0, 0, true), "00:00");
    Test.assertEqual(ClockFormatter.timeOfDay(14, 32, false), "2:32");
    Test.assertEqual(ClockFormatter.timeOfDay(0, 7, false), "12:07");
    Test.assertEqual(ClockFormatter.timeOfDay(12, 0, false), "12:00");
    return true;
}

(:test)
function heartRateLabelShowsDashesWithoutReading(logger as Test.Logger) as Boolean {
    Test.assertEqual(ClockFormatter.heartRate(142), "142");
    Test.assertEqual(ClockFormatter.heartRate(null), "--");
    Test.assertEqual(ClockFormatter.heartRate(0), "--");
    return true;
}
