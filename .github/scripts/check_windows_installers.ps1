# Installs the bridge with install.ps1 and with the npm launcher on a Windows
# machine that is thrown away afterwards, in the PowerShell that runs this file,
# and starts the bridge with the command each of them printed.
$ErrorActionPreference = 'Stop'

$repo = Resolve-Path "$PSScriptRoot/../.."
$installer = "$repo/install.ps1"
$shell = (Get-Process -Id $PID).Path
$node = (Get-Command node).Source
$userPath = [Environment]::GetEnvironmentVariable('PATH', 'User')

function Assert-That([bool]$Condition, [string]$Claim) {
    if (-not $Condition) { throw "Not true: $Claim" }
    Write-Host "ok: $Claim"
}

# Runs a program, shows its output, and returns it as plain ASCII lines.
function Invoke-Program([string]$Program, [string[]]$Arguments) {
    $ErrorActionPreference = 'Continue'  # 5.1 turns stderr output into errors
    $lines = & $Program @Arguments 2>&1 | ForEach-Object { "$_" -replace '[^\x20-\x7e]', '' }
    $lines | ForEach-Object { Write-Host "    $_" }
    Assert-That ($LASTEXITCODE -eq 0) "$Program ended with 0"
    return $lines
}

function Invoke-Session([string]$Command) {
    return Invoke-Program $shell @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', $Command)
}

# The PATH a new terminal window would get.
function Use-NewTerminal {
    $env:PATH = [Environment]::GetEnvironmentVariable('PATH', 'Machine') + ';' +
        [Environment]::GetEnvironmentVariable('PATH', 'User')
}

function Use-NewProfile([string]$Name) {
    Write-Host "`n== $Name"
    [Environment]::SetEnvironmentVariable('PATH', $userPath, 'User')
    $env:LOCALAPPDATA = Join-Path ([IO.Path]::GetTempPath()) "sesori-$([Guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory $env:LOCALAPPDATA | Out-Null
    Use-NewTerminal
}

# Makes writing the user PATH fail, or work again.
function Set-PathWritable([bool]$Writable) {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey(
        'Environment', 'ReadWriteSubTree', [Security.AccessControl.RegistryRights]'ReadPermissions, ChangePermissions')
    $acl = $key.GetAccessControl()
    $user = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $rule = New-Object Security.AccessControl.RegistryAccessRule($user, 'SetValue', 'Deny')
    if ($Writable) { [void]$acl.RemoveAccessRule($rule) } else { $acl.AddAccessRule($rule) }
    $key.SetAccessControl($acl)
    $key.Close()
}

function Get-PrintedCommand([string[]]$Lines) {
    return $Lines | ForEach-Object { $_.Trim(' ', '|') } |
        Where-Object { $_ -match '^(& )?\S*sesori-bridge(\.exe)?[''"]?$' } | Select-Object -Last 1
}

function Assert-Starts([string]$Command) {
    $version = (Get-Content -Raw "$env:LOCALAPPDATA/sesori/.managed-runtime.json" | ConvertFrom-Json).version
    $output = Invoke-Session "$Command --version"
    Assert-That (($output -join "`n") -match [regex]::Escape($version)) "'$Command --version' says $version"
}

function Assert-OnUserPath {
    $entries = [Environment]::GetEnvironmentVariable('PATH', 'User') -split ';'
    Assert-That (@($entries | Where-Object { $_ -eq "$env:LOCALAPPDATA\sesori\bin" }).Count -eq 1) 'the user PATH names the bridge once'
}

# What `irm ... | iex` does with the text it downloaded.
$paste = "Invoke-Expression (Get-Content -Raw -Encoding UTF8 '$installer')"

Use-NewProfile 'install.ps1, pasted into a window'
$output = Invoke-Session "$paste; sesori-bridge --version"
Assert-That ((Get-PrintedCommand $output) -eq 'sesori-bridge') 'the box prints sesori-bridge'
Assert-OnUserPath
Use-NewTerminal
Assert-Starts (Get-PrintedCommand $output)

# The npm package carries the same files, so the one just installed stands in.
$packages = Join-Path ([IO.Path]::GetTempPath()) "npm-$([Guid]::NewGuid().ToString('N'))/node_modules/@sesori"
New-Item -ItemType Directory $packages | Out-Null
Copy-Item -Recurse "$repo/bridge/app/npm/sesori-bridge" "$packages/bridge"
Copy-Item -Recurse "$repo/bridge/app/npm/sesori-bridge-win32-x64" "$packages/bridge-win32-x64"
New-Item -ItemType Directory -Force "$packages/bridge-win32-x64/lib/runtime" | Out-Null
Copy-Item -Recurse -Force "$env:LOCALAPPDATA/sesori/*" "$packages/bridge-win32-x64/lib/runtime"
$launcher = "$packages/bridge/bin/bridge.js"

Use-NewProfile 'install.ps1, run as a file'
$output = Invoke-Program $shell @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $installer)
Assert-OnUserPath
Use-NewTerminal
Assert-Starts (Get-PrintedCommand $output)

Use-NewProfile 'npm'
$output = Invoke-Program $node @($launcher)
Assert-OnUserPath
Assert-That (($output -join "`n") -match 'In a new terminal window, run:') 'the box asks for a new terminal window'
Use-NewTerminal
Invoke-Session 'sesori-bridge --version' | Out-Null
Assert-That ((Get-PrintedCommand $output) -eq 'sesori-bridge') 'the box prints sesori-bridge'

Set-PathWritable $false
try {
    Use-NewTerminal
    $env:LOCALAPPDATA = Join-Path $env:LOCALAPPDATA 'second'
    New-Item -ItemType Directory $env:LOCALAPPDATA | Out-Null

    Write-Host "`n== npm, PATH not writable"
    $output = Invoke-Program $node @($launcher)
    Assert-That (($output -join "`n") -match 'Failed to persist the managed command path') 'it says so'
    Assert-That ((Get-PrintedCommand $output) -ne 'sesori-bridge') 'the box prints the full path'
    Invoke-Session "$(Get-PrintedCommand $output) --version" | Out-Null

    Write-Host "`n== install.ps1, PATH not writable"
    $output = Invoke-Session $paste
    Assert-That (($output -join "`n") -match 'Could not add .* to your PATH') 'it says so'
    Assert-That ((Get-PrintedCommand $output) -ne 'sesori-bridge') 'the box prints the full path'
    Assert-Starts (Get-PrintedCommand $output)
} finally {
    Set-PathWritable $true
}
