-- Q1. How unhappy is each app's review base?
SELECT app, COUNT(*) AS reviews,
       ROUND(AVG(stars), 2) AS avg_stars,
       ROUND(100.0 * COUNT(*) FILTER (is_low) / COUNT(*), 1)
         AS low_star_pct
FROM delivery_reviews
GROUP BY app
ORDER BY low_star_pct DESC;

-- Q2. Which app has the most disputes per 1,000 delivery complaints?
WITH n AS (
  SELECT app, COUNT(*) AS complaints,
         COUNT(*) FILTER (is_disputed) AS disputed,
         AVG(is_disputed::INT) AS p
  FROM delivery_reviews
  WHERE is_delivery_complaint OR is_disputed
  GROUP BY app
)
SELECT app, complaints, disputed, ROUND(1000 * p, 1) AS per_1000,
  ROUND(1000 * ((p + 1.92 / complaints) - 1.96 * SQRT(p * (1 - p)
    / complaints + 0.96 / complaints ^ 2)) / (1 + 3.84 / complaints), 1) AS low_95,
  ROUND(1000 * ((p + 1.92 / complaints) + 1.96 * SQRT(p * (1 - p)
    / complaints + 0.96 / complaints ^ 2)) / (1 + 3.84 / complaints), 1) AS high_95
FROM n
ORDER BY per_1000 DESC;

-- Q3. Does the ranking survive once review length is made equal?
WITH d AS (
  SELECT app, is_disputed, CASE WHEN chars < 100 THEN 1
    WHEN chars < 250 THEN 2 ELSE 3 END AS band
  FROM delivery_reviews
  WHERE is_delivery_complaint OR is_disputed
), mix AS (
  SELECT band, COUNT(*) * 1.0 / SUM(COUNT(*)) OVER () AS share
  FROM d GROUP BY band
), rate AS (
  SELECT app, band, AVG(is_disputed::INT) AS p FROM d GROUP BY app, band
)
SELECT app, ROUND(1000 * SUM(p * share), 1) AS adjusted_per_1000,
       RANK() OVER (ORDER BY SUM(p * share) DESC) AS position
FROM rate JOIN mix USING (band)
GROUP BY app
ORDER BY position;

-- Q4. Is it getting better or worse?
WITH m AS (
  SELECT month, COUNT(*) AS complaints,
         1000.0 * AVG(is_disputed::INT) AS rate
  FROM delivery_reviews
  WHERE is_delivery_complaint OR is_disputed
  GROUP BY month
)
SELECT strftime(month, '%b %Y') AS month, complaints,
       ROUND(rate, 1) AS per_1000,
       ROUND(ROUND(rate, 1) - LAG(ROUND(rate, 1))
         OVER (ORDER BY m.month), 1) AS change
FROM m
ORDER BY m.month;

-- Q5. Which apps' disputes involve an OTP?
SELECT app, COUNT(*) AS disputed,
       COUNT(*) FILTER (says_otp) AS with_otp,
       ROUND(100.0 * COUNT(*) FILTER (says_otp) / COUNT(*), 1)
         AS otp_pct,
       ROUND(100.0 * COUNT(*) FILTER (says_otp)
         / SUM(COUNT(*) FILTER (says_otp)) OVER (), 1) AS share_of_all
FROM delivery_reviews
WHERE is_disputed
GROUP BY app
ORDER BY otp_pct DESC;

-- Q6. What do disputes mention, against other delivery complaints of the same length?
WITH d AS (
  SELECT *, CASE WHEN chars < 100 THEN 1
    WHEN chars < 250 THEN 2 ELSE 3 END AS band
  FROM delivery_reviews
  WHERE is_delivery_complaint OR is_disputed
), mix AS (
  SELECT band, COUNT(*) * 1.0 / SUM(COUNT(*)) OVER () AS share
  FROM d WHERE is_disputed GROUP BY band
), r AS (
  SELECT band, is_disputed, AVG(says_prepaid::INT) AS prepaid,
         AVG(says_support::INT) AS support, AVG(says_repeat::INT) AS again
  FROM d GROUP BY band, is_disputed
)
SELECT CASE WHEN is_disputed THEN 'Disputed' ELSE 'Other' END AS complaint,
       ROUND(100 * SUM(prepaid * share), 1) AS prepaid_pct,
       ROUND(100 * SUM(support * share), 1) AS support_pct,
       ROUND(100 * SUM(again * share), 1) AS repeat_pct
FROM r JOIN mix USING (band)
GROUP BY complaint
ORDER BY complaint;

-- Q7. Do disputes rise after an app update?
WITH versions AS (
  SELECT app, app_version, MIN(posted_at) AS released
  FROM delivery_reviews
  WHERE app_version IS NOT NULL
  GROUP BY app, app_version
  HAVING COUNT(*) >= 3000 AND MIN(posted_at) BETWEEN '2026-04-15' AND '2026-09-06'
), windows AS (
  SELECT v.app, v.app_version,
    AVG(d.is_disputed::INT) FILTER (d.posted_at < v.released) AS before,
    AVG(d.is_disputed::INT) FILTER (d.posted_at >= v.released) AS after
  FROM versions v JOIN delivery_reviews d ON d.app = v.app
   AND d.posted_at BETWEEN v.released - INTERVAL 14 DAY AND v.released + INTERVAL 14 DAY
   AND (d.is_delivery_complaint OR d.is_disputed)
  GROUP BY ALL
)
SELECT app, COUNT(*) AS updates,
       COUNT(*) FILTER (after > before) AS went_up,
       ROUND(1000 * AVG(before), 1) AS before_per_1000,
       ROUND(1000 * AVG(after), 1) AS after_per_1000
FROM windows
GROUP BY app
ORDER BY updates DESC, app;

-- Q8. What goes wrong with the OTP? (200 reviews read and labelled)
WITH named AS (
  SELECT CASE WHEN cat IN ('no_otp', 'denied')
                THEN 'No code from the customer'
              WHEN cat IN ('gave_lost', 'cancelled')
                THEN 'Gave the code, lost out'
              WHEN cat = 'early'
                THEN 'Asked for the code too early'
              ELSE 'Login, payment or other' END AS problem
  FROM coded_sample
)
SELECT problem, COUNT(*) AS reviews,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM named
GROUP BY problem
ORDER BY problem LIKE 'Login%', reviews DESC;

-- Q9. Is the gap between Amazon and Flipkart stable?
WITH m AS (
  SELECT month, app, COUNT(*) AS complaints,
         COUNT(*) FILTER (is_disputed) AS disputed,
         1000.0 * AVG(is_disputed::INT) AS rate
  FROM delivery_reviews
  WHERE (is_delivery_complaint OR is_disputed)
    AND app IN ('Amazon', 'Flipkart')
  GROUP BY month, app
)
SELECT strftime(a.month, '%b %Y') AS month,
       a.disputed AS amazon_disputes, ROUND(a.rate, 1) AS amazon,
       f.disputed AS flipkart_disputes, ROUND(f.rate, 1) AS flipkart,
       ROUND(a.rate / f.rate, 1) AS times_higher
FROM m a JOIN m f ON a.month = f.month AND f.app = 'Flipkart'
WHERE a.app = 'Amazon'
ORDER BY a.month;
