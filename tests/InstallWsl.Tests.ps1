# Exercise the Install WSL menu action without loading the interactive debloater.
$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot '../Windows 11 Debloater.ps1'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($source, [ref]$tokens, [ref]$errors)
if ($errors) { throw ($errors -join [Environment]::NewLine) }
foreach ($name in 'EnsureWslConfiguration', 'InstallWsl', 'GetWslDistributionName') {
    $function = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $name }, $true)
    . ([scriptblock]::Create($function.Extent.Text))
}
function SelectWslFirewallRules { 'fixture' }
function PrintBlock {}
function AwaitKeyPress {}
function wsl.exe { throw 'Unexpected WSL command' }
function InvokeWsl { throw 'Unexpected WSL command' }
function TestWslDistributionInstalled { $true }
function EnsureWslKeepAliveTask { param([switch]$verifyStart) }
function EnsureWslFirewallRules {}

$fixture = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
$previousProfile = $env:USERPROFILE
try {
    [void][IO.Directory]::CreateDirectory($fixture)
    $env:USERPROFILE = $fixture
    $path = Join-Path $fixture '.wslconfig'
    $managed = @('[wsl2]', 'networkingMode=mirrored', 'vmIdleTimeout=86400000')
    $experimental = @('[experimental]', 'hostAddressLoopback=true')
    $cases = @(
        @{ Before = $null; After = $managed + '' + $experimental }
        @{ Before = $managed; After = $managed + '' + $experimental }
        @{ Before = @('[experimental]', 'sparseVhd=true', '[other]', 'hostAddressLoopback=false') + $managed
           After = @('[experimental]', 'sparseVhd=true', 'hostAddressLoopback=true', '[other]', 'hostAddressLoopback=false') + $managed }
        @{ Before = $managed + '[Experimental] # café' + ' HostAddressLoopback = false # local' + 'hostAddressLoopback=false'
           After = $managed + '[Experimental] # café' + ' HostAddressLoopback = true # local' }
    )
    foreach ($case in $cases) {
        if ($null -ne $case.Before) { [IO.File]::WriteAllLines($path, [string[]]$case.Before) }
        $messages = InstallWsl 6>&1 | Out-String
        if ($messages -notmatch 'run wsl --shutdown manually') { throw 'Missing restart notice' }
        if (([IO.File]::ReadAllLines($path) -join "`n") -cne ($case.After -join "`n")) { throw "Unexpected config: $([IO.File]::ReadAllText($path))" }
        $mtime = [IO.File]::GetLastWriteTimeUtc($path)
        $messages = InstallWsl 6>&1 | Out-String
        if ($messages -match 'run wsl --shutdown manually' -or [IO.File]::GetLastWriteTimeUtc($path) -ne $mtime) { throw 'Rerun modified configuration' }
    }
    'Passed 4 Install WSL fixtures and their reruns.'
} finally {
    $env:USERPROFILE = $previousProfile
    if (Test-Path -LiteralPath $fixture) { Remove-Item -LiteralPath $fixture -Recurse -Force }
}
