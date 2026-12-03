[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)]
    [string]$InputPath,

    [Parameter(Mandatory, Position = 1)]
    [string]$OutputPath,

    [Alias('R')]
    [switch]$Recursive,

    [Alias('e')]
    [string[]]$Extension = @(),

    [Alias('an')]
    [switch]$NoAudio,

    [Alias('vn')]
    [switch]$NoVideo,

    [string]$Log,
    [switch]$DryRun,
    [Alias('y')]
    [switch]$Overwrite,

    [string]$VideoBitrate = '1500k'
)

. (Join-Path $PSScriptRoot 'media.ps1')

if ($NoVideo) {
    Write-Error 'VidStab requires a video stream.' -ErrorAction Continue
    exit 2
}

try {
    $context = New-MediaContext `
        -InputPath $InputPath `
        -OutputPath $OutputPath `
        -Extension $Extension `
        -Recursive:$Recursive `
        -Log $Log `
        -DryRun:$DryRun `
        -Overwrite:$Overwrite
} catch {
    Write-Error $_.Exception.Message -ErrorAction Continue
    exit 2
}

for ($index = 0; $index -lt $context.Files.Count; $index++) {
    $sourceFile = $context.Files[$index].FullName
    $output = Get-MediaOutputPath $context $index '-stabilized' 'mp4'
    if (-not (Test-MediaOutputAvailable $context $sourceFile $output)) {
        continue
    }

    $parent = Split-Path -Parent $output
    $transformName = '.vidstab-{0}.trf' -f [guid]::NewGuid().ToString('N')
    $transformPath = Join-Path $parent $transformName
    $locationChanged = $false

    try {
        if ($context.DryRun) {
            Write-MediaLog $context INFO "DRY RUN: working directory: $parent"
        } else {
            if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
                New-Item -ItemType Directory -Path $parent -Force -ErrorAction Stop | Out-Null
            }
            Push-Location -LiteralPath $parent
            $locationChanged = $true
        }

        $detectArguments = @(
            '-i', $sourceFile,
            '-an',
            '-vf', "vidstabdetect=shakiness=7:result='$transformName'",
            '-f', 'null', '-'
        )
        if ((Invoke-MediaCommand $context $detectArguments) -ne 0) {
            $context.Failed++
            Write-MediaLog $context 'ERROR' "VidStab analysis failed: $sourceFile"
            continue
        }

        $stabilizeArguments = @(
            '-c:v', 'libx264',
            '-b:v', $VideoBitrate,
            '-vf', "vidstabtransform=smoothing=30:zoom=5:input='$transformName'"
        )
        if ($NoAudio) {
            $stabilizeArguments += '-an'
        }

        [void](Invoke-MediaRun $context $sourceFile $output $stabilizeArguments)
    } finally {
        if ($locationChanged) {
            try {
                if (Test-Path -LiteralPath $transformPath -PathType Leaf) {
                    Remove-Item -LiteralPath $transformPath -Force -ErrorAction Stop
                }
            } finally {
                Pop-Location
            }
        }
    }
}

$exitCode = Write-MediaSummary $context
exit $exitCode
