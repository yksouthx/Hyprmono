import QtQuick
import "../controls"
import qs

PageShell {
    title: "Weather"
    subtitle: "Location for the weather widget."

    TextFieldRow {
        width: parent.width
        label: "Location name"
        value: Settings.weatherLocation
        placeholder: "City or place"
        onEdited: (value) => {
            Settings.set("weatherLocation", value);
            Settings.set("weatherLatitude", 0.0);
            Settings.set("weatherLongitude", 0.0);
            Backend.refreshWeather();
        }
    }

    TextFieldRow {
        width: parent.width
        label: "Latitude"
        value: String(Settings.weatherLatitude)
        placeholder: "0.0"
        onEdited: (value) => {
            const number = parseFloat(value);
            if (!isNaN(number)) {
                Settings.set("weatherLatitude", number);
                Backend.refreshWeather();
            }
        }
    }

    TextFieldRow {
        width: parent.width
        label: "Longitude"
        value: String(Settings.weatherLongitude)
        placeholder: "0.0"
        onEdited: (value) => {
            const number = parseFloat(value);
            if (!isNaN(number)) {
                Settings.set("weatherLongitude", number);
                Backend.refreshWeather();
            }
        }
    }

    ActionRow {
        width: parent.width
        label: "Refresh weather"
        description: "Fetch current conditions from Open-Meteo"
        buttonText: "Refresh"
        onClicked: Backend.refreshWeather()
    }

    Text {
        width: parent.width
        text: Backend.weather && Backend.weather.condition ? "Now: " + Math.round(Backend.weather.temperature) + "° " + Backend.weather.condition : "No weather data yet."
        color: Theme.fg
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(11)
        wrapMode: Text.WordWrap
    }

    Text {
        width: parent.width
        text: "Weather uses the Open-Meteo public API. Coordinates are preferred when both are set; otherwise the location name is geocoded."
        color: Theme.muted
        font.family: Theme.bodyFont
        font.pixelSize: Theme.fs(9)
        wrapMode: Text.WordWrap
    }
}
