import Toybox.Application;
import Toybox.Lang;
import Toybox.Sensor;
import Toybox.Time;
import Toybox.WatchUi;

//! Application entry point. Opens on the start screen (SplashView), then:
//!   - If a match was left unfinished (app closed mid-match), offer to resume it.
//!   - Otherwise open the setup menu with the last-used rules (defaults:
//!     Advantage, Full third set); the match starts once the player picks who
//!     serves first (SetupMenu.startMatch).
class EasyPadelApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
    }

    //! Saves the running match one last time so the time up to closing counts,
    //! and the score is current when the app is reopened.
    function onStop(state as Dictionary?) as Void {
        var session = MatchSession.active;
        if (session != null) {
            session.persist(Time.now().value());
        }
        Sensor.setEnabledSensors([]);
    }

    //! Opens on the start screen; it then moves on to Splash.next().
    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var splash = new SplashView();
        return [splash, new SplashDelegate(splash)];
    }
}
