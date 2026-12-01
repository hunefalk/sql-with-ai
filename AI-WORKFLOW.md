# Working with AI on a SQL problem

I wanted to explore how ChatGPT could help investigate a SQL reporting issue, from identifying the cause to testing a solution. We put together a small synthetic dataset and a deliberately flawed query, rather than using production data.

## What I asked

I gave ChatGPT the schema and the problematic query, along with this prompt:

> Considering the DB schema above, and wanting to find order values, collected payments and outstanding balance for each order, someone had created the SQL query below. However, the collected payments have been doubled in most rows, and the outstanding balance is also affected since using the same calculation. Please help find the issue with the query:
> [initial query below]

## How we worked through it

ChatGPT identified the join fan-out and pointed out that the order values could also be inflated. It suggested inspecting the joined rows before aggregation and then aggregating items and payments separately using CTEs.

I ran the corrected query in MySQL and got the expected results. We then added a few edge cases, including two payments with the same amount, an order without payments and an overpayment.

We also explored a derived-table alternative and compared the actual `EXPLAIN FORMAT=JSON` outputs. Both queries produced the same execution plan on the extended dataset. We didn't measure runtime performance; that's something I'd like to explore with a larger dataset later.

## A note on validation

I ran both corrected queries in MySQL. The original results were confirmed there; the extended expected results were also checked in SQLite during packaging. The extended MySQL result rows weren't saved in the repository. The execution plans are included as evidence.

The example treats orders without items as having zero value (not tested here) and negative balances as overpayments. In a real project, I'd want to confirm those business rules before relying on the report.

For me, the useful part of working with AI is having another perspective when investigating a problem. The suggestions still need to be tested against the data and the intended business logic.

*This account was drafted by ChatGPT from our actual conversation, for my review and editing. It is a summary, not a verbatim transcript.*
