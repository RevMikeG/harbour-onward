import QtQuick 2.0
import Sailfish.Silica 1.0

Page {
    id: page
    property string fromId: ""
    property string toId: ""
    property bool busy: false
    property string message: ""
    property var results: []
    property var journeys: []
    property string selecting: ""
    function search(kind, value) {
        if (busy || value.trim().length < 2) return
        selecting = kind
        results = []
        journeys = []
        busy = true
        status = "Searching stops…"
        transitous.request(kind, value.trim(), "")
    }
    function time(value) {
        if (!value) return "–"
        var d = new Date(value)
        return isNaN(d.getTime()) ? "–" : Qt.formatDateTime(d, "ddd hh:mm")
    }
    function legText(leg) {
        var mode = leg.displayName || leg.routeShortName || leg.mode || "Travel"
        var from = leg.from || {}
        var to = leg.to || {}
        var text = time(leg.startTime) + "  " + mode + "\n" + (from.name || "") + " → " + (to.name || "") + "\n" + time(leg.endTime)
        if (leg.realTime === true) {
            text += " · Real-time"
            if (leg.scheduledStartTime && leg.startTime) {
                var delay = Math.round((new Date(leg.startTime) - new Date(leg.scheduledStartTime))/60000)
                if (delay > 0) text += " · +" + delay + " min"
            }
        } else if (leg.mode !== "WALK" && leg.mode !== "FOOT") text += " · Scheduled"
        if (leg.cancelled) text += " · Cancelled"
        return text
    }
    Connections {
        target: transitous
        onCompleted: {
            page.busy = false
            if (kind === "departures" || kind === "boardSearch") return
            if (error) { page.message = error; return }
            if (kind === "plan") {
                page.journeys = data && data.itineraries ? data.itineraries : []
                page.message = page.journeys.length ? "" : "No journeys found."
            } else {
                page.results = data instanceof Array ? data : (data && (data.results || data.places) || [])
                page.message = page.results.length ? "Choose a stop" : "No stops found."
            }
        }
    }
    SilicaFlickable {
        anchors.fill: parent
        contentHeight: content.height + Theme.paddingLarge
        VerticalScrollDecorator {}
        Column {
            id: content
            width: parent.width
            spacing: Theme.paddingMedium
            PageHeader { title: "Onward"; description: "Public transport" }
            Button { anchors.horizontalCenter: parent.horizontalCenter; text: "Live departures"; onClicked: pageStack.push(Qt.resolvedUrl("DeparturesPage.qml"), { initialStop: page.fromId, initialName: origin.text }) }
            TextField {
                id: origin
                width: parent.width
                label: "From"
                placeholderText: "Starting stop or station"
                enabled: !page.busy
                onTextChanged: page.fromId = ""
                EnterKey.onClicked: page.search("from", text)
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: page.fromId ? "Change starting stop" : "Search starting stop"
                enabled: !page.busy && origin.text.length > 1
                onClicked: page.search("from", origin.text)
            }
            TextField {
                id: destination
                width: parent.width
                label: "To"
                placeholderText: "Destination stop or station"
                enabled: !page.busy
                onTextChanged: page.toId = ""
                EnterKey.onClicked: page.search("to", text)
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: page.toId ? "Change destination" : "Search destination"
                enabled: !page.busy && destination.text.length > 1
                onClicked: page.search("to", destination.text)
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Find journeys"
                enabled: !page.busy && page.fromId !== "" && page.toId !== ""
                onClicked: {
                    page.results = []
                    page.journeys = []
                    page.busy = true
                    page.message = "Finding journeys…"
                    transitous.request("plan", page.fromId, page.toId)
                }
            }
            BusyIndicator { anchors.horizontalCenter: parent.horizontalCenter; running: page.busy; visible: running; size: BusyIndicatorSize.Medium }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                text: page.message
                visible: text !== ""
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: page.results
                delegate: BackgroundItem {
                    width: content.width
                    height: Math.max(Theme.itemSizeMedium, stopLabel.height + Theme.paddingMedium)
                    Label {
                        id: stopLabel
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2*x
                        anchors.verticalCenter: parent.verticalCenter
                        text: (modelData.name || modelData.label || "Unnamed stop") + (modelData.areas ? "\n" + modelData.areas.map(function(a){ return a.name || "" }).join(", ") : "")
                        wrapMode: Text.WordWrap
                    }
                    onClicked: {
                        var id = modelData.id || modelData.stopId || ""
                        if (!id && modelData.lat !== undefined && modelData.lon !== undefined) id = modelData.lat + "," + modelData.lon
                        if (!id) { page.message = "Stop has no usable location."; return }
                        if (page.selecting === "from") {
                            origin.text = modelData.name || modelData.label || origin.text
                            page.fromId = String(id)
                        } else {
                            destination.text = modelData.name || modelData.label || destination.text
                            page.toId = String(id)
                        }
                        page.results = []
                        page.message = ""
                    }
                }
            }
            Repeater {
                model: page.journeys
                delegate: Column {
                    width: content.width
                    property var journey: modelData
                    SectionHeader { text: page.time(journey.startTime) + " → " + page.time(journey.endTime) }
                    Label {
                        x: Theme.horizontalPageMargin
                        text: (journey.duration !== undefined ? Math.round(journey.duration/60) + " min" : "") + (journey.transfers !== undefined ? " · " + journey.transfers + " changes" : "")
                        color: Theme.highlightColor
                    }
                    Repeater {
                        model: journey.legs || []
                        delegate: Label {
                            x: Theme.horizontalPageMargin
                            width: content.width - 2*x
                            text: page.legText(modelData)
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Powered by Transitous"
                onClicked: Qt.openUrlExternally("https://transitous.org/sources/")
            }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                text: "© OpenStreetMap contributors. Times shown in device time zone."
                font.pixelSize: Theme.fontSizeExtraSmall
                wrapMode: Text.WordWrap
            }
        }
    }
}
