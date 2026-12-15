$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
function Invoke-CheckedFlutter {
    & flutter @args
    if ($LASTEXITCODE -ne 0) { throw "flutter $args failed with exit code $LASTEXITCODE" }
}
Invoke-CheckedFlutter doctor
Invoke-CheckedFlutter pub get
& dart tool/check.dart
if ($LASTEXITCODE -ne 0) { throw 'Data checks failed' }
Invoke-CheckedFlutter analyze
Invoke-CheckedFlutter test
Invoke-CheckedFlutter build apk --debug
