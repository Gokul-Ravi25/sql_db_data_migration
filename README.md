# **Azure SQL + ADF — End-to-End Data Engineering Mini Project**

---

1. [Architecture Overview](#architecture-overview)
2. [Azure SQL Schema & Data Modeling](#azure-sql-schema--data-modeling)

   - [Views](#views)
   - [Stored Procedure](#stored-procedure)
   - [Table-Valued Function](#table-valued-function)

3. [ADF Pipeline 1 — SQL → CSV](#adf-pipeline-1--sql--csv)
4. [Logic App — Record Count API](#logic-app--record-count-api)
5. [ADF Pipeline 2 — Conditional Control Flow](#adf-pipeline-2--conditional-control-flow)
6. [ARM Template Export](#arm-template-export)
7. [Files Structure](#files-included)

---

# **Architecture Overview**

![Architecture](Images/Architecture.png)

End-to-end Azure data engineering workflow using:

- **Azure SQL** (AdventureWorksLT sample)
- **Azure Data Factory**
- **Logic Apps** (as an API boundary)
- **Azure Storage** (`eurocontainer`)
- **ARM templates** for full IaC export

This mirrors a real ETL/ELT pattern used in enterprise projects.

---

# **Azure SQL Schema & Data Modeling**

Created schema:

```
CREATE SCHEMA EURO;
```

## **Views**

1. **`v_ProductMultiColorUnder700`**
   Products with ListPrice < 700 and Color = ‘Multi’.

2. **`v_MountainBikesByPriceDesc`**
   Mountain Bikes sorted by price (descending).

3. **`v_MountainBikesNeverSoldByPriceAsc`**
   Mountain Bikes with no matching SalesOrderDetail rows.

4. **`v_BikeCategoryPriceSummary`**
   Pivoted table showing **Avg / Min / Max** price across:

   - Road Bikes
   - Touring Bikes
   - Mountain Bikes

Matches screenshot from assignment exactly.

---

## **Stored Procedure**

### `usp_GetCategoryColors`

Returns comma-separated list of product colors for a category.
If none exist → `"No color selections for this category"`.

---

## **Table-Valued Function**

### `ufn_MostPopularProductStats`

Returns:

- ProductName
- ProductDescription
- ProductPrice
- MinimumCategoryPrice
- MaximumCategoryPrice
- AverageCategoryPrice

Computed for the **most sold** product in the selected category.

Resource link (For quick notebook view click on the first option or go with the second for requested sql file):

[SQL Notebook](SQL_DB/euro_sql_notebook.ipynb)

[Euro_Schema_Export.sql](SQL_DB/Euro_Schema_Export.sql)

---

# **ADF Pipeline 1 — SQL → CSV**

Pipeline: **`PL_Copy_v_ProductMultiColorUnder700`**

- Reads from SQL view:

```
EURO.v_ProductMultiColorUnder700
```

- Writes CSV into Azure Storage container:

```
eurocontainer/ProductMultiColorUnder700.csv
```

Uses:

- SQL linked service
- Blob linked service (`Account Key` auth)
- Copy activity with SQL query source

---

# **Logic App — Record Count API**

Logic App: **`LA_GetRecordCount`**

Flow:

1. HTTP POST trigger
2. SQL query count on:

```
EURO.v_ProductMultiColorUnder700
```

3. Returns clean response:

```json
{
  "RecordCount": 7
}
```

Used as an API endpoint for ADF.

---

# **ADF Pipeline 2 — Conditional Control Flow**

Pipeline: **`PL_Copy_v_ProductMultiColorUnder700_logic_app`**

Logic:

1. Web Activity → calls Logic App
2. Extracts `RecordCount`:

```
@activity('call_logic_app').output.RecordCount
```

3. If `RecordCount < 100` → Write CSV to:

```
eurocontainer/ProductMultiColorUnder700.csv
```

4. If `>= 100` → Fail pipeline with dynamic message:

```
Record count exceeds 100. Expected < 100 but received: X
```

This matches Step 12 requirements exactly.

---

# **ARM Template Export**

Included exports:

### ✔ Resource Group ARM template

Contains:

- SQL Server
- SQL Database
- Storage Account
- Logic App
- Data Factory
- All sub-resources

### ✔ ADF ARM template

Contains:

- Pipelines
- Datasets
- Linked Services
- Integration Runtimes

---

# **Files Structure**

ARM_TEMPLATE/

[ --ADF_ARM](ARM_TEMPLATE/adf_arm_template.zip)

[ --ResourceGroup_ARM_Template](ARM_TEMPLATE/Resource_Group_Euro_International_Task.zip)

SQL_DB/

[ --Euro_Schema_Export.sql](SQL_DB/Euro_Schema_Export.sql)

[ --SQL NOTEBOOK](SQL_DB/euro_sql_notebook.ipynb)

Images/

README.md
