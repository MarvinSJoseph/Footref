# ⚽ FootRef

**Champions League referee and discipline analytics, built with Oracle and PL/SQL.**

One referee decides every card in a match, and cards lead to suspensions. FootRef puts five
seasons of matches, cards and referees in one database, enforces the competition's rules,
and helps answer questions such as:

- Is this referee stricter than the others?
- Does a club get more cards than expected with one particular referee?
- Which players are one yellow card away from a ban?
- How many cards should we expect in the next match?

## What it found

| Finding | Numbers |
|---|---|
| The referee matters | Felix Zwayer: 5.27 cards per match. Alejandro Hernández Hernández: 1.80 |
| Away teams get more cards | 1,525 against 1,268 for home teams, about 20% more |
| Cards come late | 66% are shown in the second half |

A high card count is a signal to review, not proof of bias. A referee and club pair is only
flagged after 4+ matches and a strong statistical difference.

![chart](docs/charts/1_referee_strictness.png)
![chart](docs/charts/2_home_vs_away.png)
![chart](docs/charts/3_cards_by_minute.png)

## What it does

- **Loads and cleans the data** with one command. Rejected rows are logged with the reason.
- **Enforces the rules with triggers**: referees must be neutral and rested, red cards and
  repeated yellows create suspensions, and suspended players cannot join a squad.
- **Checks every user** in PL/SQL: league admin, referee manager, club analyst or viewer.
- **Keeps an audit log** of changes and refused attempts.
- **Predicts the number of cards** in a match, then locks the forecast so it cannot be edited.
- **Answers questions in plain English** with a local AI that can only read selected views.

### How good are the predictions?

On 18 real matches (Matchday 6, December 2026), the model was off by 1.96 cards per match and
the plain league average by 1.94. That is a tie, and 18 matches are too few to separate them.

## Built with

Oracle XE · PL/SQL (packages, compound triggers, views) · Python (oracledb, Streamlit,
matplotlib) · Ollama

## Folders

| Folder | Content |
|---|---|
| `sql/` | the database scripts, numbered |
| `python/` | data filter, charts, website, AI page |
| `docs/` | ER diagram (open the `.dbml` file on dbdiagram.io) |

## Run it

You need Oracle XE (service `XEPDB1`), SQL Developer and Python 3.

1. **Passwords.** Replace every `change_me` in `sql/00`, `sql/25` and the Python files with
   your own passwords.
2. **Create the database.** Run `00` as SYSTEM, then `01` and `02` as FOOTREF.
   (`03` and `04` are a small optional test. Run `01` again after them.)
3. **Get the data.** Download
   [Football Data from Transfermarkt](https://www.kaggle.com/datasets/davidcariboo/player-scores)
   from Kaggle, then keep only the Champions League:
   `python python/filter_transfermarkt.py <kaggle folder> <output folder>`
4. **Import** the `cl_*.csv` files into the matching `stg_*` tables (UTF-8, with header).
5. **Build the system.** Run `05` to `22` in order, then `27`, then `23` and `24`.
   Script `25` has three parts, each with its own connection, explained at the top of the file.
6. **Try it.** `SET SERVEROUTPUT ON`, then `EXEC pkg_app.help;`

(`27` comes before `23` because the load command in `23` uses the package made in `27`.)

**The 2026/27 season** needs match files that are not published here, because the scores and
cards came from a sports-data feed. `27` shows the expected columns. Scripts `27b` to `30`
load Matchdays 6 and 7, and only work with those files.

### Python

```
pip install -r requirements.txt
python python/charts.py
streamlit run python/web_app.py
streamlit run python/ai_app.py
```

The AI page also needs [Ollama](https://ollama.com) with the `qwen2.5-coder:3b` model.

The website is a local demo: it lets you choose any user, so do not put it online as it is.

## Data sources

- Seasons 2022/23 to 2025/26: Transfermarkt dataset on Kaggle
- Referee nationalities and stadium capacities: UEFA lists and Wikipedia
- Season 2026/27: a live sports-data feed, and UEFA.com for the referees

FootRef is a student project and is not connected to UEFA.

## Author

**Sharangabo Marvin Joseph**, Software Engineering student at the Adventist University of
Central Africa (AUCA), Kigali
