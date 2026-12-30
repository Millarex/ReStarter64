#requires -Version 7.0
#requires -PSEdition Core
param([string]$OutputPath = (Join-Path $PSScriptRoot 'artifacts/release'))
& (Join-Path $PSScriptRoot 'build-native.ps1') -OutputPath $OutputPath
