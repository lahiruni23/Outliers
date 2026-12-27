;; ============================================================
;; Whale Strike ABM  —  Team Outliers
;; Shipping lane relocation and blue whale strike risk off Sri Lanka
;;
;; MAIN FILE: declarations, setup and go only.
;; Each part of the model lives in its own file in src/ (see README).
;; Owner of this file (interface + declarations): Person D
;;
;; Units: 1 patch = 0.01 degree (about 1.11 km), 1 tick = 10 minutes (144 ticks = 1 day)
;; Map: 79.5-82.0 E, 5.0-6.5 N (south of Sri Lanka), loaded from data/ with the GIS extension
;; ============================================================

extensions [ gis ]

__includes [ "src/environment.nls" "src/whales.nls" "src/ships.nls" "src/social.nls" "src/boats.nls" ]

breed [ whales whale ]
breed [ ships ship ]
breed [ watch-boats watch-boat ]
breed [ fishing-boats fishing-boat ]
breed [ food-spots food-spot ]          ;; moving food patches (hidden)
breed [ companies company ]             ;; shipping companies (hidden, social.nls)

globals [
  ticks-per-day          ;; 144
  water                  ;; patches where whales and food can be placed
  km-per-patch           ;; 1.11 km (0.01 degree)
  surfaced-whales        ;; whales at the surface this tick
  ;; geometry (environment.nls)
  lane-north-y           ;; y of the northern lane band (real data, ~5.82 N)
  lane-south-y           ;; y of the southern lane band (real data, ~5.72 N)
  south-shift            ;; distance of the southern route south of the lane, in patches
  ;; whale habitat (environment.nls)
  habitat-peak-km        ;; this year's best habitat, km south of Dondra Head
  wet-year?              ;; true in a wet year (whales further offshore)
  ;; outcomes
  total-encounters       ;; surfaced whale within strike radius of a ship's path
  total-strikes          ;; all strikes
  lethal-strikes         ;; strikes that killed the whale
  total-deaths           ;; true deaths (= lethal-strikes)
  found-deaths           ;; deaths that were detected
  expected-deaths-2007   ;; sum of death chances, Vanderlaan & Taggart (2007) rule
  expected-deaths-2025   ;; sum of death chances, Garrison et al. (2025) rule for large ships
  ships-completed        ;; ships that finished crossing the area
  total-extra-km         ;; extra distance sailed by all finished ships
  ;; social (social.nls)
  total-extra-hours      ;; extra sailing time vs a ship on the current lane at 14 kn
  total-extra-fuel-pct   ;; extra fuel (%) vs a ship on the current lane at 14 kn
  public-pressure
  government-proposed?
  proposal-year          ;; year the government proposed relocation (-1 = never)
  relocated?             ;; true once the IMO-approved new lane applies to all ships
  relocation-year        ;; year the new lane came into force (-1 = never)
  found-this-year        ;; deaths found since the last yearly decision
  year-50pc-reached      ;; time (years) when half the traffic first rerouted (-1 = never)
  ;; monthly records for BehaviorSpace (one value per month)
  pressure-history
  share-history
  deaths-history
]

patches-own [
  land?                  ;; true for land
  food                   ;; food availability (0 to ~1.25)
  ship-density           ;; real ship presence hours (Global Fishing Watch AIS, Sep-Dec 2026)
  habitat                ;; 0-1: how suitable this year for prey and whales
]

whales-own [
  surfaced?              ;; only surfaced whales can be struck
]

ships-own [
  speed-kn               ;; speed in knots
  route                  ;; "current" or "south"
  owner-co               ;; the company that operates this ship
  waypoints              ;; remaining [x y] points of the route
  km-travelled
  port-call?             ;; true = visits a Sri Lankan port, so it stays on the current lane
  fuel-used              ;; relative units
]

food-spots-own [
  spot-radius-km         ;; size of the food patch
  lifetime               ;; days the patch lasts
  age                    ;; days since it appeared
  intensity              ;; 0-1 strength, rises then fades
]

