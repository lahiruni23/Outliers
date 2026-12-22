# Parameters and assumptions

Every value marked **assumption** is a placeholder and must be checked, calibrated, or tested with sensitivity analysis before results are reported.

## Map and units

| Item | Value | Source |
|---|---|---|
| Study area | 79.5–82.0 °E, 5.0–6.5 °N | Survey area of Priyadarshana et al. (2016) |
| Patch size | 0.01° ≈ 1.11 km | Global Fishing Watch grid resolution |
| World size | 250 × 150 patches | — |
| Tick | 10 minutes (144 per day, 52,560 per year) | — |
| Ship density layer | `data/ship_presence_south_SL_2026.asc`, presence hours per cell, all vessel types | Global Fishing Watch AIS, 16 Sep – 16 Dec 2026 |
| Land mask | cells with no value in the same file | Rebuilt from where AIS data stops (matches Mirissa and Dondra Head within ~1 km) |
| Lane bands | ~5.82 °N (~11 km south of Dondra Head) and ~5.72 °N (~22 km) | Measured from the GFW layer |
| Lane direction | westbound north band, eastbound south band | **assumption** — data has no direction |

## Sliders (interface)

| Parameter | Default | Range | Unit | Source / status |
|---|---|---|---|---|
| `n-whales` | 270 | 1–500 | whales | Whales in the area in Feb–Apr: Priyadarshana et al. (2016) ~270 (95% CI 226–322) |
| `seasonal-whales?` | on | on/off | — | Whale numbers follow the monthly index below (on) or stay at n-whales (off) |
| `surface-fraction` | 0.25 | 0–1 | chance per tick | Priyadarshana et al. (2016) used 0.25 time at surface |
| `food-peak-km` | 12 | 0–40 | km from coast | Normal-year mean sighting distance ~11.7 km (de Vos et al. 2014); highest densities in the lanes (Priyadarshana et al. 2016) |
| `food-width-km` | 6 | 2–30 | km | **assumption** — width of the shelf-edge habitat band |
| `year-to-year-variation?` | on | on/off | — | Each simulated year is drawn as normal or wet |
| `p-wet-year` | 0.33 | 0–1 | chance | **assumption** — 1 wet year (2011) in the 3 years studied by de Vos et al. (2014) |
| `wet-year-shift-km` | 5 | 0–10 | km | Wet year 2011: mean sighting distance 16.6 km vs ~11.7 km (de Vos et al. 2014) |
| `n-krill-patches` | 12 | 1–40 | patches | **assumption** — number of krill patches at a time |
| `krill-drift-km` | 5 | 0–20 | km/day | **assumption** — drift of krill patches with currents |
| `forage-threshold` | 0.3 | 0–1 | food | **assumption** — above this food level a whale forages instead of searching |
| `ships-per-day` | 110 | 0–200 | ships/day | >40,000 transits/year (MEPC 80/16/3) |
| `ship-speed-knots` | 14 | 8–20 | knots | Mean 13.9 kn in the lanes (Priyadarshana et al. 2016) |
| `lane-shift-nm` | 15 | 0–25 | nm | Proposed new TSS ~15 nm south (MEPC 80/16/3) |
| `percent-rerouting` | 33 | 0–100 | % of ships | ~33% already south of the TSS (MEPC 80/16/3); placeholder until companies decide (social.nls) |
| `strike-radius-m` | 25 | 10–100 | m | **assumption** — half of (ship beam 32 m + 0.64 × whale length 20 m) ≈ 22 m, Priyadarshana et al. (2016) |
| `strike-chance` | 0.08 | 0–1 | chance | **assumption — calibration knob**: a rough static check gives ~31 deaths/year (normal year) and ~44 (wet year), inside the 30–60/year estimate. **Recalibrate by running the model**, because krill patches make whales cluster |
| `p-detect` | 0.25 | 0–1 | chance | Reported strikes may be 20–30% of the total (Nanayakkara 2017); 2% in Williams et al. (2011) |
| `run-years` | 1 | 1–20 | years | — |
| `replace-dead-whales?` | on | on/off | — | keeps whale numbers constant between scenarios |
| `map-view` | "ship density" | chooser | — | display only |

## Fixed values in code

| Value | Where | Status |
|---|---|---|
| Lethality `1 / (1 + exp(4.89 − 0.41 × knots))` | ships.nls `p-lethal` | Vanderlaan & Taggart (2007) |
| Whale speed: 0.2 km/tick foraging, 1 km/tick searching | whales.nls | **assumption** |
| Searching whales look 5 km ahead in 8 directions | whales.nls `search` | **assumption** |
| Krill patch size 3–8 km, life 5–30 days, strength rises then fades | environment.nls | **assumption** |
| Half of arriving whales join an existing krill patch | whales.nls `place-whale` | **assumption** |
| Foraging whales move away when 3+ others are within 1 km | whales.nls `forage` | **assumption** — gives groups of ~2–3 within 1 km (real mean ~3) |
| Monthly whale index (whales per trip, Mirissa 2015): Jan 4.3, Feb 1.5, Mar 2.9, Apr 5.8, May 1.2, Jun 1.6*, Jul 2.1*, Aug 2.5, Sep 0.5, Oct 0.6, Nov 0.3, Dec 5.5 (*no data — interpolated) | whales.nls | Liyanage et al. (2023); one operator, opportunistic data |
| Day 0 of the model = 1 January | main file | — |
| Route taper 20 km | ships.nls `taper-km` | **assumption** |
| Fuel = km × (speed / 14)² | ships.nls `record-leg` | **assumption** (relative units) |
| Pressure fades 1% per day | social.nls `update-social` | **assumption** |
| Offshore-current months 5–9, detection × 0.5 | social.nls | placeholder — confirm months |

## Validation targets

| Target | Value | Source |
|---|---|---|
| Whale–ship interactions per year (survey area) | ~1,016 | Priyadarshana et al. (2016) |
| Reduction if lane moved 15 nm south | ~95% | Priyadarshana et al. (2016) |
| Blue whale ship-strike deaths per year | 30–60 (NGO estimate) | OceanCare (2023) |
| Mean group size | ~2.6–3.1 (max 20) | NARA 2018 survey; Liyanage et al. (2023) |
| Whales concentrate along the shelf edge, Dondra Head to Galle | qualitative | Liyanage et al. (2023); NARA 2018 survey |

## Still to add (agree names first)

Company: cost sensitivity, reputation concern, imitation strength β · Government: decision threshold, IMO delay · Boats: near-miss distance, number of watch-boats and fishing boats · Whales: real depth layer (GEBCO, 1,000 m contour) instead of distance from coast.
