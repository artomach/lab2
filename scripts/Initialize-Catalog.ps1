$ErrorActionPreference = 'Stop'
$base = 'http://127.0.0.1:18181'
$info = Invoke-RestMethod -Uri "$base/management/v1/info" -TimeoutSec 10
if (!$info.bootstrapped) {
    Invoke-RestMethod -Uri "$base/management/v1/bootstrap" -Method Post -ContentType 'application/json' `
        -Body '{"accept-terms-of-use":true}' -TimeoutSec 20 | Out-Null
}

$headers = @{ 'x-project-id' = '00000000-0000-0000-0000-000000000000' }
$uri = "$base/management/v1/warehouse"
$warehouses = Invoke-RestMethod -Uri $uri -Headers $headers -TimeoutSec 10
if ($warehouses.warehouses.name -contains 'lab') {
    Write-Output 'Warehouse lab already exists.'
    return
}

$warehouse = @{
    'warehouse-name' = 'lab'
    'storage-profile' = @{
        type = 's3'
        bucket = 'cdc-lab'
        'key-prefix' = 'warehouse'
        endpoint = 'http://minio:9000'
        region = 'us-east-1'
        'path-style-access' = $true
        flavor = 's3-compat'
        'sts-enabled' = $false
    }
    'storage-credential' = @{
        type = 's3'
        'credential-type' = 'access-key'
        'access-key-id' = 'cdc-lab-minio'
        'secret-access-key' = 'cdc-lab-minio-local'
    }
    'allowed-format-versions' = @(1, 2)
    'default-format-version' = 2
}
$body = $warehouse | ConvertTo-Json -Depth 6
$created = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers `
    -ContentType 'application/json' -Body $body -TimeoutSec 30
Write-Output "Created warehouse lab ($($created.'warehouse-id'))."
