import QtQuick 2.0
import Sailfish.Silica 1.0
Page {
    allowedOrientations: Orientation.All
    SilicaFlickable {
        anchors.fill: parent
        contentHeight: content.height
        Column {
            id: content
            width: parent.width
            spacing: Theme.paddingLarge
            PageHeader { title: "Onward"; description: "Public transport" }
            SectionHeader { text: "Plan a journey" }
            TextField { id: origin; width: parent.width; label: "From"; placeholderText: "Starting location" }
            TextField { id: destination; width: parent.width; label: "To"; placeholderText: "Destination" }
            Button { anchors.horizontalCenter: parent.horizontalCenter; text: "Find journeys"; enabled: false }
            SectionHeader { text: "Nearby departures" }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                text: "Nearby departures will appear here."
                color: Theme.secondaryColor
                wrapMode: Text.WordWrap
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Powered by Transitous"
                font.pixelSize: Theme.fontSizeExtraSmall
                color: Theme.secondaryColor
            }
        }
    }
}
