# Prints tooling for the tooling question, one "name: version" per line.
$ErrorActionPreference = 'SilentlyContinue'

function Get-Application([string]$Name) {
	$c = Get-Command -Name $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
	if ($c) { return $c.Source }
	return ''
}

function Write-Tool([string]$Name, [string]$Cmd, [string[]]$ArgList) {
	$exe = Get-Application $Cmd
	if (-not $exe) { return }
	$text = (& $exe @ArgList 2>&1 | Out-String)
	$m = [regex]::Match($text, '[0-9]+(\.[0-9]+)+[A-Za-z0-9.+-]*')
	if ($m.Success) {
		Write-Output ($Name + ': ' + $m.Value)
	} else {
		Write-Output ($Name + ': present')
	}
}

Write-Tool 'uv' 'uv' @('--version')
Write-Tool 'bun' 'bun' @('--version')
Write-Tool 'node' 'node' @('--version')

foreach ($name in 'python3', 'python') {
	$exe = Get-Application $name
	if (-not $exe) { continue }
	$text = (& $exe --version 2>&1 | Out-String)
	if ($text -match '^Python 3') {
		Write-Tool 'python3' $name @('--version')
		break
	}
}
