param([switch]$Manual)

$ErrorActionPreference = 'Stop'
$repositoryFile = Join-Path $PSScriptRoot 'release-repo.txt'
$versionFile = Join-Path $PSScriptRoot 'installed-version.txt'
$versionPattern = '^\d{1,4}\.\d{1,4}(?:\.\d{1,4})?(?:\.\d{1,4})?$'
$downloadDirectory = $null

try {
    if (!(Test-Path -LiteralPath $repositoryFile -PathType Leaf)) {
        if ($Manual) { Write-Host 'GitHub updates are not configured for this build.' }
        exit 0
    }
    $repository = (Get-Content -LiteralPath $repositoryFile -Raw).Trim()
    if ($repository -notmatch '^[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9_.-]+$' -or
        ($repository.Split('/')[1] -in '.', '..')) {
        throw 'The GitHub repository setting must be owner/repo.'
    }

    $currentText = (Get-Content -LiteralPath $versionFile -Raw).Trim()
    if ($currentText -notmatch $versionPattern) {
        throw 'The installed version is invalid.'
    }
    $current = [version]$currentText
    $cache = Join-Path $env:LOCALAPPDATA 'UxPlay'
    $stamp = Join-Path $cache ("checked-" + $repository.Replace('/', '_') + "-$currentText")
    if (!$Manual -and (Test-Path -LiteralPath $stamp -PathType Leaf) -and
        (Get-Item -LiteralPath $stamp).LastWriteTimeUtc -gt [datetime]::UtcNow.AddHours(-24)) {
        Write-Host '[Update] Already checked within 24 hours.'
        exit 0
    }
    Write-Host '[Update] Checking GitHub for a new release...'
    $timer = [Diagnostics.Stopwatch]::StartNew()
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $headers = @{
        Accept = 'application/vnd.github+json'
        'User-Agent' = 'UxPlay-Windows-Updater'
    }
    $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$repository/releases/latest" -Headers $headers -TimeoutSec 5
    $versionText = $release.tag_name -creplace '^v', ''
    Write-Host "[Update] GitHub replied in $($timer.ElapsedMilliseconds) ms."
    try {
        [IO.Directory]::CreateDirectory($cache) | Out-Null
        [IO.File]::WriteAllText($stamp, '')
    } catch {
        Write-Warning 'Could not save the update check time.'
    }
    if ($versionText -notmatch $versionPattern -or $release.draft -or $release.prerelease) {
        if ($Manual) { Write-Host 'No compatible stable GitHub release found.' }
        exit 0
    }

    $assetName = 'UxPlay.exe'
    $assetUrl = "https://github.com/$repository/releases/download/$($release.tag_name)/$assetName"
    $assets = @($release.assets | Where-Object {
        $_.name -ceq $assetName -and $_.browser_download_url -ceq $assetUrl -and
        $_.state -eq 'uploaded' -and $_.size -gt 0 -and $_.digest -match '^sha256:[0-9a-f]{64}$'
    })
    $normalizedCurrent = [version]::new($current.Major, $current.Minor, [Math]::Max(0, $current.Build), [Math]::Max(0, $current.Revision))
    $latest = [version]$versionText
    $normalizedLatest = [version]::new($latest.Major, $latest.Minor, [Math]::Max(0, $latest.Build), [Math]::Max(0, $latest.Revision))
    if ($assets.Count -ne 1 -or $normalizedLatest -le $normalizedCurrent) {
        if ($Manual) { Write-Host "No newer compatible Setup found. Installed version: $currentText." }
        exit 0
    }

    Write-Host "UxPlay $versionText is available on GitHub (installed: $currentText)."
    if ((Read-Host 'Download and open Setup now? [y/N]') -notmatch '^y(?:es)?$') { exit 0 }

    $installerPath = Join-Path $PSScriptRoot 'Uninstall.exe'
    if (!(Test-Path -LiteralPath $installerPath -PathType Leaf)) {
        throw 'Setup updates are supported for installed copies only.'
    }
    $receiver = Join-Path $PSScriptRoot 'build\uxplay.exe'
    if (Get-Process uxplay -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $receiver }) {
        throw 'Close the running UxPlay receiver before installing the update.'
    }

    $downloadDirectory = Join-Path ([IO.Path]::GetTempPath()) ("UxPlay-update-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $downloadDirectory | Out-Null
    $setup = Join-Path $downloadDirectory $assetName
    Write-Host "[Update] Downloading $assetName..."
    Invoke-WebRequest -UseBasicParsing -Uri $assetUrl -OutFile $setup -TimeoutSec 300
    Write-Host '[Update] Checking installer size and SHA-256...'
    if ((Get-Item -LiteralPath $setup).Length -ne $assets[0].size -or
        (Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash -ne $assets[0].digest.Substring(7)) {
        throw 'The downloaded Setup does not match the GitHub Release SHA-256 or file size.'
    }

    Write-Host '[Update] Opening Setup and waiting for it to finish...'
    $process = Start-Process -FilePath $setup -ArgumentList "/D=$PSScriptRoot" -Verb RunAs -PassThru
    $process.WaitForExit()
    Remove-Item -LiteralPath $setup
    Remove-Item -LiteralPath $downloadDirectory
    $downloadDirectory = $null
    if ($process.ExitCode -ne 0) { throw "Setup exited with code $($process.ExitCode)." }
    exit 20
} catch {
    if ($downloadDirectory) {
        if ($setup -and (Test-Path -LiteralPath $setup)) { Remove-Item -LiteralPath $setup }
        Remove-Item -LiteralPath $downloadDirectory
    }
    Write-Warning "UxPlay update check could not finish. $($_.Exception.Message)"
    exit 1
}
