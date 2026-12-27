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
| Lane direction | westbound north band, eastbound south band | Priyadarshana et al. (2016) Fig. 1; GFW 2026 tracks: 99.6% of ships in the north band westbound, 100% in the south band eastbound |

## Sliders (interface)

| Parameter | Default | Range | Unit | Source / status |
|---|---|---|---|---|
| `n-whales` | 270 | 1–500 | whales | Survey 2014–15: ~270 (95% CI 226–322), Priyadarshana et al. (2016). **Out of date**: sightings have fallen since 2018 and NARA reported a drop of over 90% in 2024 (Mongabay 2025). E6 tests 270, 135 and 27 |
| `seasonal-whales?` | on | on/off | — | Whale numbers follow the monthly index below (on) or stay at n-whales (off) |
| `surface-fraction` | 0.25 | 0–1 | chance per tick | Priyadarshana et al. (2016) used 0.25 time at surface |
| `food-peak-km` | 11 | 0–40 | km south of Dondra Head | Highest whale density is along the westbound lane (Priyadarshana et al. 2016) |
| `food-width-km` | 10 | 2–30 | km | **calibrated** (south side) so a 15 nm move cuts encounters by ~95% (Priyadarshana et al. 2016). North side fixed at 4 km: few whales on the shallow shelf |
| `year-to-year-variation?` | on | on/off | — | Each simulated year is drawn as normal or wet |
| `p-wet-year` | 0.33 | 0–1 | chance | **assumption** — 1 wet year (2011) in the 3 years studied by de Vos et al. (2014) |
| `wet-year-shift-km` | 5 | 0–10 | km | Wet year 2011: mean sighting distance 16.6 km vs ~11.7 km (de Vos et al. 2014) |
| `n-food-patches` | 30 | 1–80 | patches | **assumption**, tested in E7 |
| `food-drift-km` | 5 | 0–20 | km/day | **assumption** — drift of food patches with currents |
| `forage-threshold` | 0.3 | 0–1 | food | **assumption** — above this food level a whale forages instead of searching |
| `ships-per-day` | 110 | 0–200 | ships/day | >40,000 transits/year (MEPC 80/16/3) |
| `speed-mode` | "real 2026 mix" | chooser | — | "real 2026 mix": speeds of 3,967 cargo transits, GFW AIS Sep–Nov 2026 (gate version v2), sampled from the deciles 6, 8.2, 9.4, 10.1, 11, 11, 12, 13.2, 14.6, 16.4, 21.9 kn (median 11, mean 11.9). "fixed": all ships at `ship-speed-knots` (E1–E3) |
| `ship-speed-knots` | 14 | 8–20 | knots | Used only in "fixed" mode. Mean 13.9 kn in 2016 (Priyadarshana et al. 2016); the proposal's baseline |
| `lane-shift-nm` | 15 | 0–25 | nm | Proposed new TSS ~15 nm south (MEPC 80/16/3) |
| `percent-rerouting` | 33 | 0–100 | % of through ships | GFW Sep–Nov 2026: 33.2% of full transits; MEPC 80/16/3: ~33% in 2022–23, ~20% in 2013 |
| `port-traffic-percent` | 15 | 0–50 | % of ships | Ships visiting Sri Lankan ports stay on the current lane (~15%, R. Leaper, Discover Wildlife 2025) |
| `strike-radius-m` | 22.4 | 10–100 | m | Half of (ship beam 32 m + 0.64 × whale length 20 m), Priyadarshana et al. (2016) |
| `strike-chance` | 0.008 | 0–0.45 | chance | **Calibrated, not measured.** Start value from a stand-alone copy of the rules (~2,640 encounters a year in 2014 conditions). **Set it with E0**: new value = 0.008 × target / mean `expected-deaths-2025`. Targets: low 8, middle 20, high 45 deaths a year. Upper limit 0.45: blue whales dived away in 55% of ship passages (McKenna et al. 2015) |
| `lethality-rule` | "2025 large ships" | chooser | — | "2025 large ships": Garrison et al. (2025), ships ≥108 m: 89% at 10 kn, 93% at 14 kn. "2007 all ships": Vanderlaan & Taggart (2007): 31% and 70%. Every run reports expected deaths under both |
| `p-detect` | 0.25 | 0–1 | chance, yearly average | 20–30% of strike deaths reported (Nanayakkara 2017) |
| `run-years` | 1 | 1–20 | years | — |
| `replace-dead-whales?` | on | on/off | — | keeps whale numbers constant between scenarios |
| `map-view` | "ship density" | chooser | — | display only |
| `companies-decide?` | on | on/off | — | on: companies choose their route each month; off: share fixed at `percent-rerouting` |
| `n-companies` | 40 | 1–100 | companies | **assumption**. Fleet sizes log-normal (σ = 1), so a few large lines carry most traffic |
| `review-chance` | 0.08 | 0–1 | chance per month | **assumption** — about one policy review a year. Ships rarely switch: 84% of 807 repeat ships always used one route (GFW Sep–Nov 2026) |
| `imitation-beta` | 0.6 | 0–2 | weight | **calibrated** with cost sensitivity to the real shares: 20% (2013), 33% (2022–23 and 2026). E5 tests 0.3 and 1.2 |
| `government-decides?` | off | on/off | — | off = reality: Sri Lanka opposed the move at the IMO in 2023. on = "what if" (E4) |
| `govt-threshold` | 8 | 0–50 | found deaths + pressure | **assumption** — above the ~5 reported deaths a year in 2010–12 that did not lead to a proposal |
| `port-cost-weight` | 0.5 | 0–2 | weight | **assumption** — threshold rises with detour length: threshold × (1 + weight × extra km / 30) |
| `imo-delay-years` | 1 | 0–5 | years | Bay of Fundy: proposed to the IMO in 2002, lanes moved 1 July 2003 |

