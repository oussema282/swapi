# Pascal-Mines-class server kit (open source, harvested 2026-09-23)

Unbranded provably-fair Mines backend core + a full Laravel controller reference.
Pascal Gaming's own server files are NOT public (launcher-only delivery); this kit implements the same
game class: 5x5 grid, 1-24 mines, exact combinatorial multiplier ladder, provably fair, cashout anytime.

Set MINES_HOUSE_EDGE=0.02 in games.php/config for RTP = 98% (matches Pascal's official Mines RTP).

Files:
- MinesEngine.php            — board derivation (Fisher-Yates from committed seed) + exact multiplier
- Fairness.php               — HMAC-SHA256 rejection-sampling primitive (no modulo bias)
- HouseEdgeService.php       — per-user edge policy (zero-edge allowance -> base edge)
- games.php                  — config (house edge per game, zero-edge knobs)
- MinesController-reference.php — 684-line full loop: start/reveal/cashout/flag/history, DB transactions,
                               rate limiting, daily attempt limits, round persistence (game_data JSON)

Integration into the 8.5 (VanguardLTE) platform:
1. app/Games/PascalMines/Server.php — follow the gs2c engine pattern (POST /game/PascalMines/server,
   action = start|pick|cashout|verify, CSRF-exempt registration like pp_gs2c_list).
2. Money: debit w_users.balance on start; credit stake*multiplier on cashout; write the platform
   GameLog/StatGame rows; optional WinPermission-style cap (max payout = stake * max multiplier).
3. Provably fair: store server_seed_hash BEFORE the round; reveal server_seed at cashout/bust;
   expose /game/PascalMines/verify re-deriving the board with Fairness.php.
4. Config: grid 25, mines 1-24, exact bcmath multiplier ladder (already in MinesEngine).
5. Do NOT brand it "Pascal Gaming" without a SoftConstruct agreement (trademark/licensing).
