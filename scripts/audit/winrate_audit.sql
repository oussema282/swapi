-- winrate_audit.sql — "Amatic signature" detector over your live 8.5 DB.
-- Usage: mysql -u <user> -p <db> < scripts/audit/winrate_audit.sql
-- Adapt table/column names if your schema differs (verified keys: w_games.stat_in/stat_out,
-- w_game_log.bet / w_game_log.win per the goldsvet engine Log::setLog writes).

-- ============ Q1: per-game detector (the every-3rd-spin signature) ============
-- hit rate > 45% OR realized RTP > 110% over a meaningful sample = investigate now.
-- Note: stat_in = total wagered, stat_out = total paid (extracted values in f20/f21 studies).
SELECT g.id, g.name,
       g.stat_in  AS wagered,
       g.stat_out AS paid,
       ROUND(g.stat_out / NULLIF(g.stat_in,0), 3)            AS rtp_live,
       g.rtp_slots                                           AS rtp_nominal
FROM w_games g
WHERE g.stat_in > 0
  AND (g.stat_out / NULLIF(g.stat_in,0) > 1.10
       OR g.stat_out / NULLIF(g.stat_in,0) < 0.25)   -- also flag too-low (broken-math class)
ORDER BY ABS(g.stat_out / NULLIF(g.stat_in,0) - 0.96) DESC;

-- ============ Q2: per-user exploiter detector (fastest signal) ============
-- A single account with sustained RTP >> 100% over >= 200 spins is either very lucky
-- or playing a glitch — the Amatic abusers looked exactly like this.
SELECT l.user_id, u.username,
       COUNT(*)                 AS spins,
       SUM(l.bet)               AS wagered,
       SUM(l.win)               AS paid,
       ROUND(SUM(l.win)/NULLIF(SUM(l.bet),0), 3) AS rtp_user,
       ROUND(SUM(CASE WHEN l.win > 0 THEN 1 ELSE 0 END)/COUNT(*), 3) AS hit_rate
FROM w_game_log l
JOIN w_users u ON u.id = l.user_id
GROUP BY l.user_id, u.username
HAVING spins >= 200
   AND (rtp_user > 1.20 OR hit_rate > 0.45)
ORDER BY rtp_user DESC
LIMIT 50;

-- ============ Q3: per-day drift (catches a 29.5h-style corruption window) ============
SELECT DATE(l.created_at) AS day,
       g.name,
       COUNT(*)           AS spins,
       SUM(l.bet)         AS wagered,
       SUM(l.win)         AS paid,
       ROUND(SUM(l.win)/NULLIF(SUM(l.bet),0), 3) AS rtp_day
FROM w_game_log l
JOIN w_games g ON g.id = l.game_id
WHERE l.created_at >= DATE_SUB(CURDATE(), INTERVAL 14 DAY)
GROUP BY day, g.name
HAVING spins >= 100 AND (rtp_day > 1.30 OR rtp_day < 0.10)
ORDER BY day DESC, rtp_day DESC;
