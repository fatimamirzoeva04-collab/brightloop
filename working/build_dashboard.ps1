# Rebuilds the numbers in outputs/dashboard/index.html from working/brightloop.db.
# Runs working/dashboard_data.sql and pastes its JSON into the page's <script id="dash-data"> block.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File working\build_dashboard.ps1
$work = $PSScriptRoot
$page = Join-Path (Split-Path $work -Parent) 'outputs\dashboard\index.html'

$out = powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $work 'sqlq.ps1') (Join-Path $work 'dashboard_data.sql')
if ($LASTEXITCODE -ne 0) { throw "dashboard_data.sql failed" }
$json = ($out | Select-Object -Skip 1) -join ''
$null = $json | ConvertFrom-Json   # fails loudly if the SQL didn't return valid JSON
Set-Content -Path (Join-Path $work 'dashboard_data.json') -Value $json -Encoding UTF8

$html = [IO.File]::ReadAllText($page, [Text.Encoding]::UTF8)
$pattern = '(<script id="dash-data" type="application/json">)[\s\S]*?(</script>)'
if ($html -notmatch $pattern) { throw "data block not found in $page" }
$html = [regex]::Replace($html, $pattern, { param($m) $m.Groups[1].Value + $json + $m.Groups[2].Value })
[IO.File]::WriteAllText($page, $html, (New-Object Text.UTF8Encoding $false))
"Wrote $($json.Length) chars of data into $page"
