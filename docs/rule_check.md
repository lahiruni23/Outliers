# Rule check, 27 December 2026

Every rule was checked with two questions: is there evidence, and does it behave like the real system?
"Test" means a stand-alone copy of the rules written in C, not NetLogo. NetLogo runs must confirm these numbers.

## Wrong or unrealistic, now changed

| Rule | Before | Problem | Now |
|---|---|---|---|
| Where whales are | Spread along the whole coast | Only ~46 of 270 whales were in the survey box (test) | Band along the westbound lane; ~253 in the box (published 226–322) |
| Months when dead whales drift away | May–September | The survey paper says the opposite: December–April | December–April |
| Whale speed | 6 km/h travelling | Tagged blue whales average 3.7 km/h | 3.7 km/h travelling, 1.05 km/h feeding |
| Food patches | 12 | Whales piled up ~3 times denser than the published peak | 30 |
| Strike radius | 25 m | Rounded guess | 22.4 m, from the published formula |
| Ships in a lane | All on one exact line | Real ships spread out | 2.5 km in lanes, 12 km on the southern route |
| Ship direction | 50/50 | Data shows 45/55 | 45% east, 55% west |
| Lane move | Every ship moves | Ships visiting ports would stay | 15% stay (E1b, E4, E5) |
| Strike chance | 0.05 | Depends on the whale area, which changed | 0.008, to be set with E0 |

## Checked and kept

| Rule | Why |
|---|---|
| Lane positions, ship speeds, 33% going south | Measured from GFW data |
| 15 nm southern route | Ships that go south by choice today have a median position of 5.51° N; a 15 nm shift gives 5.47–5.57° N |
| 25% of time at the surface | Used in Priyadarshana et al. (2016) |
| Chance a hit kills | Garrison et al. (2025), with the 2007 rule beside it |
| Companies rarely change; government does nothing | Matches 2013–2026 shares and Sri Lanka's position in 2023 |
| One speed mix for both routes | Southern ships are faster (13.2 vs 11 kn), but with the 2025 rule this changes lethality by only ~2 points |

## Assumed: no source found

| Rule | Does it matter? |
|---|---|
| Number, size, life and drift of food patches; feeding threshold | Little: the effect of a 15 nm move stayed between 82% and 98% when each was changed (test, with food-width-km 11). E7 repeats part of this in NetLogo |
| Public pressure fades 1% a day; 40 companies; yearly review | Only affects E4 and E5. Report these as "what if" results |
| Government threshold | Only affects E4 |
| 110 ships a day | From MEPC 80/16/3 (>40,000 a year). Our cargo-only data shows ~58. It changes the number of encounters, not the percentage cut |

## Say this in the report

- The 95% cut at 15 nm is **calibrated** to the published study, so it is not a new finding. The results for 5, 10 and 20 nm are the model's own.
- The number of deaths is calibrated too. Report percentages and comparisons, not exact deaths.
- Whale numbers are from 2014–15. Sightings have fallen a lot since.

## Not built yet

`boats.nls` is empty. The proposal includes whale-watching and fishing boats.
