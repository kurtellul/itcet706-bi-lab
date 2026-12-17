# First-time setup (do this before the first session)

About 30–45 minutes, most of it waiting for downloads. Please do it at home on a good connection:
the first start downloads about 3 GB.

You need a laptop with **8 GB of RAM or more** (16 GB is comfortable) and **about 10 GB of free disk**.
If your laptop is older, or you cannot install software on it, skip to **Option B: GitHub Codespaces**.

---

## Option A: on your own laptop (recommended)

### 1. Install the software

| Software | Windows | macOS | Linux |
| --- | --- | --- | --- |
| **Git** | https://git-scm.com/download/win (defaults are fine) | Run `git --version` in Terminal; macOS offers to install it | `sudo apt install git` |
| **Docker Desktop** | https://www.docker.com/products/docker-desktop/ | Same link: pick Apple silicon or Intel | Docker Engine + Compose plugin: https://docs.docker.com/engine/install/ |
| **DBeaver Community** | https://dbeaver.io/download/ | Same | Same |

Windows notes:

- Docker Desktop needs **WSL 2**. The installer offers to set it up; accept and restart when asked.
  If it complains, open PowerShell **as administrator**, run `wsl --install`, and restart.
- Virtualisation must be enabled in the BIOS. Most laptops have it on; if Docker says it is off,
  search for your laptop model plus "enable virtualization".

Start **Docker Desktop** and wait until it says it is running.

Optional: **VS Code** (https://code.visualstudio.com/) with the **Dev Containers** extension, if you
prefer notebooks and SQL in one editor.

### 2. Get the course repository

Open a terminal (Windows: **Git Bash** or PowerShell; macOS: Terminal) in a folder of your choice:

```bash
git clone https://github.com/kurtellul/itcet706-bi-lab.git
cd itcet706-bi-lab
```

(The link is also on the VLE: https://github.com/kurtellul/itcet706-bi-lab)

### 3. Check your computer

```bash
bash scripts/check_env.sh                                        # macOS, Linux, Git Bash
powershell -ExecutionPolicy Bypass -File scripts\check_env.ps1   # Windows PowerShell
```

Fix anything marked **FIX**. If the Olist data is missing, run `scripts/get_olist.sh`
(or `scripts\get_olist.ps1`).

### 4. Start the stack

```bash
docker compose up -d
docker compose ps
```

The first time, this builds the Spark image and downloads PostgreSQL: 5–15 minutes. Later starts
take seconds. `docker compose ps` should show `postgres` and `spark` as **running** (postgres also
**healthy**).

### 5. Run the smoke test

1. Open http://localhost:8888 in your browser (JupyterLab).
2. Open `week01/week01_smoke_test.ipynb` and run each cell (Shift + Enter).
3. Spark should print **99441**.
4. In DBeaver: **New Database Connection → PostgreSQL**, host `localhost`, port `5432`,
   database `warehouse`, user `bi`, password `bi`. DBeaver may offer to download the driver: accept.
5. Create the schemas as the notebook explains, then run the check cell.

All OK? You are ready. Stop the stack with `docker compose down` to free memory.

Superset is only needed from Week 8. To try it now: `docker compose --profile superset up -d`, then
open http://localhost:8088 and log in as `admin` / `admin`.

---

## Option B: GitHub Codespaces (in the browser, nothing to install)

1. Sign in to GitHub (a free account is fine; with the GitHub Student Developer Pack you get more hours).
2. Open the course repository on GitHub → green **Code** button → **Codespaces** → **⋯** →
   **New with options**.
3. Machine type: **4-core**. Create.
4. Wait while it builds (5–10 minutes the first time). VS Code opens in the browser.
   If it asks **"Do you trust the authors of the files in this folder?"**, click **Trust Folder & Continue**.
5. The Olist files: if `data/olist` is empty, run `bash scripts/get_olist.sh` in the terminal.
6. Open the **Ports** tab and click the globe next to **8888** for JupyterLab (and **4040** for the
   Spark UI when a notebook is running). Or open the notebooks directly in VS Code.
   The `localhost` links in the README do not work in a codespace: always open services from the **Ports** tab.
7. Run `week01/week01_smoke_test.ipynb` as in step 5 above. The codespace has its own empty database,
   so create the schemas with the notebook cell in step 2. For SQL, use the **SQLTools** extension
   (already installed) with host `postgres`, port `5432`, database `warehouse`, user `bi`, password `bi`.

**Stop your codespace when you finish** (Codespaces page → **⋯** → **Stop codespace**). Free accounts
get a limited number of core-hours a month: on a 4-core machine that is roughly 30 hours (45 with
GitHub Pro or the Student Developer Pack). Stopped codespaces keep your files.

---

## Option C: VS Code with a dev container (on your laptop)

Needs Docker Desktop (step 1 of Option A). Open the cloned folder in VS Code and choose
**Reopen in Container** when prompted. You get the same stack, with notebooks, Git and SQL inside VS Code.

---

## Getting help

Run the check script and post its output, plus the exact error message, on the VLE forum.
Do not post your `.env` file or any password other than the course defaults.
