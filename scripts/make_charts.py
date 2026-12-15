"""Draw the README charts from the SQL views.  Usage: python3 scripts/make_charts.py [mysql user] [--password]   (needs matplotlib)"""
import subprocess
import sys
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ARGS = [a for a in sys.argv[1:] if a != "--password"]
USER = ARGS[0] if ARGS else "root"
IMAGES = Path(__file__).resolve().parent.parent / "images"
BLUE, ORANGE, INK, MUTED, GRID = "#257de0", "#f47230", "#191919", "#666666", "#e7e7e7"
plt.rcParams.update({"font.size": 11, "text.color": INK, "axes.edgecolor": "#c2c2c2", "xtick.color": MUTED, "ytick.color": MUTED})


def query(sql):
    cmd = ["mysql", "-u", USER, "-N", "-B", "pharmacy_sales", "-e", sql]
    if "--password" in sys.argv:
        cmd.insert(3, "-p")
    return [line.split("\t") for line in subprocess.run(cmd, check=True, capture_output=True, text=True).stdout.splitlines()]


def clean(ax):
    for side in ("top", "right", "left"):
        ax.spines[side].set_visible(False)
    ax.tick_params(length=0)


months = "Apr May Jun Jul Aug Sep Oct Nov Dec Jan Feb Mar".split()
data = {"2022-23": [0.0] * 12, "2023-24": [0.0] * 12}
for fy, m, v in query("SELECT fiscal_year, fiscal_month, SUM(net_revenue)/100000 FROM vw_sales GROUP BY 1,2"):
    data[fy][int(m) - 1] = float(v)
fig, ax = plt.subplots(figsize=(9, 4.4), dpi=160)
for fy, colour in (("2022-23", BLUE), ("2023-24", ORANGE)):
    ax.plot(months, data[fy], color=colour, lw=2, marker="o", ms=5, label=f"FY {fy}")
ax.set_ylim(0)
ax.set_ylabel("Net revenue (₹ lakh)", color=MUTED)
ax.grid(axis="y", color=GRID, lw=0.8)
ax.set_axisbelow(True)
clean(ax)
ax.legend(frameon=False, loc="upper right")
ax.set_title("Sales peak from August to November in both years", loc="left", fontweight="bold", pad=14)
fig.tight_layout()
fig.savefig(IMAGES / "monthly_revenue.png")

rows = query("""SELECT region, 100*(SUM(IF(fiscal_year='2023-24',net_revenue,0))/SUM(IF(fiscal_year='2022-23',net_revenue,0))-1) c
                FROM vw_sales GROUP BY region ORDER BY c DESC""")
names, change = [r[0] for r in rows], [float(r[1]) for r in rows]
fig, ax = plt.subplots(figsize=(9, 3.2), dpi=160)
ax.barh(names, change, height=0.5, color=[BLUE if c >= 0 else ORANGE for c in change])
ax.axvline(0, color="#c2c2c2", lw=1)
for i, c in enumerate(change):
    ax.text(c + (0.25 if c >= 0 else -0.25), i, f"{c:+.1f}%", va="center", ha="left" if c >= 0 else "right")
ax.set_xlim(min(change) - 2, max(change) + 2)
ax.set_xticks([])
clean(ax)
ax.spines["bottom"].set_visible(False)
ax.tick_params(axis="y", labelcolor=INK)
ax.set_title("North and South each lost about 10% of net revenue, 2022-23 to 2023-24", loc="left", fontweight="bold", pad=12)
fig.tight_layout()
fig.savefig(IMAGES / "region_change.png")
