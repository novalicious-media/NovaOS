import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: show
    readonly property bool nl: Qt.locale().name.startsWith("nl")
    property var pages: nl ? [
        ["NovaOS wordt geïnstalleerd", "Dit duurt meestal 10 tot 30 minuten, afhankelijk van je internet."],
        ["Vier standen", "Wissel rechtsboven tussen Normaal, Gaming, Zuinig en Minimaal."],
        ["Windows-programma's", "Dubbelklik op een .exe of .msi. NovaOS opent hem met Proton en zet hem in het menu."],
        ["Android-apps", "Dubbelklik op een .apk. De eerste keer zet NovaOS Android voor je klaar."]
    ] : [
        ["Installing NovaOS", "This usually takes 10 to 30 minutes, depending on your internet."],
        ["Four modes", "Switch between Normal, Gaming, Eco and Minimal at the top right."],
        ["Windows programs", "Double-click an .exe or .msi. NovaOS opens it with Proton and adds it to the menu."],
        ["Android apps", "Double-click an .apk. The first time, NovaOS sets up Android for you."]
    ]
    Timer { interval: 14000; running: show.activatedInCalamares; repeat: true; onTriggered: show.goToNextSlide() }

    component Page: Slide {
        property int n: 0
        anchors.fill: parent
        Image { anchors.fill: parent; source: "slide.jpg"; fillMode: Image.PreserveAspectCrop }
        Column {
            anchors { left: parent.left; top: parent.top; leftMargin: parent.width * .07; topMargin: parent.height * .16 }
            width: parent.width * .56
            spacing: 12
            Text { text: show.pages[n][0]; color: "#ffffff"; font.pixelSize: 34; font.bold: true; width: parent.width; wrapMode: Text.WordWrap }
            Text { text: show.pages[n][1]; color: "#d9d5da"; font.pixelSize: 18; width: parent.width; wrapMode: Text.WordWrap }
        }
    }
    Page { n: 0 }
    Page { n: 1 }
    Page { n: 2 }
    Page { n: 3 }

    function onActivate() { show.currentSlide = 0 }
    function onLeave() { }
}
