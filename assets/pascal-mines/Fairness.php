<?php

namespace App\Games;

class Fairness
{
    private const MAX_UINT32 = 0xFFFFFFFF;

    /**
     * The shared provably-fair primitive. HMAC-SHA256 the message with the
     * server seed, then rejection-sample the first unbiased uint32 into
     * [0, range). Returns null when this message's hash has no fair chunk, so
     * the caller can retry with a different message (dice never needs to; the
     * mines shuffle walks a cursor until it gets one).
     */
    public static function sample(string $serverSeed, string $message, int $range): ?int
    {
        $hash = hash_hmac('sha256', $message, $serverSeed);

        // Largest multiple of range that fits in a uint32. Values above it are
        // rejected so every outcome is equally likely (no modulo bias).
        $maxFair = self::MAX_UINT32 - (self::MAX_UINT32 % $range);

        foreach (str_split($hash, 8) as $chunk) {
            $value = hexdec($chunk);
            if ($value < $maxFair) {
                return $value % $range;
            }
        }

        return null;
    }
}
