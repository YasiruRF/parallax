// Parallax top bar for Plasma 5.24, applied with:
//   qdbus org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat theme/layout/top-bar.js)"
// One slim panel along the top: logo launcher on the left, clock in the centre, desktops and system tray on the right.
// (The browser preview shows three floating pills; Plasma 5.24 cannot float panels, and my custom pill frame
// rendered with stair-step edges, so this is a single flat bar for now.)
var HEIGHT = 30;

var existing = panels();                       // remove existing panels so the script can be run again
for (var i = 0; i < existing.length; ++i) existing[i].remove();

var bar = new Panel();
bar.location = "top";
bar.height = HEIGHT;
bar.alignment = "center";
bar.floating = false;

var launcher = bar.addWidget("org.kde.plasma.kickoff");           // the logo opens the application launcher
launcher.currentConfigGroup = ["General"];
launcher.writeConfig("icon", "parallax");

bar.addWidget("org.kde.plasma.panelspacer");

var clock = bar.addWidget("org.kde.plasma.digitalclock");         // centre, with the calendar popup
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("showDate", true);
clock.writeConfig("dateFormat", "shortDate");
clock.writeConfig("use24hFormat", 2);

bar.addWidget("org.kde.plasma.panelspacer");

var pager = bar.addWidget("org.kde.plasma.pager");                // desktops
pager.currentConfigGroup = ["General"];
pager.writeConfig("displayedText", "None");
bar.addWidget("org.kde.plasma.systemtray");                       // Wi-Fi, Bluetooth, volume, battery
