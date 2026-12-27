"""Portfolio helper (AI-assisted): render the recorded risk-tier result CSV.
Run from any directory with matplotlib installed. This is not a Power BI export.
"""
from pathlib import Path
import csv, matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.ticker import PercentFormatter
root=Path(__file__).resolve().parents[1]
with (root/'results/risk_segments.csv').open() as f: rows=list(csv.DictReader(f))
fig,ax=plt.subplots(figsize=(11.8,6.8),dpi=160)
fig.patch.set_facecolor('#faf8f6'); ax.set_facecolor('#faf8f6')
fig.text(.085,.93,'Operational risk score separates observed delays',fontsize=20,weight='bold',color='#253038')
fig.text(.085,.875,'Historical Northwind orders • 37 late shipments among 809 shipped orders',fontsize=11.5,color='#526B79')
names=[g['risk_tier'] for g in rows];rates=[int(g['late_orders'])/int(g['shipped_orders']) for g in rows]
bars=ax.bar(names,rates,color=['#B9CCD0','#7897A0','#AA7B87','#873F50'],width=.59,zorder=3)
for b,g,v in zip(bars,rows,rates):
 medium=g['risk_tier']=='Medium'
 ax.annotate(f'{v:.2%}',(b.get_x()+b.get_width()/2,v),xytext=(0,-18 if medium else 11),textcoords='offset points',ha='center',fontsize=14,weight='bold',color='white' if medium else '#253038')
 ax.annotate(f"{g['late_orders']} / {g['shipped_orders']} shipped",(b.get_x()+b.get_width()/2,0),xytext=(0,-29),textcoords='offset points',ha='center',fontsize=10,color='#526B79')
ax.axhline(37/809,color='#526B79',linestyle=(0,(5,4)),linewidth=1.7,zorder=2)
ax.text(-.35,37/809+.003,'Overall 4.57%',ha='left',fontsize=10.5,color='#526B79',bbox=dict(facecolor='#faf8f6',edgecolor='none',pad=2.5))
ax.set_ylim(0,.18);ax.set_yticks([0,.04,.08,.12,.16]);ax.yaxis.set_major_formatter(PercentFormatter(1,0));ax.tick_params(axis='both',labelsize=11,color='#B1B3B4',labelcolor='#526B79',length=0);ax.tick_params(axis='x',pad=8)
ax.set_axisbelow(True);ax.grid(axis='y',color='#DFE1E0',linewidth=.8)
for s in ax.spines.values():s.set_visible(False)
ax.set_ylabel('Late shipment rate',color='#526B79',labelpad=11,fontsize=11)
fig.subplots_adjust(left=.085,right=.95,bottom=.22,top=.80)
fig.text(.085,.071,'Rate = delayed shipments ÷ shipped orders. Unshipped orders are excluded.',fontsize=10,color='#526B79')
fig.text(.085,.038,'Source: project management summary (SQL Q23–24). Historical association; very-high-risk sample: n = 27 shipped.',fontsize=8.8,color='#526B79')
fig.savefig(root/'assets/risk-tier-late-shipment-rate.png',dpi=160,facecolor=fig.get_facecolor());plt.close(fig)
