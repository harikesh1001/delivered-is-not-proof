-- Flag low-star reviews that say "shown as delivered" AND "not received" (final rule)
CREATE OR REPLACE TABLE delivery_reviews AS
WITH f AS (  -- hide plans such as "will be delivered", so only past deliveries count
  SELECT *, regexp_replace(regexp_replace(t, '(claim\w*|show\w*) to be delivered', '\1 delivered', 'g'), '(?:(?:will|would|to|should|might|must|going to|can|could)(?:not|nt|t| not)? |wont )(?:be |get |have been )?delivere?d?\b', ' FUTURE ', 'g') AS u
  FROM reviews WHERE domain <> 'Payments'
), g AS (    -- hide late, failed and wrong-item deliveries
  SELECT *, regexp_replace(regexp_replace(u,
      'delivered (on time|late\b|in \d|within|at \d|after \d)', 'LATE \1', 'g'),
      '\b(?:not|never|un|isnt|wasnt|hasnt|havent|wrong|incorrect|different|damaged|yet|without) ?(?:been |yet |being |even |actually |get |getting |got |properly |item |items |product |products |order |food |parcel ){0,2}delivere?d', 'OTHER', 'g') AS v FROM f
), h AS (
  SELECT *,
    regexp_matches(v, '(?:mark|show|stat(?:us|ed|ing)|updat|clos|claim|declar|mention|says?\b|said\b|saying|put|status)\w*[-:.]*(?: [\w,:.\-]+){0,7} (?:delivered|delivery (?:done|complete|success))|\bdelivered (?:dikha|bata|show|status|likh|kar d|bol)|falsely (?:\w+ ){0,3}delivered|wrongly (?:marked|shown|updated|showing) (?:\w+ ){0,3}delivered') AS shown,
    regexp_matches(u, '(?:not|never|havent|hasnt|didnt|doesnt|dont|without|wasnt|isnt|no|nor|neither)\b(?: \w+){0,6} (?:receiv\w*|rec\w{0,3}v\w*|got|get|gotten|hand\w*|given?|giving|deliver\w*|reach\w*|came|come|arriv\w*)|\b(?:not|un) ?(?:receiv|recie?v|deliver)\w*|nahi?n?\w*(?: \w+){0,3} (?:mil|aay|diy)\w*|mila (?:hi )?nah|receiv\w* (?:only |just )(?:one|two|1|2|3|half)|only (?:received|got|gave)|never picked|disappear|ran away|run away|\bstole|\bstolen|(?:took|taken|take|kept|keep) (?:away )?(?:my|the|our) (?:\w+ )?(?:order|food|parcel|package|product|item)') AS missing
  FROM g
)
SELECT review_id, app, domain, stars, app_version, posted_at, month, t, chars, is_low, says_otp,
  is_low AND shown AND missing AS is_disputed,
  is_low AND regexp_matches(t, 'deliver|parcel|package|courier|\border') AS is_delivery_complaint,
  regexp_matches(t, 'customer (?:care|support|service)|support|help ?(?:line|center|centre)|complain|refund') AS says_support,
  regexp_matches(t, 'pre-?paid|already paid|paid online|online pay|paid order|payment (?:done|made)|advance pay') AS says_prepaid,
  regexp_matches(t, '(?:second|2nd|third|3rd|fourth|4th) time|(?:two|three|four|\d) times|multiple times|many times|every ?time|again and again|\btwice\b|repeated') AS says_repeat
FROM h;
