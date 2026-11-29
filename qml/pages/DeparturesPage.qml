import QtQuick 2.0
import QtPositioning 5.2
import Sailfish.Silica 1.0

Page {
    id: page
    property string initialStop: ""
    property string initialName: ""
    property bool busy: false
    property bool locating: false
    property string message: ""
    property string lastId: ""
    property string lastMode: ""
    property var stops: []
    property var departures: []
    function board(id, mode) {
        if (busy) return
        lastId = id
        lastMode = mode
        busy = true
        stops = []
        status = "Loading departures…"
        transitous.request("departures", id, mode)
    }
    function clock(t) {
        var d = new Date(t)
        return t && !isNaN(d.getTime()) ? Qt.formatDateTime(d, "hh:mm") : "–"
    }
    PositionSource {
        id: gps
        active: false
        updateInterval: 1000
        onPositionChanged: {
            if (!page.locating || !position.latitudeValid || !position.longitudeValid) return
            page.locating = false
            active = false
            gpsTimeout.stop()
            var c = position.coordinate
            page.board(c.latitude.toFixed(5) + "," + c.longitude.toFixed(5), "nearby")
        }
    }
    Timer {
        id: gpsTimeout
        interval: 30000
        onTriggered: {
            gps.active = false
            page.locating = false
            page.message = "Location unavailable. Search for a stop instead."
        }
    }
    Connections {
        target: transitous
        onCompleted: {
            if (page.status === PageStatus.Inactive || (kind !== "departures" && kind !== "boardSearch")) return
            page.busy = false
            if (error) { page.message = error; return }
            if (kind === "boardSearch") {
                page.stops = data instanceof Array ? data : (data && (data.results || data.places) || [])
                page.message = page.stops.length ? "Choose a stop" : "No stops found."
            } else {
                page.departures = data instanceof Array ? data : (data && (data.stopTimes || data.departures || data.events) || [])
                page.message = page.departures.length ? "Updated " + Qt.formatDateTime(new Date(), "hh:mm") : "No upcoming departures found."
            }
        }
    }
    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge
        VerticalScrollDecorator {}
        Column {
            id: column
            width: parent.width
            spacing: Theme.paddingMedium
            PageHeader { title: "Departures"; description: "Nearby buses and trains" }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Use my location"
                enabled: !page.busy && !page.locating
                onClicked: {
                    page.locating = true
                    page.message = "Finding your location…"
                    gps.active = true
                    gpsTimeout.restart()
                }
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: page.initialStop !== ""
                text: "Departures from " + page.initialName
                enabled: !page.busy && !page.locating
                onClicked: page.board(page.initialStop, "")
            }
            TextField { id: search; width: parent.width; label: "Stop or station"; placeholderText: "Search by name" }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Search"
                enabled: !page.busy && !page.locating && search.text.trim().length > 1
                onClicked: {
                    page.busy = true
                    page.departures = []
                    page.stops = []
                    page.message = "Searching stops…"
                    transitous.request("boardSearch", search.text.trim(), "")
                }
            }
            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Refresh departures"
                visible: page.lastId !== ""
                enabled: !page.busy && !page.locating
                onClicked: page.board(page.lastId, page.lastMode)
            }
            BusyIndicator { anchors.horizontalCenter: parent.horizontalCenter; running: page.busy || page.locating; visible: running; size: BusyIndicatorSize.Medium }
            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2*x
                text: page.message
                color: Theme.secondaryColor
                wrapMode: Text.WordWrap
            }
            Repeater {
                model: page.stops
                delegate: BackgroundItem {
                    width: column.width
                    height: Math.max(Theme.itemSizeMedium, stopText.height + Theme.paddingMedium)
                    Label {
                        id: stopText
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2*x
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.name || modelData.label || "Stop"
                        wrapMode: Text.WordWrap
                    }
                    onClicked: {
                        var id = modelData.id || modelData.stopId
                        if (id) page.board(String(id), "")
                        else if (modelData.lat !== undefined && modelData.lon !== undefined) page.board(modelData.lat + "," + modelData.lon, "nearby")
                    }
                }
            }
            Repeater {
                model: page.departures
                delegate: Column {
                    width: column.width
                    spacing: Theme.paddingSmall
                    property var event: modelData
                    property var place: event.place || event.stop || {}
                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2*x
                        color: Theme.highlightColor
                        text: page.clock(event.departure || event.departureTime || event.time || place.departure) + "  " + (event.displayName || event.routeShortName || event.mode || "")
                        wrapMode: Text.WordWrap
                    }
                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2*x
                        text: (event.headsign || event.destination || "") + (place.name ? "\n" + place.name : "") + (event.cancelled ? "\nCancelled" : event.realTime === true ? "\nReal-time" : "\nScheduled") + (place.track ? " · Platform " + place.track : "")
                        wrapMode: Text.WordWrap
                    }
                    Separator { width: parent.width; color: Theme.secondaryHighlightColor }
                }
            }
        }
    }
}
