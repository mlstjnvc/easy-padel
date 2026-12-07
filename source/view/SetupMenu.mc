import Toybox.Lang;
import Toybox.Time;
import Toybox.WatchUi;

//! Pre-match setup: Start ▶ / Deuce: … / 3rd set: …  →  "Who serves first?"
//! Rule choices toggle in place and are remembered (ConfigStore). The first
//! server is never remembered and is always the last step before the match.
module SetupMenu {

    function build(config as MatchConfig) as [WatchUi.Views, WatchUi.InputDelegates] {
        var menu = new WatchUi.Menu2({ :title => WatchUi.loadResource(Rez.Strings.AppName) as String });
        menu.addItem(new WatchUi.MenuItem(text(Rez.Strings.SetupStart), null, :start, null));
        menu.addItem(new WatchUi.MenuItem(text(Rez.Strings.SetupDeuce), deuceLabel(config), :deuce, null));
        menu.addItem(new WatchUi.MenuItem(text(Rez.Strings.SetupThirdSet), thirdSetLabel(config), :thirdSet, null));
        return [menu, new SetupMenuDelegate(config)];
    }

    function deuceLabel(config as MatchConfig) as String {
        return text(config.deuceMode == Padel.DEUCE_ADVANTAGE ? Rez.Strings.DeuceAdvantage : Rez.Strings.DeuceGolden);
    }

    function thirdSetLabel(config as MatchConfig) as String {
        return text(config.decidingSet == Padel.DECIDING_FULL_SET ? Rez.Strings.ThirdSetFull : Rez.Strings.ThirdSetSuper);
    }

    function text(id as ResourceId) as String {
        return WatchUi.loadResource(id) as String;
    }

    //! Starts the match: clock and Padel activity recording start now, and the
    //! scoreboard replaces the menus.
    function startMatch(config as MatchConfig) as Void {
        var session = MatchSession.create(config, new SessionRecorder());
        session.makePersistent();
        session.start(Time.now().value());
        showMatch(session);
    }

    //! Replaces the current screen with the scoreboard for this match.
    function showMatch(session as MatchSession) as Void {
        var layout = MatchLayout.load();
        WatchUi.switchToView(new MatchView(session.engine, session.clock, layout),
            new MatchDelegate(session, layout), WatchUi.SLIDE_LEFT);
    }
}

class SetupMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _config as MatchConfig;

    function initialize(config as MatchConfig) {
        Menu2InputDelegate.initialize();
        _config = config;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :start) {
            var menu = new WatchUi.Menu2({ :title => SetupMenu.text(Rez.Strings.ServerTitle) });
            menu.addItem(new WatchUi.MenuItem(SetupMenu.text(Rez.Strings.TeamUs), null, :us, null));
            menu.addItem(new WatchUi.MenuItem(SetupMenu.text(Rez.Strings.TeamThem), null, :them, null));
            WatchUi.pushView(menu, new ServerMenuDelegate(_config), WatchUi.SLIDE_LEFT);
            return;
        }
        if (id == :deuce) {
            _config.toggleDeuceMode();
            item.setSubLabel(SetupMenu.deuceLabel(_config));
        } else if (id == :thirdSet) {
            _config.toggleDecidingSet();
            item.setSubLabel(SetupMenu.thirdSetLabel(_config));
        }
        ConfigStore.save(_config);
        WatchUi.requestUpdate();
    }
}

//! "Who serves first?" — choosing a team starts the match.
class ServerMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _config as MatchConfig;

    function initialize(config as MatchConfig) {
        Menu2InputDelegate.initialize();
        _config = config;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        _config.firstServer = item.getId() == :them ? Padel.TEAM_THEM : Padel.TEAM_US;
        SetupMenu.startMatch(_config);
    }
}
