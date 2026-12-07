import QtQuick

// Omarchy's lock Service creates this as its `LockView`. It shows Caelestia's lock screen and,
// if that fails to load, Omarchy's own screen (OmarchyLockView.qml, the file this replaced).
// A broken port must give the old lock, never no lock. Same contract as Omarchy's LockView,
// plus `unlocking` from the patched Service.
Item {
  id: root

  property string backgroundPath: ""
  property string videoPosterPath: ""
  property int backgroundVersion: 0
  property bool fingerprintConfigured: false
  property bool fingerprintUnavailable: false
  property bool authenticatingPassword: false
  property string failureMessage: ""
  property int failedAttempts: 0
  property bool inputEnabled: true
  property bool loadBackground: true
  property string passwordText: ""
  property bool unlocking: false

  signal submitPassword(string password)
  signal passwordTextEdited(string password)
  signal clearFailureRequested()
  signal wakeRequested()

  // Tests point this at a broken view.
  property url viewSource: Qt.resolvedUrl("CaelestiaLockView.qml")
  readonly property Item view: caelestia.item ?? fallback.item

  readonly property var contract: ["backgroundPath", "videoPosterPath", "backgroundVersion",
    "fingerprintConfigured", "fingerprintUnavailable", "authenticatingPassword", "failureMessage",
    "failedAttempts", "inputEnabled", "loadBackground", "passwordText", "unlocking"]

  function forcePasswordFocus() {
    if (view && typeof view.forcePasswordFocus === "function") view.forcePasswordFocus()
  }

  // Initial values go in at creation, so the first frame already has them.
  function initialProps(names) {
    const props = {}
    for (const name of names) props[name] = root[name]
    return props
  }

  // Omarchy keeps a hidden preview LockView alive with loadBackground false (it is true on a
  // lock surface and while the preview shows). Caelestia's view runs readers (weather, CPU,
  // media), so it only exists while shown.
  Loader {
    id: caelestia
    anchors.fill: parent
    active: root.loadBackground
    onActiveChanged: if (active) setSource(root.viewSource, root.initialProps(root.contract))
    Component.onCompleted: if (active) setSource(root.viewSource, root.initialProps(root.contract))
  }

  Loader {
    id: fallback
    anchors.fill: parent
    active: caelestia.status === Loader.Error
    onActiveChanged: if (active) {
      console.warn("Caelestia lock view failed to load; showing Omarchy's lock screen")
      setSource(Qt.resolvedUrl("OmarchyLockView.qml"), root.initialProps(root.contract.filter(n => n !== "unlocking")))
    }
  }

  Instantiator {
    model: root.contract
    delegate: Binding {
      required property string modelData
      target: root.view
      property: modelData
      value: root[modelData]
      // Omarchy's own view has no `unlocking`.
      when: root.view !== null && root.view.hasOwnProperty(modelData)
    }
  }

  Connections {
    target: root.view
    ignoreUnknownSignals: true
    function onSubmitPassword(password) { root.submitPassword(password) }
    function onPasswordTextEdited(password) { root.passwordTextEdited(password) }
    function onClearFailureRequested() { root.clearFailureRequested() }
    function onWakeRequested() { root.wakeRequested() }
  }
}
