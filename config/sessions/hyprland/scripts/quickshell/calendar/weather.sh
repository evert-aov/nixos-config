#!/usr/bin/env bash

# -----------------------------------------------------------------------------
# CACHING & OPEN-METEO WEATHER (Zero API Key required)
# -----------------------------------------------------------------------------
source "$(dirname "${BASH_SOURCE[0]}")/../../caching.sh"
qs_ensure_cache "weather"

export LC_ALL=C

cache_dir="$QS_CACHE_WEATHER"
json_file="${cache_dir}/weather.json"
view_file="${cache_dir}/view_id"
ENV_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/calendar/.env"

mkdir -p "${cache_dir}"

# Optional overrides in ~/.cache/quickshell/calendar/.env:
#   WEATHER_LAT="-17.7833"
#   WEATHER_LON="-63.1821"
#   WEATHER_UNIT="metric"  (or "imperial")
if [ -f "$ENV_FILE" ]; then
    # shellcheck disable=SC1090
    source "$ENV_FILE" 2>/dev/null || true
fi

LAT="${WEATHER_LAT:--17.7833}"
LON="${WEATHER_LON:--63.1821}"
UNIT="${WEATHER_UNIT:-${OPENWEATHER_UNIT:-metric}}"

case "$UNIT" in
    "imperial") UNIT_SYM="°F"; TEMP_PARAM="fahrenheit"; WIND_PARAM="mph" ;;
    *)          UNIT_SYM="°C"; TEMP_PARAM="celsius";    WIND_PARAM="kmh" ;;
esac

write_fallback_data() {
    python3 - "$json_file" <<'PY'
import datetime, json, sys
out = sys.argv[1]
today = datetime.date.today()
forecast = []
for i in range(5):
    d = today + datetime.timedelta(days=i)
    forecast.append({
        "id": str(i),
        "day": d.strftime("%a"),
        "day_full": d.strftime("%A"),
        "date": d.strftime("%d %b"),
        "max": "0.0",
        "min": "0.0",
        "feels_like": "0.0",
        "wind": "0",
        "humidity": "0",
        "pop": "0",
        "icon": "",
        "hex": "#cdd6f4",
        "desc": "Offline",
        "hourly": [{"time": "00:00", "temp": "0.0", "icon": "", "hex": "#cdd6f4"}],
    })
with open(out, "w") as f:
    json.dump({
        "current_temp": "0.0",
        "current_icon": "",
        "current_hex": "#cdd6f4",
        "forecast": forecast,
    }, f)
PY
}

get_data() {
    local url="https://api.open-meteo.com/v1/forecast?latitude=${LAT}&longitude=${LON}&current=temperature_2m,apparent_temperature,relative_humidity_2m,is_day,weather_code,wind_speed_10m&hourly=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,apparent_temperature_max,precipitation_probability_max,wind_speed_10m_max,relative_humidity_2m_mean&temperature_unit=${TEMP_PARAM}&wind_speed_unit=${WIND_PARAM}&timezone=auto&forecast_days=5"
    local raw_file="${cache_dir}/raw.json"

    if ! curl -sf --max-time 8 "$url" -o "$raw_file" || [[ ! -s "$raw_file" ]]; then
        rm -f "$raw_file"
        [[ -f "$json_file" ]] || write_fallback_data
        return
    fi

    if ! python3 - "$raw_file" "$json_file" <<'PY'
import datetime, json, os, sys

raw_path, out_path = sys.argv[1], sys.argv[2]
with open(raw_path, "r") as f:
    data = json.load(f)
if "current" not in data or "daily" not in data:
    raise SystemExit(1)

def wmo_info(code, is_day=1):
    code = int(code)
    if code == 0:
        return ("", "#f9e2af", "Clear Sky") if is_day else ("", "#cba6f7", "Clear Night")
    if code in (1, 2):
        return ("", "#bac2de", "Partly Cloudy")
    if code == 3:
        return ("", "#bac2de", "Overcast")
    if code in (45, 48):
        return ("󰖑", "#84afdb", "Foggy")
    if code in (51, 53, 55, 56, 57):
        return ("󰖗", "#74c7ec", "Drizzle")
    if code in (61, 63, 65, 66, 67, 80, 81, 82):
        return ("󰖗", "#74c7ec", "Rain")
    if code in (71, 73, 75, 77, 85, 86):
        return ("", "#cdd6f4", "Snow")
    if code in (95, 96, 99):
        return ("", "#f9e2af", "Thunderstorm")
    return ("", "#cdd6f4", "Cloudy")

cur = data["current"]
c_icon, c_hex, _ = wmo_info(cur.get("weather_code", 3), cur.get("is_day", 1))
c_temp = f"{float(cur.get('temperature_2m', 0.0)):.1f}"

hourly = data.get("hourly", {})
h_times = hourly.get("time", [])
h_temps = hourly.get("temperature_2m", [])
h_codes = hourly.get("weather_code", [])
h_isday = hourly.get("is_day", [])

by_day = {}
for idx, ts in enumerate(h_times):
    day_str, hm = ts.split("T")
    hour_int = int(hm.split(":")[0])
    # Sample every 3 hours (matching the 8-slot calendar timeline)
    if hour_int % 3 != 0:
        continue
    icon, hx, _ = wmo_info(h_codes[idx], h_isday[idx] if idx < len(h_isday) else 1)
    by_day.setdefault(day_str, []).append({
        "time": hm,
        "temp": f"{float(h_temps[idx]):.1f}",
        "icon": icon,
        "hex": hx,
    })

daily = data["daily"]
dates = daily.get("time", [])[:5]
forecast = []
for i, d_str in enumerate(dates):
    dt = datetime.date.fromisoformat(d_str)
    icon, hx, desc = wmo_info(daily["weather_code"][i], 1)
    pop_val = daily.get("precipitation_probability_max", [0] * 5)[i]
    hum_val = daily.get("relative_humidity_2m_mean", [0] * 5)[i]
    wind_val = daily.get("wind_speed_10m_max", [0] * 5)[i]
    forecast.append({
        "id": str(i),
        "day": dt.strftime("%a"),
        "day_full": dt.strftime("%A"),
        "date": dt.strftime("%d %b"),
        "max": f"{float(daily['temperature_2m_max'][i]):.1f}",
        "min": f"{float(daily['temperature_2m_min'][i]):.1f}",
        "feels_like": f"{float(daily['apparent_temperature_max'][i]):.1f}",
        "wind": str(int(round(float(wind_val or 0)))),
        "humidity": str(int(round(float(hum_val or 0)))),
        "pop": str(int(round(float(pop_val or 0)))),
        "icon": icon,
        "hex": hx,
        "desc": desc,
        "hourly": by_day.get(d_str, [{"time": "12:00", "temp": c_temp, "icon": icon, "hex": hx}]),
    })

tmp = out_path + ".tmp"
with open(tmp, "w") as f:
    json.dump({
        "current_temp": c_temp,
        "current_icon": c_icon,
        "current_hex": c_hex,
        "forecast": forecast,
    }, f)
os.replace(tmp, out_path)
PY
    then
        [[ -f "$json_file" ]] || write_fallback_data
    fi
    rm -f "$raw_file"
}

