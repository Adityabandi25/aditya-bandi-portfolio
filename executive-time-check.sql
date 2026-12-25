-- Run from this folder: sqlite3 :memory: < time-check.sql
CREATE TABLE payments(Attempt INTEGER PRIMARY KEY, Period TEXT, Course TEXT,
 Channel TEXT, Status TEXT, PricePaise INTEGER);
.mode csv
.import --skip 1 payments.csv payments
.headers on
WITH totals AS (
    SELECT Period, SUM(CASE WHEN Status='Paid' THEN PricePaise ELSE 0 END)/100.0 AS net
    FROM payments GROUP BY Period
), comparisons AS (
    SELECT Period, net, LAG(net) OVER (ORDER BY Period) AS prior,
           SUM(net) OVER (PARTITION BY SUBSTR(Period,1,4) ORDER BY Period) AS ytd
    FROM totals
)
SELECT Period, net, prior, net-prior AS mom_inr,
       ROUND(100.0*(net-prior)/NULLIF(prior,0),2) AS mom_pct, ytd
FROM comparisons ORDER BY Period;
