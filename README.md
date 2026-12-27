# Whale Strike ABM — Team Outliers

Agent-based model (NetLogo) of shipping lane relocation and blue whale strike risk off southern Sri Lanka.

**Research question:** How can shipping-related blue whale mortality be reduced off the southern coast of Sri Lanka?

Team: Meegama L.H. (225528L), Denuri T.T.L. (225508C), Aththanayaka A.M.D.L. (225506T), Peiris D.P.S.S. (225532T)

## How to run

1. Install **NetLogo 6.4.0** (everyone must use the same version).
2. Open `whale_strike.nlogo` (keep the `src/` and `data/` folders next to it). The model uses NetLogo's GIS extension, which comes with NetLogo.
3. Press **setup**, then **go**.

## Project structure

| File | What it contains | Owner |
|---|---|---|
| `whale_strike.nlogo` | Interface (sliders, plots), all variable declarations, `setup`, `go` | Person D |
| `src/environment.nls` | Ocean grid, coast, food, lane positions | Person A |
| `src/whales.nls` | Whale movement, surfacing, death | Person A |
| `src/ships.nls` | Routes, ship movement, strikes, lethality | Person B |
| `src/social.nls` | Detection, public pressure, companies, government | Person C |
| `src/boats.nls` | Whale-watching and fishing boats | Person D |
| `data/` | Real data: ship presence grid from Global Fishing Watch (`.asc` + `.prj`) | Everyone |
| `docs/parameters.md` | Agreed parameters, units and sources | Everyone |
| `results/` | BehaviorSpace CSV outputs | Everyone |

In NetLogo, the `.nls` files open from the **Includes** menu on the Code tab.

## Status of the base model

- Working: real map of the area south of Sri Lanka (79.5–82.0 °E, 5.0–6.5 °N) with real ship traffic from Global Fishing Watch, real lane positions, whales and food, ships on current/southern routes, strikes along the full path, speed-based lethality, carcass detection, public pressure.
- Working (Dec 2026 update): ship speeds drawn from real 2026 AIS speeds; shipping companies choose their route each month (cost, reputation, imitation); the government proposes relocation to the IMO once a year and the new lane applies after a delay; extra km, hours and fuel per ship; BehaviorSpace experiments E0–E7 (Tools > BehaviorSpace).
- TODO: small boats (`boats.nls`); run E0 first and set `strike-chance` so that mean `expected-deaths-2025` is about 20 (see `docs/parameters.md`).

## Running the experiments

Tools > BehaviorSpace, pick E0 first, then E1…E7, Run, choose "Table output", save the CSV in `results/`. Set "Simultaneous runs in parallel" to the number of CPU cores. E0–E3, E6 and E7 runs are 1 model year each; E4 and E5 are 10 years each and are slow, so run them last.

## Rules for working together

1. **Pull** before you start working.
2. Make a **branch** for each task (e.g. `ships-fuel-model`).
3. Edit **only your own file** where possible.
4. **New variables** (globals, `-own`, sliders) go in `whale_strike.nlogo`; ask Person D, and add them to `docs/parameters.md`.
5. Make sure the model still opens and runs before you push.
6. Open a **pull request**; another member checks it runs, then merges into `main`.
7. `main` must always run.

## Units

1 patch = 0.01° ≈ 1.11 km · 1 tick = 10 minutes · 144 ticks = 1 day · 52,560 ticks = 1 year · speeds in knots (1 knot = 1.852 km/h).
