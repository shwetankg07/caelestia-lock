import QtQuick
import "../../services"

// Stand-in for Caelestia's Pam (modules/lock/Pam.qml). Omarchy's lock Service stays the only
// code that talks to PAM; this maps its LockView contract onto the shape Caelestia's widgets
// read, and handles keys with Omarchy's LockView safety rules.
QtObject {
  id: root

  enum PamState { None, Error, MaxTries, Failed }

  // Omarchy's LockView contract, bound by CaelestiaLockView.
  property string passwordText
  property bool authenticatingPassword
  property string failureMessage
  property int failedAttempts
  property bool inputEnabled: true
  property bool fingerprintConfigured
  property bool fingerprintUnavailable

  signal passwordTextEdited(string password)
  signal submitPassword(string password)
  signal clearFailureRequested()
  signal wakeRequested()
  signal flashMsg()

  // pam_faillock deny=10 in /etc/pam.d/omarchy-lock-password.
  readonly property int maxTries: 10

  readonly property int stateNone: LockPam.None
  readonly property int stateError: LockPam.Error
  readonly property int stateMaxTries: LockPam.MaxTries
  readonly property int stateFailed: LockPam.Failed

  // Caelestia's shape. The buffer is never a local copy: every surface reads the Service's
  // text, so all monitors show the same dots.
  readonly property string buffer: passwordText
  readonly property int state: failureMessage.length === 0 ? LockPam.None
    : failedAttempts >= maxTries ? LockPam.MaxTries : LockPam.Failed
  readonly property string lockMessage: failureMessage

  readonly property QtObject passwd: QtObject {
    readonly property bool active: root.authenticatingPassword
    readonly property string message: root.failureMessage
    function start() { root.submit() }
  }
  readonly property QtObject fprint: QtObject {
    readonly property bool available: root.fingerprintConfigured && !root.fingerprintUnavailable
    readonly property int state: root.fingerprintUnavailable ? LockPam.Error : LockPam.None
    readonly property int tries: 0
    readonly property bool canAttempt: false
    readonly property bool active: false
  }
  readonly property QtObject face: QtObject {
    readonly property bool available: false
    readonly property int state: LockPam.None
    readonly property int tries: 0
    readonly property int maxTries: 0
    readonly property bool canAttempt: false
    readonly property bool active: false
    function start() {}
    function abort() {}
  }

  function edit(text) {
    if (text.length > 0 && failureMessage.length > 0) clearFailureRequested()
    passwordTextEdited(text)
  }

  function submit() {
    const submitted = passwordText
    passwordTextEdited("")
    if (submitted.length > 0) submitPassword(submitted)
  }

  // Caelestia's Pam.handleKey with Omarchy's rules: every key wakes the display, nothing is
  // typed while a password is checked or input is off, a held key never repeats except
  // Backspace/Delete, and Escape clears like Ctrl+U.
  function handleKey(event) {
    wakeRequested()
    Hypr.refresh()
    if (!inputEnabled || authenticatingPassword) return
    const repeatable = event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete
    if (event.isAutoRepeat && !repeatable) {
      event.accepted = true
      return
    }
    const ctrl = (event.modifiers & Qt.ControlModifier) !== 0
    if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
      submit()
    } else if (event.key === Qt.Key_Escape || (ctrl && (event.key === Qt.Key_Backspace || event.key === Qt.Key_U))) {
      passwordTextEdited("")
    } else if (event.key === Qt.Key_Backspace) {
      passwordTextEdited(passwordText.slice(0, -1))
    } else if (!ctrl && /^[^\x00-\x1F\x7F-\x9F]+$/.test(event.text)) {
      edit(passwordText + event.text)
    } else {
      return
    }
    event.accepted = true
  }
}
