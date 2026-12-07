import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

//! Pause menu: Resume / End match / Discard. Clock and activity recording are
//! paused while it is open; Resume (or BACK) continues both.
//!   End match → summary screen (save from there)
//!   Discard   → confirmation, then the activity is discarded and the app exits
module PauseMenu {

    //! Pauses the match and shows the menu. No-op if the match is already paused.
    function open(session as MatchSession) as Void {
        if (session.isPaused()) {
            return;
        }
        session.pause(Time.now().value());
        WatchUi.pushView(new Rez.Menus.PauseMenu(), new PauseMenuDelegate(session), WatchUi.SLIDE_UP);
    }
}

class PauseMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _session as MatchSession;

    function initialize(session as MatchSession) {
        Menu2InputDelegate.initialize();
        _session = session;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :resume) {
            resumeMatch();
        } else if (id == :endMatch) {
            Summary.replace(_session);
        } else if (id == :discard) {
            Summary.confirmDiscard(_session);
        }
    }

    //! BACK from the menu resumes the match.
    function onBack() as Void {
        resumeMatch();
    }

    private function resumeMatch() as Void {
        _session.resume(Time.now().value());
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }
}
