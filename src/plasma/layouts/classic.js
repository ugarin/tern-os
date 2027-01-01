// One bar at the bottom: Start, open windows with their names, clock on the right
var b = new Panel();
b.location = "bottom";
b.height = BIG ? 46 : 38;
view(b, false);
var go = start(b, "tern-start");
go.writeConfig("label", "Start");
var quick = tasks(b);
quick.writeConfig("onlyGroupWhenFull", true);
var win = b.addWidget("org.kde.plasma.taskmanager");
win.currentConfigGroup = ["General"];
win.writeConfig("launchers", []);
win.writeConfig("groupingStrategy", 0);
win.writeConfig("maxStripes", 1);
extras(b);
clock(b, false);
b.addWidget("org.kde.plasma.showdesktop");
