# Generates mods/better-tc/registry/handling.json for the Better TC mod.
#
# Two families of targets, all with the same tuning:
#
# 1. Stock F1 cars: every F1 car handling archive in F1 25's two F1 vehicle packages
#    (2025 and 2026: all teams, My Team, per-team fom_car_*.vtf base cars, special-event
#    liveries). fom_car/wep/fom_car.erp is skipped: it holds no VTF (2025 is 21 KB, 2026
#    is a model-only archive).
#
# 2. SWOFTY season packs installed in the Swofty addons folder: their own car handling
#    archives (cars/teams/<team>/wep/<team>.erp and cars/teams/common.erp for the base
#    car). Those records are keyed "<season addon id>/bettertc_<name>", so the build
#    resolves the archive inside that season addon's folder. If a season addon is not
#    installed the record matches nothing and is ignored.
#
# Usage: powershell -File tools/gen-handling.ps1

param(
    [string]$Game = "C:\Program Files (x86)\Steam\steamapps\common\F1 25",
    [string]$ModRoot = (Join-Path (Split-Path -Parent $PSScriptRoot) "mods\better-tc"),
    [string]$AddonsDir = (Join-Path $env:LOCALAPPDATA "Swofty\addons"),
    [string]$SeasonPrefix = "swofty.swofty-seasons-"
)

$ErrorActionPreference = "Stop"

# --- Tuning (v0.4.0, same values as v0.3.0) ---------------------------------
# F1Assists is left at stock (its splines already sit at 1.0 = target the peak slip).
# v0.2.0 raised the ATC slip limit and cut strength together, which let the rear slip
# past the peak and spin; v0.3.0 puts the limit back at stock and keeps only the
# anti-cycling shape (progressive engage, quicker release, slightly gentler cut).
#
# BrakeECU ATC group (x of the spline is the TC level: 0 off, 0.5 medium, 1 full).
$atcActivationRate = 0.3       # stock 1.0: per-wheel factor falls this much per step over the limit
$atcDeactivationRate = 0.08    # stock 0.033: how fast it recovers under the limit
$atcStrengthThrottle = @(@(0.0, 0.0), @(0.5, 0.48), @(1.0, 0.78))    # stock x=1 -> 0.82

# 1 = write the F1Assists rear-slip splines (v0.1/v0.2 did; v0.3.0 leaves them stock).
$writeAssists = $false
$ratioSpline = @(@(0.0, 1.0), @(0.35, 1.0), @(0.6, 1.01), @(0.85, 1.02), @(1.0, 1.03))
$angleSpline = @(@(0.0, 1.0), @(0.35, 1.0), @(0.6, 1.0), @(0.85, 1.01), @(1.0, 1.02))

function New-Patch($vtf) {
    $record = [ordered]@{
        brake_ecu = [ordered]@{
            atc_activation_rate                 = $atcActivationRate
            atc_de_activation_rate              = $atcDeactivationRate
            atc_strength_throttle_factor_spline = $atcStrengthThrottle
        }
    }
    if ($null -ne $vtf) { $record.vtf = $vtf }
    if ($writeAssists) {
        $record.assists = [ordered]@{
            throttle_vs_rear_peak_slip_ratio_proportion_spline = $ratioSpline
            throttle_vs_rear_peak_slip_angle_proportion_spline = $angleSpline
        }
    }
    return $record
}

# The same patch, in a stable key order with vtf first (used for the stock records).
function New-StockPatch($vtf) {
    $record = [ordered]@{ vtf = $vtf }
    $patch = New-Patch $null
    foreach ($k in $patch.Keys) { $record[$k] = $patch[$k] }
    return $record
}

$records = [ordered]@{}

# --- 1. Stock F1 cars --------------------------------------------------------
$assets = Join-Path $Game "2025_asset_groups"
$stockCount = 0

foreach ($pkg in @("f1_2025_vehicle_package", "f1_2026_vehicle_package")) {
    $weps = Get-ChildItem (Join-Path $assets "$pkg\teams") -Recurse -Filter *.erp |
        Where-Object { $_.Directory.Name -eq "wep" -and $_.Directory.Parent.Name -ne "fom_car" }
    foreach ($f in ($weps | Sort-Object FullName)) {
        $rel = ($f.FullName.Substring($assets.Length + 1)) -replace '\\', '/'
        $team = $f.Directory.Parent.Name
        $stem = $f.BaseName
        $seed = if ($stem -eq $team) { $team } else { "${team}_$stem" }
        $era = if ($rel -match 'f1_2026') { "2026" } else { "2025" }

        $records["${era}_$seed"] = New-StockPatch @{ stock = "2025_asset_groups/$rel" }
        $stockCount++
    }
}

# --- 2. SWOFTY season packs --------------------------------------------------
# A season that defines its own vehicle.handling records is patched by layering on
# those record ids ("<addon>/<key>": no vtf path, so nothing to name). A season that
# only ships handling archives gets records that point at the archives in its folder.
$seasonCount = 0
$seasons = @()

if (Test-Path $AddonsDir) {
    $seasons = Get-ChildItem $AddonsDir -Directory |
        Where-Object { $_.Name.StartsWith($SeasonPrefix) -and (Test-Path (Join-Path $_.FullName "swofty.json")) } |
        Sort-Object Name
}

foreach ($s in $seasons) {
    $addonId = (Get-Content (Join-Path $s.FullName "swofty.json") -Raw | ConvertFrom-Json).id
    if (-not $addonId) { $addonId = $s.Name }

    # Its own vehicle.handling records, if any.
    $own = @()
    $regDir = Join-Path $s.FullName "registry"
    if (Test-Path $regDir) {
        foreach ($rf in Get-ChildItem $regDir -Filter *.json -File) {
            try {
                $j = Get-Content $rf.FullName -Raw | ConvertFrom-Json
            } catch { continue }
            $vh = $j.'vehicle.handling'
            if ($vh) {
                foreach ($k in $vh.PSObject.Properties.Name) {
                    if ($k -notmatch '^\$' -and $k -notmatch '/') { $own += $k }
                }
            }
        }
    }

    if ($own.Count -gt 0) {
        foreach ($k in ($own | Sort-Object -Unique)) {
            $records["$addonId/$k"] = New-Patch $null
            $seasonCount++
        }
        continue
    }

    $teamsDir = Join-Path $s.FullName "cars\teams"
    if (-not (Test-Path $teamsDir)) { continue }

    $erps = @()
    $erps += Get-ChildItem $teamsDir -Recurse -Filter *.erp | Where-Object { $_.Directory.Name -eq "wep" }
    $common = Join-Path $teamsDir "common.erp"
    if (Test-Path $common) { $erps += Get-Item $common }

    foreach ($f in ($erps | Sort-Object FullName)) {
        $rel = ($f.FullName.Substring($s.FullName.Length + 1)) -replace '\\', '/'
        $name = if ($rel -eq "cars/teams/common.erp") { "base" } else { $f.Directory.Parent.Name }
        if ($f.BaseName -ne $f.Directory.Parent.Name) { $name = "${name}_$($f.BaseName)" }

        $records["$addonId/bettertc_$name"] = New-Patch @{ erp = $rel }
        $seasonCount++
    }
}

$out = Join-Path $ModRoot "registry\handling.json"
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $out) | Out-Null
$text = ([ordered]@{ 'vehicle.handling' = $records } | ConvertTo-Json -Depth 12)
[System.IO.File]::WriteAllText($out, $text, (New-Object System.Text.UTF8Encoding($false)))

Write-Output "wrote $($records.Count) handling records to $out ($stockCount stock, $seasonCount season pack across $($seasons.Count) season addon(s))"
