import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Typed access to the match-screen layout JSON (resources/layouts/match_layout.json).
//! All positions are fractions of the screen (0.0–1.0). Every lookup has a
//! fallback so a partial override file can never crash the app.
//! See docs/LAYOUT.md for the key reference.
class MatchLayout {
    private static const FONTS = {
        "xtiny" => Graphics.FONT_XTINY,
        "tiny" => Graphics.FONT_TINY,
        "small" => Graphics.FONT_SMALL,
        "medium" => Graphics.FONT_MEDIUM,
        "large" => Graphics.FONT_LARGE,
        "numberMild" => Graphics.FONT_NUMBER_MILD,
        "numberMedium" => Graphics.FONT_NUMBER_MEDIUM,
        "numberHot" => Graphics.FONT_NUMBER_HOT,
        "numberThaiHot" => Graphics.FONT_NUMBER_THAI_HOT
    } as Dictionary<String, Graphics.FontType>;

    private static const DEFAULT_COLORS = {
        "bg" => Graphics.COLOR_BLACK,
        "fg" => Graphics.COLOR_WHITE,
        "divider" => Graphics.COLOR_DK_GRAY,
        "serve" => Graphics.COLOR_YELLOW,
        "paused" => Graphics.COLOR_LT_GRAY,
        "rec" => Graphics.COLOR_RED,
        "label" => 0xFF884D,
        "underline" => 0xFF884D,
        "sets" => 0xAAFFAA,
        "setsLabel" => Graphics.COLOR_WHITE,
        "splashBg" => 0x005500,
        "splashText" => Graphics.COLOR_WHITE
    } as Dictionary<String, Number>;

    //! Fallbacks for numeric keys missing from the JSON ("element.field" => value).
    private static const DEFAULT_VALUES = {
        "split.divider" => 0.5,
        "split.start" => 0.23,
        "split.end" => 0.75,
        "sets.spacing" => 0.075,
        "serve.gap" => 0.035,
        "serve.radius" => 0.022,
        "status.dotGap" => 0.03,
        "status.dotRadius" => 0.014,
        "label.underlineGap" => 0.004,
        "label.underlineThickness" => 0.008,
        "setsDivider.start" => 0.25,
        "setsDivider.end" => 0.75
    } as Dictionary<String, Float>;

    private static const DEFAULT_POSITION = 0.5;

    private var _data as Dictionary;

    function initialize(data as Dictionary) {
        _data = data;
    }

    //! Loads the layout for the current device (per-resolution overrides are
    //! picked automatically by the resource system).
    static function load() as MatchLayout {
        return new MatchLayout(WatchUi.loadResource(Rez.JsonData.MatchLayout) as Dictionary);
    }

    // --- Split & sides ----------------------------------------------------

    function isVertical() as Boolean {
        return !"horizontal".equals(text("split", "orientation", "vertical"));
    }

    //! Split position: an x fraction (vertical) or a y fraction (horizontal).
    function divider() as Float {
        return value("split", "divider");
    }

    //! Where the divider line and the team area begin/end along the other axis.
    function splitStart() as Float {
        return value("split", "start");
    }

    function splitEnd() as Float {
        return value("split", "end");
    }

    //! The SETS label is centred halfway between the end of the team divider
    //! and the horizontal sets line, so the space above and below it is equal.
    function setsLabelY() as Float {
        return (splitEnd() + y("setsDivider")) / 2;
    }

    //! Team shown on side 0 (left / top) or side 1 (right / bottom).
    function teamOnSide(side as Number) as Padel.Team {
        var name = text("sides", side == 0 ? "left" : "right", side == 0 ? "US" : "THEM");
        return "THEM".equals(name) ? Padel.TEAM_THEM : Padel.TEAM_US;
    }

    //! Side (0 or 1) on which the team is drawn.
    function sideOf(team as Padel.Team) as Number {
        return teamOnSide(0) == team ? 0 : 1;
    }

    //! Team whose half of the screen contains the touch point.
    function teamAt(x as Number, y as Number, width as Number, height as Number) as Padel.Team {
        var firstHalf = isVertical()
            ? x < divider() * width
            : y < divider() * height;
        return teamOnSide(firstHalf ? 0 : 1);
    }

    // --- Elements ---------------------------------------------------------

    function y(element as String) as Float {
        return value(element, "y");
    }

    function x(element as String) as Float {
        return value(element, "x");
    }

    function font(element as String) as Graphics.FontType {
        var font = FONTS.get(text(element, "font", "small"));
        return font != null ? font : Graphics.FONT_SMALL;
    }

    //! Font for a specific string. Number fonts only contain digits, so text
    //! with letters (e.g. "AD") uses the element's "textFont" when one is set.
    function fontForText(element as String, content as String) as Graphics.FontType {
        if (isDigits(content)) {
            return font(element);
        }
        var textFont = FONTS.get(text(element, "textFont", ""));
        return textFont != null ? textFont : font(element);
    }

    //! Whether the serve ball goes right of the team label on this side.
    //! "inner" (default) puts it towards the divider: right of the left team,
    //! left of the right team. "outer" does the opposite.
    function serveOnRightOfLabel(side as Number) as Boolean {
        var inner = !"outer".equals(text("serve", "placement", "inner"));
        return (side == 0) == inner;
    }

    private function isDigits(content as String) as Boolean {
        var chars = content.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            if (chars[i] < '0' || chars[i] > '9') {
                return false;
            }
        }
        return chars.size() > 0;
    }

    function color(name as String) as Number {
        var fallback = DEFAULT_COLORS.get(name);
        var fallbackColor = fallback != null ? fallback : Graphics.COLOR_WHITE;
        var colors = _data.get("colors");
        if (colors instanceof Dictionary) {
            var hex = colors.get(name);
            if (hex instanceof String) {
                var parsed = hex.toNumberWithBase(16);
                if (parsed != null) {
                    return parsed;
                }
            }
        }
        return fallbackColor;
    }

    //! Numeric field of an element, e.g. value("sets", "spacing"). Falls back to
    //! DEFAULT_VALUES, then to the screen centre.
    function value(element as String, field as String) as Float {
        var raw = field(element, field);
        if (raw instanceof Number || raw instanceof Float) {
            return raw.toFloat();
        }
        var fallback = DEFAULT_VALUES.get(element + "." + field);
        return fallback != null ? fallback : DEFAULT_POSITION;
    }

    private function text(element as String, field as String, fallback as String) as String {
        var raw = field(element, field);
        return raw instanceof String ? raw : fallback;
    }

    private function field(element as String, field as String) as Object? {
        var section = _data.get(element);
        return section instanceof Dictionary ? section.get(field) as Object? : null;
    }
}
