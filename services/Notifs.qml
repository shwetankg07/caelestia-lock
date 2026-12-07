pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Stand-in for Caelestia's Notifs on the lock screen: Omarchy's notification daemon owns the
// notifications, and keeps the ones still showing in live.json. Read-only.
Singleton {
  id: root

  readonly property string path: Quickshell.env("DASH_NOTIF_FILE")
    || Quickshell.env("HOME") + "/.local/state/omarchy/notifications/live.json"
  property list<NotifData> list: []
  readonly property list<NotifData> notClosed: list.filter(n => !n.closed)

  function parse(text) {
    let entries = []
    try { entries = JSON.parse(text) } catch (e) { entries = [] }
    if (!Array.isArray(entries)) entries = []
    for (const old of list) old.destroy()
    list = entries.filter(e => e && typeof e === "object").map(e => data.createObject(root, {
      appName: String(e.app ?? ""),
      appIcon: String(e.appIcon ?? ""),
      summary: String(e.summary ?? ""),
      body: String(e.body ?? ""),
      time: new Date(Number(e.ts) || 0),
      urgency: Number(e.urgency) || 0
    }))
  }

  Component { id: data; NotifData {} }

  FileView {
    path: root.path
    watchChanges: true
    printErrors: false
    onLoaded: root.parse(text())
    onLoadFailed: root.parse("[]")
    onFileChanged: reload()
  }
}
