<?php

namespace App\Services;

use App\Models\User;

class HouseEdgeService
{
    /**
     * The house edge for a single bet. Zero while the player is inside their
     * daily zero-edge allowance, otherwise the game's base edge. Returned as a
     * decimal-string fraction ('0.001' = 0.1%) so the engines can price a
     * multiplier with it in exact arithmetic.
     */
    public function for(User $user, string $game, string $betAmount): string
    {
        return $this->zeroEdgeApplies($user, $betAmount) ? '0' : (string) $this->baseEdge($game);
    }

    /** The zero-edge picture for a player: allowance used/remaining and per-game base edge. */
    public function status(User $user): array
    {
        $limit = (string) config('games.zero_edge.daily_wager_limit');
        $used = $this->dailyWagered($user);
        $remaining = bccomp($used, $limit, 8) < 0 ? bcsub($limit, $used, 8) : '0';

        return [
            'enabled' => bccomp($remaining, '0', 8) > 0,
            'limits' => [
                'max_bet' => (string) config('games.zero_edge.max_bet'),
                'daily_wager_limit' => $limit,
            ],
            'daily_wager_used' => $used,
            'daily_wager_remaining' => $remaining,
            // Must match the dailyWagered() window, which opens at startOfDay.
            'resets_at' => now()->startOfDay()->addDay()->toIso8601String(),
            'games' => collect(config('games.house_edge'))
                ->map(fn (float $edge) => ['house_edge_percentage' => round($edge * 100, 4)])
                ->all(),
        ];
    }

    private function zeroEdgeApplies(User $user, string $betAmount): bool
    {
        if (bccomp($betAmount, (string) config('games.zero_edge.max_bet'), 8) > 0) {
            return false;
        }

        return bccomp($this->dailyWagered($user), (string) config('games.zero_edge.daily_wager_limit'), 8) < 0;
    }

    /**
     * Total staked today. The wager is the amount risked, i.e. each round's
     * bet_amount, which is why it comes from the game records rather than the
     * net movements in the ledger.
     */
    public function dailyWagered(User $user): string
    {
        $since = now()->startOfDay();

        $dice = $user->diceRounds()->where('created_at', '>=', $since)->sum('bet_amount');
        $mines = $user->minesRounds()->where('created_at', '>=', $since)->sum('bet_amount');

        return bcadd($this->decimal($dice), $this->decimal($mines), 8);
    }

    /** SQLite returns floats like 1.0E-5, which bcmath rejects. */
    private function decimal(int|float|string $sum): string
    {
        return is_float($sum) ? sprintf('%.8F', $sum) : (string) $sum;
    }

    private function baseEdge(string $game): float
    {
        return (float) config("games.house_edge.{$game}", 0.001);
    }
}
