// shared helpers for Tern layouts
var OPT = { music: true, weather: true, control: true, tray: true, date: true };
if (typeof BAR !== "undefined") for (var ok in BAR) OPT[ok] = BAR[ok];
var BIG = screenGeometry(0).height >= 1300; // 27-inch class screens get roomier bars and widgets
function extras(p) {
  if (OPT.music) p.addWidget("org.tern.music");
  if (OPT.weather) p.addWidget("org.tern.weather");
  if (OPT.tray) p.addWidget("org.kde.plasma.systemtray");
  if (OPT.control) p.addWidget("org.tern.control");
}
function gone() {
  var p = panels();
  for (var i = 0; i < p.length; i++) p[i].remove();
}
var PINS = [
  "applications:org.kde.dolphin.desktop",
  "applications:firefox.desktop",
  "applications:thunderbird.desktop",
  "applications:tern-calendar.desktop",
  "applications:tern-maps.desktop",
  "applications:org.kde.gwenview.desktop",
  "applications:tern-camera.desktop",
  "applications:org.kde.elisa.desktop",
  "applications:tern-tv.desktop",
  "applications:tern-notes.desktop",
  "applications:org.kde.discover.desktop",
  "applications:tern-get.desktop",
  "applications:org.kde.konsole.desktop",
  "applications:tern-settings.desktop",
];
function start(p, icon) {
  var w = p.addWidget("org.tern.launcher");
  w.currentConfigGroup = ["General"];
  if (icon) w.writeConfig("icon", icon);
  return w;
}
function tasks(p) {
  var t = p.addWidget("org.kde.plasma.icontasks");
  t.currentConfigGroup = ["General"];
  t.writeConfig("launchers", typeof KEEP !== "undefined" && KEEP.length ? KEEP : PINS);
  t.writeConfig("iconSpacing", 1);
  t.writeConfig("maxStripes", 1);
  t.writeConfig("indicateAudioStreams", true);
  return t;
}
function clock(p, two) {
  var c = p.addWidget("org.kde.plasma.digitalclock");
  c.currentConfigGroup = ["Appearance"];
  c.writeConfig("showDate", OPT.date);
  c.writeConfig("dateFormat", "custom");
  c.writeConfig("customDateFormat", two ? "dd MMM yyyy" : "ddd d MMM");
  c.writeConfig("dateDisplayFormat", two ? 2 : 1);
  c.writeConfig("autoFontAndSize", false);
  {
    c.writeConfig("fontSize", 9);
    c.writeConfig("fontWeight", 75);
    c.writeConfig("fontFamily", "DejaVu Sans Condensed");
  }
  return c;
}
function spacer(p) {
  return p.addWidget("org.kde.plasma.panelspacer");
}
function view(p, floating) {
  var c = ConfigFile("plasmashellrc");
  c.group = "PlasmaViews";
  var g = ConfigFile(c, "Panel " + p.id);
  g.writeEntry("floating", floating ? 1 : 0);
  g.writeEntry("panelOpacity", 2);
}
// Menu bar on top + floating dock (Mac-style)
var top_ = new Panel();
top_.location = "top";
top_.height = BIG ? 42 : 38;
view(top_, true);
start(top_, "tern-logo");
var am = top_.addWidget("org.kde.plasma.appmenu");
spacer(top_);
extras(top_);
clock(top_, false);
var dock = new Panel();
dock.location = "bottom";
dock.height = BIG ? 80 : 62;
dock.alignment = "center";
view(dock, true);
dock.minimumLength = 120;
dock.maximumLength = Math.round(screenGeometry(dock.screen).width * 0.94);
start(dock, "tern-start");
tasks(dock);
dock.addWidget("org.kde.plasma.trash");
// default desktop widgets, right-hand column; sizes follow the screen
var ds = desktops();
for (var i = 0; i < ds.length; i++) {
  var d = ds[i];
  d.wallpaperPlugin = "org.kde.image";
  d.currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
  d.writeConfig("Image", "file:///usr/share/wallpapers/TernFlow");
  d.writeConfig("FillMode", 2);
  d.currentConfigGroup = ["General"];
  d.writeConfig("iconSize", BIG ? 4 : 3);
  d.writeConfig("sortMode", -1);
  d.writeConfig("textLines", 2);
  d.writeConfig("arrangement", 1);
  d.writeConfig("toolTips", false);
  d.writeConfig("previews", true);
  if (i === 0) {
    var g = screenGeometry(d.screen),
      U = BIG ? 208 : 176,
      P = 16,
      x = g.width - 2 * U - 2 * P,
      y = BIG ? 56 : 48;
    d.addWidget("org.tern.weather", x, y, U, U);
    d.addWidget("org.tern.calendar", x + U + P, y, U, U);
    if (g.height > 700) d.addWidget("org.tern.music", x, y + U + P, 2 * U + P, U - 8);
    if (g.height > 860) {
      d.addWidget("org.tern.sliders", x, y + 2 * (U + P) - 8, U, U);
      d.addWidget("org.tern.clock", x + U + P, y + 2 * (U + P) - 8, U, U);
    }
    if (BIG) {
      d.addWidget("org.tern.system", x, y + 3 * (U + P) - 8, U, U);
      d.addWidget("org.tern.photos", x + U + P, y + 3 * (U + P) - 8, U, U);
    }
  }
}
