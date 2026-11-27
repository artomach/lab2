$ErrorActionPreference = 'Stop'
$connector = 'http://127.0.0.1:18083/connectors/accounts'
$config = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../cdc/accounts.json')
Invoke-RestMethod -Uri "$connector/config" -Method Put -ContentType 'application/json' `
    -Body $config -TimeoutSec 30 | Out-Null

for ($attempt = 0; $attempt -lt 30; $attempt++) {
    $status = Invoke-RestMethod -Uri "$connector/status" -TimeoutSec 5
    if ($status.connector.state -eq 'FAILED' -or $status.tasks.state -contains 'FAILED') {
        throw ($status | ConvertTo-Json -Depth 8)
    }
    if ($status.connector.state -eq 'RUNNING' -and $status.tasks.Count -eq 1 -and $status.tasks[0].state -eq 'RUNNING') {
        $status | ConvertTo-Json -Depth 5
        return
    }
    Start-Sleep -Seconds 2
}

throw 'The accounts connector and its task did not reach RUNNING.'