## Fixed values in code

| Value | Where | Status |
|---|---|---|
| Lethality 2025: `1 / (1 + exp(−(−1.744 + 2.498 + 0.129 × knots)))`; 2007: `1 / (1 + exp(4.89 − 0.41 × knots))` | ships.nls `p-lethal-2025`, `p-lethal-2007` | Garrison et al. (2025) Table 3; Vanderlaan & Taggart (2007). **assumption**: all ships are 108 m or longer |
| Whale speed: 0.18 km/tick (1.05 km/h) feeding, 0.62 km/tick (3.7 km/h) travelling | whales.nls | Satellite tags, blue whales in the NE Pacific (Bailey et al. 2009) |
| Searching whales look 5 km ahead in 8 directions | whales.nls `search` | **assumption** |
| Food patch size 3–8 km, life 5–30 days, strength rises then fades | environment.nls | **assumption** |
| Half of arriving whales join an existing food patch | whales.nls `place-whale` | **assumption** |
| Foraging whales move away when 3+ others are within 1 km | whales.nls `forage` | **assumption** — gives groups of ~2–3 within 1 km (real mean ~3) |
| Monthly whale index (whales per trip, Mirissa 2015): Jan 4.3, Feb 1.5, Mar 2.9, Apr 5.8, May 1.2, Jun 1.6*, Jul 2.1*, Aug 2.5, Sep 0.5, Oct 0.6, Nov 0.3, Dec 5.5 (*no data — interpolated) | whales.nls | Liyanage et al. (2023); one operator, opportunistic data |
| Day 0 of the model = 1 January | main file | — |
| Route taper 42 km | ships.nls `taper-km` | Makes the 15 nm route 16.7 km (9 nm) longer; Priyadarshana et al. (2016) estimate 5–12 nm |
| Fuel = km × (speed / 14)² | ships.nls `record-leg` | **assumption** (relative units) |
| Pressure fades 1% per day | social.nls `update-social` | **assumption** |
| Drift season December–April (NE monsoon) | social.nls | Priyadarshana et al. (2016). Detection × 0.75 then and × 1.5 otherwise: **assumption** that finding is half as likely |
| Ships spread sideways: 2.5 km in the lanes, 12 km on the voluntary southern route | ships.nls | Measured from the GFW map off Dondra Head |
| 45% eastbound, 55% westbound | ships.nls | GFW, 4,053 crossings, Sep–Nov 2026 |
| Survey box 79.85–81.20 °E, from 5.46 °N | environment.nls | Size from Priyadarshana et al. (2016); longitudes **assumption** (not given in the paper) |
| Company cost sensitivity ~ Normal(1.5, 0.5), reputation concern ~ Normal(0.6, 0.18), at least 0 | social.nls `setup-companies` | cost mean **calibrated** to the 2013–2026 shares; the rest **assumption** |
| At the start the most willing companies reroute first | social.nls `setup-companies` | **assumption** |
| Company choice: P(reroute) = 1 / (1 + exp(−6U)), U = reputation × P/(P+3) + β × share + 0.8 (if already rerouting) − cost × extra km/30 | social.nls `monthly-decisions` | **assumption** — logit choice; 0.8 = habit / switching cost |
| Government evidence = deaths found this year + public pressure | social.nls `yearly-decisions` | **assumption** |
| Extra km of the southern route = 2 × (√(42² + shift²) − 42), 16.7 km at 15 nm | social.nls `south-extra-km` | from route geometry |
| Extra time and fuel measured against a ship on the current lane at 14 kn | ships.nls `finish-transit` | proposal baseline |
| Slowest transit speed 6 kn | ships.nls `pick-speed` | 2% of transits below this left out (mostly ships that stopped) |
| Same speed mix on both routes | ships.nls `pick-speed` | simplification — GFW 2026 median is 11 kn in the lanes, 13.2 kn on the 15 nm south band |

