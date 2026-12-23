# Collects semi-static Windows machine facts and prints collected/system YAML sections.
$ErrorActionPreference = 'SilentlyContinue'

$script:Lines = New-Object System.Collections.Generic.List[string]

function Add-Line([string]$Text) { $script:Lines.Add($Text) }

function Format-Quoted([string]$Value) {
	if ($null -eq $Value) { return '""' }
	$v = $Value.Replace('\', '\\').Replace('"', '\"')
	$v = [regex]::Replace($v, '[\r\n\t]', ' ')
	return '"' + $v + '"'
}

function Add-Kv([string]$Indent, [string]$Key, [string]$Value) {
	if ([string]::IsNullOrEmpty($Value)) { return }
	Add-Line ($Indent + $Key + ': ' + (Format-Quoted $Value))
}

function Format-Number([double]$Value, [string]$Pattern) {
	return $Value.ToString($Pattern, [System.Globalization.CultureInfo]::InvariantCulture)
}

function Get-Application([string]$Name) {
	$c = Get-Command -Name $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
	if ($c) { return $c.Source }
	return ''
}

function Get-NativeText([string]$Exe, [string[]]$ArgList) {
	try { return (& $Exe @ArgList 2>&1 | Out-String) } catch { return '' }
}

function Get-VersionToken([string]$Text) {
	$m = [regex]::Match($Text, '[0-9]+(\.[0-9]+)+[A-Za-z0-9.+-]*')
	if ($m.Success) { return $m.Value }
	return ''
}

function Get-ToolEntry([string]$Name, [string]$Cmd, [string[]]$ArgList) {
	$exe = Get-Application $Cmd
	if (-not $exe) { return '' }
	$ver = Get-VersionToken (Get-NativeText $exe $ArgList)
	if (-not $ver) { return '' }
	return ($Name + ': ' + (Format-Quoted $ver))
}

function Add-MapSection([string]$Header, [System.Collections.Generic.List[string]]$Entries) {
	if ($Entries.Count -eq 0) { return }
	Add-Line $Header
	foreach ($entry in $Entries) { Add-Line ('    ' + $entry) }
}

function Get-WindowsBuild {
	$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
	if (-not $cv.CurrentBuild) { return '' }
	$build = [string]$cv.CurrentBuild
	if ($cv.UBR) { $build = $build + '.' + [string]$cv.UBR }
	return $build
}

function Add-OsSection {
	$ver = [Environment]::OSVersion.Version
	$version = "$($ver.Major).$($ver.Minor).$($ver.Build)"
	$arch = switch ($env:PROCESSOR_ARCHITECTURE) {
		'AMD64' { 'x86_64' }
		'ARM64' { 'arm64' }
		'x86' { 'x86' }
		default { $env:PROCESSOR_ARCHITECTURE }
	}
	Add-Line '  os:'
	Add-Kv '    ' 'family' 'windows'
	Add-Kv '    ' 'name' 'Windows'
	Add-Kv '    ' 'version' $version
	Add-Kv '    ' 'build' (Get-WindowsBuild)
	Add-Kv '    ' 'kernel' $version
	Add-Kv '    ' 'arch' $arch
}

function Add-HardwareSection {
	$cs = Get-CimInstance Win32_ComputerSystem
	$product = Get-CimInstance Win32_ComputerSystemProduct
	$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
	$gpus = @(Get-CimInstance Win32_VideoController)

	$model = ''
	if ($product) { $model = $product.Name }
	if (-not $model -and $cs) { $model = $cs.Model }

	$gpu = ''
	$real = $gpus | Where-Object { $_.Name -and $_.Name -notmatch 'Virtual|Remote|Basic Display' } |
		Sort-Object { [int64]$_.AdapterRAM } -Descending | Select-Object -First 1
	if (-not $real) { $real = $gpus | Sort-Object { [int64]$_.AdapterRAM } -Descending | Select-Object -First 1 }
	if ($real) { $gpu = $real.Name }

	Add-Line '  hardware:'
	Add-Kv '    ' 'model' $model
	if ($cpu) { Add-Kv '    ' 'cpu' ([string]$cpu.Name).Trim() }
	Add-Kv '    ' 'gpu' $gpu
	if ($cs -and $cs.TotalPhysicalMemory) {
		Add-Line ('    ram_gb: ' + [int][math]::Round($cs.TotalPhysicalMemory / 1GB))
	}
	$sys = Get-CimInstance Win32_LogicalDisk -Filter ("DeviceID='" + $env:SystemDrive + "'")
	if ($sys -and $sys.Size) {
		Add-Line ('    disk_gb: ' + [int][math]::Round($sys.Size / 1GB))
	}
}

function Add-DisplaysSection {
	try { Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop } catch { return }
	$screens = [System.Windows.Forms.Screen]::AllScreens
	if (-not $screens) { return }
	Add-Line '  displays:'
	foreach ($screen in $screens) {
		$res = "$($screen.Bounds.Width)x$($screen.Bounds.Height)"
		Add-Line ('    - resolution: ' + (Format-Quoted $res))
		if ($screen.Primary) { Add-Line '      primary: true' }
	}
}

function Add-SessionSection {
	$ssh = -not [string]::IsNullOrEmpty($env:SSH_CONNECTION)
	Add-Line '  session:'
	Add-Line ('    gui: ' + ([Environment]::UserInteractive).ToString().ToLowerInvariant())
	Add-Line ('    ssh: ' + $ssh.ToString().ToLowerInvariant())
}

function Add-UserSection {
	$shell = if ($PSVersionTable.PSEdition -eq 'Core') { 'pwsh' } else { 'powershell' }
	$admin = $false
	try {
		$id = [Security.Principal.WindowsIdentity]::GetCurrent()
		$admin = (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
	} catch {}
	Add-Line '  user:'
	Add-Kv '    ' 'name' $env:USERNAME
	Add-Kv '    ' 'home' $HOME
	Add-Kv '    ' 'shell' $shell
	Add-Kv '    ' 'shell_version' ([string]$PSVersionTable.PSVersion)
	Add-Kv '    ' 'locale' ((Get-Culture).Name)
	$tz = ''
	try { $tz = (Get-TimeZone).Id } catch {}
	Add-Kv '    ' 'timezone' $tz
	Add-Line ('    admin: ' + $admin.ToString().ToLowerInvariant())
	if (Get-Application 'sudo') { Add-Kv '    ' 'sudo' 'prompt' } else { Add-Kv '    ' 'sudo' 'none' }
}

function Get-UserChoiceProgId([string]$Key) {
	$p = Get-ItemProperty -LiteralPath $Key
	if ($p) { return [string]$p.ProgId }
	return ''
}

function Get-AppName([string]$ProgId) {
	if ([string]::IsNullOrEmpty($ProgId)) { return '' }
	$cmd = (Get-ItemProperty -LiteralPath ("Registry::HKEY_CLASSES_ROOT\$ProgId\shell\open\command")).'(default)'
	if (-not $cmd) { return $ProgId }
	$exe = ''
	$m = [regex]::Match($cmd, '^\s*"([^"]+)"')
	if ($m.Success) { $exe = $m.Groups[1].Value }
	if (-not $exe) {
		$m = [regex]::Match($cmd, '^\s*(\S+)')
		if ($m.Success) { $exe = $m.Groups[1].Value }
	}
	if (-not $exe) { return $ProgId }
	if (Test-Path -LiteralPath $exe) {
		$desc = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($exe).FileDescription
		if ($desc) { return $desc.Trim() }
	}
	return [IO.Path]::GetFileNameWithoutExtension($exe)
}

function Add-DefaultAppsSection {
	$browser = Get-AppName (Get-UserChoiceProgId 'HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\http\UserChoice')
	$mail = Get-AppName (Get-UserChoiceProgId 'HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\mailto\UserChoice')
	$editorProg = Get-UserChoiceProgId 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.txt\UserChoice'
	if (-not $editorProg) { $editorProg = 'txtfile' }
	$editor = Get-AppName $editorProg
	$pdf = Get-AppName (Get-UserChoiceProgId 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.pdf\UserChoice')
	$terminal = ''
	if ($env:WT_SESSION) { $terminal = 'Windows Terminal' } elseif ($env:TERM_PROGRAM) { $terminal = $env:TERM_PROGRAM }

	if ($browser -or $mail -or $editor -or $terminal -or $pdf) {
		Add-Line '  default_apps:'
		Add-Kv '    ' 'browser' $browser
		Add-Kv '    ' 'mail' $mail
		Add-Kv '    ' 'editor' $editor
		Add-Kv '    ' 'terminal' $terminal
		Add-Kv '    ' 'file_manager' 'File Explorer'
		Add-Kv '    ' 'pdf' $pdf
	}
}

function Get-DiskLocation([string]$DriveLetter) {
	try {
		$part = Get-Partition -DriveLetter $DriveLetter -ErrorAction Stop | Select-Object -First 1
		if ($part) {
			$disk = Get-Disk -Number $part.DiskNumber -ErrorAction Stop
			if ($disk -and $disk.BusType -eq 'USB') { return 'external' }
		}
	} catch {}
	return 'internal'
}

function Get-VolumeEncrypted([string]$Mount) {
	try {
		$bl = Get-BitLockerVolume -MountPoint $Mount -ErrorAction Stop
		if ($bl) {
			if ($bl.ProtectionStatus -eq 'On') { return 'true' }
			if ($bl.ProtectionStatus -eq 'Off') { return 'false' }
		}
	} catch {}
	return ''
}

function Add-StorageSection {
	$vols = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3')
	if ($vols.Count -eq 0) { return }
	Add-Line '  storage:'
	foreach ($vol in $vols) {
		$mount = [string]$vol.DeviceID
		$label = [string]$vol.VolumeName
		if (-not $label) { $label = $mount }
		Add-Line ('    - label: ' + (Format-Quoted $label))
		Add-Kv '      ' 'mount' $mount
		Add-Kv '      ' 'fstype' ([string]$vol.FileSystem)
		if ($vol.Size) { Add-Line ('      size_gb: ' + (Format-Number ([double]$vol.Size / 1GB) '0.0')) }
		Add-Kv '      ' 'location' (Get-DiskLocation ($mount.TrimEnd(':')))
		$enc = Get-VolumeEncrypted $mount
		if ($enc) { Add-Line ('      encrypted: ' + $enc) }
	}
}

function Add-PackageManagersSection {
	$entries = New-Object System.Collections.Generic.List[string]
	$tools = @(
		@('winget', 'winget', @('--version')),
		@('choco', 'choco', @('--version')),
		@('scoop', 'scoop', @('--version')),
		@('pip', 'pip', @('--version')),
		@('uv', 'uv', @('--version')),
		@('uvx', 'uvx', @('--version')),
		@('pipx', 'pipx', @('--version')),
		@('npm', 'npm', @('--version')),
		@('pnpm', 'pnpm', @('--version')),
		@('yarn', 'yarn', @('--version'))
	)
	foreach ($t in $tools) {
		$entry = Get-ToolEntry $t[0] $t[1] $t[2]
		if ($entry) { $entries.Add($entry) }
	}
	Add-MapSection '  package_managers:' $entries
}

function Add-ToolsSection {
	$entries = New-Object System.Collections.Generic.List[string]
	foreach ($cmd in 'python3', 'python') {
		$exe = Get-Application $cmd
		if (-not $exe) { continue }
		$text = Get-NativeText $exe @('--version')
		if ($text -notmatch '^Python 3') { continue }
		$ver = Get-VersionToken $text
		if ($ver) { $entries.Add('python3: ' + (Format-Quoted $ver)) }
		break
	}
	$tools = @(
		@('node', 'node', @('--version')),
		@('bun', 'bun', @('--version')),
		@('deno', 'deno', @('--version')),
		@('go', 'go', @('version')),
		@('cargo', 'cargo', @('--version')),
		@('java', 'java', @('-version')),
		@('git', 'git', @('--version')),
		@('gh', 'gh', @('--version')),
		@('curl', 'curl', @('--version')),
		@('wget', 'wget', @('--version')),
		@('jq', 'jq', @('--version')),
		@('yq', 'yq', @('--version')),
		@('rg', 'rg', @('--version')),
		@('fd', 'fd', @('--version')),
		@('ffmpeg', 'ffmpeg', @('-version')),
		@('sqlite3', 'sqlite3', @('--version')),
		@('make', 'make', @('--version')),
		@('cmake', 'cmake', @('--version')),
		@('clang', 'clang', @('--version')),
		@('shellcheck', 'shellcheck', @('--version')),
		@('mise', 'mise', @('--version')),
		@('pyenv', 'pyenv', @('--version')),
		@('asdf', 'asdf', @('--version')),
		@('direnv', 'direnv', @('version'))
	)
	foreach ($t in $tools) {
		$entry = Get-ToolEntry $t[0] $t[1] $t[2]
		if ($entry) { $entries.Add($entry) }
	}
	Add-MapSection '  tools:' $entries
}

function Add-ContainerSection {
	$entries = New-Object System.Collections.Generic.List[string]
	foreach ($t in @(@('docker', 'docker', @('--version')), @('podman', 'podman', @('--version')))) {
		$entry = Get-ToolEntry $t[0] $t[1] $t[2]
		if ($entry) { $entries.Add($entry) }
	}
	Add-MapSection '  container:' $entries
}

function Get-WindowsPowerShellVersion {
	if ($PSVersionTable.PSEdition -ne 'Core') { return [string]$PSVersionTable.PSVersion }
	$exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
	if (-not (Test-Path -LiteralPath $exe)) { return '' }
	return (Get-VersionToken (Get-NativeText $exe @('-NoProfile', '-NonInteractive', '-Command', '$PSVersionTable.PSVersion.ToString()')))
}

function Get-BootMode {
	try {
		if (-not ('Kaplinsky.Firmware' -as [type])) {
			Add-Type -Namespace Kaplinsky -Name Firmware -MemberDefinition '[DllImport("kernel32.dll")] public static extern bool GetFirmwareType(out int type);'
		}
		$type = 0
		if ([Kaplinsky.Firmware]::GetFirmwareType([ref]$type)) {
			if ($type -eq 2) { return 'uefi' }
			if ($type -eq 1) { return 'bios' }
		}
	} catch {}
	if ($env:firmware_type) { return $env:firmware_type.ToLowerInvariant() }
	if (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State') { return 'uefi' }
	return ''
}

function Add-WslSection {
	$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
	if (-not (Test-Path -LiteralPath $key)) { return }
	$distros = @()
	foreach ($sub in @(Get-ChildItem -LiteralPath $key)) {
		$p = Get-ItemProperty -LiteralPath $sub.PSPath
		if ($p -and $p.DistributionName) { $distros += [string]$p.DistributionName }
	}
	if ($distros.Count -eq 0) { return }
	Add-Line '    wsl:'
	$default = (Get-ItemProperty -LiteralPath $key).DefaultVersion
	if ($default) { Add-Line ('      version: ' + [int]$default) }
	$quoted = ($distros | ForEach-Object { Format-Quoted $_ }) -join ', '
	Add-Line ('      distros: [' + $quoted + ']')
}

function Add-WindowsSection {
	$cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
	Add-Line '  windows:'
	Add-Kv '    ' 'edition' ([string]$cv.EditionID)
	Add-Kv '    ' 'display_version' ([string]$cv.DisplayVersion)
	Add-Kv '    ' 'build' (Get-WindowsBuild)
	Add-Kv '    ' 'powershell' (Get-WindowsPowerShellVersion)
	Add-Kv '    ' 'boot_mode' (Get-BootMode)
	Add-WslSection
}

Add-Line 'schema: 1'
Add-Line ''
Add-Line 'collected:'
Add-Line ('  at: ' + (Format-Quoted (Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz')))
Add-Line '  by: "kaplinsky-collecting (powershell 1)"'
Add-Line ''
Add-Line 'system:'
Add-OsSection
Add-HardwareSection
Add-DisplaysSection
Add-SessionSection
Add-UserSection
Add-DefaultAppsSection
Add-StorageSection
Add-PackageManagersSection
Add-ToolsSection
Add-ContainerSection
Add-WindowsSection
Write-Output ($script:Lines -join "`n")
