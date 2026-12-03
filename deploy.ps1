[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$BuildDirectory,

    [Parameter(Mandatory = $true)]
    [string]$PublishDirectory,

    [Parameter(Mandatory = $true)]
    [string]$Configuration
)

$ErrorActionPreference = "Stop"

if ($Configuration -ne "Release") {
    Write-Host "Skipping WebAssembly publishing for $Configuration configuration."
    exit 0
}

$buildPath = [System.IO.Path]::GetFullPath($BuildDirectory)
$publishPath = [System.IO.Path]::GetFullPath($PublishDirectory)
$serviceWorkerSource = Join-Path $PSScriptRoot "desktopPet\service-worker.js"
$filesToCopy = @(
    @{ Source = "appdesktopPet.html"; Destination = "index.html" },
    @{ Source = "appdesktopPet.js"; Destination = "appdesktopPet.js" },
    @{ Source = "appdesktopPet.wasm"; Destination = "appdesktopPet.wasm" },
    @{ Source = "qtloader.js"; Destination = "qtloader.js" },
    @{ Source = "qtlogo.svg"; Destination = "qtlogo.svg" }
)

$missingFiles = @(
    @(
        $filesToCopy | ForEach-Object { Join-Path $buildPath $_.Source }
        $serviceWorkerSource
    ) |
        Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) }
)

if ($missingFiles.Count -gt 0) {
    throw "Required WebAssembly build output not found: $($missingFiles -join ', ')"
}

New-Item -ItemType Directory -Path $publishPath -Force | Out-Null

foreach ($file in $filesToCopy) {
    $sourcePath = Join-Path $buildPath $file.Source
    $destinationPath = Join-Path $publishPath $file.Destination
    Copy-Item -LiteralPath $sourcePath -Destination $destinationPath -Force
    Write-Host "Copied $($file.Source) -> $($file.Destination)"
}

$appScriptHash = (Get-FileHash -LiteralPath (Join-Path $publishPath "appdesktopPet.js")).Hash
$wasmHash = (Get-FileHash -LiteralPath (Join-Path $publishPath "appdesktopPet.wasm")).Hash
$qtLoaderHash = (Get-FileHash -LiteralPath (Join-Path $publishPath "qtloader.js")).Hash
$fingerprintInput = [System.Text.Encoding]::UTF8.GetBytes("$appScriptHash`n$wasmHash`n$qtLoaderHash")
$sha256 = [System.Security.Cryptography.SHA256]::Create()
try {
    $buildVersion = [System.BitConverter]::ToString($sha256.ComputeHash($fingerprintInput)).Replace("-", "").ToLowerInvariant()
} finally {
    $sha256.Dispose()
}

$serviceWorker = [System.IO.File]::ReadAllText($serviceWorkerSource)
if (-not $serviceWorker.Contains("__BUILD_VERSION__")) {
    throw "Service Worker build version placeholder is missing."
}
$serviceWorker = $serviceWorker.Replace("__BUILD_VERSION__", $buildVersion)
Copy-Item -LiteralPath $serviceWorkerSource -Destination (Join-Path $publishPath "service-worker.js") -Force
[System.IO.File]::WriteAllText(
    (Join-Path $publishPath "service-worker.js"),
    $serviceWorker,
    ([System.Text.UTF8Encoding]::new($false))
)

$indexPath = Join-Path $publishPath "index.html"
$indexHtml = [System.IO.File]::ReadAllText($indexPath)
$headCloseIndex = $indexHtml.LastIndexOf("</head>", [System.StringComparison]::OrdinalIgnoreCase)
if ($headCloseIndex -lt 0) {
    throw "Generated appdesktopPet.html does not contain a closing head tag."
}

$registrationScript = @'
<script>
if ("serviceWorker" in navigator) {
    navigator.serviceWorker.register("./service-worker.js")
        .catch((error) => console.error("Service Worker registration failed:", error));
}
</script>
'@
$indexHtml = $indexHtml.Insert($headCloseIndex, "$registrationScript`n")
[System.IO.File]::WriteAllText($indexPath, $indexHtml, ([System.Text.UTF8Encoding]::new($false)))
Write-Host "Published service-worker.js and registered it in index.html."