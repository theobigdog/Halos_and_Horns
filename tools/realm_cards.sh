#!/usr/bin/env bash
# Takes the two pictures of every built-in map that stand on its card on the realm map (realm_data.gd has the words under
# them), then makes the game's files of them. Hidden and silent, about a minute a map; needs a graphics card.
#   GODOT=/path/to/godot tools/realm_cards.sh             all of them
#   GODOT=/path/to/godot tools/realm_cards.sh last_call   only that one (its id in realm_data.gd)
#   GODOT=/path/to/godot tools/realm_cards.sh battleground C:/x/battleground.json
#       a community map that has a card (HARBOR_CARDS): its file isn't in the game, so say where it lies (never put it in here)
# A new map: add a line. A view is "eye>target@field of view", as in tools/new_maps/view.gd. The first picture is also
# cropped to a tall card (Surprise me and the vote): what matters stands in the middle.
cd "$(dirname "$0")/.."
ONLY="${1:-}"
FILE="${2:-}"
view() {   # id, map file, first view, second view, [one more option of view.gd]
	powershell -ExecutionPolicy Bypass -File 'tools\render_hidden.ps1' -s res://tools/new_maps/view.gd '--' "--map=$2" "--out=card_$1" --plain "--shots=1:$3;2:$4" ${5:+"$5"}
}
shoot() {   # id, map file, first view, second view, [one more option of view.gd]
	[ -n "$ONLY" ] && [ "$ONLY" != "$1" ] && return
	view "$1" "res://maps/$2.json" "$3" "$4" "${5:-}"
}
harbor() {   # id, first view, second view
	[ "$ONLY" != "$1" ] && return
	[ -f "$FILE" ] || { echo "$1 is a community map: say where its file lies"; exit 1; }
	view "$1" "$FILE" "$2" "$3"
}
shoot cloud_nine  cloud_nine         '0,1.7,31>0,5,0@70'          '-3,1.7,-3.5>1,6,-28@80'
shoot snowed_in   snowed_in          '0.5,2.6,22>0.5,2,0@66'      '14,9,20>-3,1,-8@62'
shoot day_care    day_care           '-14,3,12>4,3,-6@75'         '0,2.2,17>0,4.5,-4@74'
shoot choir       choir_practice     '0,4.6,7>0,5.6,-2.3@80'     '-7.5,3.1,23.2>5,3.6,17.5@80'
shoot playground  playground         '12,5,18>-4,1,-6@65'         '-16,1.7,10>6,2.5,-8@75'
shoot yard_sale   everything_must_go '-22.8,1.8,1>14,3.4,0.6@66'    '1,3,11>13.5,5,-2@72'
shoot last_call   last_call          '-22,1.7,5.2>4,1.4,5.0@72'   '16,1.7,4>31,2.6,7@72'
shoot museum      do_not_touch       '8.4,1.7,8.6>-1,3.2,-1@80'   '-10.5,1.7,-13.5>4,1.6,-21@80'
shoot halo_works  halo_works         '0.6,1.9,0.5>0,4.6,-13.2@78' '-11.6,1.8,16.9>6,2.5,8@75'
shoot lost_found  lost_and_found     '12,1.7,11.4>0,4.2,-1@70'    '-15.7,1.9,-22.2>-22.3,0.3,-12.5@78'
shoot restless    restless_acre      '-6.5,1.7,12.5>-14,2.4,20@72' '23,1.7,26>12,1,17@72'
shoot battle      battleground_polished '-27,6.5,-11>-9,2.5,3@62' '11,3.6,-17>22,4.2,-25.5@70'
shoot stairway    stairway_under_repair '0,1.7,29>0,10,0@80'     '9,41.7,9>16,42.5,19@72'
shoot last_resort last_resort        '30,30,44>0,-3,0@52'         '-1,3.2,26.5>-1,4,0@66'
shoot well_done   well_done          '-8.2,1.8,-12.6>1,2.2,-7.2@72' '9.4,2.6,14.4>-6,1.2,3@78'
shoot no_refunds  no_refunds         '0,1.7,26.5>0,4.5,0@74'      '-9,1.7,2>1,8,-20@75'
shoot take_number take_a_number      '0.4,1.75,8.6>-2,1.9,-3.8@72' '-9.5,1.8,-7.2>-19,1.2,-17@75' --clock=20
shoot undercroft  undercroft         '1.7,1.81,8.7>-0.9,2.9,-8@74' '5.2,1.8,-15.8>-4,1.4,-26@74'
shoot lava_swamp  lava_swamp         '0,1.9,30>0,2.5,0@72'        '24,12,24>0,0,-2@60'
shoot ash_island  ash_island         '0,6,14>3,2,-3@75'           '-26,13,26>4,1,-2@60'
harbor battleground '-27,6.5,-11>-9,2.5,3@62' '11,3.6,-17>22,4.2,-25.5@70'
harbor holy_haven   '20,2.2,-20>60,12,-62@72|night' '-37.5,3.2,29.5>-35,3.6,42@72'
"${GODOT:-godot}" --headless -s res://tools/realm_cards.gd -- "--only=$ONLY"
