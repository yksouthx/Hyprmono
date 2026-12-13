use anyhow::{Context, Result};
use serde::{Deserialize, Serialize};
use serde_json::Value;

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct WeatherSnapshot {
    pub temperature: f64,
    pub condition: String,
    pub weather_code: i64,
    pub humidity: f64,
    pub wind_speed: f64,
    pub location: String,
    pub latitude: f64,
    pub longitude: f64,
    pub updated: String,
}

#[derive(Debug, Deserialize)]
struct GeocodeResponse {
    #[serde(default)]
    results: Vec<GeocodeResult>,
}

#[derive(Debug, Deserialize)]
struct GeocodeResult {
    latitude: f64,
    longitude: f64,
    name: String,
    #[serde(default)]
    country: String,
}

#[derive(Debug, Deserialize)]
struct ForecastResponse {
    current: Option<CurrentWeather>,
}

#[derive(Debug, Deserialize)]
struct CurrentWeather {
    time: String,
    temperature_2m: f64,
    weather_code: i64,
    #[serde(default)]
    relative_humidity_2m: f64,
    #[serde(default)]
    wind_speed_10m: f64,
}

pub async fn fetch(latitude: f64, longitude: f64, location: &str) -> Result<WeatherSnapshot> {
    let (latitude, longitude, label) = if latitude.abs() > 0.0001 && longitude.abs() > 0.0001 {
        (latitude, longitude, location.to_string())
    } else if !location.trim().is_empty() {
        geocode(location).await?
    } else {
        anyhow::bail!("weather location or complete coordinates are not configured");
    };

    let url = format!(
        "https://api.open-meteo.com/v1/forecast?latitude={latitude}&longitude={longitude}&current=temperature_2m,weather_code,relative_humidity_2m,wind_speed_10m&timezone=auto"
    );
    let body = curl(&url).await?;
    let forecast: ForecastResponse =
        serde_json::from_str(&body).context("parsing weather response")?;
    let current = forecast
        .current
        .context("weather response has no current data")?;

    Ok(WeatherSnapshot {
        temperature: current.temperature_2m,
        condition: condition_name(current.weather_code).to_string(),
        weather_code: current.weather_code,
        humidity: current.relative_humidity_2m,
        wind_speed: current.wind_speed_10m,
        location: if label.is_empty() {
            format!("{latitude:.2}, {longitude:.2}")
        } else {
            label
        },
        latitude,
        longitude,
        updated: current.time,
    })
}

async fn geocode(location: &str) -> Result<(f64, f64, String)> {
    let output = tokio::process::Command::new("curl")
        .args([
            "-sS",
            "--max-time",
            "12",
            "--get",
            "--data-urlencode",
            &format!("name={location}"),
            "--data-urlencode",
            "count=1",
            "--data-urlencode",
            "language=en",
            "--data-urlencode",
            "format=json",
            "https://geocoding-api.open-meteo.com/v1/search",
        ])
        .output()
        .await
        .context("running curl for weather geocoding")?;
    if !output.status.success() {
        anyhow::bail!(
            "weather geocoding failed: {}",
            String::from_utf8_lossy(&output.stderr).trim()
        );
    }
    let parsed: GeocodeResponse =
        serde_json::from_slice(&output.stdout).context("parsing weather geocoding response")?;
    let result = parsed
        .results
        .into_iter()
        .next()
        .context("weather location was not found")?;
    let label = if result.country.is_empty() {
        result.name
    } else {
        format!("{}, {}", result.name, result.country)
    };
    Ok((result.latitude, result.longitude, label))
}

async fn curl(url: &str) -> Result<String> {
    let output = tokio::process::Command::new("curl")
        .args(["-sS", "--max-time", "12", url])
        .output()
        .await
        .context("running curl for weather")?;
    if !output.status.success() {
        anyhow::bail!(
            "weather request failed: {}",
            String::from_utf8_lossy(&output.stderr).trim()
        );
    }
    Ok(String::from_utf8_lossy(&output.stdout).to_string())
}

pub fn condition_name(code: i64) -> &'static str {
    match code {
        0 => "Clear",
        1 => "Mostly clear",
        2 => "Partly cloudy",
        3 => "Overcast",
        45 | 48 => "Fog",
        51 | 53 | 55 => "Drizzle",
        56 | 57 => "Freezing drizzle",
        61 | 63 | 65 => "Rain",
        66 | 67 => "Freezing rain",
        71 | 73 | 75 => "Snow",
        77 => "Snow grains",
        80..=82 => "Rain showers",
        85 | 86 => "Snow showers",
        95 => "Thunderstorm",
        96 | 99 => "Thunderstorm with hail",
        _ => "Unknown",
    }
}

#[allow(dead_code)]
pub fn from_value(value: &Value) -> Option<WeatherSnapshot> {
    serde_json::from_value(value.clone()).ok()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn maps_weather_codes() {
        assert_eq!(condition_name(0), "Clear");
        assert_eq!(condition_name(61), "Rain");
        assert_eq!(condition_name(95), "Thunderstorm");
    }
}
