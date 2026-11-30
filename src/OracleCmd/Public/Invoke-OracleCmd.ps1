function Invoke-OracleCmd {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingPlainTextForPassword', 'Password', Justification = 'Mirrors Invoke-SqlCmd -Password; the value only builds the in-memory connection string.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingUsernameAndPasswordParams', '', Justification = 'Mirrors Invoke-SqlCmd -Username/-Password; PSCredential support is planned.')]
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $HostName,

        [ValidateRange(1, 65535)]
        [int] $Port = 1521,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $ServiceName,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $Username,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $Password,

        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $Query
    )

    Import-OracleDriver

    $connectionString = "Data Source=(DESCRIPTION=(ADDRESS=(PROTOCOL=TCP)(HOST=$HostName)(PORT=$Port))(CONNECT_DATA=(SERVICE_NAME=$ServiceName)));User Id=$Username;Password=$Password;"

    $connection = [Oracle.ManagedDataAccess.Client.OracleConnection]::new($connectionString)

    try {
        $connection.Open()
        $command = $connection.CreateCommand()
        $command.CommandText = $Query
        $reader = $command.ExecuteReader()

        try {
            while ($reader.Read()) {
                $row = [ordered]@{}

                for ($i = 0; $i -lt $reader.FieldCount; $i++) {
                    $row[$reader.GetName($i)] = if ($reader.IsDBNull($i)) { $null } else { $reader.GetValue($i) }
                }

                [pscustomobject]$row
            }

            if ($reader.FieldCount -eq 0) {
                [pscustomobject]@{ RecordsAffected = $reader.RecordsAffected }
            }
        }
        finally {
            $reader.Dispose()
            $command.Dispose()
        }
    }
    finally {
        $connection.Close()
        $connection.Dispose()
    }
}
