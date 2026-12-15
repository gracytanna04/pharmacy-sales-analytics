"""Create made-up CSVs with the same columns as the original data, so anyone can run this project.

The internship data is not published. Results from this generated data will NOT match the README figures.
Usage: python3 scripts/generate_sample_data.py      (standard library only)
"""
import csv
import random
from datetime import date, timedelta
from pathlib import Path

random.seed(42)
OUT = Path(__file__).resolve().parent.parent / "data"
REGIONS = {"North": ["Delhi", "Chandigarh"], "South": ["Chennai", "Kochi"], "East": ["Kolkata", "Ranchi"], "West": ["Mumbai", "Surat"]}
CATEGORIES = ["Cardiac", "Pain Relief", "Vitamin", "Antibiotic", "Diabetes"]


def status():
    return random.choices(["Active", "Inactive"], [3, 1])[0]


def write(name, header, rows):
    path = OUT / name
    if path.exists():
        raise SystemExit(f"{path} already exists. Move it first so nothing is overwritten.")
    with open(path, "w", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(header)
        w.writerows(rows)
    print(f"{name}: {len(rows)} rows")


vendors = [[i, f"Vendor {i}", "Mumbai", random.randint(1, 21), round(random.uniform(1, 5), 1), round(random.uniform(75, 100), 2),
            random.choice(["Distributor", "Manufacturer"]), "NA", "NA", status()] for i in range(1, 151)]

stores = []
for i in range(1, 101):
    region = random.choice(list(REGIONS))
    stores.append([i, f"Store {i}", random.choice(REGIONS[region]), region, "NA", random.choice(["Retail", "Mall", "Hospital", "Standalone"]),
                   random.randint(2010, 2021), random.randint(400, 6000), random.choice("ABC"), status()])

products = []
for i in range(1, 201):
    mrp = round(random.uniform(30, 2500), 2)
    products.append([i, f"Product {i}", f"Brand {i % 8 + 1}", random.choice(["Tablet", "Capsule"]), random.choice(CATEGORIES), mrp,
                     round(mrp * random.uniform(0.4, 0.7), 2), 12, random.choice(["RX", "OTC"]), "10 Tablets", random.randint(1, 150)])

sales = []
for i in range(1, 1001):
    p = random.choice(products)
    qty, rate = random.randint(1, 10), round(p[5] * random.uniform(0.85, 0.98), 2)
    sales.append([i, date(2022, 4, 1) + timedelta(days=random.randint(0, 729)), random.randint(1, 100), p[0], random.randint(1, 2000),
                  random.randint(1, 400), qty, p[5], rate, round(qty * rate * random.uniform(0, 0.2), 2), p[7]])

write("DimVendor.csv", "VendorID,VendorName,City,LeadTimeDays,Rating,FillRate,VendorType,GSTNumber,ContactPerson,Status".split(","), vendors)
write("DimStore.csv", "StoreID,StoreName,City,Region,Manager,StoreType,OpenYear,AreaSqFt,Cluster,Status".split(","), stores)
write("DimProduct.csv", "ProductID,ProductName,Brand,DosageForm,Category,MRP,PurchaseRate,GST,ScheduleType,PackSize,VendorID".split(","), products)
write("FactSales_Realistic_2FY.csv", "InvoiceNo,InvoiceDate,StoreID,ProductID,CustomerID,DoctorID,QtySold,MRP,SalesRate,DiscountAmount,GSTPercent".split(","), sales)
