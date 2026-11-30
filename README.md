# OracleCmd

A **tiny** PowerShell module for running a single SQL statement against an Oracle database, in the spirit of `Invoke-Sqlcmd`.

> OracleCmd is **not** a full Oracle toolkit. It covers one job: open a connection, run one statement, return the results, close the connection. For schema management, bulk loading, transactions, or anything beyond small ad-hoc commands, use a dedicated tool such as SQL*Plus, SQLcl, or ODP.NET directly.

## Requirements

- PowerShell 7.4 or later (the Oracle driver targets .NET 8).
- Network access to your Oracle listener.
- Internet access to nuget.org the first time the Oracle driver is installed.

## Installation

```powershell
Install-Module OracleCmd
```

The module package does **not** include the Oracle driver. See [Oracle driver](#oracle-driver) below.

## Usage

```powershell
Invoke-OracleCmd -HostName 'db.example.com' -Port 1521 -ServiceName 'orcl.example.com' `
                 -Username 'app_user' -Password $pw `
                 -Query 'SELECT employee_id, first_name FROM hr.employees WHERE ROWNUM <= 5'
```

| Parameter | Required | Description |
|-----------|----------|-------------|
| `-HostName` | Yes | Database host name or IP address. |
| `-Port` | No | Listener port. Defaults to `1521`. |
| `-ServiceName` | Yes | Oracle service name. |
| `-Username` | Yes | Database user. |
| `-Password` | Yes | Database password (plain text, see [Limitations](#limitations)). |
| `-Query` | Yes | The SQL statement to run. |

The connection string is built as:

```text
Data Source=(DESCRIPTION=(ADDRESS=(PROTOCOL=TCP)(HOST=<HostName>)(PORT=<Port>))(CONNECT_DATA=(SERVICE_NAME=<ServiceName>)));User Id=<Username>;Password=<Password>;
```

### Queries

Each row is returned as a separate object, with column names as properties and database `NULL` values as `$null`. Zero rows return nothing.

```powershell
$rows = @(Invoke-OracleCmd @connection -Query 'SELECT id, status FROM orders')
$rows | Format-Table
```

### INSERT, UPDATE, DELETE

Statements that return no columns produce one object with the number of affected rows:

```powershell
Invoke-OracleCmd @connection -Query "UPDATE orders SET status = 'CLOSED' WHERE id = 42"

RecordsAffected
---------------
              1
```

DDL statements (`CREATE`, `ALTER`, `DROP`) usually report `0` or `-1`, because Oracle does not count rows for them.

### Quoting tips

- Prefer single quotes in PowerShell, so a `$` in a password or query is not expanded.
- Double an embedded single quote: `'O''Brien'`.
- Use a single-quoted here-string for multi-line SQL:

  ```powershell
  $sql = @'
  SELECT id, status
  FROM orders
  WHERE created_at > SYSDATE - 1
  '@
  ```

- Do not end plain SQL with `;`, because Oracle rejects it with `ORA-00911`. PL/SQL blocks are the exception and keep their closing `END;`.

## Behavior you should know

- **Auto-commit is on.** ODP.NET (the ADO.NET provider used here) commits each statement automatically when no transaction is open. OracleCmd never opens a transaction, so every `INSERT`, `UPDATE`, `DELETE`, or DDL statement is committed as soon as it runs. **There is no rollback.**
- **One statement per call.** Each call opens a connection, runs the statement, and closes the connection. ODP.NET connection pooling is left at its default, so repeated calls reuse pooled connections.
- **No bind parameters.** The statement is sent exactly as written. Never build `-Query` by concatenating untrusted input, because that allows SQL injection.

## Oracle driver

OracleCmd uses the **Oracle Data Provider for .NET Core** (`Oracle.ManagedDataAccess.Core`), published by Oracle on NuGet:

- Package: <https://www.nuget.org/packages/Oracle.ManagedDataAccess.Core>
- Product page: <https://www.oracle.com/database/technologies/appdev/dotnet.html>

The driver is **not bundled** with this module. It is downloaded on demand from nuget.org (pinned version `23.26.401`) and stored per user in:

| OS | Location |
|----|----------|
| Windows | `%LOCALAPPDATA%\OracleCmd\Oracle.ManagedDataAccess.Core\23.26.401\` |
| Linux | `~/.local/share/OracleCmd/Oracle.ManagedDataAccess.Core/23.26.401/` |
| macOS | `~/Library/Application Support/OracleCmd/Oracle.ManagedDataAccess.Core/23.26.401/` |

### Installing the driver

Install it explicitly:

```powershell
Install-OracleCmdDriver
```

You are shown the package source and the Oracle license, and asked to accept before anything is downloaded. For unattended installs, accept the license up front:

```powershell
Install-OracleCmdDriver -AcceptLicense
```

Use `-Force` to reinstall and `-WhatIf` to preview.

If you run `Invoke-OracleCmd` before the driver is installed, it asks whether to install it now. If you decline, or the session is non-interactive, it stops with a message asking you to run `Install-OracleCmdDriver`.

### Oracle licensing notice

`Oracle.ManagedDataAccess.Core` is owned by Oracle and licensed under the **Oracle Free Distribution, Hosting, and Use Terms and Conditions**, unless you received it under a separate Oracle license agreement. The full license text ships in the NuGet package as `LICENSE.txt`, and `Install-OracleCmdDriver` copies it next to the installed driver. By installing the driver you agree to Oracle's terms.

OracleCmd's own MIT license (see [LICENSE](LICENSE)) covers only this module's source code, not the Oracle driver.

OracleCmd is an independent project. It is not affiliated with, endorsed by, or supported by Oracle Corporation. Oracle is a registered trademark of Oracle and/or its affiliates.

## Limitations

- **Plain-text password.** `-Password` is a plain string, like `Invoke-Sqlcmd -Password`, so it can appear in shell history if typed inline. Support for `[PSCredential]` and `[SecureString]` is planned and will be added soon. Until then, keep the password in a variable, for example `$pw = Read-Host 'Oracle password'`.
- No transactions, savepoints, or rollback.
- No bind parameters, output parameters, or REF CURSOR handling.
- One statement per call. Scripts with multiple statements are not split.
- Easy Connect, TNS aliases, wallets, and TLS are not exposed as parameters.

## Development

Requires [Pester](https://pester.dev) 5 and [PSScriptAnalyzer](https://github.com/PowerShell/PSScriptAnalyzer).

```powershell
./build.ps1                  # Analyze + Test, then stage the module in ./out/OracleCmd
./build.ps1 -Task Test       # Pester tests only
./build.ps1 -Task Analyze    # PSScriptAnalyzer only
./build.ps1 -Task Clean      # Remove ./out
./build.ps1 -Task Install    # Build, then copy to the CurrentUser module folder as OracleCmd/<version>
```

`-Task Install` uses the same folder as `Install-Module -Scope CurrentUser` (`Documents\PowerShell\Modules` on Windows, `~/.local/share/powershell/Modules` on Linux and macOS). Pass `-ModulePath` to install elsewhere, and `-Force` to replace an installed copy of the same version.

Publishing builds first, then publishes only `./out/OracleCmd`, which keeps tests and repository files out of the package:

```powershell
$env:NUGET_API_KEY = '<key>'
./build.ps1 -Task Publish -WhatIf   # preview
./build.ps1 -Task Publish
```

Run `Get-Help about_OracleCmd` for the module's conceptual help.

## License

MIT for the OracleCmd source code. See [LICENSE](LICENSE). The Oracle driver is licensed separately by Oracle, as described above.