companies-own [
  fleet-share            ;; share of all traffic run by this company (sums to 1)
  cost-sensitivity       ;; how much extra distance/fuel counts against rerouting
  reputation-concern     ;; how much public pressure counts for rerouting
  rerouting?             ;; true = its ships use the southern route
]

watch-boats-own [ ]      ;; TODO (D)
fishing-boats-own [ ]    ;; TODO (D)

to setup
  clear-all
  set ticks-per-day 144
  reset-ticks              ;; started first, because the seasonal whale numbers read the day
  setup-environment
  setup-whales
  setup-ships
  setup-social
  setup-boats
  set pressure-history []
  set share-history []
  set deaths-history []
  update-plots
end

to go
  if ticks >= run-years * 365 * ticks-per-day [ stop ]
  if ticks > 0 and ticks mod (365 * ticks-per-day) = 0 [ start-new-year ]
  if ticks mod ticks-per-day = 0 [         ;; once a day
    update-food-spots
    update-food
    adjust-whale-numbers
    if map-view = "food" [ color-patches ]
  ]
  go-whales
  go-ships
  go-boats
  update-social
  if ticks > 0 and ticks mod (30 * ticks-per-day) = 0 [ monthly-decisions record-history ]
  if ticks > 0 and ticks mod (365 * ticks-per-day) = 0 [ yearly-decisions ]
  tick
end

;; ---------- time ----------
to-report day
  report floor (ticks / ticks-per-day)
end

to-report month-name
  report item (month-of-year - 1) [ "Jan" "Feb" "Mar" "Apr" "May" "Jun" "Jul" "Aug" "Sep" "Oct" "Nov" "Dec" ]
end

to-report month-of-year            ;; 1 to 12 (day 0 = 1 January)
  report 1 + floor ((day mod 365) / 30.42)
end

;; ---------- outputs for monitors and BehaviorSpace ----------
to-report lethal-share
  report ifelse-value (total-strikes > 0) [ lethal-strikes / total-strikes ] [ 0 ]
end

to-report mean-extra-km
  report ifelse-value (ships-completed > 0) [ total-extra-km / ships-completed ] [ 0 ]
end

to-report mean-extra-hours
  report ifelse-value (ships-completed > 0) [ total-extra-hours / ships-completed ] [ 0 ]
end

to-report mean-extra-fuel-pct
  report ifelse-value (ships-completed > 0) [ total-extra-fuel-pct / ships-completed ] [ 0 ]
end

to-report deaths-per-year
  report total-deaths / max (list 1 (day / 365))
end

;; once a month: keep a record so BehaviorSpace can show change over time
to record-history
  set pressure-history lput (precision public-pressure 2) pressure-history
  set share-history lput (precision share-rerouting 3) share-history
  set deaths-history lput total-deaths deaths-history
end

to-report share-on-south-route
  report ifelse-value (any? ships) [ count ships with [ route = "south" ] / count ships ] [ 0 ]
end
@#$#@#$#@
GRAPHICS-WINDOW
240
10
998
468
-1
-1
3.0
1
10
1
1
1
0
0
0
1
0
249
0
149
1
1
1
ticks
30.0

BUTTON
10
10
115
43
setup
setup
NIL
1
T
OBSERVER
NIL
NIL
NIL
NIL
1

BUTTON
125
10
230
43
go
go
T
1
T
OBSERVER
NIL
NIL
NIL
NIL
0

TEXTBOX
10
50
230
65
Whales
11
0.0
1

SLIDER
10
67
230
100
n-whales
n-whales
1
500
270.0
1
1
NIL
HORIZONTAL

SWITCH
10
102
230
135
seasonal-whales?
seasonal-whales?
0
1
-1000

SLIDER
10
137
230
170
surface-fraction
surface-fraction
0
1
0.25
0.05
1
NIL
HORIZONTAL

