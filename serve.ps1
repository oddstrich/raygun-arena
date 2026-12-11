$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot

foreach ($tool in @('rokit')) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "$tool is not on PATH. Install it from https://github.com/rojo-rbx/rokit"
    }
}

Write-Host '==> Installing toolchain'
rokit install
if ($LASTEXITCODE -ne 0) { throw "rokit install failed with exit code $LASTEXITCODE" }

Write-Host '==> Installing Wally packages'
wally install
if ($LASTEXITCODE -ne 0) { throw "wally install failed with exit code $LASTEXITCODE" }

Write-Host '==> Generating sourcemap'
rojo sourcemap default.project.json --output sourcemap.json
if ($LASTEXITCODE -ne 0) { throw "rojo sourcemap failed with exit code $LASTEXITCODE" }
if (-not (Test-Path sourcemap.json)) { throw 'rojo did not produce sourcemap.json' }

Write-Host '==> Writing package type exports'
wally-package-types --sourcemap sourcemap.json Packages/
if ($LASTEXITCODE -ne 0) { throw "wally-package-types failed with exit code $LASTEXITCODE" }

Write-Host '==> Starting Rojo server'
rojo serve
