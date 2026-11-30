function Get-OracleDriverPath {
    [CmdletBinding()]
    [OutputType([string])]
    param()

    $root = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'OracleCmd'
    Join-Path $root $script:OracleDriverPackage $script:OracleDriverVersion 'Oracle.ManagedDataAccess.dll'
}
