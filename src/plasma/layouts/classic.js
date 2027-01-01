// One bar at the bottom, apps on the left (classic)
var b = new Panel();
b.location = "bottom";
b.height = BIG ? 54 : 46;
view(b, false);
start(b, "tern-logo");
tasks(b);
spacer(b);
extras(b);
clock(b, true);
b.addWidget("org.kde.plasma.showdesktop");
