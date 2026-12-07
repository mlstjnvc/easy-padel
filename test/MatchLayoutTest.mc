import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Test;

(:test)
module LayoutTestUtil {
    function layoutWith(orientation as String, left as String, right as String) as MatchLayout {
        return new MatchLayout({
            "split" => { "orientation" => orientation, "divider" => 0.5, "start" => 0.25, "end" => 0.75 },
            "sides" => { "left" => left, "right" => right }
        });
    }

    function letter(team as Padel.Team) as String {
        return team == Padel.TEAM_US ? "US" : "THEM";
    }
}

(:test)
function defaultLayoutResourceParses(logger as Test.Logger) as Boolean {
    var layout = MatchLayout.load();
    Test.assertEqual(layout.isVertical(), true);
    Test.assertEqual(LayoutTestUtil.letter(layout.teamOnSide(0)), "US");
    Test.assertEqual(LayoutTestUtil.letter(layout.teamOnSide(1)), "THEM");
    Test.assert(layout.y("clock") > 0.0 && layout.y("clock") < 1.0);
    Test.assert(layout.y("elapsed") > layout.y("clock"));
    Test.assertEqual(layout.font("points") != null, true);
    return true;
}

(:test)
function verticalSplitTouchesLeftAndRightHalves(logger as Test.Logger) as Boolean {
    var layout = LayoutTestUtil.layoutWith("vertical", "US", "THEM");
    Test.assertEqual(LayoutTestUtil.letter(layout.teamAt(40, 130, 260, 260)), "US");
    Test.assertEqual(LayoutTestUtil.letter(layout.teamAt(220, 130, 260, 260)), "THEM");
    Test.assertEqual(LayoutTestUtil.letter(layout.teamAt(220, 10, 260, 260)), "THEM"); // y ignored
    return true;
}

(:test)
function swappedSidesSwapTouchZones(logger as Test.Logger) as Boolean {
    var layout = LayoutTestUtil.layoutWith("vertical", "THEM", "US");
    Test.assertEqual(LayoutTestUtil.letter(layout.teamAt(40, 130, 260, 260)), "THEM");
    Test.assertEqual(LayoutTestUtil.letter(layout.teamAt(220, 130, 260, 260)), "US");
    Test.assertEqual(LayoutTestUtil.letter(layout.teamOnSide(0)), "THEM");
    return true;
}

(:test)
function horizontalSplitTouchesTopAndBottom(logger as Test.Logger) as Boolean {
    var layout = LayoutTestUtil.layoutWith("horizontal", "US", "THEM");
    Test.assertEqual(layout.isVertical(), false);
    Test.assertEqual(LayoutTestUtil.letter(layout.teamAt(40, 60, 260, 260)), "US");
    Test.assertEqual(LayoutTestUtil.letter(layout.teamAt(40, 200, 260, 260)), "THEM");
    return true;
}

(:test)
function missingKeysFallBackToDefaults(logger as Test.Logger) as Boolean {
    var layout = new MatchLayout({});
    Test.assertEqual(layout.isVertical(), true);
    Test.assertEqual(LayoutTestUtil.letter(layout.teamOnSide(0)), "US");
    Test.assertEqual(layout.color("bg"), Graphics.COLOR_BLACK);
    Test.assertEqual(layout.font("nope"), Graphics.FONT_SMALL);
    return true;
}

(:test)
function serveBallSitsOnInnerSideByDefault(logger as Test.Logger) as Boolean {
    var layout = new MatchLayout({});
    Test.assertEqual(layout.serveOnRightOfLabel(0), true);  // left column (US): right of label
    Test.assertEqual(layout.serveOnRightOfLabel(1), false); // right column (THEM): left of label
    var outer = new MatchLayout({ "serve" => { "placement" => "outer" } });
    Test.assertEqual(outer.serveOnRightOfLabel(0), false);
    Test.assertEqual(outer.serveOnRightOfLabel(1), true);
    return true;
}

(:test)
function pointsUseTextFontForLetters(logger as Test.Logger) as Boolean {
    var layout = new MatchLayout({ "points" => { "font" => "numberHot", "textFont" => "large" } });
    Test.assertEqual(layout.fontForText("points", "40"), Graphics.FONT_NUMBER_HOT);
    Test.assertEqual(layout.fontForText("points", "0"), Graphics.FONT_NUMBER_HOT);
    Test.assertEqual(layout.fontForText("points", "AD"), Graphics.FONT_LARGE);
    var noTextFont = new MatchLayout({ "games" => { "font" => "tiny" } });
    Test.assertEqual(noTextFont.fontForText("games", "AD"), Graphics.FONT_TINY);
    return true;
}

(:test)
function defaultColorsMatchDesign(logger as Test.Logger) as Boolean {
    var layout = new MatchLayout({});
    Test.assertEqual(layout.color("label"), 0xFF884D);     // orange, 30% lighter than 0xFF5500
    Test.assertEqual(layout.color("underline"), 0xFF884D); // same as the label
    Test.assertEqual(layout.color("sets"), 0xAAFFAA);      // light green
    return true;
}

(:test)
function defaultLayoutHasSetsSectionBelowVerticalDivider(logger as Test.Logger) as Boolean {
    var layout = MatchLayout.load();
    // SETS label sits exactly halfway between the vertical divider's end and the
    // horizontal line, so the blank space above and below it is equal.
    Test.assert(layout.splitEnd() < layout.setsLabelY());
    Test.assert(layout.setsLabelY() < layout.y("setsDivider"));
    var gapAbove = layout.setsLabelY() - layout.splitEnd();
    var gapBelow = layout.y("setsDivider") - layout.setsLabelY();
    Test.assert((gapAbove - gapBelow).abs() < 0.0001);
    // Set numbers below the horizontal line.
    Test.assert(layout.y("setsDivider") < layout.y("sets"));
    Test.assert(layout.value("setsDivider", "start") < layout.value("setsDivider", "end"));
    return true;
}

(:test)
function colorsAndFontsParseFromNames(logger as Test.Logger) as Boolean {
    var layout = new MatchLayout({
        "colors" => { "serve" => "FFFF00" },
        "points" => { "font" => "numberHot" }
    });
    Test.assertEqual(layout.color("serve"), 0xFFFF00);
    Test.assertEqual(layout.font("points"), Graphics.FONT_NUMBER_HOT);
    return true;
}
