// Menu bar on top + floating dock (Mac-style)
var top_ = new Panel; top_.location = "top"; top_.height = BIG ? 42 : 38; view(top_, true);
start(top_, "tern-logo");
var am = top_.addWidget("org.kde.plasma.appmenu");
spacer(top_); extras(top_); clock(top_, false);
var dock = new Panel; dock.location = "bottom"; dock.height = BIG ? 80 : 62; dock.alignment = "center"; view(dock, true); dock.minimumLength = 120; dock.maximumLength = Math.round(screenGeometry(dock.screen).width * .94);
start(dock, "tern-apps"); tasks(dock); dock.addWidget("org.kde.plasma.trash");
