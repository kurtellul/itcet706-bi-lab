# ITCET-706-2402 Business Intelligence and Reporting: lab repository

MCAST · MQF Level 7 · Lecturer: Kurt Ellul

This repository holds everything you need for the practical side of the unit: a ready-made lab
environment (Spark, PostgreSQL and Superset in Docker), the Olist dataset, and each week's lab.

**First time?** Follow [SETUP.md](SETUP.md) before the first session. It takes about 30–45 minutes,
mostly downloading.

## The lab stack

| Service | Open in your browser | Used for |
| --- | --- | --- |
| JupyterLab + PySpark 4.1 | http://localhost:8888 | Notebooks, Spark ETL (all weeks) |
| Spark UI | http://localhost:4040 | Watching Spark jobs while a notebook runs (Week 3 on) |
| PostgreSQL 16 | `localhost:5432` in DBeaver | The warehouse: schemas `staging`, `dw`, `marts` |
| Apache Superset 6.1 | http://localhost:8088 | Dashboards (Weeks 8–9) |

Database login (course lab only): database `warehouse`, user `bi`, password `bi`.
Superset login: `admin` / `admin`. Change these in `.env` if you like.

## Everyday commands

Run these in a terminal, inside this folder.

```bash
docker compose up -d                      # start JupyterLab + PostgreSQL
docker compose --profile superset up -d   # ...and Superset (from Week 8)
docker compose ps                         # is everything running?
docker compose logs spark                 # see errors from a service
docker compose down                       # stop (your data and database are kept)
git pull                                  # get the new week's lab
```

Stop the stack when you finish: it frees several GB of memory.

## What is where

```
itcet706-bi-lab/
├── README.md, SETUP.md       This guide and the first-time setup
├── docker-compose.yml        The lab stack
├── .env.example              Settings; copy to .env to change them
├── docker/                   How the Spark and Superset images are built
├── .devcontainer/            The same stack for GitHub Codespaces and VS Code
├── data/olist/               The 9 Olist CSV files
├── data/staging/             Parquet files written by the labs (not in Git)
├── week01/ … week10/         Each week's lab, added as the unit goes on
└── scripts/                  check_env, get_olist, reset_db
```

Your own work is saved in this folder on your computer, because the folder is shared with the
container. Save notebooks under the week folders, or in a folder of your own such as `my-work/`.

Tip: to stop `git pull` clashing with your edits to a lab notebook, work in a copy: in JupyterLab
right-click the notebook → **Duplicate** (`…-Copy1.ipynb`), or save it as `…_mine.ipynb`, or keep your
work in a `my-work/` folder. Git ignores all three, so your copies are never offered for commit.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| `docker: command not found` or "Cannot connect to the Docker daemon" | Start Docker Desktop and wait until it says it is running |
| Port 5432 already in use | You have PostgreSQL installed locally. Set `PG_PORT=5433` in `.env`, restart, and use port 5433 in DBeaver |
| JupyterLab asks for a token | You set `JUPYTER_TOKEN` in `.env`; use that value, or leave it empty |
| Spark UI does not open | It only exists while a notebook has a running Spark session. A second session uses port 4041 |
| A notebook says the Olist files are missing | Run `scripts/get_olist.sh` (or `.ps1` on Windows), then `scripts/check_env` |
| Everything is slow or containers stop | Close other programs; give Docker Desktop at least 6 GB of memory (Settings → Resources); or use Codespaces |
| I broke the database | `scripts/reset_db.sh` (or `.ps1`) empties `staging`, `dw` and `marts`; then re-run your loads |
| Start completely from scratch | `docker compose down -v` deletes the database and Superset volumes. Your files are kept |

Still stuck? Post the exact error message on the VLE forum.

## Licences

Course materials © Kurt Ellul / MCAST, for students of ITCET-706-2402.
Olist dataset: CC BY-NC-SA 4.0 (see `data/olist/README.md`).
Software in the stack (Apache Spark, PostgreSQL, Apache Superset, JupyterLab) is open source under its own licence.
