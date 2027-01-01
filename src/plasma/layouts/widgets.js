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
