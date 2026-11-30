#Requires -Version 7.4

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:OracleDriverPackage = 'Oracle.ManagedDataAccess.Core'
$script:OracleDriverVersion = '23.26.401'

foreach ($directory in 'Private', 'Public') {
    Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot $directory) -Filter '*.ps1' -File |
        Sort-Object Name |
        ForEach-Object { . $_.FullName }
}

Export-ModuleMember -Function 'Install-OracleCmdDriver', 'Invoke-OracleCmd'
