# GasLink | Industrial gas distribution in MySQL

How should a distributor prioritise refills while protecting its delivery margin? GasLink connects tank readings to dispatches, production, invoices and collections in a synthetic network.

**36 tables · 48 foreign keys · 289,129 simulated rows · 32 analytical queries**

[Relationship explorer](Explorer.html) · [Data dictionary](Dictionary.csv) · [SQL analysis](04_analysis.sql) · [Recorded results](results.txt) · [Validation](checks.txt)

## What the model shows

The recorded run produced 574.64 million in gross billings. Deducting 0.65 million in credits, 374.72 million in production costs and 44.46 million in logistics left 154.80 million in contribution before overhead. Figures are rounded independently.

| Decision | Where to look |
|---|---|
| Which accounts or lanes erode margin? | Q01–08 compare contribution, prices and distance. |
| Which tanks need attention? | Q09–12 compare reserves, forecast errors and demand variation. |
| Where are funds or capacity tied up? | Q13–22 cover receivables, fleet utilisation and service. |
| How would disruptions change dispatches? | Q23–32 include rolling loads, plant closure and a fuel shock. |

## Run locally

1. Download the repository and open Explorer.html in your browser to explore relationships offline.
2. Use a fresh MySQL instance with permission to create a database, views, routines and triggers. The scripts create gaslink26. If that database already exists, use a separate instance.
3. In MySQL Workbench run 01_schema.sql, 02_data.sql, 03_logic.sql, 04_analysis.sql and 05_checks.sql once each, in order on the same server.
4. Compare the output with results.txt and checks.txt. All eight recorded integrity checks returned zero violations. The demonstration inserts a deliberately inconsistent row, tests it and leaves zero demo rows.
5. To regenerate the schema and data separately, run python build.py in a clean working directory. It writes a GasLink folder and meta.json using seed 48.

## Scenario examples

```sql
USE gaslink26;
CALL risk_list(24);
CALL fuel_test(20);
CALL closure_test(3,'2026-07-01',7);
```

The model assumes one delivery per trip and one bill per delivery. Multi-stop routes would require an allocation rule. This academic simulation is unsuitable for live dispatch or safety decisions.

Portfolio edition of an academic database project. AI assisted with development and documentation.
