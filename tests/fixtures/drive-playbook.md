# Drive example playbook

Money is rounded down. Nothing merges unasked.

## B-01 Base
Type:       build
Outcome:    Base exists.
Needs you:  nothing
Depends:    none
Touches:    core/base.js
Weight:     standard

## B-02 Board
Type:       build
Outcome:    Board exists.
Needs you:  nothing
Depends:    hard: B-01   soft: B-05
Touches:    ui/board.js
Weight:     heavy

## B-03 Look
Type:       brainstorm
Outcome:    Look exists.
Needs you:  nothing
Depends:    none
Touches:    ui/look.css
Weight:     standard

## B-04 Pick
Type:       build
Outcome:    Pick exists.
Needs you:  nothing
Depends:    none
Touches:    ui/pick.js
Weight:     standard

## B-05 Spawned
Type:       build
Outcome:    Spawned exists.
Needs you:  nothing
Depends:    none
Touches:    ui/spawn.js
Weight:     standard

## X-01 Elsewhere
Type:       external
Outcome:    Elsewhere exists.
Needs you:  nothing
Depends:    none
Touches:    another repo
Weight:     standard

## B-06 Table A
Type:       build
Outcome:    Table A exists.
Needs you:  nothing
Depends:    none
Touches:    ui/table/a.js
Weight:     standard

## B-07 Table
Type:       build
Outcome:    Table exists.
Needs you:  nothing
Depends:    none
Touches:    ui/table/

## D-01 Lobby
Type:       audit
Outcome:    Lobby exists.
Needs you:  nothing
Depends:    none
Touches:    lobby/
Weight:     standard