TEXTBOX
10
172
230
187
Habitat and food patches
11
0.0
1

SLIDER
10
189
230
222
food-peak-km
food-peak-km
0
40
11.0
1
1
km
HORIZONTAL

SLIDER
10
224
230
257
food-width-km
food-width-km
2
30
10.0
1
1
km
HORIZONTAL

SWITCH
10
259
230
292
year-to-year-variation?
year-to-year-variation?
0
1
-1000

SLIDER
10
294
230
327
p-wet-year
p-wet-year
0
1
0.33
0.01
1
NIL
HORIZONTAL

SLIDER
10
329
230
362
wet-year-shift-km
wet-year-shift-km
0
10
5.0
1
1
km
HORIZONTAL

SLIDER
10
364
230
397
n-food-patches
n-food-patches
1
80
30.0
1
1
NIL
HORIZONTAL

SLIDER
10
399
230
432
food-drift-km
food-drift-km
0
20
5.0
1
1
km/day
HORIZONTAL

SLIDER
10
434
230
467
forage-threshold
forage-threshold
0
1
0.3
0.05
1
NIL
HORIZONTAL

TEXTBOX
10
469
230
484
Ships and lanes
11
0.0
1

SLIDER
10
486
230
519
ships-per-day
ships-per-day
0
200
110.0
5
1
NIL
HORIZONTAL

CHOOSER
10
521
230
566
speed-mode
speed-mode
"real 2026 mix" "fixed"
0

SLIDER
10
571
230
604
ship-speed-knots
ship-speed-knots
8
20
14.0
1
1
kn
HORIZONTAL

SLIDER
10
606
230
639
lane-shift-nm
lane-shift-nm
0
25
15.0
5
1
nm
HORIZONTAL

SLIDER
10
641
230
674
percent-rerouting
percent-rerouting
0
100
33.0
1
1
%
HORIZONTAL

SLIDER
10
676
230
709
port-traffic-percent
port-traffic-percent
0
50
15.0
1
1
%
HORIZONTAL

TEXTBOX
10
711
230
726
Strikes and detection
11
0.0
1

SLIDER
10
728
230
761
strike-radius-m
strike-radius-m
10
100
22.4
0.1
1
m
HORIZONTAL

SLIDER
10
763
230
796
strike-chance
strike-chance
0
0.45
0.008
0.001
1
NIL
HORIZONTAL

CHOOSER
10
798
230
843
lethality-rule
lethality-rule
"2025 large ships" "2007 all ships"
0

SLIDER
10
848
230
881
p-detect
p-detect
0
1
0.25
0.01
1
NIL
HORIZONTAL

TEXTBOX
10
883
230
898
Run and display
11
0.0
1

SLIDER
10
900
230
933
run-years
run-years
1
20
1.0
1
1
yr
HORIZONTAL

SWITCH
10
935
230
968
replace-dead-whales?
replace-dead-whales?
0
1
-1000

CHOOSER
10
970
120
1015
map-view
map-view
"ship density" "food"
0

BUTTON
125
976
230
1009
redraw map
color-patches
NIL
1
T
OBSERVER
NIL
NIL
NIL
NIL
1

TEXTBOX
1010
10
1230
25
Shipping companies
11
0.0
1

SWITCH
1010
27
1230
60
companies-decide?
companies-decide?
0
1
-1000

SLIDER
1010
62
1230
95
n-companies
n-companies
1
100
40.0
1
1
NIL
HORIZONTAL

SLIDER
1010
97
1230
130
review-chance
review-chance
0
1
0.08
0.01
1
NIL
HORIZONTAL

SLIDER
1010
132
1230
165
imitation-beta
imitation-beta
0
2
0.6
0.1
1
NIL
HORIZONTAL

TEXTBOX
1010
167
1230
182
Government
11
0.0
1

SWITCH
1010
184
1230
217
government-decides?
government-decides?
1
1
-1000

