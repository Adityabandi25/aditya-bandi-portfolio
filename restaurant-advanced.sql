-- Run from the portfolio folder: sqlite3 :memory: < restaurant-advanced.sql
CREATE TABLE orders (
    id INTEGER PRIMARY KEY, day TEXT, hour INTEGER, channel TEXT,
    queue INTEGER, prep INTEGER, handoff INTEGER
);
.mode csv
.import --skip 1 orders.csv orders
.headers on
.mode column

-- Nearest-rank P90 within each channel and peak window. Rank raw orders
-- rather than averaging daily percentiles. Ties are ordered by order ID.
WITH timed AS (
    SELECT id, channel,
           CASE WHEN hour IN (12,18,19) THEN 'Peak' ELSE 'Other' END AS window,
           queue + prep + handoff AS total_min, handoff
    FROM orders
), ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY channel, window ORDER BY total_min, id) AS position,
           COUNT(*) OVER (PARTITION BY channel, window) AS group_size
    FROM timed
)
SELECT channel, window, COUNT(*) AS orders,
       ROUND(AVG(total_min), 2) AS avg_minutes,
       MIN(total_min) FILTER (WHERE position >= (9 * group_size + 9) / 10) AS p90_minutes,
       ROUND(AVG(handoff), 2) AS avg_handoff,
       ROUND(100.0 * AVG(total_min > 15), 1) AS over_15_pct
FROM ranked
GROUP BY channel, window
ORDER BY channel, window DESC;

-- Rank peak-hour/channel segments by share of late orders.
-- Keep order counts beside rates so the priority reflects volume.
WITH peak AS (
    SELECT hour, channel, COUNT(*) AS orders,
           SUM(queue + prep + handoff > 15) AS late_orders
    FROM orders
    WHERE hour IN (12,18,19)
    GROUP BY hour, channel
)
SELECT DENSE_RANK() OVER (ORDER BY late_orders DESC) AS priority,
       hour, channel, orders, late_orders,
       ROUND(100.0 * late_orders / SUM(late_orders) OVER (), 1) AS share_of_peak_late_pct
FROM peak
ORDER BY priority, hour, channel;

-- Order-weighted trailing seven-day late rate for peak orders.
-- The first six days are excluded because their windows are incomplete.
WITH daily AS (
    SELECT day, COUNT(*) AS orders, SUM(queue + prep + handoff > 15) AS late_orders
    FROM orders
    WHERE hour IN (12,18,19)
    GROUP BY day
), rolling AS (
    SELECT day, SUM(orders) OVER seven AS attempts,
           SUM(late_orders) OVER seven AS late_orders,
           COUNT(*) OVER seven AS days_observed
    FROM daily
    WINDOW seven AS (ORDER BY julianday(day) RANGE BETWEEN 6 PRECEDING AND CURRENT ROW)
)
SELECT day, attempts, ROUND(100.0 * late_orders / attempts, 1) AS trailing_late_pct
FROM rolling
WHERE days_observed = 7
ORDER BY day;
