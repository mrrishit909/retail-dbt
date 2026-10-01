"""Step 6: three charts from the exported marts (charts/*.png).

    ./venv/bin/python charts.py
"""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
from matplotlib.colors import LinearSegmentedColormap

HERE = Path(__file__).parent
INK, DIM, GRID, BG = "#f2f2f0", "#8a8a87", "#1d1d1d", "#0b0b0b"
NET, CANCELLED = "#3987e5", "#d95926"          # the validated blue/orange pair used across these projects

plt.rcParams.update({
    "figure.facecolor": BG, "axes.facecolor": BG, "savefig.facecolor": BG, "text.color": INK,
    "axes.edgecolor": "#3a3a3a", "axes.labelcolor": DIM, "xtick.color": DIM, "ytick.color": DIM,
    "axes.grid": True, "axes.grid.axis": "y", "axes.axisbelow": True, "grid.color": GRID, "grid.linewidth": 1,
    "axes.spines.top": False, "axes.spines.right": False,
    "font.family": ["Helvetica Neue", "Arial", "DejaVu Sans"], "font.size": 11, "axes.titlesize": 14,
    "axes.titlelocation": "left", "axes.titlepad": 14,
})


def save(fig, name):
    fig.tight_layout()
    fig.savefig(HERE / "charts" / name, dpi=150)
    plt.close(fig)


def main():
    (HERE / "charts").mkdir(exist_ok=True)
    m = pd.read_csv(HERE / "results" / "monthly_revenue.csv", parse_dates=["month"])
    fig, ax = plt.subplots(figsize=(10, 4.4))
    x = np.arange(len(m))
    ax.bar(x, m["net_revenue"] / 1e3, color=NET, width=0.72, label="net sales")
    ax.bar(x, m["cancelled_value"] / 1e3, bottom=m["net_revenue"] / 1e3, color=CANCELLED, width=0.72, label="cancelled")
    ax.set_xticks(x[::2], m["month"].dt.strftime("%b\n%y")[::2])
    ax.set_ylabel("£ thousand")
    ax.legend(frameon=False, loc="upper left", labelcolor=INK)
    ax.set_title("Monthly product sales: net plus cancelled = gross (Dec 2011 has only 9 days)")
    save(fig, "01_monthly.png")

    c = pd.read_csv(HERE / "results" / "cohort_retention.csv", parse_dates=["cohort_month"])
    c = c[~c["is_data_start_cohort"] & (c["months_since_first"].between(1, 12))]
    grid = c.pivot(index="cohort_month", columns="months_since_first", values="retention_rate")
    grid = grid[grid.index <= "2011-06-01"]
    cmap = LinearSegmentedColormap.from_list("blue", ["#0f1a2b", NET, "#cfe2fb"])
    fig, ax = plt.subplots(figsize=(10, 6.2))
    im = ax.imshow(grid.values, cmap=cmap, vmin=0, vmax=0.4, aspect="auto")
    for (i, j), v in np.ndenumerate(grid.values):
        if not np.isnan(v):
            ax.text(j, i, f"{v:.0%}", ha="center", va="center", fontsize=8, color=BG if v > 0.28 else INK)
    ax.set_xticks(range(grid.shape[1]), grid.columns)
    ax.set_yticks(range(grid.shape[0]), [f"{d:%b %Y} ({int(n)})" for d, n in
                                          zip(grid.index, c.groupby("cohort_month")["cohort_size"].first().loc[grid.index])])
    ax.set_xlabel("months after first purchase")
    ax.grid(False)
    ax.set_title("Share of each month's new customers who bought again N months later")
    save(fig, "02_cohorts.png")

    s = pd.read_csv(HERE / "results" / "segments.csv").iloc[::-1]
    fig, ax = plt.subplots(figsize=(10, 4.2))
    y = np.arange(len(s))
    ax.barh(y + 0.2, s["customer_share"], height=0.38, color=DIM, label="share of customers")
    ax.barh(y - 0.2, s["revenue_share"], height=0.38, color=NET, label="share of net revenue")
    for i, (cs, rs) in enumerate(zip(s["customer_share"], s["revenue_share"])):
        ax.text(cs + 0.01, i + 0.2, f"{cs:.0%}", va="center", fontsize=9, color=INK)
        ax.text(rs + 0.01, i - 0.2, f"{rs:.0%}", va="center", fontsize=9, color=INK)
    ax.set_yticks(y, s["segment"])
    ax.grid(axis="y", visible=False)
    ax.grid(axis="x", visible=True)
    ax.xaxis.set_major_formatter(matplotlib.ticker.PercentFormatter(1, decimals=0))
    ax.legend(frameon=False, loc="lower right", labelcolor=INK)
    ax.set_title("Customer segments (RFM): who brings in the revenue")
    save(fig, "03_segments.png")
    print("charts/01_monthly.png, 02_cohorts.png, 03_segments.png")


if __name__ == "__main__":
    main()