SLIDER
1010
219
1230
252
govt-threshold
govt-threshold
0
50
8.0
1
1
NIL
HORIZONTAL

SLIDER
1010
254
1230
287
port-cost-weight
port-cost-weight
0
2
0.5
0.1
1
NIL
HORIZONTAL

SLIDER
1010
289
1230
322
imo-delay-years
imo-delay-years
0
5
1.0
1
1
yr
HORIZONTAL

TEXTBOX
1010
324
1230
384
percent-rerouting (left) = share of traffic on the southern route at the start. With companies-decide? off it stays fixed (E1-E3).
11
0.0
1

MONITOR
1010
389
1118
434
% traffic rerouting
100 * share-rerouting
0
1
11

MONITOR
1122
389
1230
434
govt proposed (yr)
proposal-year
0
1
11

MONITOR
1010
439
1118
484
new lane from (yr)
relocation-year
0
1
11

MONITOR
1122
439
1230
484
extra hours / ship
mean-extra-hours
2
1
11

MONITOR
1010
489
1118
534
extra fuel % / ship
mean-extra-fuel-pct
1
1
11

MONITOR
1122
489
1230
534
deaths per year
deaths-per-year
1
1
11

MONITOR
240
475
386
520
day
day
0
1
11

MONITOR
391
475
537
520
month
month-name
0
1
11

MONITOR
542
475
688
520
whales in area
count whales
0
1
11

MONITOR
693
475
839
520
year type
year-type
0
1
11

MONITOR
844
475
990
520
ships on map
count ships
0
1
11

MONITOR
240
525
386
570
encounters
total-encounters
0
1
11

MONITOR
391
525
537
570
strikes
total-strikes
0
1
11

MONITOR
542
525
688
570
whale deaths
total-deaths
0
1
11

MONITOR
693
525
839
570
deaths found
found-deaths
0
1
11

MONITOR
844
525
990
570
lethal share
lethal-share
2
1
11

MONITOR
240
575
386
620
extra km / ship
mean-extra-km
1
1
11

MONITOR
391
575
537
620
public pressure
public-pressure
2
1
11

MONITOR
542
575
688
620
% ships on south route
100 * share-on-south-route
0
1
11

MONITOR
693
575
839
620
mean ship speed (kn)
ifelse-value any? ships [ mean [speed-kn] of ships ] [ 0 ]
1
1
11

MONITOR
844
575
990
620
year
floor (day / 365) + 1
0
1
11

PLOT
240
630
615
820
Whale deaths over time
days
deaths
0.0
365.0
0.0
10.0
true
true
"" ""
PENS
"all deaths" 1.0 0 -2674135 true "" "if ticks mod ticks-per-day = 0 [ plotxy day total-deaths ]"
"deaths found" 1.0 0 -13345367 true "" "if ticks mod ticks-per-day = 0 [ plotxy day found-deaths ]"

PLOT
1010
630
1385
820
Rerouting and public pressure
days
value
0.0
365.0
0.0
1.0
true
true
"" ""
PENS
"share rerouting" 1.0 0 -955883 true "" "if ticks mod ticks-per-day = 0 [ plotxy day share-rerouting ]"
"pressure / 10" 1.0 0 -8630108 true "" "if ticks mod ticks-per-day = 0 [ plotxy day public-pressure / 10 ]"

PLOT
623
630
998
820
Whales in the area
days
whales
0.0
365.0
0.0
300.0
true
false
"" ""
PENS
"whales" 1.0 0 -13791810 true "" "if ticks mod ticks-per-day = 0 [ plotxy day count whales ]"

TEXTBOX
240
825
998
880
LEGEND  -  White dots: surfaced whales (can be struck)  |  Blue dots: diving whales (groups form at moving food patches; see map-view = food)  |  Red arrows: ships on the current lane  |  Orange arrows: rerouted ships  |  White lines: current lane (real position)  |  Yellow lines: southern route  |  Magenta background: real ship traffic (Global Fishing Watch AIS, Sep-Dec 2026)  |  Sand: land
11
0.0
1
@#$#@#$#@
## WHAT IS IT?

