# Indicateurs MT5 au style TradingView

Indicateurs TradingView réécrits en MQL5, avec le même calcul et le même rendu, pour tout faire sur MT5 avec les prix de la prop firm.

## Indicateurs

| Fichier | Indicateur TradingView |
|---|---|
| `Indicators/LGD_CSD_Fib.mq5` | Liquidity Grab, CSD & Focused Fibonacci (LGD+CSD+Fib) |
| `EA/CarnetXAU.mq5` | EA du Carnet XAU 2.16 : plan de Claude dessiné au style TradingView (base 2.14 du carnet) |
| `EA/CalculateurXAU.mq5` | Calculateur XAU 4.03 : outil position au style TradingView, mode sans restrictions (base 4.01 du carnet) |
| `Indicators/CX_Execution.mq5` | CX Écran 2 · Exécution : BoS/ChoCh, liquidité TFlab, EQH/EQL, IMFVG, LDZ, FVG Sessions, ICT HTF FVGs |
| `Indicators/TV_Chart_Style.mq5` | Style du graphique clair TradingView (bougies, fond, sans grille ni volumes) |
| `Indicators/CX_Gravity.mq5` | Recréation (code fermé) : ancre du jour COMEX, zones Repel et pics de volume Asie / New York |
| `Indicators/CX_Flow.mq5` | Recréation (code fermé) : biais directionnel, sweep, OB/BB, MSS, signal et checklist |
| `Indicators/CX_P2P.mq5` | Recréation (code fermé) : niveaux Asie / Londres / PDH / PDL / TDO, inversion de FVG, MSS, cibles Fibonacci |
| `Indicators/CX_RangeBreaker.mq5` | Recréation (code fermé) : compression, cassures et retournements de mèche |
| `Indicators/CX_BosChoch.mq5` | BOS & CHoCH (pivots, cassures à la clôture, tendance) |
| `Indicators/CX_LiqSmcTjr.mq5` | Liquidity Swings & Sweeps + TJR Swing High/Low + BOS + FluidTrades SMC Lite + IMFVG, affichage TradingView (même calcul que `Pine/CX_LiqSmcTjr.pine`) |
| `Indicators/CX_Systeme.mq5` | MT5 : CX Système NAS100 (épuré) — Liquidity Grab (SFP) comme CX LGrab sur TradingView, carte de liquidité (heure de New York), FVG M15 / H1 activables, petit tableau, alertes SFP |
| `Indicators/CX_Press.mq5` | MT5 (panneau inférieur, tracés natifs) : portage de `Pine/CX_Pressure.pine` — pression achat / vente, Fast / Core / Strong / Established Trend, Covered, Pressure Cross, Pre Signals, tableau, alertes |
| `Indicators/CX_Signal.mq5` | MT5 : CX Signal 1.10 — BUY / SELL avec SL et TP (Strong de CX Press après prise de la carte de CX Système, croix ratée) + Range Breaker |
| `Indicators/CX_Groupe1.mq5` | MT5 (modèle CX) : groupe 1 — Key Liquidity (niveaux, sweeps, FVG / IFVG, CISD / MSS), sessions + profil Volume / TPO, ADR / AWR / AMR, SMT + PSP / PCP, signaux BUY / SELL / SL / TP |
| `Indicators/CX_Groupe2.mq5` | MT5 (modèle CX) : groupe 2 — biais D / W, CRT multi-UT + SSMT + CISD, bougies HTF, True Opens + première FVG, cycles QT, AMD Phases, signaux BUY / SELL / SL / TP |
| `Indicators/CX_Structure.mq5` | MT5 (modèle CX) : CX Structure — niveaux clés, BSL / SSL (UT au choix) notés par le volume, Sweep, profil de jambe, volume profile à droite (POC / VAH / VAL), Fibonacci auto + OTE avec confluence |
| `Pine/CX_Liquidity.pine` | TradingView (Pine v6) : séances et liquidité ISLB, sweeps, premium / discount, biais, POI |
| `Pine/CX_Setups.pine` | TradingView (Pine v6) : FVG HTF, 4 setups avec tableaux, entrée / SL / TP |
| `Pine/CX_SweepsSwings.pine` | TradingView (Pine v5) : Liquidity Sweeps + Liquidity Swings (LuxAlgo) + BOS & CHoCH réunis |
| `Pine/CX_Composition.pine` | TradingView (Pine v6) : SMC (structure) + IMFVG + Reversal Trap + Liquidity Swings + H4 précédente + Liquidity Sweeps + Liquidity Pools + TJR Swing High/Low + BOS |
| `Pine/CX_LiqSmcTjr.pine` | TradingView (Pine v6) : Liquidity Swings & Sweeps + TJR Swing High/Low + BOS + FluidTrades SMC Lite + IMFVG |
| `Pine/CX_AVPT.pine` | TradingView (Pine v6) : Anchored VWAP Pullback & Target Zones [PhenLabs] sans courbe ni bandes VWAP, + tableau des signaux D1 → M5 (bas droite) |
| `Pine/CX_LiqGrab.pine` | TradingView (Pine v6) : Liquidity Grab (SFP, validation volume UT inférieure) + FVG + MSS/BOS, signal et alerte SFP → FVG → MSS + Triad Frame Basic (sessions, PDH/PDL, PWH/PWL, PMH/PML, opens) + CX Signal (BUY / SELL avec SL et TP : Strong après prise de la carte, croix ratée) + Range Breaker |
| `Pine/CX_KeyLiq.pine` | TradingView : Key Liquidity Levels & Confirmation (reproduction Milana Trades) — niveaux, sweeps, FVG / IFVG, CISD / MSS + signaux BUY / SELL / SL / TP |
| `Pine/CX_SessionProfile.pine` | TradingView : Session Liquidity & Profile (reproduction Milana Trades) — sessions, liquidité, profil Volume / TPO, POC / VAH / VAL |
| `Pine/CX_ADR.pine` | TradingView : Average Range Projection ADR / AWR / AMR (reproduction Milana Trades) |
| `Pine/CX_SMT.pine` | TradingView : SMT Divergence + PSP / PCP (reproduction Milana Trades) + signaux BUY / SELL / SL / TP |
| `Pine/CX_Groupe1.pine` | TradingView : groupe 1 en un seul indicateur (KeyLiq + Sessions & Profil + ADR + SMT), modules activables |
| `Pine/CX_Groupe2.pine` | TradingView : groupe 2 (reproductions Milana Trades) — biais D/W, CRT, CRT multi-UT + SSMT + CISD, bougies HTF, True Opens + première FVG, cycles Quarterly Theory, AMD Phases + signaux BUY / SELL / SL / TP |
| `Pine/CX_Combo.pine` | TradingView : combinaison choisie (sans signal) — SMT +SMT / −SMT, PSP / PCP, tableau biais D / W / H4 (+1 UT) avec raison + corrélation, CRT du graphique, CRT multi-UT H1 / H4 / D1 avec 0,5, SSMT, Round Number Levels (section QuantAlgo, CC BY-NC-SA 4.0) |
| `Pine/CX_Structure.pine` | TradingView : niveaux clés PDH / PDL / PDC, PWH / PWL, PMH / PML, ouvertures jour / semaine / année, liquidité au repos BSL / SSL notée par le volume, EQH / EQL H1 + M15, Sweep ✓, profil de jambe, Fibonacci auto + zone OTE avec confluence, volume profile (POC, VAH / VAL) + profil J-1 + naked POC + Supertrend + tableau POC jambe MTF |
| `Pine/CX_Signaux.pine` | TradingView : CRT 4H + CRT Daily + CX Range Breaker + structure M15 / H1 (niveaux ×2, tableau direction + BOS) + bougies de price action + Liquidity Grab (SFP) / Rejection Blocks (RJB) + EMA 20 / 50 / 100 / 200 + VWAP Divergence |
| `Pine/CX_Pressure.pine` | TradingView (Pine v6, panneau) : pression achat / vente, Fast / Core / Strong / Established Trend, Long / Short Covered, Pressure Cross, Pre Signals, jauge de force, tableau |

## Installation

1. MT5 : Fichier > Ouvrir le dossier des données > `MQL5/Indicators`.
2. Copier le fichier `.mq5`, l’ouvrir dans MetaEditor, compiler (F7).
3. Glisser l’indicateur sur le graphique. Il cohabite avec les EA CarnetXAU et CalculateurXAU.

## Notes

- Dessin en CCanvas (transparence ARGB, étiquettes arrondies), police Trebuchet MS.
- L’échelle d’affichage de Windows est prise en compte automatiquement.
- La bougie en cours est recalculée à chaque tick, comme sur TradingView.

## CarnetXAU et CalculateurXAU

Les deux EA appartiennent au Carnet XAU. Les retouches d’affichage faites ici partent de la version livrée par le carnet ; chaque nouvelle version doit être transmise au carnet pour que les deux restent identiques.
