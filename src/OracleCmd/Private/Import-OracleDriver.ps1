function Import-OracleDriver {
    [CmdletBinding()]
    param()

    if ('Oracle.ManagedDataAccess.Client.OracleConnection' -as [type]) {
        return
    }

    $driverPath = Get-OracleDriverPath

    if (-not (Test-Path -LiteralPath $driverPath)) {
        $reason = "Invoke-OracleCmd requires the Oracle driver, which is not installed."

        if (-not (Confirm-OracleDriverLicense -Reason $reason)) {
            throw "The Oracle driver ($script:OracleDriverPackage $script:OracleDriverVersion) is not installed. Run Install-OracleCmdDriver to install it."
        }

        Install-OracleCmdDriver -AcceptLicense -Confirm:$false | Out-Null
    }

    Add-Type -LiteralPath $driverPath
}