Model for Team Outliers' group project: Agent-Based Modelling of Shipping Lane Relocation and Whale Strike Risk off Sri Lanka. It asks how shipping-related blue whale deaths off the southern coast could be reduced.

## THE MAP (REAL DATA)

- The world is the area 79.5-82.0 E, 5.0-6.5 N, south of Sri Lanka, as a 0.01-degree grid (1 patch = about 1.11 km).
- data/ship_presence_south_SL_2026.asc holds real ship presence hours per cell from Global Fishing Watch AIS data (16 Sep - 16 Dec 2026). It is loaded with the GIS extension. Cells with no value are land.
- Choose MAP-VIEW = "ship density" to see the real traffic, or "food" to see the whale food layer, then press REDRAW MAP.
- The two lane bands used by ships (~5.82 N and ~5.72 N, about 11 km and 22 km south of Dondra Head) were measured from this data.

## HOW IT WORKS

- 1 tick = 10 minutes.
- Whale habitat is an east-west band inside the survey box of Priyadarshana et al. (2016), with its peak FOOD-PEAK-KM south of Dondra Head, along the westbound lane where the survey found most whales. In a wet year (chance P-WET-YEAR) the band moves WET-YEAR-SHIFT-KM further offshore, as in 2011 (de Vos et al. 2014).
- Food patches (hidden) appear in good habitat, drift, grow and fade over 5-30 days. Whales search for them (look 5 km ahead, travel 3.7 km/h) and forage slowly once there, so they form moving groups rather than a fixed band.
- With SEASONAL-WHALES? on, the number of whales follows the monthly sighting rate off Mirissa (Liyanage et al. 2023): many in Dec-Apr, few in Sep-Nov. Day 0 = 1 January.
- Whales are near the surface with chance SURFACE-FRACTION each tick.
- Ships enter at the west or east edge and follow the current lane (white) or the southern route (yellow, LANE-SHIFT-NM further south). Each ship belongs to a shipping company.
- SPEED-MODE "real 2026 mix" gives each ship a speed drawn from Global Fishing Watch AIS data for cargo ships crossing the area in Sep-Nov 2026 (median about 11 knots). "fixed" gives every ship SHIP-SPEED-KNOTS.
- PERCENT-REROUTING is the share of traffic on the southern route at the start (GFW 2026: about 33% of transits already pass south of the official lanes).
- A surfaced whale within STRIKE-RADIUS-M of a ship's path is an encounter; it becomes a strike with chance STRIKE-CHANCE. This number is not measured: it is calibrated. Blue whales dived away in 55% of ship passages (McKenna et al. 2015), so it should not be above about 0.45.
- LETHALITY-RULE sets the chance that a strike kills: "2025 large ships" (Garrison et al. 2025, ships of 108 m or longer: 89% at 10 knots, 93% at 14) or "2007 all ships" (Vanderlaan and Taggart 2007: 31% at 10 knots, 70% at 14). EXPECTED-DEATHS-2025 and EXPECTED-DEATHS-2007 add up the death chances under both rules in every run.
- A dead whale is found with chance P-DETECT (lower from December to April, when the NE monsoon carries carcasses offshore). Only found deaths raise public pressure, which fades by 1% a day.
- SHIPPING COMPANIES (COMPANIES-DECIDE? on): N-COMPANIES companies of uneven size. Each month a company reviews its route with chance REVIEW-CHANCE. It is more likely to reroute when public pressure is high, when many others already reroute (IMITATION-BETA) and when it already reroutes (habit), and less likely when the southern route adds more distance. With the switch off, the share stays at PERCENT-REROUTING.
- GOVERNMENT (GOVERNMENT-DECIDES? on): once a year it proposes official relocation to the IMO when deaths found this year plus public pressure exceed GOVT-THRESHOLD, raised by PORT-COST-WEIGHT for longer detours. IMO-DELAY-YEARS later the new lane applies to all ships.

