$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$app = Join-Path $root "pc-agent/src/OrcaPcAgent"
$key = $env:ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64
if ([string]::IsNullOrWhiteSpace($key)) { throw "Set ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64 before building." }
$keySource = "namespace OrcaPcAgent;`ninternal static class LeasePublicKey { public const string SpkiBase64 = `"$key`"; }`n"
Set-Content -Path (Join-Path $app "LeasePublicKey.g.cs") -Value $keySource -NoNewline
dotnet restore $app
$out = Join-Path $root "artifacts/windows-x64"
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
dotnet publish $app -c Release -r win-x64 --self-contained true `
  -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -o $out
Write-Host "Windows application: $out/ORCA-PC-Agent.exe"
