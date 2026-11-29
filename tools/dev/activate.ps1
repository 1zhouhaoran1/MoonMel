# Dot-source this script to select the isolated acceptance toolchain locally.
$candidateHome = if ($env:MOONMEL_MOON_HOME) { $env:MOONMEL_MOON_HOME } else { 'A:\DevEnv\SDKs\MoonBit\moonmel-1.0.0-rc1' }
if (-not (Test-Path -LiteralPath (Join-Path $candidateHome 'bin\moonc.exe'))) {
    throw 'Install MoonBit >= 1.0.0-rc1, or point MOONMEL_MOON_HOME at a compatible toolchain.'
}
$env:MOON_HOME = $candidateHome
$env:PATH = (Join-Path $candidateHome 'bin') + ';' + $env:PATH

& moonc -v
