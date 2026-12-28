# Check the clipboard artifacts without a Power Apps or Business Central session.
$ErrorActionPreference = 'Stop'

function Read-DeliveryArtifact([string] $Name) {
    $file = Join-Path $PSScriptRoot $Name
    return [IO.File]::ReadAllText($file).Replace([string][char]13, '').TrimEnd()
}

# Return the text of a control's OnSelect block without its indentation.
function Get-OnSelect([string] $Yaml, [string] $Control) {
    $pattern = '(?m)^(?<pad> *)- ' + $Control + ':\n(?:\k<pad> +\S.*\n)*?(?<key> +)OnSelect: \|-\n(?<body>(?:\k<key>  .*\n|\n)+)'
    $match = [regex]::Match($Yaml + "`n", $pattern)
    if (!$match.Success) { throw "Missing $Control.OnSelect formula." }
    $indent = $match.Groups['key'].Value.Length + 2
    return ($match.Groups['body'].Value -replace "(?m)^ {$indent}", '').TrimEnd()
}

# Formula files may start with comment lines that are not embedded in the YAML.
function Read-Formula([string] $Name) {
    return '=' + ((Read-DeliveryArtifact $Name) -replace '\A(?://[^\n]*\n)+', '')
}

$gallery = Read-DeliveryArtifact '05-dfList.yaml'
$screen = Read-DeliveryArtifact '02-DeliveryForm.yaml'
$source = (Read-DeliveryArtifact '01-App.OnStart.fx') + $screen + $gallery
if ($source -match 'DriverReceipts|dfBcCompanyId|dfBcEnvironment|dfExpandedReceipt') {
    throw 'Optional custom connector code leaked into the default screen.'
}
$tables = [regex]::Matches($source, "'(\w+) \(transport/driver/v1\.0\)'") |
    ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
if (($tables -join ',') -cne 'deliveryForms,driverLoads,products,scaleTicketImageContents,scaleTicketImages,stateMiles') {
    throw "Unexpected data sources. Found $tables"
}
$expected = @(
    @($screen, 'dfLoader', '15-dfLoader.OnSelect.fx'),
    @($screen, 'dfSaver', '16-dfSaver.OnSelect.fx'),
    @($screen, 'dfAskYes', '17-dfAskYes.OnSelect.fx'),
    @($screen, 'dfAttacher', '18-dfAttacher.OnSelect.fx')
)
foreach ($item in $expected) {
    if ((Get-OnSelect $item[0] $item[1]) -cne (Read-Formula $item[2])) {
        throw "$($item[1]).OnSelect differs from $($item[2])."
    }
}
$embeddedGallery = ($gallery.Split([char]10) | ForEach-Object { if ($_) { '      ' + $_ } else { '' } }) -join [char]10
if (!$screen.Contains($embeddedGallery)) {
    throw 'The delivery gallery in file 02 differs from file 05.'
}
if ($screen -notmatch '- dfProductQty:' -or $screen -match '- dfProductDelivered:') {
    throw 'File 02 must use the editable delivered quantity control.'
}
# Session drafts were replaced by saving to Business Central.
if ($screen -match 'colDfDraft|dfSaved\.') { throw 'File 02 still uses the old in-app draft.' }
# Every control name must be unique, and every referenced df control or variable must exist.
$names = [regex]::Matches($screen, '(?m)^ *- (df\w+):$') | ForEach-Object { $_.Groups[1].Value }
$repeated = $names | Group-Object | Where-Object Count -gt 1
if ($repeated) { throw "Repeated control names: $($repeated.Name)" }
$set = [regex]::Matches($source, '\bSet\((df\w+)') | ForEach-Object { $_.Groups[1].Value }
$known = @($names) + @($set)
$unknown = [regex]::Matches($screen, '\bdf[A-Z]\w*') | ForEach-Object { $_.Value } | Sort-Object -Unique | Where-Object { $known -cnotcontains $_ }
if ($unknown) { throw "Unknown names in file 02: $unknown" }
Write-Output 'Passed: file 02 contains the current open, save, complete and start formulas.'