# --- MODE HANDLING ---
if [[ "$1" == "--getdata" ]]; then
    get_data

elif [[ "$1" == "--json" ]]; then
    CACHE_LIMIT=900
    if [ -f "$json_file" ]; then
        file_time=$(stat -c %Y "$json_file")
        current_time=$(date +%s)
        diff=$((current_time - file_time))
        if grep -q '"desc": "No API Key"\|"desc": "Offline"' "$json_file" || [ "$diff" -gt "$CACHE_LIMIT" ]; then
            touch "$json_file"
            get_data &
        fi
        cat "$json_file"
    else
        get_data
        cat "$json_file"
    fi

elif [[ "$1" == "--view-listener" ]]; then
    if [ ! -f "$view_file" ]; then echo "0" > "$view_file"; fi
    tail -F "$view_file"

elif [[ "$1" == "--nav" ]]; then
    if [ ! -f "$view_file" ]; then echo "0" > "$view_file"; fi
    current=$(cat "$view_file")
    direction=$2
    max_idx=4
    if [[ "$direction" == "next" && "$current" -lt "$max_idx" ]]; then
        echo "$((current + 1))" > "$view_file"
    elif [[ "$direction" == "prev" && "$current" -gt 0 ]]; then
        echo "$((current - 1))" > "$view_file"
    fi

elif [[ "$1" == "--icon" ]]; then
    jq -r '.forecast[0].icon' "$json_file"

elif [[ "$1" == "--temp" ]]; then
    t=$(jq -r '.forecast[0].max' "$json_file")
    echo "${t}${UNIT_SYM}"

elif [[ "$1" == "--hex" ]]; then
    jq -r '.forecast[0].hex' "$json_file"

elif [[ "$1" == "--current-icon" ]]; then
    icon=$(jq -r '.current_icon // empty' "$json_file" 2>/dev/null || true)
    if [[ -z "$icon" || "$icon" == "null" ]]; then
        get_data
        icon=$(jq -r '.current_icon' "$json_file")
    fi
    echo "$icon"

elif [[ "$1" == "--current-temp" ]]; then
    t=$(jq -r '.current_temp // empty' "$json_file" 2>/dev/null || true)
    if [[ -z "$t" || "$t" == "null" ]]; then
        get_data
        t=$(jq -r '.current_temp' "$json_file")
    fi
    echo "${t}${UNIT_SYM}"

elif [[ "$1" == "--current-hex" ]]; then
    hex=$(jq -r '.current_hex // empty' "$json_file" 2>/dev/null || true)
    if [[ -z "$hex" || "$hex" == "null" ]]; then
        get_data
        hex=$(jq -r '.current_hex' "$json_file")
    fi
    echo "$hex"
fi
