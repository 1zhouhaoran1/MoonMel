# The directory uses the release name, while the pin includes the build hash.
$version = (Get-Content -LiteralPath "$PSScriptRoot/moonbit-version" -Raw).Trim()
[pscustomobject]@{
    Version = $version
    Home = "A:\DevEnv\SDKs\MoonBit\moonmel-$($version.Split('+')[0])"
}
