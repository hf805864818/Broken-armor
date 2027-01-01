# M0 bootstrap：flutter create → 覆盖 staging 源码 → 语料 → pub get → gen-l10n → analyze
# 用法（在 ai-jailbreak-reader 目录下）：
#   pwsh -File _stage\tools\bootstrap.ps1 [-SkipCreate] [-Corpus]
param(
  [switch]$SkipCreate,
  [switch]$Corpus,
  [switch]$ReadOnlyAnalyze
)
$ErrorActionPreference = 'Stop'
$env:PYTHONIOENCODING = 'utf-8'

$root   = 'C:\Users\Administrator\.dsh\profiles\desktop\ai-jailbreak-reader'
$stage  = Join-Path $root '_stage'
$app    = Join-Path $root 'prompt_vault'
$flutter = 'C:\dev\flutter\bin\flutter.bat'

function Step($name) { Write-Host "`n=== $name" -ForegroundColor Cyan }
function Run($desc, [scriptblock]$b) {
  Write-Host "--- $desc"
  $global:LASTEXITCODE = 0
  & $b
  $code = $LASTEXITCODE
  Write-Host "    exit=$code"
  return $code
}

if (-not (Test-Path $flutter)) { Write-Host "MISSING SDK: $flutter" -ForegroundColor Red; exit 2 }

if (-not $SkipCreate) {
  Step 'flutter create'
  if (Test-Path $app) { Write-Host "    $app 已存在，先删除旧工程" ; Remove-Item $app -Recurse -Force }
  Push-Location $root
  & $flutter create --org com.b1nary --project-name prompt_vault --platforms=ios,android prompt_vault
  $code = $LASTEXITCODE
  Pop-Location
  Write-Host "    exit=$code"
  if ($code -ne 0) { exit $code }
}

Step '覆盖 lib / 配置'
Copy-Item (Join-Path $stage 'lib\*') (Join-Path $app 'lib') -Recurse -Force
foreach ($f in 'pubspec.yaml', 'l10n.yaml', 'analysis_options.yaml') {
  Copy-Item (Join-Path $stage $f) (Join-Path $app $f) -Force
  Write-Host "    copied $f"
}
Copy-Item (Join-Path $stage 'tools') (Join-Path $app 'tools') -Recurse -Force -ErrorAction SilentlyContinue

Step 'assets/corpus'
$assetDir = Join-Path $app 'assets\corpus'
New-Item -ItemType Directory -Force -Path $assetDir | Out-Null
if ($Corpus) {
  $src = Join-Path $root 'corpus-real\TheBigPromptLibrary'
  $n = 0
  Get-ChildItem $src -Recurse -File -Filter *.md | ForEach-Object {
    Copy-Item $_.FullName (Join-Path $assetDir $_.Name) -Force; $n++
  }
  Write-Host "    corpus md copied: $n"
} else {
  Write-Host "    corpus 目录已建（未复制语料，加 -Corpus 才复制）"
}
Write-Host "    files: " + (Get-ChildItem $assetDir -File -Recurse).Count

Step 'flutter pub get'
Push-Location $app
& $flutter pub get
Write-Host "    exit=$LASTEXITCODE"

Step 'flutter gen-l10n'
& $flutter gen-l10n
Write-Host "    exit=$LASTEXITCODE"
Write-Host "    gen files: " (Get-ChildItem (Join-Path $app 'lib\l10n\gen') -File -ErrorAction SilentlyContinue | Select-Object -Expand Name) -Separator ' '

if (-not $ReadOnlyAnalyze) {
  Step 'flutter analyze'
  & $flutter analyze --fatal-infos
  Write-Host "    exit=$LASTEXITCODE"
}

Pop-Location
Step 'DONE'
Write-Host "app = $app"
