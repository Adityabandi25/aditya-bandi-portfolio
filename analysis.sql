-- SQLite CLI: run from this folder with sqlite3 :memory: < analysis.sql
CREATE TABLE orders(id INTEGER PRIMARY KEY, day TEXT, hour INTEGER, channel TEXT, queue INTEGER, prep INTEGER, handoff INTEGER);
.mode csv
.import --skip 1 orders.csv orders
.headers on
.mode column

SELECT hour AS segment, COUNT(*) AS orders,
 ROUND(AVG(queue+prep+handoff),2) AS total_min,
 ROUND(AVG(queue),2) AS queue_min, ROUND(AVG(prep),2) AS prep_min,
 ROUND(AVG(handoff),2) AS handoff_min,
 ROUND(100.0*AVG(queue+prep+handoff>15),2) AS over_15_pct
FROM orders GROUP BY 1 ORDER BY 1;

SELECT CASE WHEN hour IN (12,18,19) THEN 'Peak' ELSE 'Other' END AS segment, COUNT(*) AS orders,
 ROUND(AVG(queue+prep+handoff),2) AS total_min,
 ROUND(AVG(queue),2) AS queue_min, ROUND(AVG(prep),2) AS prep_min,
 ROUND(AVG(handoff),2) AS handoff_min,
 ROUND(100.0*AVG(queue+prep+handoff>15),2) AS over_15_pct
FROM orders GROUP BY 1 ORDER BY 1;

SELECT channel AS segment, COUNT(*) AS orders,
 ROUND(AVG(queue+prep+handoff),2) AS total_min,
 ROUND(AVG(queue),2) AS queue_min, ROUND(AVG(prep),2) AS prep_min,
 ROUND(AVG(handoff),2) AS handoff_min,
 ROUND(100.0*AVG(queue+prep+handoff>15),2) AS over_15_pct
FROM orders GROUP BY 1 ORDER BY 1;
