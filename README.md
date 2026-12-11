# Streaming Lakehouse Platform

Real-time change data capture (CDC) from Postgres into an Apache Iceberg lakehouse, built on Debezium and Kafka and runnable locally with a single Docker Compose command.

> **Status:** CDC stage complete (Postgres → Debezium → Kafka). Iceberg, dbt and data quality stages in progress; see [Roadmap](#roadmap).

## Architecture

```mermaid
flowchart LR
    PG[(Postgres 16<br/>shop schema)] -- WAL / pgoutput --> DBZ[Kafka Connect<br/>Debezium source]
    DBZ --> K[[Kafka 4.x<br/>KRaft mode]]
    K -.-> ICE[(Apache Iceberg<br/>on MinIO)]
    ICE -.-> DBT[dbt models<br/>+ tests]
    K --> UI[Kafka UI]

    classDef planned stroke-dasharray: 5 5;
    class ICE,DBT planned;
```

Dashed components are planned.

1. **Source:** Postgres with logical replication (`wal_level=logical`) holds a small online-shop schema: `customers`, `products`, `orders`.
2. **Capture:** Debezium's Postgres connector reads the write-ahead log through a replication slot and publication, emitting one change event per insert, update and delete.
3. **Transport:** Kafka runs as a single combined broker/controller in KRaft mode (no ZooKeeper). Each table gets its own topic.
4. **Lakehouse (planned):** change events land in Iceberg tables on S3-compatible storage (MinIO), queried through Trino.
5. **Modeling (planned):** dbt builds clean, tested models on top of the Iceberg tables.

## Tech stack

| Layer | Technology |
| --- | --- |
| Source database | PostgreSQL 16 |
| CDC | Debezium 3.x (Kafka Connect) |
| Streaming | Apache Kafka 4.x, KRaft mode |
| Monitoring | Kafka UI (kafbat) |
| Lakehouse (planned) | Apache Iceberg, MinIO, Trino |
| Transformation (planned) | dbt |
| Runtime | Docker Compose |

## Getting started

### Prerequisites

- Docker Desktop with at least 6 GB of memory allocated
- `curl` and a bash shell (macOS, Linux, WSL or Git Bash)

### Run it

```bash
git clone https://github.com/<your-username>/streaming-lakehouse-platform.git
cd streaming-lakehouse-platform

cp .env.example .env          # then set your own values
docker compose up -d
./scripts/register-connectors.sh
```

### Check it works

| What | Where |
| --- | --- |
| Kafka UI (topics, messages, connectors) | http://localhost:8080 |
| Connector status | `curl http://localhost:8083/connectors/postgres-source/status` |
| Postgres | `localhost:5432` |

You should see three topics, `cdc.shop.customers`, `cdc.shop.orders` and `cdc.shop.products`, holding the initial snapshot of the seed data.

### See CDC in action

Update a row and watch a new event arrive in the `cdc.shop.orders` topic:

```bash
docker compose exec postgres psql -U postgres -d shop \
  -c "UPDATE shop.orders SET status='SHIPPED', updated_at=now() WHERE order_id=1;"
```

The event has `"op": "u"` with both `before` and `after` row values, because the tables use `REPLICA IDENTITY FULL`.

### Reset everything

```bash
./scripts/reset.sh   # stops containers, deletes volumes, restarts and re-registers connectors
```

## Project structure

```
streaming-lakehouse-platform/
├── compose.yaml              # all services
├── .env.example              # sample configuration
├── infra/
│   ├── postgres/init.sql     # source schema and seed data
│   └── kafka-connect/        # connector configs (JSON)
└── scripts/
    ├── register-connectors.sh
    └── reset.sh
```

## Design decisions

- **KRaft instead of ZooKeeper:** Kafka 4.x stores cluster metadata in a Raft-replicated log, so there is one system to run and controller failover is near-instant.
- **`pgoutput` plugin:** built into Postgres 10+, so no extra extension is needed in the database.
- **Filtered publication:** Debezium creates a publication only for the tables in `table.include.list`, keeping replication traffic limited to what is captured.
- **`REPLICA IDENTITY FULL`:** update and delete events carry the full previous row, which downstream merges and audits need.
- **No secrets in config files:** credentials live in a git-ignored `.env`; the connector reads them at runtime through Kafka's `EnvVarConfigProvider` (`${env:POSTGRES_PASSWORD}`).
- **Connector-managed topics:** topic partitions and replication are set in the connector config (`topic.creation.default.*`) rather than relying on broker auto-creation.
- **Persistent volumes:** Postgres and Kafka data survive restarts; `docker compose down -v` gives a clean slate.

## Roadmap

- [x] Postgres source with seed data
- [x] Kafka in KRaft mode and Kafka UI
- [x] Debezium CDC connector with one topic per table
- [ ] Python data generator for continuous inserts, updates and deletes
- [ ] Sink CDC events into Apache Iceberg tables on MinIO
- [ ] Query Iceberg with Trino
- [ ] dbt models and data quality tests
- [ ] End-to-end test and GitHub Actions CI
