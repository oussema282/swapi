<?php

namespace App\Games\Mines;

use App\Games\Fairness;
use BcMath\Number;
use InvalidArgumentException;

class MinesEngine
{
    public const GRID = 25; // 5x5 board

    /**
     * Provably-fair mine placement. A Fisher-Yates shuffle of the 25 cells where
     * each swap index comes from the seed, so the whole board is fixed by the
     * committed server seed before a single tile is opened. The first N shuffled
     * cells are the mines.
     */
    public function minePositions(string $serverSeed, string $clientSeed, int $nonce, int $minesCount): array
    {
        if ($minesCount < 1 || $minesCount >= self::GRID) {
            throw new InvalidArgumentException('minesCount must be between 1 and '.(self::GRID - 1).'.');
        }

        $positions = range(0, self::GRID - 1);

        for ($i = self::GRID - 1; $i > 0; $i--) {
            $range = $i + 1;
            $cursor = self::GRID - 1 - $i;

            // Walk the cursor until the seed yields a fair swap index for this step.
            do {
                $j = Fairness::sample($serverSeed, "{$clientSeed}:{$nonce}:{$cursor}", $range);
                $cursor++;
            } while ($j === null);

            [$positions[$i], $positions[$j]] = [$positions[$j], $positions[$i]];
        }

        $mines = array_slice($positions, 0, $minesCount);
        sort($mines);

        return $mines;
    }

    /**
     * Multiplier after revealing `revealedCount` safe tiles. Each safe pick is
     * priced by the shrinking odds of avoiding a mine, then the house edge is
     * applied. The odds are accumulated as an exact integer fraction and divided
     * once, so the half-up rounding at 4 decimals is exact.
     */
    public function multiplier(int $revealedCount, int $minesCount, string $houseEdge): string
    {
        if ($revealedCount === 0) {
            return '1';
        }

        $safeTiles = self::GRID - $minesCount;
        $numerator = new Number(1);
        $denominator = new Number(1);

        for ($t = 0; $t < $revealedCount; $t++) {
            $remainingSafe = $safeTiles - $t;
            if ($remainingSafe <= 0) {
                break;
            }
            $numerator = $numerator->mul(self::GRID - $t);
            $denominator = $denominator->mul($remainingSafe);
        }

        $edged = $numerator->mul((new Number('1'))->sub($houseEdge));

        return (string) $edged->div($denominator, 40)->round(4);
    }
}
