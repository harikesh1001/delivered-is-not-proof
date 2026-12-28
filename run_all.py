"""Usage: python run_all.py <folder with the .csv.gz review files>"""
import sys, re, json, duckdb
c = duckdb.connect()
c.execute(open('sql/01_clean.sql').read().replace('RAW_PATH', sys.argv[1])); c.execute(open('sql/02_flag.sql').read())
c.execute("CREATE TABLE coded_sample AS SELECT * FROM read_csv('data/coded_sample_200.csv')")
out = []
for q in re.split(r'\n(?=-- Q\d)', open('sql/03_questions.sql').read().strip()):
    r = c.execute(q); cols = [d[0] for d in r.description]; rows = [[float(x) if type(x).__name__ == 'Decimal' else x for x in row] for row in r.fetchall()]
    title = re.match(r'-- Q\d\. (.*)', q).group(1); out.append(dict(title=title, sql=q.split('\n', 1)[1].strip(), cols=cols, rows=rows))
    print('\n' + title); print(cols); [print(x) for x in rows]
json.dump(out, open('data/results.json', 'w'), indent=1)
c.execute("""COPY (SELECT app, domain, strftime(month, '%Y-%m') AS month, stars, COUNT(*) AS reviews,
  COUNT(*) FILTER (is_delivery_complaint OR is_disputed) AS delivery_complaints,
  COUNT(*) FILTER (is_disputed) AS disputed, COUNT(*) FILTER (is_disputed AND says_otp) AS disputed_otp,
  COUNT(*) FILTER (is_disputed AND says_support) AS disputed_support, COUNT(*) FILTER (is_disputed AND says_prepaid) AS disputed_prepaid,
  COUNT(*) FILTER (is_disputed AND says_repeat) AS disputed_repeat
  FROM delivery_reviews GROUP BY ALL ORDER BY ALL) TO 'data/power_bi_data.csv' (HEADER)""")
print(c.execute("SELECT COUNT(*), SUM(reviews), SUM(delivery_complaints), SUM(disputed), SUM(disputed_otp), SUM(disputed_prepaid) FROM 'data/power_bi_data.csv'").fetchall())
