import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Sensor;
import Toybox.System;
import Toybox.Time;
import Toybox.Timer;
import Toybox.WatchUi;

//! Match scoreboard: screen split into two team areas (vertical by default:
//! US left, THEM right), time of day on top, elapsed time and status below.
//! Contains no coordinates — all geometry and colors come from MatchLayout.
class MatchView extends WatchUi.View {
    private const REFRESH_MS = 1000;

    private var _engine as ScoreEngine;
    private var _clock as MatchClock;
    private var _layout as MatchLayout;
    private var _refreshTimer as Timer.Timer?;
    private var _teamLabels as Array<String>;
    private var _labelRec as String;
    private var _labelPaused as String;
    private var _labelHeartRate as String;
    private var _labelSets as String;

    function initialize(engine as ScoreEngine, clock as MatchClock, layout as MatchLayout) {
        View.initialize();
        _engine = engine;
        _clock = clock;
        _layout = layout;
        _teamLabels = [
            WatchUi.loadResource(Rez.Strings.TeamUs) as String,
            WatchUi.loadResource(Rez.Strings.TeamThem) as String
        ];
        _labelRec = WatchUi.loadResource(Rez.Strings.StatusRec) as String;
        _labelPaused = WatchUi.loadResource(Rez.Strings.StatusPaused) as String;
        _labelHeartRate = WatchUi.loadResource(Rez.Strings.StatusHeartRate) as String;
        _labelSets = WatchUi.loadResource(Rez.Strings.SetsLabel) as String;
    }

    //! One 1 Hz timer drives clock, elapsed and HR redraws (plan A8).
    function onShow() as Void {
        var timer = new Timer.Timer();
        timer.start(method(:onTick), REFRESH_MS, true);
        _refreshTimer = timer;
    }

    function onHide() as Void {
        var timer = _refreshTimer;
        if (timer != null) {
            timer.stop();
            _refreshTimer = null;
        }
    }

    function onTick() as Void {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var state = _engine.currentState();
        dc.setColor(_layout.color("fg"), _layout.color("bg"));
        dc.clear();

        drawTimeOfDay(dc);
        drawCentered(dc, "marker", ScoreFormatter.phaseMarker(state), _layout.color("fg"));
        drawDivider(dc);
        drawSetsHeader(dc);
        drawTeam(dc, state, Padel.TEAM_US);
        drawTeam(dc, state, Padel.TEAM_THEM);
        drawElapsed(dc);
        drawStatus(dc);
    }

    // --- Sections ---------------------------------------------------------

    private function drawTimeOfDay(dc as Graphics.Dc) as Void {
        var now = System.getClockTime();
        var text = ClockFormatter.timeOfDay(now.hour, now.min, System.getDeviceSettings().is24Hour);
        drawCentered(dc, "clock", text, _layout.color("fg"));
    }

    private function drawDivider(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(_layout.color("divider"), Graphics.COLOR_TRANSPARENT);
        if (_layout.isVertical()) {
            var x = _layout.divider() * w;
            dc.drawLine(x, _layout.splitStart() * h, x, _layout.splitEnd() * h);
        } else {
            var y = _layout.divider() * h;
            dc.drawLine(_layout.splitStart() * w, y, _layout.splitEnd() * w, y);
        }
    }

    //! Centred "SETS" label with a thin horizontal line under it (same colour as
    //! the team divider). Completed set scores are drawn below the line.
    private function drawSetsHeader(dc as Graphics.Dc) as Void {
        drawAt(dc, [dc.getWidth() / 2.0, _layout.setsLabelY() * dc.getHeight()], "setsLabel",
            _labelSets, _layout.color("setsLabel"));
        var w = dc.getWidth();
        var y = _layout.y("setsDivider") * dc.getHeight();
        dc.setColor(_layout.color("divider"), Graphics.COLOR_TRANSPARENT);
        dc.drawLine(_layout.value("setsDivider", "start") * w, y, _layout.value("setsDivider", "end") * w, y);
    }

