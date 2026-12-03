<?php

return [

    // Players pay no house edge until their daily wagering passes a limit, then
    // each game's base edge kicks in, computed from each player's own bet
    // history. All knobs are env-overridable so a limit can be dropped (e.g.
    // max_bet to 100) without touching code.
    'zero_edge' => [
        'daily_wager_limit' => env('ZERO_EDGE_DAILY_LIMIT', '10000'),
        'max_bet' => env('ZERO_EDGE_MAX_BET', '1000'),
    ],

    'house_edge' => [
        'dice_rounds' => (float) env('DICE_HOUSE_EDGE', 0.001),  // 0.1%
        'mines_rounds' => (float) env('MINES_HOUSE_EDGE', 0.001), // 0.1%
    ],

];
