[CmdletBinding()]
param (
    [string] $SourceTag
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$version = (Get-Content -LiteralPath (Join-Path $repoRoot 'VERSION') -Raw).Trim()
if ($version.Length -eq 0 -or $version.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) {
    throw 'VERSION must be a nonempty file name component.'
}

if ($SourceTag -and $SourceTag -cne $version) {
    throw "Source tag '$SourceTag' does not match VERSION '$version'."
}

$artifacts = Join-Path $repoRoot 'artifacts'
[IO.Directory]::CreateDirectory($artifacts) | Out-Null
$staging = [IO.Directory]::CreateTempSubdirectory('TeamsRelay-package-')
$variants = @(
    @{ FileName = "TeamsRelay-win-x64-$version.zip"; Name = 'framework-dependent'; SelfContained = 'false' }
    @{ FileName = "TeamsRelay-win-x64-self-contained-$version.zip"; Name = 'self-contained'; SelfContained = 'true' }
)

Push-Location -LiteralPath $repoRoot
try {
    foreach ($variant in $variants) {
        $publishDirectory = Join-Path $staging.FullName $variant.Name
        $buildDirectory = Join-Path $staging.FullName "build-$($variant.Name)"
        dotnet publish src/TeamsRelay.App/TeamsRelay.App.csproj -c Release -r win-x64 `
            --self-contained $variant.SelfContained --artifacts-path $buildDirectory --output $publishDirectory
        if ($LASTEXITCODE -ne 0) {
            throw "Publishing the $($variant.Name) package failed with exit code $LASTEXITCODE."
        }

        if ($SourceTag) {
            $repository = $env:GITHUB_REPOSITORY ?? 'aawhb/TeamsRelay'
            $sourceUrl = "https://github.com/$repository/tree/$([uri]::EscapeDataString($SourceTag))"
            Set-Content -LiteralPath (Join-Path $publishDirectory 'SOURCE.txt') -Value "Corresponding TeamsRelay source: $sourceUrl"
        }

        $zip = Join-Path $staging.FullName $variant.FileName
        [IO.Compression.ZipFile]::CreateFromDirectory($publishDirectory, $zip)
        $requiredEntries = @(
            'TeamsRelay.exe'
            'config.json'
            'LICENSE'
            'licenses/README.md'
            'licenses/DotNet-LICENSE.txt'
            'licenses/System.Management/THIRD-PARTY-NOTICES.txt'
        )
        if ($variant.SelfContained -eq 'true') {
            $requiredEntries += @(
                'licenses/Microsoft.NETCore.App/LICENSE.txt'
                'licenses/Microsoft.NETCore.App/THIRD-PARTY-NOTICES.txt'
                'licenses/Microsoft.WindowsDesktop.App/LICENSE.txt'
                'licenses/Microsoft.WindowsDesktop.App/WPF-THIRD-PARTY-NOTICES.txt'
                'licenses/Microsoft.WindowsDesktop.App/WindowsForms-THIRD-PARTY-NOTICES.txt'
            )
        }
        if ($SourceTag) {
            $requiredEntries += 'SOURCE.txt'
        }

        $archive = [IO.Compression.ZipFile]::OpenRead($zip)
        try {
            foreach ($name in $requiredEntries) {
                $entry = $archive.GetEntry($name)
                if ($null -eq $entry -or $entry.Length -eq 0) {
                    throw "$($variant.FileName) is missing a nonempty $name."
                }
            }
        }
        finally {
            $archive.Dispose()
        }

        $versionOutput = (& (Join-Path $publishDirectory 'TeamsRelay.exe') --version | Out-String).Trim()
        if ($LASTEXITCODE -ne 0 -or $versionOutput -cne "teamsrelay $version") {
            throw "Unexpected version output from the $($variant.Name) package: $versionOutput"
        }
    }

    foreach ($variant in $variants) {
        $zip = Join-Path $staging.FullName $variant.FileName
        Move-Item -LiteralPath $zip -Destination (Join-Path $artifacts $variant.FileName) -Force
    }
}
finally {
    Pop-Location
    $stagingRoot = (Get-Item -LiteralPath ([IO.Path]::GetTempPath())).FullName.TrimEnd('\', '/')
    $resolvedStaging = (Get-Item -LiteralPath $staging.FullName).FullName
    if ((Split-Path -Parent $resolvedStaging) -eq $stagingRoot -and
        (Split-Path -Leaf $resolvedStaging) -like 'TeamsRelay-package-*') {
        Remove-Item -LiteralPath $resolvedStaging -Recurse -Force
    }
}
