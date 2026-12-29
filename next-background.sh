#!/bin/sh
# Switch ASCII Wall to its next background
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
for (const d of desktops()) {
    if (d.wallpaperPlugin !== "com.daniel.asciiwall") continue;
    d.currentConfigGroup = ["Wallpaper", "com.daniel.asciiwall", "General"];
    d.writeConfig("Background", Number(d.readConfig("Background", 0)) + 1);
    d.reloadConfig();
}'
