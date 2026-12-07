import QtQuick

// One notification as Caelestia's lock NotifGroup reads it (Caelestia's NotifData, reduced
// to what the lock uses). Built from an entry of Omarchy's live.json; read-only.
QtObject {
  property string appName
  property string appIcon
  property string summary
  property string body
  property string image
  property date time
  property int urgency
  readonly property bool closed: false

  // Caelestia keeps a notification alive while a view shows it; Omarchy owns these.
  function lock(item) {}
  function unlock(item) {}
}
