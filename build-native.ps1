#requires -Version 7.0
#requires -PSEdition Core
param([string]$OutputPath = (Join-Path $PSScriptRoot 'artifacts/release'))
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'ReStarter64 requires Windows x64.' }
$locator = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
if (!(Test-Path -LiteralPath $locator)) { throw 'Install Visual Studio Build Tools with Desktop development with C++.' }
$vs = & $locator -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 Microsoft.Component.MSBuild -property installationPath
if (!$vs) { throw 'Install MSBuild and MSVC x64/x86 tools with the Desktop development with C++ workload.' }
$obj = Join-Path $PSScriptRoot 'artifacts/obj'
$symbols = Join-Path $PSScriptRoot 'artifacts/symbols'
$OutputPath = [IO.Path]::GetFullPath($OutputPath)
New-Item -ItemType Directory -Force -Path $obj,$symbols,$OutputPath | Out-Null
$msbuild=Join-Path $vs 'MSBuild/Current/Bin/MSBuild.exe'
& $msbuild (Join-Path $PSScriptRoot 'native/ReStarter64.vcxproj') /nologo /nr:false /m:1 /v:minimal /p:Configuration=Release /p:Platform=x64 /p:PreferredToolArchitecture=x64 "/p:NativeOutput=$obj"
if($LASTEXITCODE){throw "Native build failed: $LASTEXITCODE"}
Copy-Item -LiteralPath (Join-Path $obj 'ReStarter64.pdb') -Destination $symbols -Force
Copy-Item -LiteralPath (Join-Path $obj 'ReStarter64.exe') -Destination $OutputPath -Force
Write-Host "ReStarter64: $(Join-Path $OutputPath 'ReStarter64.exe')"
