param([Parameter(Mandatory=$true)][string]$MediaRoot)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$feed = Get-Content ../feed/lessons.json -Raw | ConvertFrom-Json
foreach ($lesson in $feed.lessons) {
 if (-not $lesson.practice.answer) { throw 'Missing reviewed answer' }
 foreach ($key in @($lesson.video, $lesson.audio)) {
  $file = Join-Path $MediaRoot $key
  if (!(Test-Path $file)) { throw "Missing $file" }
  npx wrangler r2 object put "colins-calculus/$key" --file $file --remote
  if ($LASTEXITCODE) { throw 'Media upload failed' }
 }
}
npx wrangler r2 object put colins-calculus/lessons.json --file ../feed/lessons.json --remote
if ($LASTEXITCODE) { throw 'Feed upload failed' }
