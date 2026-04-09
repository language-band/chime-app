[CmdletBinding()]
param(
  [ValidateSet('release', 'development')]
  [string]$Profile = 'release',

  [string]$Version = '1.0.0',

  [switch]$WorkspaceData,

  [switch]$ShowDebugOverlay,

  [switch]$EnableDebugDiagnostics,

  [switch]$SkipBuild,

  [switch]$SkipInstaller
)

$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Split-Path -Parent $scriptDir
$buildDir = Join-Path $repoRoot 'build\windows\x64\runner\Release'
$issPath = Join-Path $scriptDir 'Chime.iss'

if (-not (Test-Path $issPath)) {
  throw "Installer script not found: $issPath"
}

$isDevelopmentProfile = $Profile -eq 'development'
$useWorkspaceData = $isDevelopmentProfile -or $WorkspaceData.IsPresent
$showDebugOverlay = $isDevelopmentProfile -or $ShowDebugOverlay.IsPresent
$enableDebugDiagnostics = $isDevelopmentProfile -or $EnableDebugDiagnostics.IsPresent

$packageSuffix = if ($Profile -eq 'development') { 'dev' } else { 'release' }
$outputBaseFilename = "Chime_Setup_v$Version" + "_$packageSuffix"

$dartDefines = @(
  "CHIME_USE_WORKSPACE_DATA=$($useWorkspaceData.ToString().ToLowerInvariant())"
  "CHIME_SHOW_DEBUG_OVERLAY=$($showDebugOverlay.ToString().ToLowerInvariant())"
  "CHIME_ENABLE_DEBUG_DIAGNOSTICS=$($enableDebugDiagnostics.ToString().ToLowerInvariant())"
)

Write-Host "Profile: $Profile"
Write-Host "Version: $Version"
Write-Host "Workspace data: $useWorkspaceData"
Write-Host "Debug overlay: $showDebugOverlay"
Write-Host "Debug diagnostics: $enableDebugDiagnostics"

if (-not $SkipBuild) {
  $buildArgs = @(
    'build'
    'windows'
    '--release'
  )
  foreach ($define in $dartDefines) {
    $buildArgs += "--dart-define=$define"
  }

  Write-Host "Running: flutter $($buildArgs -join ' ')"
  & flutter @buildArgs
  if ($LASTEXITCODE -ne 0) {
    throw "flutter build windows failed with exit code $LASTEXITCODE"
  }
}

if (-not $SkipInstaller) {
  if (-not (Test-Path $buildDir)) {
    throw "Build output not found: $buildDir"
  }

  $isccCandidates = @(
    (Get-Command iscc -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -ErrorAction SilentlyContinue)
    'C:\Program Files (x86)\Inno Setup 6\ISCC.exe'
    'C:\Program Files\Inno Setup 6\ISCC.exe'
  ) | Where-Object { $_ } | Select-Object -Unique

  $isccPath = $isccCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1
  if (-not $isccPath) {
    throw 'ISCC.exe not found. Install Inno Setup 6 or add iscc to PATH.'
  }

  $installerArgs = @(
    "/DMyAppVersion=$Version"
    "/DMyBuildDir=$buildDir"
    "/DMyOutputBaseFilename=$outputBaseFilename"
    $issPath
  )

  Write-Host "Running: $isccPath $($installerArgs -join ' ')"
  & $isccPath @installerArgs
  if ($LASTEXITCODE -ne 0) {
    throw "ISCC failed with exit code $LASTEXITCODE"
  }
}

Write-Host 'Packaging finished.'