    private function drawTeam(dc as Graphics.Dc, state as MatchState, team as Padel.Team) as Void {
        var side = _layout.sideOf(team);
        var fg = _layout.color("fg");
        var label = _teamLabels[team as Number];

        var labelPos = position(dc, "label", side);
        drawAt(dc, labelPos, "label", label, _layout.color("label"));
        drawUnderline(dc, labelPos, label);
        if (state.server() == team && !state.isFinished()) {
            drawServeDot(dc, labelPos, label, side);
        }
        var points = ScoreFormatter.pointLabel(state, team);
        var pointsPos = position(dc, "points", side);
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(pointsPos[0], pointsPos[1], _layout.fontForText("points", points), points,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        drawSets(dc, state, team, side);
    }

    //! Games per set for one team (finished sets, then the current set), below
    //! the horizontal sets line, laid out side by side.
    private function drawSets(dc as Graphics.Dc, state as MatchState, team as Padel.Team, side as Number) as Void {
        var sets = ScoreFormatter.setGames(state, team);
        if (sets.size() == 0) {
            return;
        }
        var spacing = _layout.value("sets", "spacing") * dc.getWidth();
        var pos = position(dc, "sets", side);
        // Vertical: centre the row in the column. Horizontal: start at the element's x.
        var firstX = _layout.isVertical() ? pos[0] - spacing * (sets.size() - 1) / 2 : pos[0];
        for (var i = 0; i < sets.size(); i++) {
            drawAt(dc, [firstX + spacing * i, pos[1]], "sets",
                sets[i].toString(), _layout.color("sets"));
        }
    }

    //! Underline as wide as the label text, just below it.
    private function drawUnderline(dc as Graphics.Dc, labelPos as Array<Float>, label as String) as Void {
        var font = _layout.font("label");
        var width = dc.getTextWidthInPixels(label, font);
        var h = dc.getHeight();
        var thickness = _layout.value("label", "underlineThickness") * h;
        var y = labelPos[1] + dc.getFontHeight(font) / 2 + _layout.value("label", "underlineGap") * h;
        dc.setColor(_layout.color("underline"), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(labelPos[0] - width / 2, y, width, thickness < 1 ? 1 : thickness);
    }

    //! Serve ball beside the label: towards the divider by default (layout "serve.placement").
    private function drawServeDot(dc as Graphics.Dc, labelPos as Array<Float>, label as String,
            side as Number) as Void {
        var w = dc.getWidth();
        var radius = _layout.value("serve", "radius") * w;
        var halfLabel = dc.getTextWidthInPixels(label, _layout.font("label")) / 2;
        var offset = halfLabel + _layout.value("serve", "gap") * w + radius;
        var x = _layout.serveOnRightOfLabel(side) ? labelPos[0] + offset : labelPos[0] - offset;
        dc.setColor(_layout.color("serve"), Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, labelPos[1], radius);
    }

    private function drawElapsed(dc as Graphics.Dc) as Void {
        var color = _clock.isPaused() ? _layout.color("paused") : _layout.color("fg");
        drawCentered(dc, "elapsed", ClockFormatter.elapsed(_clock.elapsed(Time.now().value())), color);
    }

    //! "REC  HR 142" (with a red dot) or "PAUSED  HR 142".
    private function drawStatus(dc as Graphics.Dc) as Void {
        var paused = _clock.isPaused();
        var text = (paused ? _labelPaused : _labelRec) + "  "
            + _labelHeartRate + " " + ClockFormatter.heartRate(Sensor.getInfo().heartRate);
        drawCentered(dc, "status", text, paused ? _layout.color("paused") : _layout.color("fg"));
        if (!paused) {
            var w = dc.getWidth();
            var radius = _layout.value("status", "dotRadius") * w;
            var textLeft = w / 2 - dc.getTextWidthInPixels(text, _layout.font("status")) / 2;
            dc.setColor(_layout.color("rec"), Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(textLeft - _layout.value("status", "dotGap") * w - radius,
                _layout.y("status") * dc.getHeight(), radius);
        }
    }

    // --- Geometry helpers -------------------------------------------------

    //! Pixel position of a team element on the given side.
    //! Vertical split: x = centre of the team's column, y from the element.
    //! Horizontal split: y = centre of the team's band, x from the element.
    private function position(dc as Graphics.Dc, element as String, side as Number) as Array<Float> {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var divider = _layout.divider();
        if (_layout.isVertical()) {
            var centre = side == 0 ? divider / 2 : divider + (1 - divider) / 2;
            return [centre * w, _layout.y(element) * h];
        }
        var bandCentre = side == 0
            ? (_layout.splitStart() + divider) / 2
            : (divider + _layout.splitEnd()) / 2;
        return [_layout.x(element) * w, bandCentre * h];
    }

    private function drawAt(dc as Graphics.Dc, pos as Array<Float>, element as String, text as String,
            color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(pos[0], pos[1], _layout.font(element), text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    private function drawCentered(dc as Graphics.Dc, element as String, text as String, color as Number) as Void {
        drawAt(dc, [dc.getWidth() / 2.0, _layout.y(element) * dc.getHeight()], element, text, color);
    }
}
