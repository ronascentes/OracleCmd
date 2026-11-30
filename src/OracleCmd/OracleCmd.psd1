@{
    RootModule           = 'OracleCmd.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = 'ddd1877a-ef96-4daf-8482-244bfa017d75'
    Author               = 'Rodrigo N. Silva'
    Copyright            = '(c) 2026 Rodrigo N. Silva. All rights reserved.'
    Description          = 'A tiny module that runs a single SQL statement against an Oracle database, similar to Invoke-Sqlcmd. Not a full Oracle toolkit. The Oracle driver (Oracle.ManagedDataAccess.Core) is downloaded on demand and is not bundled.'
    PowerShellVersion    = '7.4'
    CompatiblePSEditions = @('Core')
    FunctionsToExport    = @('Install-OracleCmdDriver', 'Invoke-OracleCmd')
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @()
    PrivateData          = @{
        PSData = @{
            Tags         = @('Oracle', 'ODP.NET', 'SQL', 'Database', 'Query')
            ReleaseNotes = 'Initial release.'
        }
    }
}
