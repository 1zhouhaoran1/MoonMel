# Dot-source this script to select the isolated project toolchain locally.
& {
    $sdk = & "$PSScriptRoot/moonbit-sdk.ps1"
    $candidateHome = if ($env:MOONMEL_MOON_HOME) { $env:MOONMEL_MOON_HOME } else { $sdk.Home }
    $bin = Join-Path $candidateHome 'bin'
    foreach ($binary in 'moon.exe', 'moonc.exe') {
        if (-not (Test-Path -LiteralPath (Join-Path $bin $binary) -PathType Leaf)) {
            throw "Missing $binary in $bin. Install the project SDK or set MOONMEL_MOON_HOME."
        }
    }

    $actual = & (Join-Path $bin 'moonc.exe') -v
    if ($LASTEXITCODE) { throw "Cannot run moonc in $bin." }
    if (-not $env:MOONMEL_MOON_HOME -and $actual.Split(' ')[0] -ne "v$($sdk.Version)") {
        throw "Expected moonc v$($sdk.Version) in $bin, got $actual. Set MOONMEL_MOON_HOME to override."
    }
    $env:MOON_HOME = $candidateHome
    $env:PATH = (@($bin) + @($env:PATH.Split(';') | Where-Object { $_ -ne $bin })) -join ';'
    $actual
}
