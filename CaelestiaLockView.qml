pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "config"
import "components"
import "services"
import "modules/lock"

// Caelestia's lock surface (modules/lock/LockSurface.qml) as the content of Omarchy's lock
// surface. Omarchy's lock Service drives it through the LockView contract below and does all
// locking and PAM; this view never unlocks anything itself.
Item {
  id: root

  // Omarchy's LockView contract.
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
  // Set by the patched Service on a correct password; it unlocks 650 ms later.
  property bool unlocking: false

  signal submitPassword(string password)
  signal passwordTextEdited(string password)
  signal clearFailureRequested()
  signal wakeRequested()

  // What Caelestia's lock widgets read off `lock`.
  readonly property LockPam pam: LockPam {
    passwordText: root.passwordText
    authenticatingPassword: root.authenticatingPassword
    failureMessage: root.failureMessage
    failedAttempts: root.failedAttempts
    inputEnabled: root.inputEnabled && !root.unlocking
    fingerprintConfigured: root.fingerprintConfigured
    fingerprintUnavailable: root.fingerprintUnavailable
    onPasswordTextEdited: password => root.passwordTextEdited(password)
    onSubmitPassword: password => root.submitPassword(password)
    onClearFailureRequested: root.clearFailureRequested()
    onWakeRequested: root.wakeRequested()
  }
  readonly property var screen: QsWindow.window?.screen ?? null

  // For tests and the wrapper.
  readonly property alias card: lockContent
  readonly property real contentScale: content.scale
  readonly property bool passwordFocused: focusScope.activeFocus

  function forcePasswordFocus() {
    focusScope.forceActiveFocus()
  }

  // Omarchy's rule: a VT switch (forced by NVIDIA around suspend) drops focus and nothing
  // gives it back, so take it back whenever the window's focus item changes.
  function restorePasswordFocus() {
    if (root.inputEnabled && !focusScope.activeFocus) forcePasswordFocus()
  }

  Window.onActiveFocusItemChanged: Qt.callLater(restorePasswordFocus)
  onInputEnabledChanged: if (inputEnabled) Qt.callLater(forcePasswordFocus)
  onUnlockingChanged: {
    if (unlocking) {
      unlockAnim.start()
    } else {
      // A lock request (lid, sleep) during the unlock delay keeps the session locked, so
      // the card comes back the way it first came in.
      unlockAnim.stop()
      lockContent.opacity = 1
      initAnim.restart()
    }
  }
  Component.onCompleted: Qt.callLater(forcePasswordFocus)

  SequentialAnimation {
    id: unlockAnim

    ParallelAnimation {
      Anim {
        target: lockContent
        properties: "implicitWidth,implicitHeight"
        to: lockContent.size
      }
      Anim {
        target: lockBg
        property: "radius"
        to: lockContent.radius
      }
      Anim {
        target: content
        property: "scale"
        to: 0
      }
      Anim {
        target: content
        property: "opacity"
        to: 0
        type: Anim.StandardSmall
      }
      Anim {
        target: lockIcon
        property: "opacity"
        to: 1
        type: Anim.StandardLarge
      }
      Anim {
        target: background
        property: "opacity"
        to: 0
        type: Anim.StandardLarge
      }
      SequentialAnimation {
        PauseAnimation {
          duration: Tokens.anim.durations.small
        }
        Anim {
          type: Anim.Standard
          target: lockContent
          property: "opacity"
          to: 0
        }
      }
    }
  }

  ParallelAnimation {
    id: initAnim

    running: true

    Anim {
      target: background
      property: "opacity"
      to: 1
      type: Anim.StandardLarge
    }
    SequentialAnimation {
      ParallelAnimation {
        Anim {
          target: lockContent
          property: "scale"
          to: 1
          type: Anim.FastSpatial
        }
        Anim {
          target: lockContent
          property: "rotation"
          to: 360
          duration: Tokens.anim.durations.expressiveFastSpatial
          easing: Tokens.anim.standardAccel
        }
      }
      ParallelAnimation {
        Anim {
          target: lockIcon
          property: "rotation"
          to: 360
          easing: Tokens.anim.standardDecel
        }
        Anim {
          type: Anim.DefaultEffects
          target: lockIcon
          property: "opacity"
          to: 0
        }
        Anim {
          type: Anim.DefaultEffects
          target: content
          property: "opacity"
          to: 1
        }
        Anim {
          target: content
          property: "scale"
          to: 1
        }
        Anim {
          target: lockBg
          property: "radius"
          to: Tokens.rounding.extraLarge * 1.5
        }
        Anim {
          target: lockContent
          property: "implicitWidth"
          to: root.height * Tokens.sizes.lock.heightMult * Tokens.sizes.lock.ratio
        }
        Anim {
          target: lockContent
          property: "implicitHeight"
          to: root.height * Tokens.sizes.lock.heightMult
        }
      }
    }
  }

  // Omarchy's rule: any mouse move or click wakes a blanked display and refocuses the field.
  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onClicked: { root.wakeRequested(); root.forcePasswordFocus() }
    onPositionChanged: root.wakeRequested()
  }

  Item {
    id: background

    anchors.fill: parent
    opacity: 0

    layer.enabled: true
    layer.effect: MultiEffect {
      autoPaddingEnabled: false
      blurEnabled: true
      blur: 1
      blurMax: 64
      blurMultiplier: 1
    }

    // Caelestia's default: the screen as it was. The Service warms screencopy up before the
    // lock, because the compositor refuses a first capture once locked. If the capture is
    // still empty, Omarchy's wallpaper stands in.
    ScreencopyView {
      id: screencopy
      anchors.fill: parent
      captureSource: root.screen
    }

    BackgroundMedia {
      anchors.fill: parent
      visible: !screencopy.hasContent
      path: root.loadBackground && !screencopy.hasContent ? (Util.isVideoPath(root.backgroundPath) ? root.videoPosterPath : root.backgroundPath) : ""
      version: root.backgroundVersion
      cached: true
      constrainDecode: true
      decodeSize: Qt.size(width, height)
    }
  }

  Item {
    id: lockContent

    readonly property int size: lockIcon.implicitHeight + Tokens.padding.large * 4
    readonly property int radius: size / 4 * Tokens.rounding.scale

    anchors.centerIn: parent
    implicitWidth: size
    implicitHeight: size

    visible: Config.lock.enabled
    rotation: 180
    scale: 0

    StyledRect {
      id: lockBg

      anchors.fill: parent
      color: Colours.palette.m3surface
      radius: parent.radius
      opacity: Colours.transparency.enabled ? Colours.transparency.base : 1

      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: true
        blurMax: 15
        shadowColor: Qt.alpha(Colours.palette.m3shadow, 0.7)
      }
    }

    MaterialIcon {
      id: lockIcon

      anchors.centerIn: parent
      text: "lock"
      fontStyle: Tokens.font.icon.builders.extraLarge.scale(4).weight(Font.Bold).build()
      rotation: 180
    }

    FocusScope {
      id: focusScope

      anchors.centerIn: parent
      width: root.height * Tokens.sizes.lock.heightMult * Tokens.sizes.lock.ratio - Tokens.padding.extraLargeIncreased
      height: root.height * Tokens.sizes.lock.heightMult - Tokens.padding.extraLargeIncreased
      focus: true

      Content {
        id: content

        anchors.fill: parent

        lock: root
        opacity: 0
        scale: 0
      }
    }
  }
}
