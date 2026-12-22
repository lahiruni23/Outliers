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
breed [ food-spots food-spot ]          ;; moving krill patches (hidden)

globals [
  ticks-per-day          ;; 144
  water                  ;; agentset of water patches
  km-per-patch           ;; 1.11 km (0.01 degree)
  surfaced-whales        ;; whales at the surface this tick
  ;; geometry (environment.nls)
  lane-north-y           ;; y of the northern lane band (real data, ~5.82 N)
  lane-south-y           ;; y of the southern lane band (real data, ~5.72 N)
  lane-y                 ;; centre between the two bands
  south-shift            ;; distance of the southern route south of the lane, in patches
  ;; whale habitat (environment.nls)
  habitat-peak-km        ;; this year's distance from coast of best habitat
  wet-year?              ;; true in a wet year (whales further offshore)
  ;; outcomes
  total-encounters       ;; surfaced whale within strike radius of a ship's path
  total-strikes          ;; all strikes
  lethal-strikes         ;; strikes that killed the whale
  total-deaths           ;; true deaths (= lethal-strikes)
  found-deaths           ;; deaths that were detected
  ships-completed        ;; ships that finished crossing the area
  total-extra-km         ;; extra distance sailed by all finished ships
  ;; social (social.nls)
  public-pressure
  government-proposed?
  proposal-year
]

patches-own [
  land?                  ;; true for land
  food                   ;; food availability (0 to ~1.25)
  ship-density           ;; real ship presence hours (Global Fishing Watch AIS, Sep-Dec 2026)
  coast-dist-km          ;; distance to the coast directly north
  habitat                ;; 0-1: how suitable this year for krill and whales
]

whales-own [
  surfaced?              ;; only surfaced whales can be struck
]

ships-own [
  speed-kn               ;; speed in knots
  route                  ;; "current" or "south"
  waypoints              ;; remaining [x y] points of the route
  km-travelled
  ticks-in-area
  fuel-used              ;; relative units
]

food-spots-own [
  spot-radius-km         ;; size of the krill patch
  lifetime               ;; days the patch lasts
  age                    ;; days since it appeared
  intensity              ;; 0-1 strength, rises then fades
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
  if ticks > 0 and ticks mod (30 * ticks-per-day) = 0 [ monthly-decisions ]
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
Habitat and krill patches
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
12.0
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
6.0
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
n-krill-patches
n-krill-patches
1
40
12.0
1
1
NIL
HORIZONTAL

SLIDER
10
399
230
432
krill-drift-km
krill-drift-km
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

SLIDER
10
521
230
554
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
556
230
589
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
591
230
624
percent-rerouting
percent-rerouting
0
100
33.0
1
1
%
HORIZONTAL

TEXTBOX
10
626
230
641
Strikes and detection
11
0.0
1

SLIDER
10
643
230
676
strike-radius-m
strike-radius-m
10
100
25.0
5
1
m
HORIZONTAL

SLIDER
10
678
230
711
strike-chance
strike-chance
0
1
0.08
0.01
1
NIL
HORIZONTAL

SLIDER
10
713
230
746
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
748
230
763
Run and display
11
0.0
1

SLIDER
10
765
230
798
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
800
230
833
replace-dead-whales?
replace-dead-whales?
0
1
-1000

CHOOSER
10
835
120
880
map-view
map-view
"ship density" "food"
0

BUTTON
125
841
230
874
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
LEGEND  -  White dots: surfaced whales (can be struck)  |  Blue dots: diving whales (groups form at moving krill patches; see map-view = food)  |  Red arrows: ships on the current lane  |  Orange arrows: rerouted ships  |  White lines: current lane (real position)  |  Yellow lines: southern route  |  Magenta background: real ship traffic (Global Fishing Watch AIS, Sep-Dec 2026)  |  Sand: land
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
- Whale habitat is a band along the shelf edge peaking FOOD-PEAK-KM from the coast (sightings average ~11.7 km offshore; highest densities in the lanes). In a wet year (chance P-WET-YEAR) the band moves WET-YEAR-SHIFT-KM further offshore, as in 2011 (de Vos et al. 2014).
- Krill patches (hidden) appear in good habitat, drift, grow and fade over 5-30 days. Whales search for them (look 5 km ahead, travel ~6 km/h) and forage slowly once there, so they form moving groups rather than a fixed band.
- With SEASONAL-WHALES? on, the number of whales follows the monthly sighting rate off Mirissa (Liyanage et al. 2023): many in Dec-Apr, few in Sep-Nov. Day 0 = 1 January.
- Whales are near the surface with chance SURFACE-FRACTION each tick.
- Ships enter at the west or east edge and follow the current lane (white) or the southern route (yellow, LANE-SHIFT-NM further south). PERCENT-REROUTING sets the share on the southern route (about 33% today).
- A surfaced whale within STRIKE-RADIUS-M of a ship's path is an encounter; it becomes a strike with chance STRIKE-CHANCE, and the strike is lethal with a chance that rises with speed (Vanderlaan and Taggart, 2007).
- A dead whale is found with chance P-DETECT (halved in the assumed offshore-current months). Only found deaths raise public pressure.

## HOW TO USE IT

Press SETUP, then GO. Company and government decisions, and small boats, are not built yet (see TODO in src/social.nls and src/boats.nls).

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
