function Resolve-MediaPath {
    param([Parameter(Mandatory)][string]$Path)

    if ($Path -eq '~') {
        $Path = $HOME
    } elseif ($Path.StartsWith('~/') -or $Path.StartsWith('~\')) {
        $Path = Join-Path $HOME $Path.Substring(2)
    }
    return [System.IO.Path]::GetFullPath($Path)
}

function New-MediaContext {
    param(
        [Parameter(Mandatory)][string]$InputPath,
        [Parameter(Mandatory)][string]$OutputPath,
        [string[]]$Extension = @(),
        [switch]$Recursive,
        [string]$Log,
        [switch]$DryRun,
        [switch]$Overwrite
    )

    $resolvedInput = Resolve-MediaPath $InputPath
    $inputItem = Get-Item -LiteralPath $resolvedInput -ErrorAction Stop
    $inputWasDirectory = [bool]$inputItem.PSIsContainer
    $inputRoot = if ($inputWasDirectory) { $inputItem.FullName } else { $inputItem.DirectoryName }
    $extensions = @($Extension -split ',' | ForEach-Object { $_.Trim().TrimStart('.').ToLowerInvariant() } | Where-Object { $_ })
    $files = if ($inputWasDirectory) {
        @(Get-ChildItem -LiteralPath $inputRoot -File -Force -Recurse:$Recursive -ErrorAction Stop | Sort-Object FullName)
    } else {
        @($inputItem)
    }

    $rootPrefix = $inputRoot
    if (-not $rootPrefix.EndsWith([string][System.IO.Path]::DirectorySeparatorChar) -and
        -not $rootPrefix.EndsWith([string][System.IO.Path]::AltDirectorySeparatorChar)) {
        $rootPrefix += [System.IO.Path]::DirectorySeparatorChar
    }

    $mediaFiles = @(
        foreach ($file in $files) {
            $extensionName = $file.Extension.TrimStart('.').ToLowerInvariant()
            if ($extensions.Count -and $extensionName -notin $extensions) {
                continue
            }

            $relativePath = if ($inputWasDirectory) {
                $file.FullName.Substring($rootPrefix.Length)
            } else {
                $file.Name
            }
            [pscustomobject]@{ FullName = $file.FullName; RelativePath = $relativePath }
        }
    )
    if (-not $mediaFiles.Count) {
        throw 'No matching input files found.'
    }

    $resolvedOutput = Resolve-MediaPath $OutputPath
    $outputName = [System.IO.Path]::GetFileName($resolvedOutput)
    $outputIsDirectory = $inputWasDirectory -or
        (Test-Path -LiteralPath $resolvedOutput -PathType Container) -or
        $OutputPath.EndsWith('/') -or $OutputPath.EndsWith('\') -or
        -not $outputName.Contains('.')
    $ffmpegName = $env:FFMPEG ?? 'ffmpeg'
    $ffmpeg = (Get-Command -Name $ffmpegName -CommandType Application -ErrorAction Stop).Source

    return [pscustomobject]@{
        Files = $mediaFiles
        InputWasDirectory = $inputWasDirectory
        OutputPath = $resolvedOutput
        OutputIsDirectory = [bool]$outputIsDirectory
        LogPath = if ($Log) { Resolve-MediaPath $Log } else { $null }
        DryRun = [bool]$DryRun
        Overwrite = [bool]$Overwrite
        FFmpeg = $ffmpeg
        Succeeded = 0
        Skipped = 0
        Failed = 0
    }
}

function Write-MediaLog {
    param($Context, [string]$Level, [string]$Message)

    $line = '{0:yyyy-MM-dd HH:mm:ss} [{1}] {2}' -f (Get-Date), $Level, $Message
    Write-Host $line
    if ($Context.LogPath) {
        $parent = Split-Path -Parent $Context.LogPath
        if ($parent -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
            New-Item -ItemType Directory -Path $parent -Force -ErrorAction Stop | Out-Null
        }
        Add-Content -LiteralPath $Context.LogPath -Value $line -Encoding utf8 -ErrorAction Stop
    }
}

function Get-MediaOutputPath {
    param($Context, [int]$Index, [string]$Suffix = '', [string]$Extension = '')

    if (-not ($Context.OutputIsDirectory -or $Context.InputWasDirectory)) {
        return $Context.OutputPath
    }

    $relative = $Context.Files[$Index].RelativePath
    $parent = Split-Path -Parent $relative
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($relative)
    $extensionName = if ($Extension) {
        $Extension.TrimStart('.')
    } else {
        [System.IO.Path]::GetExtension($relative).TrimStart('.')
    }
    $name = if ($extensionName) { "$stem$Suffix.$extensionName" } else { "$stem$Suffix" }
    $directory = if ($parent) { Join-Path $Context.OutputPath $parent } else { $Context.OutputPath }
    return Join-Path $directory $name
}

function Invoke-MediaCommand {
    param($Context, [string[]]$Arguments)

    $command = @('-hide_banner', '-nostdin', '-loglevel', 'warning')
    $command += if ($Context.Overwrite) { '-y' } else { '-n' }
    $command += $Arguments

    if ($Context.DryRun) {
        $display = $command | ForEach-Object {
            if ($_ -match '[\s"]') { '"' + $_.Replace('"', '\"') + '"' } else { $_ }
        }
        Write-MediaLog $Context INFO "DRY RUN: `"$($Context.FFmpeg)`" $($display -join ' ')"
        return 0
    }

    $output = & $Context.FFmpeg @command 2>&1
    $exitCode = $LASTEXITCODE
    foreach ($line in $output) {
        Write-MediaLog $Context FFMPEG ([string]$line)
    }
    if ($exitCode -ne 0) {
        Write-MediaLog $Context ERROR "FFmpeg exited with status $exitCode"
    }
    return $exitCode
}

function Test-MediaOutputAvailable {
    param($Context, [string]$InputPath, [string]$OutputPath)

    $fullInput = [System.IO.Path]::GetFullPath($InputPath)
    $fullOutput = [System.IO.Path]::GetFullPath($OutputPath)
    if ([string]::Equals($fullInput, $fullOutput, [System.StringComparison]::OrdinalIgnoreCase)) {
        $Context.Failed++
        Write-MediaLog $Context ERROR "Input and output are the same file: $InputPath"
        return $false
    }
    if ((Test-Path -LiteralPath $OutputPath) -and -not $Context.Overwrite) {
        $Context.Skipped++
        Write-MediaLog $Context WARN "Skipping existing output: $OutputPath"
        return $false
    }
    return $true
}

function Invoke-MediaRun {
    param($Context, [string]$InputPath, [string]$OutputPath, [string[]]$Arguments = @())

    if (-not (Test-MediaOutputAvailable $Context $InputPath $OutputPath)) {
        return $false
    }
    Write-MediaLog $Context INFO "Processing: $InputPath -> $OutputPath"
    if (-not $Context.DryRun) {
        $parent = Split-Path -Parent $OutputPath
        if ($parent -and -not (Test-Path -LiteralPath $parent -PathType Container)) {
            New-Item -ItemType Directory -Path $parent -Force -ErrorAction Stop | Out-Null
        }
    }

    $status = Invoke-MediaCommand $Context (@('-i', $InputPath) + $Arguments + @($OutputPath))
    if ($status -eq 0) {
        if (-not $Context.DryRun) {
            $Context.Succeeded++
            Write-MediaLog $Context INFO "Finished: $InputPath"
        }
        return $true
    }
    $Context.Failed++
    Write-MediaLog $Context ERROR "Failed: $InputPath"
    return $false
}

function Write-MediaSummary {
    param($Context)

    Write-MediaLog $Context INFO "Summary: $($Context.Succeeded) succeeded, $($Context.Skipped) skipped, $($Context.Failed) failed"
    return [int]($Context.Failed -gt 0)
}
