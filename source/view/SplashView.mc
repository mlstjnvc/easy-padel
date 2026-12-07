import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

//! Start screen: "Easy Padel", the logo and the author on dark green.
//! Shown for SHOW_MS when the app opens, or until any button or tap, then
//! replaced by the first real screen (Resume menu or setup, see Splash.next).
//! Positions, fonts and colors come from the layout ("splash*" keys).
module Splash {
    const SHOW_MS = 1500;

    //! The screen that follows the start screen: offer to resume an unfinished
    //! match if one was stored, otherwise the setup menu with the last rules.
    function next() as [WatchUi.Views, WatchUi.InputDelegates] {
        var restored = MatchStore.load();
        if (restored != null) {
            return ResumeMenu.build(restored);
        }
        return SetupMenu.build(ConfigStore.load());
    }
}

class SplashView extends WatchUi.View {
    private var _layout as MatchLayout;
    private var _timer as Timer.Timer?;
    private var _done as Boolean = false;

    function initialize() {
        View.initialize();
        _layout = MatchLayout.load();
    }

    function onShow() as Void {
        var timer = new Timer.Timer();
        timer.start(method(:dismiss), Splash.SHOW_MS, false);
        _timer = timer;
    }

    function onHide() as Void {
        stopTimer();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(_layout.color("splashText"), _layout.color("splashBg"));
        dc.clear();

        var logo = WatchUi.loadResource(Rez.Drawables.SplashLogo) as WatchUi.BitmapResource;
        dc.drawBitmap((w - logo.getWidth()) / 2, _layout.y("splashLogo") * h - logo.getHeight() / 2, logo);

        drawText(dc, "splashTitle", WatchUi.loadResource(Rez.Strings.AppName) as String);
        drawText(dc, "splashAuthor", WatchUi.loadResource(Rez.Strings.SplashAuthor) as String);
    }

    //! Moves on to the first real screen. Safe to call more than once (timer
    //! and a key press can race); only the first call switches.
    function dismiss() as Void {
        if (_done) {
            return;
        }
        _done = true;
        stopTimer();
        var next = Splash.next();
        WatchUi.switchToView(next[0], next[1], WatchUi.SLIDE_IMMEDIATE);
    }

    private function drawText(dc as Graphics.Dc, element as String, text as String) as Void {
        dc.setColor(_layout.color("splashText"), Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, _layout.y(element) * dc.getHeight(), _layout.font(element), text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function stopTimer() as Void {
        var timer = _timer;
        if (timer != null) {
            timer.stop();
            _timer = null;
        }
    }
}

//! Any button or tap skips the start screen.
class SplashDelegate extends WatchUi.InputDelegate {
    private var _view as SplashView;

    function initialize(view as SplashView) {
        InputDelegate.initialize();
        _view = view;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        _view.dismiss();
        return true;
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        _view.dismiss();
        return true;
    }
}
