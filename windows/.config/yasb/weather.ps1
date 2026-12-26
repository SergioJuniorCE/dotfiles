# Open-Meteo current weather for YASB custom widget. Prints ASCII-only JSON.
param([double]$Lat = 27.4864, [double]$Lon = -109.9408, [string]$Place = 'Ciudad Obregon')
$ErrorActionPreference = 'Stop'
try {
    $u = "https://api.open-meteo.com/v1/forecast?latitude=$Lat&longitude=$Lon&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=1"
    $r = Invoke-RestMethod $u -TimeoutSec 15
    $c = $r.current; $code = [int]$c.weather_code; $day = $c.is_day -eq 1
    # WMO weather codes -> Nerd Font weather glyph + text
    $map = switch ($code) {
        { $_ -eq 0 }               { if ($day) { 0xe30d, 'Clear' } else { 0xe32b, 'Clear' } }
        { $_ -in 1, 2 }            { if ($day) { 0xe302, 'Partly cloudy' } else { 0xe37e, 'Partly cloudy' } }
        { $_ -eq 3 }               { 0xe312, 'Overcast' }
        { $_ -in 45, 48 }          { 0xe313, 'Fog' }
        { $_ -in 51..57 }          { 0xe31b, 'Drizzle' }
        { $_ -in 61..67 + 80..82 } { 0xe318, 'Rain' }
        { $_ -in 71..77 + 85, 86 } { 0xe31a, 'Snow' }
        { $_ -in 95..99 }          { 0xe31d, 'Thunderstorm' }
        default                    { 0xe312, "Code $code" }
    }
    $o = [ordered]@{
        icon = [string][char]$map[0]; desc = $map[1]; place = $Place
        temp = [math]::Round($c.temperature_2m); feels = [math]::Round($c.apparent_temperature)
        humidity = $c.relative_humidity_2m; wind = [math]::Round($c.wind_speed_10m)
        max = [math]::Round($r.daily.temperature_2m_max[0]); min = [math]::Round($r.daily.temperature_2m_min[0])
    }
} catch {
    $o = [ordered]@{ icon = '?'; desc = 'Weather unavailable'; place = $Place; temp = '--'; feels = '--'; humidity = '--'; wind = '--'; max = '--'; min = '--' }
}
# escape non-ASCII so console encoding can't mangle the glyph
[regex]::Replace(($o | ConvertTo-Json -Compress), '[^\x00-\x7F]', { '\u{0:x4}' -f [int][char]$args[0].Value })
