import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

//! End-of-match summary: result, set scores, duration, and what the buttons do.
//! Follows the native Garmin stop flow — nothing is saved or discarded by a
//! single key press:
//!   START → menu: Save / Back to match / Discard (Discard asks to confirm)
//!   BACK  → back to the match (undoes the final point if the match had just
//!           been won, so it works like undo during the match)
//!   other keys and taps are ignored, so a double press on the winning point
//!   cannot trigger anything here.
//! The match clock and recording stay paused while this screen is shown.
module Summary {

    function open(session as MatchSession, undoOnBack as Boolean) as Void {
        session.pause(Time.now().value());
        WatchUi.pushView(new SummaryView(session), new SummaryDelegate(session, undoOnBack), WatchUi.SLIDE_UP);
    }

    //! Replaces the current view (used from the pause menu so it does not stay underneath).
    function replace(session as MatchSession) as Void {
        WatchUi.switchToView(new SummaryView(session), new SummaryDelegate(session, false), WatchUi.SLIDE_UP);
    }

    //! Leaves the summary and continues the match. Undoes the final point first
    //! when the summary was opened by winning it.
    function backToMatch(session as MatchSession, undoFinalPoint as Boolean) as Void {
        if (undoFinalPoint) {
            session.undo(Time.now().value());
        }
        session.resume(Time.now().value());
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }

    function confirmDiscard(session as MatchSession) as Void {
        var prompt = WatchUi.loadResource(Rez.Strings.ConfirmDiscard) as String;
        WatchUi.pushView(new WatchUi.Confirmation(prompt), new DiscardConfirmationDelegate(session), WatchUi.SLIDE_UP);
    }
}

class SummaryView extends WatchUi.View {
    private var _session as MatchSession;
    private var _layout as MatchLayout;

    function initialize(session as MatchSession) {
        View.initialize();
        _session = session;
        _layout = MatchLayout.load();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var state = _session.engine.currentState();
        dc.setColor(_layout.color("fg"), _layout.color("bg"));
        dc.clear();

        var result = ScoreFormatter.result(state);
        var title = WatchUi.loadResource(
            "WIN".equals(result) ? Rez.Strings.SummaryWon
                : ("LOSS".equals(result) ? Rez.Strings.SummaryLost : Rez.Strings.SummaryEnded)) as String;
        var score = ScoreFormatter.scoreLine(state);
        var duration = ClockFormatter.elapsed(_session.clock.elapsed(Time.now().value()));

        draw(dc, "summaryTitle", title, _layout.color("label"));
        draw(dc, "summaryScore", score.length() > 0 ? score : "0-0", _layout.color("sets"));
        draw(dc, "summaryDuration", duration, _layout.color("fg"));
        draw(dc, "summaryHintSave", WatchUi.loadResource(Rez.Strings.SummaryHintSave) as String, _layout.color("paused"));
        draw(dc, "summaryHintOther", WatchUi.loadResource(Rez.Strings.SummaryHintOther) as String, _layout.color("paused"));
    }

    private function draw(dc as Graphics.Dc, element as String, text as String, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, _layout.y(element) * dc.getHeight(), _layout.font(element), text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class SummaryDelegate extends WatchUi.InputDelegate {
    private var _session as MatchSession;
    private var _undoOnBack as Boolean;

    function initialize(session as MatchSession, undoOnBack as Boolean) {
        InputDelegate.initialize();
        _session = session;
        _undoOnBack = undoOnBack;
    }

    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        switch (keyEvent.getKey()) {
            case WatchUi.KEY_ENTER:
                WatchUi.pushView(new Rez.Menus.SummaryMenu(), new SummaryMenuDelegate(_session, _undoOnBack),
                    WatchUi.SLIDE_UP);
                return true;
            case WatchUi.KEY_ESC:
                Summary.backToMatch(_session, _undoOnBack);
                return true;
            default:
                return true; // swallow other keys so nothing scores behind this screen
        }
    }

    function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        return true; // ignore taps for the same reason
    }
}

//! Save / Back to match / Discard. BACK closes the menu and returns to the summary.
class SummaryMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _session as MatchSession;
    private var _undoOnBack as Boolean;

    function initialize(session as MatchSession, undoOnBack as Boolean) {
        Menu2InputDelegate.initialize();
        _session = session;
        _undoOnBack = undoOnBack;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :save) {
            _session.finish(true, Time.now().value());
            System.exit(); // does not return
        } else if (id == :backToMatch) {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE); // this menu
            Summary.backToMatch(_session, _undoOnBack); // the summary
        } else if (id == :discard) {
            Summary.confirmDiscard(_session);
        }
    }
}

class DiscardConfirmationDelegate extends WatchUi.ConfirmationDelegate {
    private var _session as MatchSession;

    function initialize(session as MatchSession) {
        ConfirmationDelegate.initialize();
        _session = session;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            _session.finish(false, Time.now().value());
            System.exit();
        }
        return true;
    }
}
