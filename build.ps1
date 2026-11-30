#Requires -Version 7.4

<#
.SYNOPSIS
    Tests, analyzes, packages, and publishes the OracleCmd module.

.DESCRIPTION
    Build   Runs Analyze and Test, then copies the module to ./out/OracleCmd.
    Test    Runs the Pester tests in ./tests.
    Analyze Runs PSScriptAnalyzer against ./src/OracleCmd.
    Clean   Removes ./out.
    Install Runs Build, then copies ./out/OracleCmd to
            <ModulePath>/OracleCmd/<ModuleVersion>. Use -Force to replace an
            existing installation of the same version.

.PARAMETER ModulePath
    Install destination. Defaults to the PowerShell 7 CurrentUser module
    folder, the same one Install-Module -Scope CurrentUser uses:
    Documents\PowerShell\Modules on Windows and
    ~/.local/share/powershell/Modules on Linux and macOS.
    Publish Runs Build, then publishes ./out/OracleCmd to the PowerShell
            Gallery using the NUGET_API_KEY environment variable.

.EXAMPLE
    ./build.ps1

.EXAMPLE
    ./build.ps1 -Task Install -Force

.EXAMPLE
    ./build.ps1 -Task Publish -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('Build', 'Test', 'Analyze', 'Clean', 'Install', 'Publish')]
    [string] $Task = 'Build',

    [string] $ModulePath = $(
        if ($IsWindows) { Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell' 'Modules' }
        else { Join-Path $HOME '.local' 'share' 'powershell' 'Modules' }
    ),

    [switch] $Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$WhatIfPreference = $false

$moduleName = 'OracleCmd'
$sourcePath = Join-Path $PSScriptRoot 'src' $moduleName
$testsPath = Join-Path $PSScriptRoot 'tests'
$outputRoot = Join-Path $PSScriptRoot 'out'
$outputPath = Join-Path $outputRoot $moduleName

function Invoke-Clean {
    if (Test-Path -LiteralPath $outputRoot) {
        Remove-Item -LiteralPath $outputRoot -Recurse -Force
    }
}

function Invoke-Analyze {
    Import-Module PSScriptAnalyzer -ErrorAction Stop

    $findings = @(Invoke-ScriptAnalyzer -Path $sourcePath -Recurse -Severity Warning, Error)

    if ($findings.Count -gt 0) {
        $findings | Format-Table -AutoSize | Out-String | Write-Host
        throw "PSScriptAnalyzer reported $($findings.Count) finding(s)."
    }
}

function Invoke-Test {
    & (Join-Path $PSHOME 'pwsh') -NoProfile -NonInteractive -Command {
        param($Path)

        Import-Module Pester -MinimumVersion 5.0 -ErrorAction Stop

        $configuration = New-PesterConfiguration
        $configuration.Run.Path = $Path
        $configuration.Run.Exit = $true
        $configuration.Output.Verbosity = 'Detailed'

        Invoke-Pester -Configuration $configuration
    } -args $testsPath

    if ($LASTEXITCODE -ne 0) {
        throw "Tests failed (exit code $LASTEXITCODE)."
    }
}

function Invoke-Build {
    Invoke-Analyze
    Invoke-Test
    Invoke-Clean

    New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
    Copy-Item -LiteralPath $sourcePath -Destination $outputPath -Recurse

    $manifest = Test-ModuleManifest -Path (Join-Path $outputPath "$moduleName.psd1")
    Write-Host "Built $moduleName $($manifest.Version) at '$outputPath'."
}

function Invoke-Install {
    Invoke-Build

    $version = (Import-PowerShellDataFile -LiteralPath (Join-Path $outputPath "$moduleName.psd1")).ModuleVersion
    $destination = Join-Path $ModulePath $moduleName $version

    if ((Test-Path -LiteralPath $destination) -and -not $Force) {
        throw "$moduleName $version is already installed at '$destination'. Use -Force to replace it."
    }

    if (-not $PSCmdlet.ShouldProcess($destination, "Install $moduleName $version")) {
        return
    }

    if (Test-Path -LiteralPath $destination) {
        Remove-Item -LiteralPath $destination -Recurse -Force
    }

    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    Copy-Item -Path (Join-Path $outputPath '*') -Destination $destination -Recurse

    $onModulePath = ($env:PSModulePath -split [IO.Path]::PathSeparator) -contains $ModulePath.TrimEnd('\', '/')

    if (-not $onModulePath) {
        Write-Warning "'$ModulePath' is not in PSModulePath, so Import-Module $moduleName will not find it by name."
    }

    Write-Host "Installed $moduleName $version at '$destination'."
}

function Invoke-Publish {
    if (-not $env:NUGET_API_KEY) {
        throw 'Set the NUGET_API_KEY environment variable before publishing.'
    }

    Invoke-Build

    if ($PSCmdlet.ShouldProcess($outputPath, 'Publish to the PowerShell Gallery')) {
        Publish-Module -Path $outputPath -NuGetApiKey $env:NUGET_API_KEY
    }
}

& "Invoke-$Task"
