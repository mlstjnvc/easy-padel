import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;

//! Vibration patterns per ScoreFeedback kind. Respects the watch's
//! vibration setting and devices without a vibration motor.
module Haptics {

    function play(kind as ScoreFeedback.Kind) as Void {
        if (kind == ScoreFeedback.NONE || !(Attention has :vibrate) || !System.getDeviceSettings().vibrateOn) {
            return;
        }
        Attention.vibrate(patternFor(kind));
    }

    //! Point: one short tick. Game: two pulses. Set: three pulses. Match: one long buzz.
    function patternFor(kind as ScoreFeedback.Kind) as Array<Attention.VibeProfile> {
        switch (kind) {
            case ScoreFeedback.GAME:
                return pulses(2);
            case ScoreFeedback.SET:
                return pulses(3);
            case ScoreFeedback.MATCH:
                return [new Attention.VibeProfile(100, 800)];
            default:
                return [new Attention.VibeProfile(50, 60)];
        }
    }

    function pulses(count as Number) as Array<Attention.VibeProfile> {
        var pattern = [] as Array<Attention.VibeProfile>;
        for (var i = 0; i < count; i++) {
            if (i > 0) {
                pattern.add(new Attention.VibeProfile(0, 100)); // gap
            }
            pattern.add(new Attention.VibeProfile(80, 150));
        }
        return pattern;
    }
}
