import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

//! Shown at launch when an unfinished match was stored (app closed mid-match):
//!   Resume    → same score, server and elapsed time; a new activity recording starts
//!   New match → the stored match is forgotten and setup opens
module ResumeMenu {

    function build(restored as RestoredMatch) as [WatchUi.Views, WatchUi.InputDelegates] {
        var menu = new WatchUi.Menu2({ :title => SetupMenu.text(Rez.Strings.ResumeTitle) });
        var score = ScoreFormatter.scoreLine(restored.engine.currentState());
        menu.addItem(new WatchUi.MenuItem(SetupMenu.text(Rez.Strings.ResumeContinue),
            score.length() > 0 ? score : null, :resume, null));
        menu.addItem(new WatchUi.MenuItem(SetupMenu.text(Rez.Strings.ResumeNewMatch), null, :newMatch, null));
        return [menu, new ResumeMenuDelegate(restored)];
    }
}

class ResumeMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _restored as RestoredMatch;

    function initialize(restored as RestoredMatch) {
        Menu2InputDelegate.initialize();
        _restored = restored;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        if (item.getId() == :resume) {
            var session = new MatchSession(_restored.engine, _restored.clock, new SessionRecorder());
            session.makePersistent();
            session.continueRestored(Time.now().value());
            SetupMenu.showMatch(session);
            if (session.engine.currentState().isFinished()) {
                // Closed on the end-of-match screen: go straight back to it
                // (BACK there still undoes the winning point).
                Summary.open(session, true);
            }
        } else {
            MatchStore.clear();
            var setup = SetupMenu.build(ConfigStore.load());
            WatchUi.switchToView(setup[0], setup[1], WatchUi.SLIDE_LEFT);
        }
    }
}
