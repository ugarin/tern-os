// One bar at the bottom with centred apps (Windows-style)
var b = new Panel();
b.location = "bottom";
b.height = BIG ? 58 : 50;
view(b, false);
spacer(b);
start(b, "tern-start");
tasks(b);
spacer(b);
extras(b);
clock(b, true);
b.addWidget("org.kde.plasma.showdesktop");
