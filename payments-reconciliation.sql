-- SQLite. Run against a fresh database: sqlite3 :memory: < reconciliation.sql
-- Synthetic gateway export. No writes are made to payment or enrollment systems.
PRAGMA foreign_keys = ON;
CREATE TABLE purchases (
    order_id TEXT PRIMARY KEY NOT NULL,
    student_id TEXT NOT NULL,
    course_id TEXT NOT NULL,
    expected_paise INTEGER NOT NULL CHECK (expected_paise > 0),
    currency TEXT NOT NULL
);
CREATE TABLE gateway_payments (
    payment_id TEXT PRIMARY KEY NOT NULL,
    order_id TEXT NOT NULL,
    status TEXT NOT NULL CHECK (status IN ('authorized','captured','failed')),
    amount_paise INTEGER NOT NULL,
    currency TEXT NOT NULL
);
CREATE TABLE enrollments (
    order_id TEXT PRIMARY KEY NOT NULL REFERENCES purchases(order_id)
);

INSERT INTO purchases VALUES
 ('order_01','s1','jee',49900,'INR'), ('order_02','s2','jee',49900,'INR'),
 ('order_03','s3','jee',49900,'INR'), ('order_04','s4','jee',49900,'INR'),
 ('order_05','s5','jee',49900,'INR'), ('order_06','s6','jee',49900,'INR'),
 ('order_07','s7','jee',49900,'INR');
INSERT INTO gateway_payments VALUES
 ('pay_01','order_01','captured',49900,'INR'),
 ('pay_02','order_02','captured',49900,'INR'),
 ('pay_03','order_03','captured',49800,'INR'),
 ('pay_04','order_04','authorized',49900,'INR'),
 ('pay_05a','order_05','captured',49900,'INR'),
 ('pay_05b','order_05','captured',49900,'INR'),
 ('pay_06','order_06','failed',49900,'INR'),
 ('pay_orphan','order_unknown','captured',49900,'INR');
INSERT INTO enrollments VALUES ('order_01'), ('order_06');

-- Aggregate at order grain before joining enrollment state.
CREATE VIEW reconciliation AS
WITH payment_rollup AS (
    SELECT p.order_id,
           COUNT(g.payment_id) AS attempts,
           COUNT(*) FILTER (WHERE g.status = 'captured') AS captures,
           COUNT(*) FILTER (WHERE g.status = 'authorized') AS authorizations,
           COUNT(*) FILTER (
               WHERE g.status = 'captured'
                 AND (g.amount_paise <> p.expected_paise OR g.currency <> p.currency)
           ) AS mismatched_captures
    FROM purchases p
    LEFT JOIN gateway_payments g ON g.order_id = p.order_id
    GROUP BY p.order_id
)
SELECT r.order_id, r.attempts, r.captures,
       e.order_id IS NOT NULL AS enrolled,
       CASE
         WHEN r.mismatched_captures > 0 THEN 'CAPTURE_DETAILS_MISMATCH'
         WHEN r.captures > 1 THEN 'MULTIPLE_CAPTURES'
         WHEN r.captures = 1 AND e.order_id IS NULL THEN 'CAPTURE_WITHOUT_ACCESS'
         WHEN r.captures = 0 AND e.order_id IS NOT NULL THEN 'ACCESS_WITHOUT_CAPTURE'
         WHEN r.captures = 1 THEN 'MATCHED'
         WHEN r.authorizations > 0 THEN 'AWAITING_CAPTURE'
         WHEN r.attempts > 0 THEN 'FAILED_ATTEMPTS'
         ELSE 'NO_PAYMENT'
       END AS finding
FROM payment_rollup r
LEFT JOIN enrollments e ON e.order_id = r.order_id;

SELECT * FROM reconciliation ORDER BY order_id;
SELECT g.payment_id, g.order_id, 'UNKNOWN_ORDER' AS finding
FROM gateway_payments g
LEFT JOIN purchases p ON p.order_id = g.order_id
WHERE p.order_id IS NULL
ORDER BY g.payment_id;
