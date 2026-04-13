param(
  [switch]$DryRun
)

$ErrorActionPreference = "Stop"

function Remove-DirIfExists($path) {
  if (Test-Path $path) {
    if ($DryRun) {
      Write-Host "[dry-run] remove $path"
    } else {
      Write-Host "remove $path"
      Remove-Item -Recurse -Force $path
    }
  }
}

Set-Location -Path (Split-Path -Parent $PSScriptRoot)

# Keep release artifacts in dist/
New-Item -ItemType Directory -Force -Path "dist" | Out-Null

Remove-DirIfExists "mobile"
Remove-DirIfExists "__MACOSX"
Remove-DirIfExists "design-vibe-4"
Remove-DirIfExists "design-vibe-5"
Remove-DirIfExists "build"

Write-Host "Done."


