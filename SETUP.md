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

Optional: **VS Code** with the **Dev Containers** extension, if you prefer notebooks, SQL and Git in
one window instead of JupyterLab, DBeaver and a terminal. See **Option C** below.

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

Fix anything marked **FIX** (for Docker memory, see [Memory](#memory-docker-needs-at-least-4-gb)). If the Olist data is missing, run `scripts/get_olist.sh`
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

## Option C: VS Code (everything in one window)

Uses the same containers as Option A, but you work entirely inside VS Code: notebooks, SQL, terminal
and Git. You still need **Docker Desktop** (step 1 of Option A) and the cloned repository (step 2).

### 1. Install

- **VS Code**: https://code.visualstudio.com/
- The **Dev Containers** extension by Microsoft (Extensions view, Ctrl + Shift + X, search `Dev Containers`).

### 2. Open the repository in the container

1. If you started the stack from a terminal, stop it first: `docker compose down`.
2. In VS Code: **File → Open Folder** → choose your `itcet706-bi-lab` folder.
3. If asked "Do you trust the authors of the files in this folder?", click **Trust Folder & Continue**.
4. Click the blue **><** icon at the bottom-left corner → **Reopen in Container**.
   The first time takes a few minutes while the images build.
5. You are in the right place when the bottom-left corner reads **Dev Container: ITCET-706 BI lab**.
   If it only shows **><**, you are still on your own computer: nothing will work until you reopen in the container.

The extensions for Python, Jupyter and SQL install themselves inside the container. Ignore any offer
to install Python or other tools on your own computer: everything runs in the container.

### 3. Run a notebook

1. Open `week01/week01_smoke_test.ipynb` from the Explorer.
2. Click **Select Kernel** (top right) → **Python Environments** → **Python 3 (/usr/local/bin/python)**.
3. Run cells with **Shift + Enter**, exactly as in JupyterLab.

### 4. Connect to PostgreSQL with SQLTools (instead of DBeaver)

1. Click the **database icon** on the left (SQLTools). If you cannot see it, press **F1** and run
   **SQLTools: Add New Connection**.
2. Choose **PostgreSQL** and fill in:

| Field | Value |
| --- | --- |
| Connection name | `warehouse` |
| Connect using | Server and Port |
| Server address | **`postgres`** (not `localhost`: inside the container, localhost is the container itself) |
| Port | `5432` |
| Database | `warehouse` |
| Username / password | `bi` / `bi` (choose **Save as plaintext in settings**: course-only credentials) |

3. **Test Connection** → **Save Connection**. Expand the connection to see the schemas.

### 5. Run SQL

- **A quick query:** click the connection's **New SQL file** button, type a query, then click
  **Run on active connection** above line 1, or press **Ctrl + E** twice. Results open in a tab on the right.
- **A lab script** (for example `week04/week04_dw_ddl.sql`): open it, click **Attach file to …** above
  line 1 and pick your connection, then **Run on active connection** to run the whole file.
  To run one statement, select it and press **Ctrl + E** twice.
- **Browse a table:** expand the schema → **Tables**, then click the magnifying glass next to a table.

SQLTools saves quick queries as `*.session.sql` files in the repository folder. They are ignored by
Git, so they never get committed.

### 6. Everything else

| Task | In VS Code |
| --- | --- |
| Terminal (already inside the container) | **Ctrl + `** |
| Get the new week's lab | Source Control panel (Ctrl + Shift + G) → **⋯** → **Pull**, or `git pull` in the terminal |
| Spark UI, Superset | **Ports** tab at the bottom → globe icon next to 4040 or 8088 |
| Stop working | **File → Close Remote Connection**: VS Code stops the containers |

If Source Control says the repository is "potentially unsafe" or "dubious ownership", click
**Manage Unsafe Repositories** and trust the `/workspace` folder: this happens because the folder
belongs to your own computer's user, not the container's.

If you set up the course stack before this note was added and Source Control says Git is not found,
press **F1** → **Dev Containers: Rebuild Container** once.

One thing DBeaver does that SQLTools cannot: draw an **ER diagram** of the tables (Week 4, Task 1).
Use DBeaver for that step, or skip it.

---

## Memory: Docker needs at least 4 GB

Spark, JupyterLab and PostgreSQL share the memory Docker gives them. With too little, Spark is killed in
the middle of a cell and the notebook shows **"Answer from Java side is empty"** or **"Connection refused"**.

**1. Check how much memory Docker has** (PowerShell, Terminal or Git Bash):

```bash
docker run --rm alpine free -m
```

The `total` on the `Mem:` line is in MB. Below about 3,500 means Docker has too little.

**2. Give Docker more memory** (about half of your computer's RAM: 4 GB on an 8 GB laptop, 6–8 GB on 16 GB):

- **Docker Desktop → Settings → Resources → Advanced:** if there is a **Memory** slider, move it and click
  **Apply & restart**.
- **Windows without a slider** (Docker uses WSL 2): create a file named `.wslconfig` in your user folder
  (`C:\Users\<you>\.wslconfig`) containing:

  ```
  [wsl2]
  memory=6GB
  swap=4GB
  ```

  Then run `wsl --shutdown` in PowerShell, start Docker Desktop again, and check with step 1.

**3. Match Spark to it.** In your `.env` file (copy of `.env.example`), set `SPARK_DRIVER_MEMORY` to about half of
Docker's memory: `1g` (the default, for 2 GB), `2g` for 4 GB, `3g` for 8 GB or more. Then `docker compose up -d`
and restart the notebook's kernel.

**Also:** shut down notebooks you are not using (JupyterLab → *Running Terminals and Kernels* → **Shut Down All**):
each notebook that started Spark keeps its own Spark running. Stop Superset when you do not need it
(`docker compose stop superset`). With 8 GB of RAM or less, Codespaces (Option B) is a good alternative.

---

## Getting help

Run the check script and post its output, plus the exact error message, on the VLE forum.
Do not post your `.env` file or any password other than the course defaults.
