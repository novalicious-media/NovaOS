// NovaOS-indeling: bovenbalk met menu, standen en systeemvak; zwevend dock onderin.
// alleen programma's tonen die er zijn (op de live-stick ontbreekt Steam bijvoorbeeld)
function present(list) {
    return list.filter(function (x) {
        return x.indexOf("preferred://") === 0 || applicationExists(x.replace("applications:", "").replace(/\.desktop$/, ""));
    });
}
var top_ = new Panel;
top_.location = "top";
top_.height = 2 * Math.round(gridUnit * 1.7 / 2);
top_.floating = true;
top_.opacity = "translucent";

var menu = top_.addWidget("org.kde.plasma.kickoff");
menu.currentConfigGroup = ["General"];
menu.writeConfig("icon", "/usr/share/icons/hicolor/scalable/apps/novaos.svg");
menu.writeConfig("favoritesPortedToKAstats", false);
menu.writeConfig("favorites", present(["preferred://browser", "org.kde.dolphin.desktop", "steam.desktop", "systemsettings.desktop", "org.kde.konsole.desktop"]));

top_.addWidget("org.kde.plasma.appmenu");
top_.addWidget("org.kde.plasma.panelspacer");
var clock = top_.addWidget("org.kde.plasma.digitalclock");
clock.currentConfigGroup = ["Appearance"];
clock.writeConfig("dateDisplayFormat", 1);
clock.writeConfig("showDate", true);
top_.addWidget("org.kde.plasma.panelspacer");
top_.addWidget("org.novaos.modes");
top_.addWidget("org.kde.plasma.systemtray");

var dock = new Panel;
dock.location = "bottom";
dock.height = 2 * Math.round(gridUnit * 3 / 2);
dock.alignment = "center";
dock.lengthMode = "fit";
dock.floating = true;
dock.opacity = "translucent";
dock.hiding = "dodgewindows";

if (knownWidgetTypes.indexOf("org.kde.plasma.kickerdash") >= 0) {   // zit in kdeplasma-addons
    var pad = dock.addWidget("org.kde.plasma.kickerdash");
    pad.currentConfigGroup = ["General"];
    pad.writeConfig("icon", "/usr/share/icons/hicolor/scalable/apps/novaos-apps.svg");
}

var tasks = dock.addWidget("org.kde.plasma.icontasks");
tasks.currentConfigGroup = ["General"];
tasks.writeConfig("launchers", present([
    "preferred://filemanager",
    "preferred://browser",
    "applications:steam.desktop",
    "applications:org.kde.konsole.desktop",
    "applications:systemsettings.desktop"
]));
dock.addWidget("org.kde.plasma.trash");

var all = desktopsForActivity(currentActivity());
for (var i = 0; i < all.length; i++) {
    all[i].wallpaperPlugin = "org.kde.image";
    all[i].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    all[i].writeConfig("Image", "file:///usr/share/wallpapers/NovaOS/");
}
