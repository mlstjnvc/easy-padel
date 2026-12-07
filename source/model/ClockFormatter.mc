import Toybox.Lang;

//! Display strings for times and heart rate. Pure; no UI or System imports —
//! callers pass in the clock values and the 24h setting.
module ClockFormatter {

    //! Elapsed seconds as H:MM:SS, e.g. "0:47:12", "1:47:12".
    function elapsed(seconds as Number) as String {
        var hours = seconds / 3600;
        var minutes = (seconds % 3600) / 60;
        var secs = seconds % 60;
        return hours + ":" + minutes.format("%02d") + ":" + secs.format("%02d");
    }

    //! Time of day: "14:32" / "09:05" in 24h mode, "2:32" / "12:07" in 12h mode.
    function timeOfDay(hour as Number, minute as Number, is24Hour as Boolean) as String {
        if (is24Hour) {
            return hour.format("%02d") + ":" + minute.format("%02d");
        }
        var h12 = hour % 12;
        return (h12 == 0 ? 12 : h12) + ":" + minute.format("%02d");
    }

    //! Heart rate in bpm, or "--" when there is no reading.
    function heartRate(bpm as Number?) as String {
        return (bpm == null || bpm <= 0) ? "--" : bpm.toString();
    }
}
