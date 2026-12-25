# Meridian Retail in dbt on a Microsoft Fabric Warehouse

The star schema of [meridian-warehouse-tsql](https://github.com/isaactony/meridian-warehouse-tsql), rebuilt as a dbt project. That repository loads it with stored procedures. This one has models, snapshots, tests and documentation, and builds the same tables. Meridian Retail Co is made up, and so is the data.

![The repository, the two ways it runs in Fabric and the check in GitHub Actions](images/architecture.png)

## Is it the same star?

Every row of the three main tables was compared between the two warehouses in Fabric, joined on its business key.

| Table | T-SQL rows | dbt rows | Matched | Different values |
| --- | --- | --- | --- | --- |
| `fact_sales` | 100,521 | 100,521 | 100,521 | 0 |
| `dim_customer` | 6,018 | 6,018 | 6,018 | 0 |
| `dim_product` | 340 | 340 | 340 | 0 |

For `dim_product` the comparison covers the validity dates, the unit cost and the current flag. The totals by year are also a test in the project, checked against numbers worked out separately in plain Python.

## How it is built

![The lineage graph from the dbt documentation](images/lineage.png)

| Layer | Schema | What it does |
| --- | --- | --- |
| `macros/load_batch.sql` | `raw` | `COPY INTO` from OneLake. Every batch is kept, with the folder and date it came from |
| `models/staging` | `stg` | cleans dates, money, regions and duplicates |
| `models/intermediate` | `stg` | finds the latest version of each order and the orders with an unknown customer |
| `snapshots` | `snap` | one row per version of each customer and product |
| `models/marts` | `dw` | the star schema, with enforced contracts on the main tables |
| `models/reporting` | `rpt` | views for reports |

There are 56 data tests and 5 unit tests. The build stops before the snapshots and the facts when more than 5% of the orders in a batch have a customer nobody has heard of.

## Where it runs

| Where | dbt | Adapter | Sign-in |
| --- | --- | --- | --- |
| A Fabric notebook | 1.12.8 | dbt-fabric 1.12.0 | the person running the notebook |
| A Fabric dbt job | 1.11.8 | dbt-fabric 1.10.0 | the person's Fabric sign-in |
| GitHub Actions | 1.12.8 | dbt-sqlserver 1.12.3 | none, it builds on a SQL Server container |

A build from GitHub Actions in Fabric would need a service principal, and creating one needs rights in Microsoft Entra that I don't have. So every pull request parses the project with the Fabric adapter and then builds it on a new SQL Server 2022 container. It loads the history and three daily batches, builds a second time to see that nothing changes, does a full refresh of the facts, and sends a bad file that has to be refused. It can't show problems that only Fabric has, and the next section is one of those.

## One thread on Fabric

Fabric deadlocked when dbt created several tables or views at once. The whole build was run three times with each setting, in turns.

| Threads | Builds that finished | Deadlocks | Seconds |
| --- | --- | --- | --- |
| 1 | 3 of 3 | 0, 0, 0 | 59, 55, 50 |
| 2 | 1 of 3 | 3, 1, 0 | 43 for the one that finished |
| 4 | 0 of 3 | 6, 6, 3 | none finished |

`profiles.yml` uses one thread for Fabric. A new Fabric dbt job starts with four, so change it under dbt configurations. When a build is stopped by a deadlock, `dbt retry` continues from there.

## Run it

**In a Fabric notebook.** Create a warehouse and a lakehouse, put the contents of `data/` in the lakehouse's `Files` folder, and import [`notebooks/nb_run_dbt.ipynb`](notebooks/nb_run_dbt.ipynb). The names of the workspaces, the lakehouse and the warehouse are in the second code cell. The last cell puts the project in a Fabric dbt job.

**From your own machine.** This uses the sign-in of the Azure CLI. The project has been parsed locally, but it has not been run against Fabric this way.

```bash
pip install -r requirements.txt
az login
export DBT_PROFILES_DIR=. MERIDIAN_SQL_ENDPOINT=<server name of the warehouse>
export MERIDIAN_LANDING_ROOT=https://onelake.dfs.fabric.microsoft.com/<workspace id>/<lakehouse id>/Files
dbt run-operation load_batch --args '{folder: raw}'
dbt build
```

The default target is `dev`, which puts a prefix on every schema, such as `dev_dw`.

**The documentation.** Every run of the workflow keeps the site as the artifact `dbt-docs`. It is one HTML file.

## Good to know

- **Build after every batch.** The snapshots compare one batch at a time, so `load_batch` refuses a new batch until the last one is built. A new environment has to be loaded and built batch by batch as well. Building it once over several batches starts the history at the newest one, and the tests on `fact_sales` then fail because old orders have no matching version.
- **There is no transaction around the whole build.** The T-SQL project loads the star in one transaction. dbt commits each model on its own, so a build that fails half way can leave new dimensions next to old facts until the next run.
- **A dbt job can't load the files.** `run-operation` isn't one of its commands, so `load_batch` runs from the notebook.
- **A dbt job calls its target `dev`.** The schema names therefore depend on the schema of the target and not on its name.
