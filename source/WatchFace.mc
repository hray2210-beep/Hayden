using Toybox.WatchUi as WatchUi;
using Toybox.Graphics as Gfx;
using Toybox.System as Sys;
using Toybox.Lang as Lang;
using Toybox.Activity as Activity;
using Toybox.Sensor as Sensor;

class Tac165 extends WatchUi.WatchFace {

    var _hrSensor;
    var _lastHr = null;
    var _isAod = false;

    var _accent = { :r => 96, :g => 128, :b => 64 }; // OD Green default
    var _showLabels = true;

    function initialize() {
        WatchUi.WatchFace.initialize();

        try {
            _hrSensor = Sensor.getHeartRateSensor();
            if (_hrSensor != null) {
                _hrSensor.setEnabled(true);
            }
        } catch(e) { }
    }

    function onLayout(dc) {
        loadSettings();
    }

    function onSettingsChanged() {
        loadSettings();
        WatchUi.requestUpdate();
    }

    function loadSettings() {
        var sel = Sys.getProperty("accentColor");

        if (sel == "rescue_orange")      _accent = { :r => 230, :g => 110, :b =>  10 };
        else if (sel == "station_red")   _accent = { :r => 200, :g =>  30, :b =>  30 };
        else if (sel == "coyote")        _accent = { :r => 160, :g => 110, :b =>  70 };
        else if (sel == "stealth")       _accent = { :r => 110, :g => 110, :b => 110 };
        else                              _accent = { :r =>  96, :g => 128, :b =>  64 };

        var lbl = Sys.getProperty("showLabels");
        _showLabels = (lbl == null) ? true : (lbl == "true");
    }

    function onUpdate(dc) {
        _isAod = WatchUi.getDisplayState() == WatchUi.DISPLAY_STATE_LOW_POWER;

        var w = dc.getWidth();
        var h = dc.getHeight();

        var bg = Gfx.COLOR_BLACK;
        var dim = Gfx.createColor(40, 40, 40);
        var textMain = Gfx.COLOR_WHITE;
        var textDim = Gfx.createColor(160,160,160);
        var accentC = Gfx.createColor(_accent[:r], _accent[:g], _accent[:b]);

        dc.setColor(bg, bg);
        dc.clear();

        if (!_isAod) {
            dc.setColor(dim, bg);
            var step = 16;
            for (var x = 0; x < w; x += step) dc.drawLine(x, 0, x, h);
            for (var y = 0; y < h; y += step) dc.drawLine(0, y, w, y);
        }

        var now = Sys.getClockTime();
        var hour = now.hour;
        var is24 = Sys.getDeviceSettings().is24Hour;
        if (!is24) {
            hour = hour % 12;
            if (hour == 0) hour = 12;
        }
        var minute = now.min;

        var timeStr = Lang.format("$1$:$2$", [pad2(hour), pad2(minute)]);

        dc.setColor(textMain, bg);
        var font = Gfx.FONT_XLARGE;
        var timeW = dc.getTextWidth(timeStr, font);
        dc.drawText((w - timeW)/2, h*0.28, font, timeStr);

        dc.setColor(accentC, bg);
        dc.drawLine(w*0.2, h*0.43, w*0.8, h*0.43);

        var act = null;
        try { act = Activity.getInfo(); } catch(e) {}
        var steps = (act != null && act.steps != null) ? act.steps : 0;

        var hr = _lastHr;
        try {
            if (_hrSensor != null) {
                var info = _hrSensor.getInfo();
                if (info != null && info.heartRate != null && info.heartRate > 0) {
                    hr = info.heartRate;
                    _lastHr = hr;
                }
            }
        } catch(e) {}

        var dev = Sys.getDeviceSettings();
        var batPct = (dev != null && dev.batteryInPercent != null) ? dev.batteryInPercent : 0;

        var railY = h*0.70;
        var railH = h*0.22;
        dc.setColor(Gfx.createColor(20,20,20), bg);
        dc.fillRectangle(0, railY, w, railH);

        dc.setColor(Gfx.createColor(60,60,60), bg);
        dc.drawLine(w/3, railY+8, w/3, h-8);
        dc.drawLine(2*w/3, railY+8, 2*w/3, h-8);

        var labelFont = Gfx.FONT_TINY;
        var valueFont = Gfx.FONT_MEDIUM;

        drawMetric(dc, 0, railY, w/3, "STEPS", steps == null ? "--" : steps.format(), _showLabels, textDim, textMain, labelFont, valueFont);
        drawMetric(dc, w/3, railY, w/3, "HR", hr == null ? "--" : (hr + " bpm"), _showLabels, textDim, accentC, labelFont, valueFont);
        drawMetric(dc, 2*w/3, railY, w/3, "BAT", batPct + "%", _showLabels, textDim, textMain, labelFont, valueFont);

        if (_isAod) {
            dc.setColor(Gfx.createColor(0,0,0, 180), Gfx.createColor(0,0,0, 180));
            dc.fillRectangle(0, 0, w, h);
        }
    }

    function drawMetric(dc, x, y, w, label, value, showLabel, labelColor, valueColor, labelFont, valueFont) {
        var cx = x + w/2;
        if (showLabel) {
            dc.setColor(labelColor, Gfx.COLOR_BLACK);
            var lw = dc.getTextWidth(label, labelFont);
            dc.drawText(cx - lw/2, y + 8, labelFont, label);
        }
        dc.setColor(valueColor, Gfx.COLOR_BLACK);
        var vw = dc.getTextWidth(value, valueFont);
        var vY = y + (showLabel ? 30 : 16);
        dc.drawText(cx - vw/2, vY, valueFont, value);
    }

    function pad2(n as Number) as String {
        return (n < 10) ? ("0" + n) : n.toString();
    }

    function onPartialUpdate(dc) { onUpdate(dc); }

    function onHide() {
        try { if (_hrSensor != null) _hrSensor.setEnabled(false); } catch(e) {}
    }

    function onShow() {
        try { if (_hrSensor != null) _hrSensor.setEnabled(true); } catch(e) {}
    }
}
