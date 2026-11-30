function Install-OracleCmdDriver {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType([System.IO.FileInfo])]
    param(
        [switch] $AcceptLicense,

        [switch] $Force
    )

    $driverPath = Get-OracleDriverPath

    if ((Test-Path -LiteralPath $driverPath) -and -not $Force) {
        Write-Verbose "The Oracle driver is already installed at '$driverPath'."
        return Get-Item -LiteralPath $driverPath
    }

    if (-not $PSCmdlet.ShouldProcess($driverPath, "Download and install $script:OracleDriverPackage $script:OracleDriverVersion")) {
        return
    }

    if (-not $AcceptLicense -and -not (Confirm-OracleDriverLicense -Reason 'Installing the Oracle driver used by Invoke-OracleCmd.')) {
        throw 'The Oracle license was not accepted. The driver was not installed.'
    }

    $packageUrl = "https://www.nuget.org/api/v2/package/$script:OracleDriverPackage/$script:OracleDriverVersion"
    $staging = Join-Path ([IO.Path]::GetTempPath()) "OracleCmd-$([guid]::NewGuid().ToString('N'))"
    $packageFile = Join-Path $staging 'package.zip'
    $packageDirectory = Join-Path $staging 'package'

    New-Item -ItemType Directory -Path $staging -Force | Out-Null

    try {
        Write-Verbose "Downloading $packageUrl"
        Invoke-WebRequest -Uri $packageUrl -OutFile $packageFile
        Expand-Archive -LiteralPath $packageFile -DestinationPath $packageDirectory -Force

        $packagedDriver = Join-Path $packageDirectory 'lib' 'net8.0' 'Oracle.ManagedDataAccess.dll'

        if (-not (Test-Path -LiteralPath $packagedDriver)) {
            throw "The package does not contain lib/net8.0/Oracle.ManagedDataAccess.dll."
        }

        $destination = Split-Path -Path $driverPath -Parent
        New-Item -ItemType Directory -Path $destination -Force | Out-Null
        Copy-Item -LiteralPath $packagedDriver -Destination $driverPath -Force

        $packagedLicense = Join-Path $packageDirectory 'LICENSE.txt'

        if (Test-Path -LiteralPath $packagedLicense) {
            Copy-Item -LiteralPath $packagedLicense -Destination $destination -Force
        }

        Write-Verbose "Installed the Oracle driver at '$driverPath'."
        Get-Item -LiteralPath $driverPath
    }
    finally {
        Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue
    }
}
