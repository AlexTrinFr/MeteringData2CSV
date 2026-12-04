<#
.SYNOPSIS
    Convertit un export JSON de metering client webMethods en fichier CSV.

.DESCRIPTION
    L'export est un flux JSON Lines : une ligne de commentaire (//), des lignes d'en-tete de runtime
    (licenseKey, runtimeUId, runtimeAlias) puis des lignes de mesure rattachees au dernier en-tete.
    Une ligne CSV est produite par ligne de mesure avec :
    licenseKey, runtimeUID, runtimeAlias, date (issue de "from", UTC), ISTransactionMeasure[0].

.PARAMETER InputFile
    Chemin du fichier JSON exporte.

.PARAMETER OutputFile
    Chemin du CSV genere. Par defaut : meme nom que l'entree, extension .csv.

.PARAMETER Delimiter
    Separateur CSV. Par defaut ',' ; utiliser ';' pour une ouverture directe dans Excel FR.

.EXAMPLE
    .\Convert-MeteringToCsv.ps1 -InputFile "C:\temp\Measurements_Export_01 Nov 2026_30 Nov 2026.json"

.EXAMPLE
    .\Convert-MeteringToCsv.ps1 -InputFile export.json -OutputFile novembre.csv -Delimiter ';'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$InputFile,

    [Parameter(Position = 1)]
    [string]$OutputFile,

    [string]$Delimiter = ','
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $InputFile -PathType Leaf)) {
    throw "Fichier introuvable : $InputFile"
}
$InputFile = (Resolve-Path -LiteralPath $InputFile).Path
if (-not $OutputFile) {
    $OutputFile = [System.IO.Path]::ChangeExtension($InputFile, '.csv')
}

$inv     = [System.Globalization.CultureInfo]::InvariantCulture
$current = $null
$rows    = New-Object System.Collections.Generic.List[object]
$lineNo  = 0
$orphans = 0

foreach ($line in [System.IO.File]::ReadLines($InputFile)) {
    $lineNo++
    $text = $line.Trim()
    if (-not $text -or $text.StartsWith('//')) { continue }

    try { $o = $text | ConvertFrom-Json }
    catch { throw "JSON invalide ligne ${lineNo} : $($_.Exception.Message)" }

    if ($null -ne $o.runtimeUId) {
        # En-tete de runtime
        $current = $o
        continue
    }

    if ($null -eq $o.measurements) { continue }

    if ($null -eq $current) { $orphans++; continue }

    $tx = $o.measurements.ISTransactionMeasure
    if ($null -eq $tx) { continue }

    $date = [DateTimeOffset]::FromUnixTimeMilliseconds([int64]$o.from).UtcDateTime.ToString('yyyy-MM-dd', $inv)

    $rows.Add([pscustomobject][ordered]@{
        licenseKey           = $current.licenseKey
        runtimeUID           = $current.runtimeUId
        runtimeAlias         = $current.runtimeAlias
        date                 = $date
        ISTransactionMeasure = ([double]$tx[0]).ToString('0.##', $inv)
    })
}

if ($rows.Count -eq 0) { throw "Aucune ligne de mesure trouvee dans $InputFile" }

$rows | Export-Csv -LiteralPath $OutputFile -NoTypeInformation -Delimiter $Delimiter -Encoding UTF8

$total = 0.0
foreach ($r in $rows) { $total += [double]::Parse($r.ISTransactionMeasure, $inv) }

Write-Host "Fichier genere     : $OutputFile"
Write-Host "Lignes de mesure   : $($rows.Count)"
Write-Host ("Total transactions : {0:N0}" -f $total)
if ($orphans -gt 0) { Write-Warning "$orphans ligne(s) de mesure sans en-tete de runtime ignoree(s)." }
