# Estimation de la production photovoltaïque

Ce module estime l'énergie électrique (kWh) produite chaque mois, de janvier à
décembre, par une installation photovoltaïque située dans la ville recherchée.

## 1. Notions

| Notion | Définition |
|---|---|
| **Puissance crête** `Pc` (kWc) | Puissance électrique délivrée dans les conditions de test standard (STC) : irradiance de 1 000 W/m², cellule à 25 °C, spectre AM 1,5. C'est une valeur de référence, pas la puissance obtenue en permanence. |
| **Rendement d'un module** `η` | Part de l'énergie solaire reçue convertie en électricité aux STC : `η = Pc / (S × 1 kW/m²)`. Exemple : un module de 420 Wc d'environ 2 m² a un rendement d'environ 21 %. |
| **Ratio de performance** `PR` | Rapport entre l'énergie réellement produite et l'énergie théorique qu'on obtiendrait avec le rendement STC. Il regroupe toutes les pertes du système. Ordre de grandeur courant : 0,7 à 0,8. |

## 2. Grandeurs utilisées

| Symbole | Grandeur | Unité | Origine |
|---|---|---|---|
| `H(m)` | Ensoleillement moyen journalier du mois `m` sur un plan horizontal | kWh/m²/jour | NASA POWER |
| `N(m)` | Nombre de jours du mois (février : 28,25) | jours | constante |
| `S` | Surface totale des modules | m² | formulaire ou estimée |
| `Pc` | Puissance crête **totale** de l'installation | kWc | formulaire ou estimée |
| `G_stc` | Irradiance de référence | 1 kW/m² | constante |
| `PR` | Ratio de performance | sans unité | 0,75 |
| `E(m)` | Énergie produite pendant le mois | kWh | résultat |

### Source de l'ensoleillement

API NASA POWER, point « climatology » :
`https://power.larc.nasa.gov/api/temporal/climatology/point`

- paramètre `ALLSKY_SFC_SW_DWN` : rayonnement solaire descendant à la surface,
  tous ciels (nuages compris) ;
- communauté `RE` (énergies renouvelables) : valeurs en kWh/m²/jour ;
- réponse : une moyenne par mois (`JAN` à `DEC`), calculée sur plusieurs années
  (2001-2020 par défaut).

## 3. Modèle de calcul

```
E(m)    = H(m) × N(m) × (Pc / G_stc) × PR
E_annee = somme des E(m), m = 1..12
```

Comme `Pc = S × η × G_stc`, la formule s'écrit aussi :

```
E(m) = H(m) × N(m) × S × η × PR
```

### Taille de l'installation : surface et/ou puissance crête

Au moins une des deux valeurs doit être saisie.

| Saisie | Puissance utilisée | Surface | Rendement `η` |
|---|---|---|---|
| Puissance seule | saisie | estimée : `Pc / 0,20` | supposé : 20 % |
| Surface seule | estimée : `S × 0,20` | saisie | supposé : 20 % |
| Les deux | saisie | saisie | calculé : `Pc / S` |

Le rendement supposé de 20 % est un ordre de grandeur pour des modules récents ;
des modules anciens produisent moins par m².

Quand les deux sont saisies, la puissance crête est prioritaire : la surface ne
change pas la production et sert à vérifier la cohérence (`η ≤ 30 %`).

### Exemple

Données d'illustration (non issues de la NASA) : `Pc = 3 kWc`, `S = 15 m²`,
mois de juin avec `H = 5,5 kWh/m²/jour`.

```
η       = 3 / 15                    = 20 %
E(juin) = 5,5 × 30 × 3 × 0,75       = 371,25 kWh
```

## 4. Pertes prises en compte

Elles sont regroupées dans `PR = 0,75`. Le détail ci-dessous est une
répartition **indicative**, choisie pour illustrer cette valeur ; elle n'est ni
mesurée ni calculée par l'application.

| Perte | Hypothèse | Facteur |
|---|---|---|
| Échauffement des cellules (au-dessus de 25 °C) | 8 % | 0,92 |
| Onduleur (courant continu vers alternatif) | 4 % | 0,96 |
| Câblage | 2 % | 0,98 |
| Disparités entre modules | 2 % | 0,98 |
| Salissures (poussière, neige, feuilles) | 3 % | 0,97 |
| Réflexion, spectre, faible éclairement | 3 % | 0,97 |
| Indisponibilité, vieillissement | 3 % | 0,97 |
| Ombrage léger | 3 % | 0,97 |
| **Produit des facteurs** | | **≈ 0,75** |

Les pertes se multiplient, elles ne s'additionnent pas.

## 5. Hypothèses et limites

- **Panneaux horizontaux.** `H(m)` est mesuré sur un plan horizontal :
  l'inclinaison et l'orientation ne sont pas prises en compte. En France, des
  panneaux inclinés plein sud produisent en général plus sur l'année, surtout en
  hiver : l'estimation est alors plutôt basse. Pour des panneaux mal orientés,
  elle peut être trop haute.
- **PR constant toute l'année.** En réalité il est souvent meilleur par temps
  froid et moins bon en été.
- **Année moyenne.** Une année donnée peut s'écarter de la moyenne.
- **Résolution spatiale grossière.** Les données satellitaires représentent une
  maille d'environ un degré pour le rayonnement : relief, brouillards locaux et
  ombres proches ne sont pas vus.
- **Pas d'ombrage réel** (masques proches ou lointains).
- La température mesurée au lieu n'intervient pas dans le calcul.

C'est une estimation de premier ordre, qui ne remplace pas une étude
d'installateur.

## 6. Organisation du code

| Fichier | Rôle |
|---|---|
| `lib/provider/nasa_power_provider.dart` | `getEnsoleillementMensuel()` : appel NASA et cache |
| `lib/solaire/calcul_production.dart` | `calculerProductionMensuelle()` et `rendementModule()` |
| `lib/solaire/formulaire_solaire.dart` | saisie et validation (nombres > 0) |
| `lib/solaire/solaire.dart` | enchaînement et affichage des résultats |
| `lib/solaire/graphe_solaire.dart` | diagramme en barres mensuel (`fl_chart`) |

## Sources

- [NASA POWER](https://power.larc.nasa.gov/)
- [photovoltaique.info : puissance et rendement des modules](https://www.photovoltaique.info/fr/realiser-une-installation/choix-du-materiel/caracteristiques-des-panneaux-photovoltaiques/performance-des-modules-photovoltaiques/puissance-et-rendement-des-modules/)
- [photovoltaique.info : rendement d'un système photovoltaïque](https://www.photovoltaique.info/fr/realiser-une-installation/choix-du-materiel/larchitecture-electrique/rendement-dun-systeme-photovoltaique/)