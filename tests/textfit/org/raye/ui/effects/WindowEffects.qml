// The compositor's blur, absent: all MicaWindow needs from the C++ plugin
// when test_textfit.py draws an app from the theme's sources.
import QtQuick

QtObject {
    property var window
    property bool blurBehind
    readonly property bool transparencyEffects: false
    readonly property bool blurAvailable: false
}
