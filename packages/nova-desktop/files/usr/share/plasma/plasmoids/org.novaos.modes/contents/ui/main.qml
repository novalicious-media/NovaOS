import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    property string current: "normaal"
    readonly property bool nl: Qt.locale().name.startsWith("nl")
    readonly property var modes: [
        { key: "normaal",  icon: "starred-symbolic", title: nl ? "Normaal" : "Normal",   text: nl ? "Glas en animaties aan" : "Glass and animations on" },
        { key: "gaming",   icon: "input-gamepad-symbolic",         title: "Gaming",                     text: nl ? "Glas uit, volle snelheid" : "Glass off, full speed" },
        { key: "zuinig",   icon: "battery-profile-powersave-symbolic", title: nl ? "Zuinig" : "Eco",    text: nl ? "Langer op de accu" : "Longer battery life" },
        { key: "minimaal", icon: "speedometer",          title: nl ? "Minimaal" : "Minimal",  text: nl ? "Voor lichte pc's" : "For light PCs" }
    ]
    readonly property var active: modes.find(m => m.key === current) || modes[0]

    Plasmoid.icon: active.icon
    toolTipMainText: (nl ? "Stand: " : "Mode: ") + active.title
    toolTipSubText: active.text
    preferredRepresentation: compactRepresentation

    P5Support.DataSource {
        id: shell
        engine: "executable"
        onNewData: (source, data) => {
            const out = (data.stdout || "").trim()
            if (root.modes.some(m => m.key === out)) root.current = out
            disconnectSource(source)
        }
    }
    Component.onCompleted: shell.connectSource("nova-mode status")
    onExpandedChanged: if (expanded) shell.connectSource("nova-mode status")

    fullRepresentation: ColumnLayout {
        Layout.preferredWidth: Kirigami.Units.gridUnit * 19
        Layout.minimumWidth: Kirigami.Units.gridUnit * 16
        Layout.preferredHeight: implicitHeight
        Layout.maximumHeight: implicitHeight
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Heading {
            level: 3
            text: root.nl ? "Stand kiezen" : "Choose a mode"
            Layout.margins: Kirigami.Units.smallSpacing
        }
        Repeater {
            model: root.modes
            PC3.ItemDelegate {
                required property var modelData
                Layout.fillWidth: true
                highlighted: modelData.key === root.current
                Accessible.name: modelData.title
                onClicked: {
                    root.current = modelData.key
                    shell.connectSource("nova-mode " + modelData.key)
                }
                contentItem: RowLayout {
                    spacing: Kirigami.Units.largeSpacing
                    Kirigami.Icon {
                        source: modelData.icon
                        Layout.preferredWidth: Kirigami.Units.iconSizes.medium
                        Layout.preferredHeight: Kirigami.Units.iconSizes.medium
                    }
                    ColumnLayout {
                        spacing: 0
                        Layout.fillWidth: true
                        PC3.Label { text: modelData.title; font.bold: modelData.key === root.current; Layout.fillWidth: true }
                        PC3.Label { text: modelData.text; opacity: .75; font: Kirigami.Theme.smallFont; Layout.fillWidth: true; elide: Text.ElideRight }
                    }
                }
            }
        }
    }
}
