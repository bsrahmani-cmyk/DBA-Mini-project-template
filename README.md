# DBA Mini-Project – Rahmani Sara AI G3 – REWATER

Databases (DBA) · Ing 1 AI & SS · ENSTA Algiers · 2026–2027

## 1. Group

| Role | Name (LAST NAME First name) | GitHub ID |
|---|---|---|
| Leader – requirements and EER diagram | RAHMANI Sara | bsrahmani-cmyk |
| Relational schema and normalization | RAHMANI Sara | bsrahmani-cmyk |
| SQL script (tables, constraints, data, views) | RAHMANI Sara | bsrahmani-cmyk |
| Relational algebra and SQL queries | RAHMANI Sara | bsrahmani-cmyk |
| Transaction and report | RAHMANI Sara | bsrahmani-cmyk |

This is an individual project: one student holds every role.

**Option:** A / B / C  **Project or subject:** …

## 2. Content of the repository

| Folder / file | Content | Chapter |
|---|---|---|
| `diagrams/` | EER diagram (PNG or PDF) | Ch. 1 |
| `report/` | `report.pdf`, the final report | Ch. 1–5 |
| `sql/schema.sql` | CREATE TABLE, constraints, indexes, views | Ch. 2, 3, 5 |
| `sql/data.sql` | Test data | Ch. 5 |
| `sql/queries.sql` | SQL queries + 1 transaction | Ch. 3, 4, 5 |

## 3. Calendar

| Date | What |
|---|---|
| Wed 9 December | Group registered · repository created · start the requirements and the EER diagram |
| Mon 14 December – in session | **Check 1:** show your EER diagram and relational schema |
| Thu 24 December, 23:59 | **Final submission on Google Classroom** (one ZIP per group) |
| Wed 6 January – in session | **Check 2:** your script runs on an empty database + one question per member |
| Wed 13 January | Individual SQL test and closing session |

## 4. Rules for the SQL files

- Write all your SQL in the `.sql` files of this repository, **never only in pgAdmin**.
- The scripts must **run in one go on an EMPTY PostgreSQL database**, in this order: `schema.sql`, `data.sql`, `queries.sql`.
- Create a table **after** the tables it refers to; insert data in the same order.
- Use **PostgreSQL** (the teacher tests every script on PostgreSQL).
- Names: lower case with underscores (`book_copy`, `loan_date`); no spaces, no accents, no SQL reserved words (`user`, `order`, `group`…).
- Declare **all** the constraints of your schema: PRIMARY KEY, FOREIGN KEY with its ON DELETE choice, UNIQUE, NOT NULL, CHECK.
- Comment your files: one comment line before each table and each query.

### How to test before each commit

```sql
DROP DATABASE IF EXISTS dba_project;
CREATE DATABASE dba_project;
\c dba_project
\i sql/schema.sql
\i sql/data.sql
\i sql/queries.sql
```

In pgAdmin: Query Tool → **Open File** → **Execute (F5)**, file by file.

## 5. Rules for the data (`data.sql`)

- **Fictional but realistic data.** No real personal data (no real names of students, phone numbers or addresses).
- **At least 10 rows in each main table**; 3 to 5 rows are enough in small tables (categories, lists of values).
- Foreign keys must refer to values that exist.
- Prepare data that makes every query meaningful: e.g. a member **with no loan** (for the LEFT JOIN), a book **never borrowed** (for NOT EXISTS), several rows per group (for GROUP BY).
- You may write the INSERTs by hand, import a CSV (`\copy table FROM 'file.csv' WITH (FORMAT csv, HEADER true);`), or generate data with **Mockaroo** (mockaroo.com, SQL format). Always check the foreign keys and run `data.sql` on PostgreSQL.

## 6. Rules for the queries (`queries.sql`)

- Before each query, a comment with the **question in plain English**, e.g. `-- Q3. Members who borrowed more than 3 books`.
- Q1–Q5 are also written **in relational algebra** in the report (Ch. 4).
- The other queries use: GROUP BY / HAVING, an outer join, a subquery (Ch. 5).
- One **transaction** (BEGIN … COMMIT / ROLLBACK) for an operation that must be all or nothing (Ch. 3).
- Each query must return at least one row with your data.

## 7. Rules for GitHub

- One repository per group, **one GitHub account per student**: each member commits **his own part** with his own account.
- At least **one commit per member for each step** (EER, schema, SQL script, queries, report).
- Short, clear commit messages: `Add EER diagram`, `Create tables with constraints`, `Add queries Q1 to Q5` (not `update` or `final`).
- No Git? Use **Add file → Upload files** on GitHub.
- Keep the repository **Private**. Do not share your work with other groups.

## 8. Final submission (Google Classroom)

One ZIP per group, named `GroupID_Project.zip` (e.g. `AI-03_LabelIt.zip`), containing `report.pdf` and the `sql/` folder.
**The Classroom submission is the official one.** Late submission: −2 points per day.

## 9. Integrity

- Every member must be able to **explain any part of the project**: the questions in Check 2 are about the whole project.
- You may use documentation and tools, but you are responsible for every line you submit.
- Copying from another group gives 0 to both groups.

## 10. Progress

- [ ] Group registered and repository created
- [ ] Requirements and EER diagram
- [ ] Relational schema, FDs, 3NF
- [ ] `schema.sql` runs on an empty database
- [ ] `data.sql` (at least 10 rows in the main tables)
- [ ] 5 queries in relational algebra
- [ ] SQL queries + transaction
- [ ] Final report submitted on Classroom