## HOW TO USE IT

Press SETUP, then GO. Set RUN-YEARS to 5 or more to see companies and the government respond. Small boats are not built yet (see TODO in src/boats.nls).

## EXPERIMENTS (Tools > BehaviorSpace)

- E0_calibration_2014: conditions of the 2014-15 whale surveys (270 whales, 20% south, 14 knots); 1 year. Used to set STRIKE-CHANCE so that deaths are about 20 a year (range 16-60, see docs/parameters.md).
- E1_lane_relocation: lane shift 0, 5, 10, 15, 20 nm; all ships comply; 14 knots; 1 year.
- E2_speed_reduction: speed 10, 12, 14, 16, 18 knots on the current lane; 1 year.
- E3_combined_measures: current lane or 15 nm shift x 14 or 10 knots (four scenarios); 1 year.
- E4_detection_pressure: p-detect 0.1, 0.3, 0.6; companies and government decide; 10 years, 10 repetitions.
- E5_voluntary_adoption: starting share rerouting 0, 10, 25, 50% x imitation-beta 0.3, 1.2; companies decide; 10 years, 10 repetitions.
- E6_fewer_whales: 270, 135 or 27 whales x lane shift 0 or 15 nm; 1 year. Sightings have fallen sharply since 2018.

- E1b_port_ships_stay: the 15 nm move when 0% or 15% of ships must stay near the coast to visit ports.
- E7_check_food_assumption: does the 15 nm result change if the guessed number of food patches changes? 10 repetitions.

E0-E3 and E6 have 30 repetitions. Every experiment sets every slider itself. pressure-history, share-history and deaths-history hold one value per month for plots over time. Extra km, hours and fuel are measured against a ship on the current lane at 14 knots.

## CODE FILES

- whale_strike.nlogo: interface, declarations, setup, go
- src/environment.nls, src/whales.nls: Person A
- src/ships.nls: Person B
- src/social.nls: Person C
- src/boats.nls: Person D
- data/: real data files

All numbers marked ASSUMPTION are listed in docs/parameters.md, to be calibrated and tested by sensitivity analysis.
@#$#@#$#@
default
true
0
Polygon -7500403 true true 150 5 40 250 150 205 260 250

