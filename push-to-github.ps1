param([string]$Repo = 'https://github.com/MikeGyver-SME/colins-calculus.git', [string]$Tag = 'v1.0.1')
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
function GitRun { & git @args; if ($LASTEXITCODE) { throw 'Git command failed' } }
if (!(Test-Path .git)) { throw 'Copy this update into your existing Git checkout first (preserve .git).' }
GitRun add .
GitRun commit -m "Release $Tag"
GitRun push -u origin HEAD:main
Write-Host "Open GitHub Actions and run Colins Calculus iOS manually. Check upload for TestFlight."
