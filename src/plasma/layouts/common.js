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
