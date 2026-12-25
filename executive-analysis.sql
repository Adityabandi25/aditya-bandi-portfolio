-- SQLite CLI from this directory: sqlite3 :memory: < analysis.sql
CREATE TABLE payments(Attempt INTEGER PRIMARY KEY,Period TEXT,Course TEXT,Channel TEXT,Status TEXT,PricePaise INTEGER);
.mode csv
.import --skip 1 payments.csv payments
.headers on
SELECT Period, Course, Channel, COUNT(*) Attempts,
 SUM(Status!='Failed') Captures, SUM(Status='Refunded') Refunds,
 SUM(CASE WHEN Status='Paid' THEN PricePaise ELSE 0 END)/100.0 NetINR,
 1.0*SUM(Status!='Failed')/COUNT(*) CaptureRate,
 1.0*SUM(Status='Refunded')/NULLIF(SUM(Status!='Failed'),0) RefundRate
FROM payments GROUP BY Period, Course, Channel ORDER BY 1,2,3;