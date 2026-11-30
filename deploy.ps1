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
$filesToCopy = @(
    @{ Source = "appdesktopPet.html"; Destination = "index.html" },
    @{ Source = "appdesktopPet.js"; Destination = "appdesktopPet.js" },
    @{ Source = "appdesktopPet.wasm"; Destination = "appdesktopPet.wasm" },
    @{ Source = "qtloader.js"; Destination = "qtloader.js" },
    @{ Source = "qtlogo.svg"; Destination = "qtlogo.svg" }
)

$missingFiles = @(
    $filesToCopy |
        ForEach-Object { Join-Path $buildPath $_.Source } |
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