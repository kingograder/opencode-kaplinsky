# Installs the Kaplinsky agent into OpenCode on Windows.
param(
	[string]$ConfigDir,
	[Alias('h')][switch]$Help
)

$ErrorActionPreference = 'Stop'
$DefaultConfigDir = if ($env:XDG_CONFIG_HOME) { Join-Path $env:XDG_CONFIG_HOME 'opencode' } else { Join-Path $HOME '.config\opencode' }
$RepoUrl = if ($env:KAPLINSKY_REPO_URL) { $env:KAPLINSKY_REPO_URL } else { 'https://github.com/kingograder/opencode-kaplinsky.git' }

function Show-Usage {
	@"
Install the Kaplinsky agent into OpenCode.

Usage: .\install.ps1 [-ConfigDir DIR]
       irm https://raw.githubusercontent.com/kingograder/opencode-kaplinsky/main/install.ps1 | iex

  -ConfigDir DIR  OpenCode config directory
                  (default: $DefaultConfigDir)
  -Help           Show this help
"@
}

if ($Help) {
	Show-Usage
	exit 0
}

if (-not $ConfigDir) { $ConfigDir = $DefaultConfigDir }
$ConfigDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($ConfigDir)

$tmpDir = $null
try {
	$srcDir = ''
	if ($PSScriptRoot -and (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'agents\kaplinsky\AGENT.md'))) {
		$srcDir = $PSScriptRoot
	}
	if (-not $srcDir) {
		$tmpDir = Join-Path ([IO.Path]::GetTempPath()) ('kaplinsky-install-' + [Guid]::NewGuid().ToString('N'))
		$cloneDir = Join-Path $tmpDir 'repo'
		& git clone --quiet --depth 1 $RepoUrl $cloneDir
		if ($LASTEXITCODE -ne 0) { throw "git clone failed with exit code $LASTEXITCODE" }
		$srcDir = $cloneDir
	}

	$agentDir = Join-Path $ConfigDir 'agents\kaplinsky'
	New-Item -ItemType Directory -Force -Path $agentDir | Out-Null
	foreach ($doc in 'AGENT.md', 'dossier.schema.yaml') {
		$src = Join-Path $srcDir ('agents\kaplinsky\' + $doc)
		$dst = Join-Path $agentDir $doc
		Copy-Item -LiteralPath $src -Destination $dst -Force
		$label = if ($doc -eq 'AGENT.md') { 'agent' } else { 'schema' }
		Write-Output "Installed ${label}: $dst"
	}

	foreach ($skill in Get-ChildItem -LiteralPath (Join-Path $srcDir 'skills') -Directory) {
		$name = $skill.Name
		$dest = Join-Path (Join-Path $ConfigDir 'skills') $name
		if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
		New-Item -ItemType Directory -Force -Path $dest | Out-Null
		Get-ChildItem -LiteralPath $skill.FullName -Force | Copy-Item -Destination $dest -Recurse -Force
		Write-Output "Installed skill: $name"
	}

	Write-Output ''
	Write-Output 'Done. Select the "kaplinsky" agent in OpenCode.'
}
finally {
	if ($tmpDir -and (Test-Path -LiteralPath $tmpDir)) {
		Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
	}
}
