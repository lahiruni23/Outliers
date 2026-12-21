# Parameters and assumptions

Every value marked **assumption** is a placeholder and must be checked, calibrated, or tested with sensitivity analysis before results are reported.

## Sliders (interface)

| Parameter | Default | Range | Unit | Source / status |
|---|---|---|---|---|
| `n-whales` | 20 | 1–100 | whales | assumption |
| `surface-fraction` | 0.2 | 0–1 | chance per tick | assumption |
| `food-scale-km` | 10 | 2–30 | km | assumption (food highest near coast) |
| `ships-per-day` | 100 | 0–200 | ships/day | proposal: >100 merchant ships/day [2], [7] |
| `ship-speed-knots` | 14 | 8–20 | knots | E1 baseline speed |
| `lane-distance-km` | 15 | 5–40 | km from coast | assumption — check TSS position |
| `lane-shift-nm` | 0 | 0–25 | nm | E1: 0, 5, 10, 15, 20; ~15 nm proposed [2], [3] |
| `percent-rerouting` | 0 | 0–100 | % of ships | placeholder until companies decide (social.nls) |
| `strike-radius-m` | 30 | 10–300 | m | assumption |
| `strike-chance` | 0.3 | 0–1 | chance | assumption |
| `p-detect` | 0.3 | 0–1 | chance | E4: 0.1, 0.3, 0.6 |
| `run-years` | 1 | 1–20 | years | — |
| `replace-dead-whales?` | on | on/off | — | keeps whale numbers constant between scenarios |

## Fixed values in code

| Value | Where | Status |
|---|---|---|
| Lethality `1 / (1 + exp(4.89 − 0.41 × knots))` | ships.nls `p-lethal` | Vanderlaan & Taggart (2007) [5] |
| Whale speed 0.5 km/tick (~3 km/h) | whales.nls | assumption |
| Route taper 20 km | ships.nls `taper-km` | assumption |
| Fuel = km × (speed / 14)² | ships.nls `record-leg` | assumption (relative units) |
| Pressure fades 1% per day | social.nls `update-social` | assumption |
| Offshore-current months 5–9, detection × 0.5 | social.nls | placeholder — confirm months |

## Still to add (agree names first)

Company: cost sensitivity, reputation concern, imitation strength β · Government: decision threshold, IMO delay · Boats: near-miss distance, number of watch-boats and fishing boats.
