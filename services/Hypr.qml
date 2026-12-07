pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../config"

// Stand-in for the keyboard part of Caelestia's Hypr service (its C++ HyprDevices): caps lock,
// num lock and layout of the main keyboard, read from `hyprctl -j devices`. Caelestia
// refreshes on Hyprland events; caps lock has none, so the lock also asks after each key.
Singleton {
  id: root

  property var keyboard: null
  readonly property bool capsLock: keyboard?.capsLock ?? false
  readonly property bool numLock: keyboard?.numLock ?? false
  readonly property string defaultKbLayout: keyboard?.layout.split(",")[0] ?? "??"
  readonly property string kbLayoutFull: keyboard?.active_keymap ?? Tr.trCtx("Unknown", "keyboard layout")
  readonly property string kbLayout: kbMap.get(kbLayoutFull) ?? "??"
  readonly property var kbMap: new Map()

  // A key changes caps lock after the client sees it, so read a moment later.
  function refresh() { settle.restart() }

  Timer { id: settle; interval: 100; onTriggered: if (!devices.running) devices.running = true }

  Process {
    id: devices
    running: true
    command: ["hyprctl", "-j", "devices"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.keyboard = (JSON.parse(text).keyboards ?? []).find(kb => kb.main) ?? null
        } catch (e) {
          root.keyboard = null
        }
      }
    }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) { if (event.name === "activelayout") root.refresh() }
  }

  // Caelestia's own parse of the xkb rules: layout description -> short code.
  FileView {
    path: Quickshell.env("CAELESTIA_XKB_RULES_PATH") || "/usr/share/X11/xkb/rules/base.lst"
    onLoaded: {
      const layoutMatch = text().match(/! layout\n([\s\S]*?)\n\n/)
      if (layoutMatch) {
        for (const line of layoutMatch[1].split("\n")) {
          if (!line.trim() || line.trim().startsWith("!")) continue
          const match = line.match(/^\s*([a-z]{2,})\s+([a-zA-Z() ]+)$/)
          if (match) root.kbMap.set(match[2], match[1])
        }
      }
      const variantMatch = text().match(/! variant\n([\s\S]*?)\n\n/)
      if (variantMatch) {
        for (const line of variantMatch[1].split("\n")) {
          if (!line.trim() || line.trim().startsWith("!")) continue
          const match = line.match(/^\s*([a-zA-Z0-9_-]+)\s+([a-z]{2,}): (.+)$/)
          if (match) root.kbMap.set(match[3], match[2])
        }
      }
    }
  }
}
