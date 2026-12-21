;; ============================================================
;; Whale Strike ABM  —  Team Outliers
;; Shipping lane relocation and blue whale strike risk off Sri Lanka
;;
;; MAIN FILE: declarations, setup and go only.
;; Each part of the model lives in its own file in src/ (see README).
;; Owner of this file (interface + declarations): Person D
;;
;; Units: 1 patch = 1 km x 1 km, 1 tick = 10 minutes (144 ticks = 1 day)
;; ============================================================

__includes [ "src/environment.nls" "src/whales.nls" "src/ships.nls" "src/social.nls" "src/boats.nls" ]

breed [ whales whale ]
breed [ ships ship ]
breed [ watch-boats watch-boat ]
breed [ fishing-boats fishing-boat ]

globals [
  ticks-per-day          ;; 144
  water                  ;; agentset of water patches
  ;; geometry (environment.nls)
  coast-y                ;; y of the coastline
  lane-y                 ;; y of the centre of the current lane
  south-y                ;; y of the centre of the southern route
  ;; outcomes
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

watch-boats-own [ ]      ;; TODO (D)
fishing-boats-own [ ]    ;; TODO (D)

to setup
  clear-all
  set ticks-per-day 144
  setup-environment
  setup-whales
  setup-ships
  setup-social
  setup-boats
  reset-ticks
end

to go
  if ticks >= run-years * 365 * ticks-per-day [ stop ]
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

to-report month-of-year            ;; 1 to 12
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
848
378
-1
-1
6.0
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
99
0
59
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
100
20.0
1
1
NIL
HORIZONTAL

SLIDER
10
102
230
135
surface-fraction
surface-fraction
0
1
0.2
0.05
1
NIL
HORIZONTAL

SLIDER
10
137
230
170
food-scale-km
food-scale-km
2
30
10.0
1
1
km
HORIZONTAL

TEXTBOX
10
172
230
187
Ships and lanes
11
0.0
1

SLIDER
10
189
230
222
ships-per-day
ships-per-day
0
200
100.0
5
1
NIL
HORIZONTAL

SLIDER
10
224
230
257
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
259
230
292
lane-distance-km
lane-distance-km
5
40
15.0
1
1
km
HORIZONTAL

SLIDER
10
294
230
327
lane-shift-nm
lane-shift-nm
0
25
0.0
5
1
nm
HORIZONTAL

SLIDER
10
329
230
362
percent-rerouting
percent-rerouting
0
100
0.0
5
1
%
HORIZONTAL

TEXTBOX
10
364
230
379
Strikes and detection
11
0.0
1

SLIDER
10
381
230
414
strike-radius-m
strike-radius-m
10
300
30.0
10
1
m
HORIZONTAL

SLIDER
10
416
230
449
strike-chance
strike-chance
0
1
0.3
0.05
1
NIL
HORIZONTAL

SLIDER
10
451
230
484
p-detect
p-detect
0
1
0.3
0.05
1
NIL
HORIZONTAL

TEXTBOX
10
486
230
501
Run
11
0.0
1

SLIDER
10
503
230
536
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
538
230
571
replace-dead-whales?
replace-dead-whales?
0
1
-1000

MONITOR
240
385
387
430
day
day
0
1
11

MONITOR
392
385
539
430
ships on map
count ships
0
1
11

MONITOR
544
385
691
430
strikes
total-strikes
0
1
11

MONITOR
696
385
843
430
whale deaths
total-deaths
0
1
11

MONITOR
240
435
387
480
deaths found
found-deaths
0
1
11

MONITOR
392
435
539
480
lethal share
lethal-share
2
1
11

MONITOR
544
435
691
480
extra km / ship
mean-extra-km
1
1
11

MONITOR
696
435
843
480
public pressure
public-pressure
2
1
11

PLOT
240
490
848
680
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
@#$#@#$#@
## WHAT IS IT?

Base model for Team Outliers' group project: Agent-Based Modelling of Shipping Lane Relocation and Whale Strike Risk off Sri Lanka. It asks how shipping-related blue whale deaths off the southern coast could be reduced.

## HOW IT WORKS

- 1 patch = 1 km, 1 tick = 10 minutes. The coast (with Mirissa) is at the top.
- Whales move towards food (highest near the coast) and are near the surface with chance SURFACE-FRACTION each tick.
- Ships enter at the west or east edge and follow the current lane (white) or the southern route (yellow, LANE-SHIFT-NM further south).
- A surfaced whale within STRIKE-RADIUS-M of a ship's path is struck with chance STRIKE-CHANCE. The chance the strike is lethal depends on speed (Vanderlaan and Taggart, 2007).
- A dead whale is found with chance P-DETECT (halved in the assumed offshore-current months). Only found deaths raise public pressure.

## HOW TO USE IT

Press SETUP, then GO. LANE-SHIFT-NM and PERCENT-REROUTING control how many ships use the southern route. Company and government decisions, and small boats, are not built yet (see TODO in src/social.nls and src/boats.nls).

## CODE FILES

- whale_strike.nlogo: interface, declarations, setup, go
- src/environment.nls, src/whales.nls: Person A
- src/ships.nls: Person B
- src/social.nls: Person C
- src/boats.nls: Person D

All numbers marked ASSUMPTION are placeholders, listed in docs/parameters.md, to be calibrated and tested by sensitivity analysis.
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