circle
false
0
Circle -7500403 true true 0 0 300
@#$#@#$#@
NetLogo 6.4.0
@#$#@#$#@
setup
repeat 144 [ go ]
@#$#@#$#@
@#$#@#$#@
<experiments>
  <experiment name="E0_calibration_2014" repetitions="30" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="52560"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <metric>wet-year?</metric>
    <enumeratedValueSet variable="run-years">
      <value value="1"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="30"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;fixed&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="14"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="20"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
  <experiment name="E1_lane_relocation" repetitions="30" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="52560"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <enumeratedValueSet variable="run-years">
      <value value="1"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="30"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;fixed&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="14"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="0"/>
      <value value="5"/>
      <value value="10"/>
      <value value="15"/>
      <value value="20"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="100"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="0"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
  <experiment name="E1b_port_ships_stay" repetitions="30" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="52560"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <enumeratedValueSet variable="run-years">
      <value value="1"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="30"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;fixed&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="14"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="100"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="0"/>
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
  <experiment name="E2_speed_reduction" repetitions="30" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="52560"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <enumeratedValueSet variable="run-years">
      <value value="1"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="30"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;fixed&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="10"/>
      <value value="12"/>
      <value value="14"/>
      <value value="16"/>
      <value value="18"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="0"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="0"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
  <experiment name="E3_combined_measures" repetitions="30" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="52560"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <enumeratedValueSet variable="run-years">
      <value value="1"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="30"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;fixed&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="14"/>
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="0"/>
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="100"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="0"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
  <experiment name="E4_detection_pressure" repetitions="10" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="525600"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <metric>public-pressure</metric>
    <metric>proposal-year</metric>
    <metric>relocation-year</metric>
    <metric>year-50pc-reached</metric>
    <metric>pressure-history</metric>
    <metric>share-history</metric>
    <metric>deaths-history</metric>
    <enumeratedValueSet variable="run-years">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="30"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;real 2026 mix&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="14"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.1"/>
      <value value="0.3"/>
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
  <experiment name="E5_voluntary_adoption" repetitions="10" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="525600"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <metric>public-pressure</metric>
    <metric>proposal-year</metric>
    <metric>relocation-year</metric>
    <metric>year-50pc-reached</metric>
    <metric>pressure-history</metric>
    <metric>share-history</metric>
    <metric>deaths-history</metric>
    <enumeratedValueSet variable="run-years">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="30"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;real 2026 mix&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="14"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="0"/>
      <value value="10"/>
      <value value="25"/>
      <value value="50"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.3"/>
      <value value="1.2"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
  <experiment name="E6_fewer_whales" repetitions="30" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="52560"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <enumeratedValueSet variable="run-years">
      <value value="1"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
      <value value="135"/>
      <value value="27"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="30"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;real 2026 mix&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="14"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="0"/>
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="100"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="0"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
  <experiment name="E7_check_food_assumption" repetitions="10" runMetricsEveryStep="false">
    <setup>setup</setup>
    <go>go</go>
    <timeLimit steps="52560"/>
    <metric>total-deaths</metric>
    <metric>expected-deaths-2025</metric>
    <metric>expected-deaths-2007</metric>
    <metric>found-deaths</metric>
    <metric>total-encounters</metric>
    <metric>total-strikes</metric>
    <metric>lethal-share</metric>
    <metric>deaths-per-year</metric>
    <metric>mean-extra-km</metric>
    <metric>mean-extra-hours</metric>
    <metric>mean-extra-fuel-pct</metric>
    <metric>share-rerouting</metric>
    <enumeratedValueSet variable="run-years">
      <value value="1"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-whales">
      <value value="270"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="seasonal-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="surface-fraction">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-peak-km">
      <value value="11"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-width-km">
      <value value="10"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="year-to-year-variation?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-wet-year">
      <value value="0.33"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="wet-year-shift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-food-patches">
      <value value="15"/>
      <value value="30"/>
      <value value="60"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="food-drift-km">
      <value value="5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="forage-threshold">
      <value value="0.3"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ships-per-day">
      <value value="110"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="speed-mode">
      <value value="&quot;fixed&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="ship-speed-knots">
      <value value="14"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lane-shift-nm">
      <value value="0"/>
      <value value="15"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="percent-rerouting">
      <value value="100"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-traffic-percent">
      <value value="0"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-radius-m">
      <value value="22.4"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="strike-chance">
      <value value="0.008"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="lethality-rule">
      <value value="&quot;2025 large ships&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="p-detect">
      <value value="0.25"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="replace-dead-whales?">
      <value value="true"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="map-view">
      <value value="&quot;ship density&quot;"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="companies-decide?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="n-companies">
      <value value="40"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="review-chance">
      <value value="0.08"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imitation-beta">
      <value value="0.6"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="government-decides?">
      <value value="false"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="govt-threshold">
      <value value="8"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="port-cost-weight">
      <value value="0.5"/>
    </enumeratedValueSet>
    <enumeratedValueSet variable="imo-delay-years">
      <value value="1"/>
    </enumeratedValueSet>
  </experiment>
</experiments>
@#$#@#$#@
@#$#@#$#@
default
0.0
-0.2 0 0.0 1.0
0.0 1 1.0 0.0
0.2 0 0.0 1.0
link direction
true
0
Line -7500403 true 150 150 90 180
Line -7500403 true 150 150 210 180
@#$#@#$#@
0
@#$#@#$#@
