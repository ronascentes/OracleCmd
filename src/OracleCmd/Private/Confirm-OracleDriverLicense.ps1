function Confirm-OracleDriverLicense {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidShouldContinueWithoutForce', '', Justification = 'Private helper; callers bypass the prompt with Install-OracleCmdDriver -AcceptLicense.')]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Reason
    )

    $message = @(
        $Reason
        ''
        "Package: $script:OracleDriverPackage $script:OracleDriverVersion"
        "Source:  https://www.nuget.org/packages/$script:OracleDriverPackage/$script:OracleDriverVersion"
        'License: Oracle Free Distribution, Hosting, and Use Terms and Conditions (LICENSE.txt in the package)'
        ''
        'Download the driver and accept the Oracle license?'
    ) -join [Environment]::NewLine

    try {
        $PSCmdlet.ShouldContinue($message, 'Oracle driver license')
    }
    catch [System.Management.Automation.PSInvalidOperationException] {
        $false
    }
}
