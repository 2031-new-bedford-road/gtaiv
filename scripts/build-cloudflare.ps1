$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$Dist = Join-Path $Root "cloudflare-dist"
$WasmChunkBytes = 20 * 1024 * 1024

$Runtime = Join-Path $Root "web\build\link"
$Wasm = Join-Path $Runtime "gta4.wasm"
$Key = Join-Path $Root "LibertyRecompLib\aes_key.bin"
$Hub = Join-Path $Root "ps5\package\hub"
$Fonts = Join-Path $Root "ps5\assets\fonts"

foreach ($Required in @($Wasm, (Join-Path $Runtime "index.html"), $Key)) {
    if (-not (Test-Path -LiteralPath $Required -PathType Leaf)) {
        throw "Required file is missing: $Required"
    }
}
foreach ($Required in @($Hub, $Fonts)) {
    if (-not (Test-Path -LiteralPath $Required -PathType Container)) {
        throw "Required folder is missing: $Required"
    }
}

if (Test-Path -LiteralPath $Dist) {
    Remove-Item -LiteralPath $Dist -Recurse -Force
}
New-Item -ItemType Directory -Path (Join-Path $Dist "app0\hub") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $Dist "app0\fonts") -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $Dist "iso") -Force | Out-Null

Copy-Item -Path (Join-Path $Runtime "*") -Destination $Dist -Recurse -Force
Copy-Item -Path (Join-Path $Hub "*") -Destination (Join-Path $Dist "app0\hub") -Recurse -Force
Copy-Item -Path (Join-Path $Fonts "*") -Destination (Join-Path $Dist "app0\fonts") -Recurse -Force
Copy-Item -LiteralPath $Key -Destination (Join-Path $Dist "iso\aes_key") -Force

$WasmCopy = Join-Path $Dist "gta4.wasm"
$InputStream = [System.IO.File]::OpenRead($WasmCopy)
$Buffer = New-Object byte[] $WasmChunkBytes
$PartCount = 0
try {
    while (($Read = $InputStream.Read($Buffer, 0, $Buffer.Length)) -gt 0) {
        $PartPath = $WasmCopy + ".part" + $PartCount.ToString("D3")
        $OutputStream = [System.IO.File]::Create($PartPath)
        try {
            $OutputStream.Write($Buffer, 0, $Read)
        }
        finally {
            $OutputStream.Dispose()
        }
        $PartCount++
    }
}
finally {
    $InputStream.Dispose()
}

if ($PartCount -lt 1 -or $PartCount -gt 16) {
    throw "Unexpected WebAssembly part count: $PartCount"
}
Remove-Item -LiteralPath $WasmCopy -Force
@{ parts = $PartCount } | ConvertTo-Json -Compress | Set-Content -LiteralPath (Join-Path $Dist "gta4.wasm.parts.json") -Encoding ASCII

Write-Host ""
Write-Host "Cloudflare Pages package created:"
Write-Host "  $Dist"
Write-Host ""
Write-Host "WebAssembly split into $PartCount parts, each smaller than 25 MiB."
Write-Host "Use this repository with Cloudflare Pages Git integration."
Write-Host "Build command: bash scripts/build-cloudflare.sh"
Write-Host "Build output directory: cloudflare-dist"
Write-Host "Do not upload any game ISO or Title Update."