## Validation targets

**Main target for calibration: about 20 blue whale deaths a year in 2014 conditions (range 16–60).** 11 reported blue whale ship-strike deaths in Jan 2010–Apr 2012 (~4.7 a year) ÷ 20–30% of deaths reported (Nanayakkara, 2017) = 16–24. OceanCare gives 30–60. A stricter review (Brownell et al., IWC SC/67a/HIM/11) accepts only about 3 blue whale cases, so the real number is very uncertain.

| Target | Value | Source |
|---|---|---|
| Whale–ship interactions per year (survey area) | ~1,016 | Priyadarshana et al. (2016) |
| Reduction if lane moved 15 nm south | ~95% | Priyadarshana et al. (2016) |
| Blue whale ship-strike deaths per year | 30–60 (NGO estimate) | OceanCare (2023) |
| Mean group size | ~2.6–3.1 (max 20) | NARA 2018 survey; Liyanage et al. (2023) |
| Whales concentrate along the shelf edge, Dondra Head to Galle | qualitative | Liyanage et al. (2023); NARA 2018 survey |

## Experiments (BehaviorSpace)

| Name | Varies | Fixed | Length | Runs |
|---|---|---|---|---|
| E0_calibration_2014 | nothing | 270 whales, 20% south, 14 kn: conditions of the 2014–15 surveys | 1 yr | 30 |
| E1_lane_relocation | `lane-shift-nm` 0, 5, 10, 15, 20 | all ships comply, 14 kn | 1 yr | 150 |
| E1b_port_ships_stay | `port-traffic-percent` 0, 15 | 15 nm move, 14 kn | 1 yr | 60 |
| E2_speed_reduction | `ship-speed-knots` 10–18 | current lane; compare expected deaths 2007 and 2025 | 1 yr | 150 |
| E3_combined_measures | shift 0/15 × speed 14/10 | all ships comply | 1 yr | 120 |
| E4_detection_pressure | `p-detect` 0.1, 0.3, 0.6 | companies and government decide, real speeds | 10 yr | 30 |
| E5_voluntary_adoption | `percent-rerouting` 0/10/25/50 × `imitation-beta` 0.3/1.2 | companies decide, no government | 10 yr | 80 |
| E6_fewer_whales | `n-whales` 270, 135, 27 × shift 0/15 | all ships comply, real speeds | 1 yr | 180 |
| E7_check_food_assumption | `n-food-patches` 15, 30, 60 × shift 0/15 | all ships comply, 14 kn | 1 yr | 60 |

E4 and E5 use 10 repetitions (the proposal said about 30) because companies change slowly, so each run needs 10 years.

Tests of the company rules (stand-alone script, **not NetLogo results**):

- History: starting from 20%, median share ~33% after 10 years and ~35% after 13 (real: 33% in 2022–23 and 2026).
- E4, p-detect 0.1 / 0.3 / 0.6: government proposes within 10 years in 0% / 57% / 100% of runs.
- E5, median share after 10 years for starting shares 0 / 10 / 25 / 50%: beta 0.3 → 23 / 24 / 27 / 31%; beta 1.2 → 79 / 90 / 96 / 99%.

## Still to add

Boats: near-miss distance, number of watch-boats and fishing boats · Whales: real depth layer (GEBCO, 1,000 m contour) instead of distance from coast.
