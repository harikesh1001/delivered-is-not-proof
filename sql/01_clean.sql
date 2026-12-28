-- Load the raw Google Play review files and build one clean table
CREATE OR REPLACE TABLE reviews AS
WITH raw AS (
  SELECT review_id, app_name AS app, domain, CAST(score AS INT) AS stars, app_version,
         CAST(review_date AS TIMESTAMP) AS posted_at, COALESCE(content, '') AS body,
         ROW_NUMBER() OVER (PARTITION BY review_id ORDER BY review_date DESC) AS copy_no
  FROM read_csv('RAW_PATH/*.csv.gz', header = true, all_varchar = true, quote = '"', escape = '"')
), norm AS (
  SELECT *, regexp_replace(regexp_replace(regexp_replace(lower(body), '[’‘]', '''', 'g'),
            '["“”''*]', '', 'g'), '\s+', ' ', 'g') AS t
  FROM raw WHERE copy_no = 1 AND trim(body) <> ''
)
SELECT review_id, app, domain, stars, app_version, posted_at, date_trunc('month', posted_at)::DATE AS month, t,
       stars <= 2 AS is_low, length(t) AS chars,
       regexp_matches(t, '\botps?\b|\bo\.t\.p\b|one[ -]time[ -]pass') AS says_otp
FROM norm;
