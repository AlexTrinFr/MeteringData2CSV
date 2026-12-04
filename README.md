# MeteringData2CSV

Convertit un export de metering client webMethods Integration (JSON Lines) en CSV. Outil local pour poste client, sans dépendance serveur.

## Démarrage rapide

```powershell
.\Convert-MeteringToCsv.ps1 -InputFile ".\input\Measurements_Export_01 Sep 2026_30 Sep 2026.json" -OutputFile .\output\septembre.csv -Delimiter ';'
```

Documentation complète : [docs/Convert-MeteringToCsv.md](docs/Convert-MeteringToCsv.md)

## Arborescence

```
MeteringData2CSV/
├── Convert-MeteringToCsv.ps1   # Script principal
├── README.md
├── CHANGELOG.md
├── .gitignore
├── config/                     # Reserve (pas de configuration pour l'instant)
├── src/                        # Reserve (module a creer si le script grandit)
├── tests/
│   ├── Convert-MeteringToCsv.Tests.ps1   # Tests Pester
│   └── data/                   # Jeux de test synthetiques
├── input/                      # Exports JSON a convertir (ignore par Git)
├── output/                     # CSV generes (ignore par Git)
├── logs/                       # Reserve (ignore par Git)
└── docs/
    └── Convert-MeteringToCsv.md
```

## Tests

```powershell
Invoke-Pester .\tests
```
