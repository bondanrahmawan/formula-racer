# Run sequentially on an idle machine after building the native solver.
param([string]$Godot, [ValidateRange(1,10)][int]$Runs = 2)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if (!$Godot) { $Godot = Join-Path $root ".tools/Godot_v4.7.2-stable_win64_console.exe" }
$engine = (Get-Command $Godot).Source
$log = Join-Path $root ".godot/vehicle_comparison.log"
foreach ($weather in "dry","wet-hybrid") {
    $extra = @()
    if ($weather -eq "wet-hybrid") { $extra = @("--wet","--hybrid") }
    $expected = $null
    for ($run = 1; $run -le $Runs; $run++) {
        $order = @("script","native")
        if ($run % 2 -eq 0) { [array]::Reverse($order) }
        foreach ($solver in $order) {
            $output = & $engine --path $root --headless --fixed-fps 60 --quit-after 1200 --log-file $log --script res://tests/vehicle_buffers.gd -- --full "--$solver-wheels" @extra 2>&1
            $report = $output -join "`n"
            if ($LASTEXITCODE -ne 0 -or $report -match "ERROR:" -or $report -notmatch "FAILURES 0" -or
                $report -notmatch 'cars=22 ticks=600 physics median=([\d.]+) ms p99=([\d.]+) ms trace_sha256=([0-9a-f]{64})') {
                throw "Incomplete or failed $solver run`n$report"
            }
            if (!$expected) { $expected = $Matches[3] }
            if ($Matches[3] -ne $expected) { throw "Vehicle trace mismatch for $weather, $solver run $run`n$report" }
            [pscustomobject]@{ Weather=$weather; Run=$run; Solver=$solver; Cars=22; MedianMs=$Matches[1]; P99Ms=$Matches[2]; Trace=$expected }
        }
    }
}
