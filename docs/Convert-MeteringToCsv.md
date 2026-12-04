# Convert-MeteringToCsv

Convertit un export JSON de metering client webMethods Integration (fichier `Measurements_Export_*.json`) en fichier CSV exploitable dans Excel.

## Prérequis

- Windows PowerShell 5.1 ou PowerShell 7+
- Aucun module externe, aucun droit administrateur, aucun accès réseau
- Tests : Pester (version 3.4 fournie avec Windows 10/11 suffisante)

## Utilisation

```powershell
# Sortie : meme dossier et meme nom que l'entree, extension .csv
.\Convert-MeteringToCsv.ps1 -InputFile "C:\temp\Measurements_Export_01 Nov 2026_30 Nov 2026.json"

# Sortie et separateur explicites (point-virgule pour Excel FR)
.\Convert-MeteringToCsv.ps1 -InputFile export.json -OutputFile output\novembre.csv -Delimiter ';'
```

Si la politique d'exécution bloque le script :

```powershell
powershell -ExecutionPolicy Bypass -File .\Convert-MeteringToCsv.ps1 -InputFile export.json
```

## Paramètres

| Paramètre | Obligatoire | Défaut | Description |
|---|---|---|---|
| `-InputFile` (position 0) | oui | - | Chemin du fichier JSON exporté. |
| `-OutputFile` (position 1) | non | entrée avec extension `.csv` | Chemin du CSV généré. Écrasé s'il existe. |
| `-Delimiter` | non | `,` | Séparateur de colonnes. Utiliser `;` pour une ouverture directe dans Excel FR. |

## Format d'entrée

Le fichier n'est pas un JSON unique mais un flux **JSON Lines** : un objet JSON par ligne.

| Type de ligne | Reconnaissance | Contenu utilisé |
|---|---|---|
| Commentaire | commence par `//` | ignorée |
| Ligne vide | - | ignorée |
| En-tête de runtime | contient `runtimeUId` | `licenseKey`, `runtimeUId`, `runtimeAlias` |
| Mesure journalière | contient `measurements` | `from` (date), `measurements.ISTransactionMeasure[0]` |

Une ligne de mesure est rattachée au **dernier en-tête de runtime** rencontré au-dessus d'elle.

Exemple (extrait de [`tests/data/Measurements_Sample.json`](../tests/data/Measurements_Sample.json)) :

```json
// 2026-09-01 - 2026-10-01, Generated: ...
{"client":"0000001","tenantId":"0000001","licenseKey":"AAAA...8888","runtimeUId":"100000001","runtimeAlias":"Default"}
{"product":"PIE","from":1788256800000,"to":1788256800000,"measurements":{"CpuTimeDuration":[109000000,109000000,109],"ISTransactionMeasure":[109.0,2.0,109],"ServiceInvoke":[109.0,2.0,109],"WallClockDuration":[10900,10900,109]}}
```

### Mesures disponibles dans l'export

Chaque mesure est un tableau de 3 valeurs. Seule `ISTransactionMeasure[0]` est reprise dans le CSV.

| Mesure | Signification |
|---|---|
| `ISTransactionMeasure` | Transactions Integration Server. **Seule mesure exportée en CSV** (indice 0). |
| `ServiceInvoke` | Appels de services. |
| `CpuTimeDuration` | Temps CPU. |
| `WallClockDuration` | Temps écoulé. |

## Format de sortie

CSV encodé en UTF-8, une ligne par mesure journalière, avec en-tête :

| Colonne | Origine | Exemple |
|---|---|---|
| `licenseKey` | en-tête de runtime | `AAAA1111...8888` |
| `runtimeUID` | `runtimeUId` de l'en-tête | `100000001` |
| `runtimeAlias` | en-tête de runtime | `Default` |
| `date` | `from` (millisecondes epoch) converti en date **UTC** `yyyy-MM-dd` | `2026-09-01` |
| `ISTransactionMeasure` | `ISTransactionMeasure[0]`, format `0.##`, point décimal | `109` |

```csv
"licenseKey","runtimeUID","runtimeAlias","date","ISTransactionMeasure"
"AAAA1111...8888","100000001","Default","2026-09-01","109"
```

Les valeurs sont entre guillemets (comportement de `Export-Csv`).

## Messages et comportements

À la fin, le script affiche le fichier généré, le nombre de lignes de mesure et le total de transactions.

| Situation | Comportement |
|---|---|
| Fichier d'entrée absent | Erreur `Fichier introuvable`. |
| Ligne JSON invalide | Erreur `JSON invalide ligne N`, avec le numéro de ligne. Aucun CSV écrit. |
| Aucune mesure exploitable | Erreur `Aucune ligne de mesure trouvee`. Aucun CSV écrit. |
| Mesure sans `ISTransactionMeasure` | Ligne ignorée sans message. |
| Mesure avant tout en-tête de runtime | Ligne ignorée, avertissement avec le nombre de lignes concernées. |

## Points d'attention

- **La date est en UTC.** Les valeurs `from` de l'export correspondent à 10:00 UTC, donc le jour affiché reste celui de l'export. Un décalage de jour est possible si l'export contenait des horodatages proches de minuit.
- **Le troisième nombre d'un tableau** (nombre de mesures agrégées) n'est pas repris. Il peut différer de la première valeur, par exemple `[148.0, 30.0, 132]` : le CSV contient `148`.
- Le fichier est lu ligne par ligne (`ReadLines`). Un export de plusieurs Mo reste traité en quelques secondes.

## Jeu de test

Dans [`tests/data/`](../tests/data/) :

| Fichier | Rôle |
|---|---|
| `Measurements_Sample.json` | Jeu nominal synthétique : 3 runtimes, 2 licences, 5 jours, 15 mesures. Structure identique à l'export réel de septembre 2026, avec des clés de licence et identifiants fictifs. |
| `Measurements_Sample.expected.csv` | CSV attendu pour le jeu nominal. |
| `Measurements_EdgeCases.json` | Commentaire, lignes vides, mesure sans `ISTransactionMeasure`, décimale (`12.5`), `[0]` différent de `[2]`. |
| `Measurements_EdgeCases.expected.csv` | CSV attendu pour les cas limites. |
| `Measurements_Orphan.json` | Mesure placée avant tout en-tête (ignorée avec avertissement). |
| `Measurements_Invalid.json` | Ligne JSON tronquée, doit produire une erreur. |
| `Measurements_HeaderOnly.json` | En-tête sans mesure, doit produire une erreur. |

Exécuter les tests :

```powershell
Invoke-Pester .\tests
```

Essai manuel :

```powershell
.\Convert-MeteringToCsv.ps1 -InputFile .\tests\data\Measurements_Sample.json -OutputFile .\output\sample.csv
```
