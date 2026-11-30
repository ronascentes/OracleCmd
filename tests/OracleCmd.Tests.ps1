#Requires -Version 7.4

BeforeAll {
    $script:moduleRoot = Join-Path $PSScriptRoot '..' 'src' 'OracleCmd'
    Get-Module OracleCmd | Remove-Module -Force
    Import-Module (Join-Path $script:moduleRoot 'OracleCmd.psd1') -Force
}

Describe 'OracleCmd module' {
    It 'has a valid manifest' {
        (Test-ModuleManifest (Join-Path $script:moduleRoot 'OracleCmd.psd1') -ErrorAction Stop).Name | Should -Be 'OracleCmd'
    }

    It 'exports only the public commands' {
        (Get-Command -Module OracleCmd).Name | Sort-Object | Should -Be @('Install-OracleCmdDriver', 'Invoke-OracleCmd')
    }

    It 'does not ship the Oracle driver in the module folder' {
        Get-ChildItem -LiteralPath $script:moduleRoot -Recurse -Filter '*.dll' | Should -BeNullOrEmpty
    }
}

Describe 'Install-OracleCmdDriver' {
    BeforeAll {
        $packageRoot = Join-Path $TestDrive 'package'
        New-Item -ItemType Directory -Path (Join-Path $packageRoot 'lib' 'net8.0') -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $packageRoot 'lib' 'net8.0' 'Oracle.ManagedDataAccess.dll') -Value 'fake driver'
        Set-Content -LiteralPath (Join-Path $packageRoot 'LICENSE.txt') -Value 'Oracle license'
        Compress-Archive -Path (Join-Path $packageRoot '*') -DestinationPath (Join-Path $TestDrive 'fake.zip')
    }

    BeforeEach {
        $script:driverPath = Join-Path $TestDrive ([guid]::NewGuid().ToString('N')) 'Oracle.ManagedDataAccess.dll'
        Mock Get-OracleDriverPath { $script:driverPath } -ModuleName OracleCmd
        Mock Invoke-WebRequest { Copy-Item -LiteralPath (Join-Path $TestDrive 'fake.zip') -Destination $OutFile } -ModuleName OracleCmd
    }

    It 'downloads the pinned package from nuget.org and installs the driver and license' {
        $result = Install-OracleCmdDriver -AcceptLicense -Confirm:$false

        $result.FullName | Should -Be $script:driverPath
        Join-Path (Split-Path $script:driverPath -Parent) 'LICENSE.txt' | Should -Exist
        Should -Invoke Invoke-WebRequest -ModuleName OracleCmd -Times 1 -Exactly -ParameterFilter {
            $Uri -eq 'https://www.nuget.org/api/v2/package/Oracle.ManagedDataAccess.Core/23.26.401'
        }
    }

    It 'does not download when the license is declined' {
        Mock Confirm-OracleDriverLicense { $false } -ModuleName OracleCmd

        { Install-OracleCmdDriver -Confirm:$false } | Should -Throw '*license was not accepted*'
        Should -Invoke Invoke-WebRequest -ModuleName OracleCmd -Times 0 -Exactly
        $script:driverPath | Should -Not -Exist
    }

    It 'does not download with -WhatIf' {
        Install-OracleCmdDriver -AcceptLicense -WhatIf

        Should -Invoke Invoke-WebRequest -ModuleName OracleCmd -Times 0 -Exactly
    }

    It 'skips the download when the driver is already installed' {
        New-Item -ItemType File -Path $script:driverPath -Force | Out-Null

        Install-OracleCmdDriver -AcceptLicense -Confirm:$false | Out-Null

        Should -Invoke Invoke-WebRequest -ModuleName OracleCmd -Times 0 -Exactly
    }
}

Describe 'Invoke-OracleCmd' {
    BeforeAll {
        $script:connection = @{
            HostName    = 'db.example.test'
            ServiceName = 'orcl.example.test'
            Username    = 'user'
            Password    = 'secret'
        }
    }

    It 'stops with guidance when the driver is missing and installation is declined' -Skip:([bool]('Oracle.ManagedDataAccess.Client.OracleConnection' -as [type])) {
        Mock Get-OracleDriverPath { Join-Path $TestDrive 'missing' 'Oracle.ManagedDataAccess.dll' } -ModuleName OracleCmd
        Mock Confirm-OracleDriverLicense { $false } -ModuleName OracleCmd
        Mock Install-OracleCmdDriver {} -ModuleName OracleCmd

        { Invoke-OracleCmd @script:connection -Query 'SELECT 1 FROM dual' } | Should -Throw '*Run Install-OracleCmdDriver*'
        Should -Invoke Install-OracleCmdDriver -ModuleName OracleCmd -Times 0 -Exactly
    }

    It 'requires HostName, ServiceName, Username, Password and Query' {
        $parameters = (Get-Command Invoke-OracleCmd).Parameters

        foreach ($name in 'HostName', 'ServiceName', 'Username', 'Password', 'Query') {
            $parameters[$name].Attributes.Where({ $_ -is [Parameter] }).Mandatory | Should -BeTrue
        }

        $parameters['Port'].Attributes.Where({ $_ -is [Parameter] }).Mandatory | Should -BeFalse
    }
}
