#Requires -Version 5.1
# Tests Pester (compatibles Pester 3.x a 5.x). Lancer : Invoke-Pester .\tests

$script:Script = Join-Path $PSScriptRoot '..\Convert-MeteringToCsv.ps1'
$script:Data   = Join-Path $PSScriptRoot 'data'

Describe 'Convert-MeteringToCsv' {

    It 'convertit le jeu nominal et produit le CSV attendu' {
        $out = Join-Path $TestDrive 'sample.csv'
        & $script:Script -InputFile (Join-Path $script:Data 'Measurements_Sample.json') -OutputFile $out | Out-Null
        $actual   = Get-Content $out
        $expected = Get-Content (Join-Path $script:Data 'Measurements_Sample.expected.csv')
        ($actual -join "`n") | Should Be ($expected -join "`n")
    }

    It 'produit 15 lignes de donnees pour le jeu nominal' {
        $out = Join-Path $TestDrive 'count.csv'
        & $script:Script -InputFile (Join-Path $script:Data 'Measurements_Sample.json') -OutputFile $out | Out-Null
        @(Import-Csv $out).Count | Should Be 15
    }

    It 'utilise le separateur demande' {
        $out = Join-Path $TestDrive 'semi.csv'
        & $script:Script -InputFile (Join-Path $script:Data 'Measurements_Sample.json') -OutputFile $out -Delimiter ';' | Out-Null
        (Get-Content $out -TotalCount 1) | Should Match '^"licenseKey";"runtimeUID";'
    }

    It 'nomme le CSV comme l entree quand OutputFile est omis' {
        $copy = Join-Path $TestDrive 'copy.json'
        Copy-Item (Join-Path $script:Data 'Measurements_Sample.json') $copy
        & $script:Script -InputFile $copy | Out-Null
        Test-Path (Join-Path $TestDrive 'copy.csv') | Should Be $true
    }

    It 'gere les cas limites (commentaires, lignes vides, mesure sans ISTransactionMeasure, decimales)' {
        $out = Join-Path $TestDrive 'edge.csv'
        & $script:Script -InputFile (Join-Path $script:Data 'Measurements_EdgeCases.json') -OutputFile $out | Out-Null
        $actual   = Get-Content $out
        $expected = Get-Content (Join-Path $script:Data 'Measurements_EdgeCases.expected.csv')
        ($actual -join "`n") | Should Be ($expected -join "`n")
    }

    It 'ignore une mesure orpheline et ne garde que celles rattachees a un en-tete' {
        $out = Join-Path $TestDrive 'orphan.csv'
        & $script:Script -InputFile (Join-Path $script:Data 'Measurements_Orphan.json') -OutputFile $out -WarningAction SilentlyContinue | Out-Null
        $rows = @(Import-Csv $out)
        $rows.Count | Should Be 1
        $rows[0].runtimeAlias | Should Be 'AfterOrphan'
    }

    It 'echoue si le fichier est introuvable' {
        { & $script:Script -InputFile (Join-Path $TestDrive 'absent.json') } | Should Throw 'introuvable'
    }

    It 'echoue sur un JSON invalide' {
        { & $script:Script -InputFile (Join-Path $script:Data 'Measurements_Invalid.json') -OutputFile (Join-Path $TestDrive 'x.csv') } | Should Throw 'JSON invalide'
    }

    It 'echoue si aucune mesure n est trouvee' {
        { & $script:Script -InputFile (Join-Path $script:Data 'Measurements_HeaderOnly.json') -OutputFile (Join-Path $TestDrive 'y.csv') } | Should Throw 'Aucune ligne de mesure'
    }
}
