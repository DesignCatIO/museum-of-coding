import openfl.geom.Point;

// Opt-in observer of the actual display list in the packaged application.
@:access(Pocket)
class WindowChecks {
    static function check(ok:Bool, message:String) {
        if (!ok) {
            Sys.println("FAIL " + message);
            Sys.exit(1);
        }
    }

    public static function observe(p:Pocket, focus:Int, down:Int) {
        var w = p.stage.stageWidth;
        var h = p.stage.stageHeight;
        var screen = p.readout.getBounds(p);
        check(screen.x >= 48 && screen.right <= 432 && screen.y >= 98 && screen.bottom <= 175
            && screen.height * p.scaleY >= 21, 'readout bounds $screen');
        check(p.ring.visible == (focus >= 0), "focus visibility");
        check(p.legends.length == 35 && p.legends[6].text == "√x" && p.legends[34].text == "=", "legends");
        for (i in 0...35) {
            var cap = p.caps[i];
            var label = p.legends[i];
            var bounds = label.getBounds(cap);
            check(label.textWidth > 0 && bounds.left >= 0 && bounds.top >= 0 && bounds.right <= 72
                && bounds.bottom <= 56, 'legend ${label.text} bounds $bounds');
            var global = cap.localToGlobal(new Point(36, 26));
            check(p.hit(global.x, global.y) == i, 'hit test $i');
            var key = cap.getBounds(p.stage);
            check(key.left >= 0 && key.top >= 0 && key.right <= w && key.bottom <= h, 'key $i off stage');
            if (i == focus) check(cap.x == p.ring.x && cap.y == p.ring.y, 'focus $i');
        }
        var label = focus < 0 ? "_" : p.legends[focus].text;
        var line = ['$w/$h', p.mode.text, p.legends[1].text, p.readout.text, p.pending.text,
            p.notice.text, label, Std.string(down)].join("|");
        Sys.println(line);
        Sys.stdout().flush();
    }
}
