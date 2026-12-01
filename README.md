# When SQL looks right but gives the wrong answer

**AI-assisted troubleshooting and validation · MySQL 8.0 · Experiment 001**

[Try it yourself in db<>fiddle](https://dbfiddle.uk/tvsmFKNG) · [SQL scripts](#reproduce-the-experiment) · [AI workflow](AI-WORKFLOW.md)

A query can execute successfully, return plausible numbers and still produce incorrect financial reporting. This case study explores a common aggregation error and how AI can help diagnose it, while leaving verification and engineering decisions with the person writing and testing the SQL.

This is a deliberately constructed, synthetic example developed collaboratively with ChatGPT, not a production incident or a benchmark.

## 1. The reporting problem

We need one row per non-cancelled order, with customer name, order value (quantity × unit price), successful payments and outstanding balance. Unpaid orders must remain visible. A negative balance represents an overpayment in this example.

The schema has two independent one-to-many relationships from orders:

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--o{ ORDER_ITEMS : contains
    ORDERS ||--o{ PAYMENTS : receives
```

The initial dataset contains 5 customers, 10 orders, 20 items and 13 payments.

## 2. A plausible but incorrect query

```sql
SELECT o.order_id, c.customer_name,
    SUM(oi.quantity * oi.unit_price) AS order_value,
    COALESCE(SUM(p.amount), 0) AS collected_payments,
    SUM(oi.quantity * oi.unit_price) - COALESCE(SUM(p.amount), 0) AS outstanding_balance
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN order_items oi ON oi.order_id = o.order_id
LEFT JOIN payments p ON p.order_id = o.order_id AND p.status = 'successful'
WHERE o.status <> 'cancelled'
GROUP BY o.order_id, c.customer_name
ORDER BY o.order_id;
```

The problem is not SQL syntax. Joining both child tables before aggregation multiplies their rows. For an order with two items and two successful payments, the join produces four rows:

| Item value | Payment amount |
|---:|---:|
| 60 | 70 |
| 60 | 30 |
| 40 | 70 |
| 40 | 30 |

For order 101, both totals become 200 instead of 100. The outstanding balance still appears correct at zero, masking the underlying error. With two items and one payment, the payment is doubled while the item total remains correct.

For n items and m successful payments, assuming n > 0, the original left join produces n × max(m, 1) rows. Aggregating after that join cannot reliably recover the original amounts.

## 3. Using AI to investigate

The review prompt supplied the schema, the intended report, the observed symptom and the problematic SQL. ChatGPT identified join fan-out, suggested inspecting the joined rows for order 101, and proposed aggregating each child table independently before joining. It also pointed out that order values, not just payments, could be inflated.

I ran the SQL in MySQL and confirmed that the corrected query returned the expected original results. [AI-WORKFLOW.md](AI-WORKFLOW.md) contains a short account of our collaboration, drafted by ChatGPT from our actual conversation.

## 4. Correcting the aggregation grain

```sql
WITH item_totals AS (
    SELECT order_id, SUM(quantity * unit_price) AS order_value
    FROM order_items GROUP BY order_id
),
payment_totals AS (
    SELECT order_id, SUM(amount) AS collected_payments
    FROM payments WHERE status = 'successful' GROUP BY order_id
)
SELECT o.order_id, c.customer_name,
    COALESCE(it.order_value, 0) AS order_value,
    COALESCE(pt.collected_payments, 0) AS collected_payments,
    COALESCE(it.order_value, 0) - COALESCE(pt.collected_payments, 0) AS outstanding_balance
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
LEFT JOIN item_totals it ON it.order_id = o.order_id
LEFT JOIN payment_totals pt ON pt.order_id = o.order_id
WHERE o.status <> 'cancelled'
ORDER BY o.order_id;
```

Each CTE now returns at most one row per order. Joining these results cannot create the original item/payment cross-product. `COALESCE` handles missing totals. The left join to item totals also includes orders without items, treating their value as zero; that is an explicit assumption requiring business confirmation in a real system.

`SUM(DISTINCT amount)` is not a valid general fix: two legitimate payments may have the same amount. Likewise, order 102 contains two separate item totals of 20 each; distinct aggregation would incorrectly discard one.

An equivalent [derived-table implementation](03_solutions.sql) uses the same pre-aggregation strategy without CTE syntax.

## 5. Validation

The original expected totals are 1,015 in order value, 915 collected and 100 outstanding. I confirmed the original corrected results in MySQL. Three additional orders test equal payment amounts, no payment records and overpayment. The extended dataset count was confirmed as 13 orders, 23 items and 16 payments.

Expected extended results (also cross-checked using SQLite when packaging the scripts):

| Order | Customer | Order value | Collected | Outstanding |
|---:|---|---:|---:|---:|
| 101 | Alice | 100 | 100 | 0 |
| 102 | Alice | 40 | 40 | 0 |
| 103 | Bob | 200 | 200 | 0 |
| 104 | Bob | 80 | 30 | 50 |
| 105 | Charlie | 75 | 75 | 0 |
| 106 | Charlie | 55 | 55 | 0 |
| 107 | Diana | 50 | 0 | 50 |
| 109 | Alice | 220 | 220 | 0 |
| 110 | Bob | 195 | 195 | 0 |
| 111 | Alice | 100 | 100 | 0 |
| 112 | Bob | 40 | 0 | 40 |
| 113 | Charlie | 20 | 25 | -5 |

Totals: **1,175 order value; 1,040 collected; 135 outstanding**. Order 108 is excluded because it is cancelled. Order 107 has only a failed payment. I ran both corrected queries in MySQL; the extended results shown here were cross-checked in SQLite during packaging, rather than against a saved MySQL result export. Orders without items are not tested in this dataset.

## 6. Comparing execution plans

Both implementations were inspected with `EXPLAIN FORMAT=JSON` in MySQL. Using the same extended dataset for both queries, we obtained identical execution plans (as parsed JSON).

| Metric | CTE | Derived tables |
|---|---:|---:|
| Estimated query cost | 31.47 | 31.47 |
| Estimated sort cost | 20.70 | 20.70 |
| Item aggregation cost | 2.55 | 2.55 |
| Payment aggregation cost | 1.85 | 1.85 |

Both plans scan customers, look up orders via customer_id, materialise the two aggregates, use an automatically generated index on item totals and a hash join on payment totals. Both use a temporary table and filesort for the final ordering.

The optimiser estimated 10% of payments would pass the successful-status filter; the actual synthetic distribution is 14/16 (87.5%). This illustrates why cardinality estimates should be distinguished from actual row counts.

For this example, CTEs are a reasonable readability choice. Identical plans and cost estimates do not establish identical runtime performance. No runtime benchmark was performed. See [evidence](evidence/) for the supplied plans, converted from Markdown exports into JSON; the two exports were not individually labelled but their parsed contents match.

## 7. What the experiment demonstrates

AI can accelerate diagnosis, explain join cardinality and propose alternative implementations. It does not replace checking business rules, verifying output, controlling experimental conditions or interpreting optimiser estimates. A convincing explanation is a starting point, not proof.

## Reproduce the experiment

Use MySQL 8.0 and an empty disposable database, or the [online fiddle](https://dbfiddle.uk/tvsmFKNG) (public accessibility not independently verified).

1. Run [01_setup.sql](01_setup.sql) once.
2. Run [02_problem.sql](02_problem.sql) to inspect the incorrect result and fan-out.
3. Run [03_solutions.sql](03_solutions.sql) and compare the original results.
4. Run [04_validation.sql](04_validation.sql) once, then rerun both solutions.
5. Run [05_optimisation.sql](05_optimisation.sql) on the extended dataset.

For db<>fiddle, put the setup and optional additional INSERT statements in the schema pane; put SELECT and EXPLAIN statements in the query pane. Do not rerun inserts against an already populated database.

See [ROADMAP.md](ROADMAP.md) for possible future investigations. This first version intentionally prioritises correctness and reproducibility over benchmarking.
