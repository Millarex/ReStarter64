#requires -Version 7.0
#requires -PSEdition Core
param([string]$OutputPath = (Join-Path $PSScriptRoot 'artifacts/release'))
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'ReStarter64 requires Windows x64.' }
$locator = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
if (!(Test-Path -LiteralPath $locator)) { throw 'Install Visual Studio Build Tools 2022 with Desktop development with C++.' }
$vs = & $locator -latest -products '*' -version '[17.0,18.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 Microsoft.Component.MSBuild -property installationPath
if (!$vs) { throw 'MSVC v143 Build Tools are required.' }
$vc = Get-ChildItem -LiteralPath (Join-Path $vs 'VC/Tools/MSVC') -Directory |
    Where-Object { [version]$_.Name -ge [version]'14.30' -and [version]$_.Name -lt [version]'14.50' } |
    Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1 -ExpandProperty FullName
if (!$vc) { throw 'Install the MSVC v143 toolset.' }
$sdk = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits/10'
$version = '10.0.22621.0'
if (!(Test-Path -LiteralPath (Join-Path $sdk "Include/$version/um/Windows.h"))) {
    throw "Install Windows SDK $version."
}
$obj = Join-Path $PSScriptRoot 'artifacts/obj'
$symbols = Join-Path $PSScriptRoot 'artifacts/symbols'
$OutputPath = [IO.Path]::GetFullPath($OutputPath)
New-Item -ItemType Directory -Force -Path $obj,$symbols,$OutputPath | Out-Null
$msbuild=Join-Path $vs 'MSBuild/Current/Bin/MSBuild.exe'
& $msbuild (Join-Path $PSScriptRoot 'native/ReStarter64.vcxproj') /nologo /nr:false /m:1 /v:minimal /p:Configuration=Release /p:Platform=x64 /p:PreferredToolArchitecture=x64 "/p:VCToolsVersion=$([IO.Path]::GetFileName($vc))" "/p:NativeOutput=$obj"
if($LASTEXITCODE){throw "Native build failed: $LASTEXITCODE"}
Copy-Item -LiteralPath (Join-Path $obj 'ReStarter64.pdb') -Destination $symbols -Force
Copy-Item -LiteralPath (Join-Path $obj 'ReStarter64.exe') -Destination $OutputPath -Force
Write-Host "ReStarter64: $(Join-Path $OutputPath 'ReStarter64.exe')"
