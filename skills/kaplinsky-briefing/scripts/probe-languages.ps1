# Prints scripting language schema tokens available on this machine, one per line.
$ErrorActionPreference = 'SilentlyContinue'

function Get-Application([string]$Name) {
	$c = Get-Command -Name $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
	if ($c) { return $c.Source }
	return ''
}

function Test-Any([string[]]$Names) {
	foreach ($name in $Names) {
		if (Get-Application $name) { return $true }
	}
	return $false
}

function Test-Python3 {
	foreach ($name in 'python3', 'python') {
		$exe = Get-Application $name
		if (-not $exe) { continue }
		if ((& $exe --version 2>&1 | Out-String) -match '^Python 3') { return $true }
	}
	return $false
}

if (Test-Any 'bash') { 'bash' }
if (Test-Any 'pwsh', 'powershell') { 'powershell' }
if (Test-Python3) { 'python' }
if (Test-Any 'node') { 'node' }
if (Test-Any 'bun') { 'bun' }
if (Test-Any 'deno') { 'deno' }
if (Test-Any 'ruby') { 'ruby' }
if (Test-Any 'perl') { 'perl' }
if (Test-Any 'lua', 'lua5.4', 'lua5.3') { 'lua' }
if (Test-Any 'php') { 'php' }
