import argparse
import fcntl
from pathlib import Path

from pyspark.sql import SparkSession, functions as F


KEY_SCHEMA = "account_id BIGINT"
EVENT_SCHEMA = "op STRING, after STRUCT<owner: STRING>, source STRUCT<ts_us: BIGINT, ts_ms: BIGINT>"


def create_tables(spark):
    spark.sql("CREATE NAMESPACE IF NOT EXISTS lab.demo")
    spark.sql("""
        CREATE TABLE IF NOT EXISTS lab.demo.account_owner_events (
            kafka_partition INT NOT NULL,
            kafka_offset BIGINT NOT NULL,
            account_id BIGINT NOT NULL,
            operation STRING NOT NULL,
            event_time TIMESTAMP NOT NULL,
            owner STRING
        ) USING iceberg
    """)
    spark.sql("""
        CREATE TABLE IF NOT EXISTS lab.demo.account_owner_history (
            account_id BIGINT NOT NULL,
            owner STRING NOT NULL,
            valid_from TIMESTAMP NOT NULL,
            valid_to TIMESTAMP
        ) USING iceberg
    """)


def apply_batch(batch, batch_id):
    # Debezium emits a null Kafka value after each delete event.
    events = batch.where(F.col("value").isNotNull()).select(
        F.col("partition").alias("kafka_partition"),
        F.col("offset").alias("kafka_offset"),
        F.from_json(F.col("key").cast("string"), KEY_SCHEMA).alias("event_key"),
        F.from_json(F.col("value").cast("string"), EVENT_SCHEMA).alias("event"),
    ).select(
        "kafka_partition",
        "kafka_offset",
        F.col("event_key.account_id").alias("account_id"),
        F.col("event.op").alias("operation"),
        F.coalesce(
            F.timestamp_micros("event.source.ts_us"),
            F.timestamp_millis("event.source.ts_ms"),
        ).alias("event_time"),
        F.when(F.col("event.op") != "d", F.col("event.after.owner")).alias("owner"),
    ).persist()

    spark = batch.sparkSession
    try:
        count = events.count()
        if count == 0:
            return

        invalid = events.where(
            F.col("account_id").isNull()
            | F.col("operation").isNull()
            | ~F.col("operation").isin("r", "c", "u", "d")
            | F.col("event_time").isNull()
            | ((F.col("operation") != "d") & F.col("owner").isNull())
        ).select("kafka_partition", "kafka_offset").take(1)
        if invalid:
            raise ValueError(f"Invalid accounts CDC event at {invalid[0]}")

        events.createOrReplaceTempView("accounts_batch")
        # Persist incoming offsets before publishing history. A retry can safely run both statements.
        spark.sql("""
            MERGE INTO lab.demo.account_owner_events AS saved
            USING accounts_batch AS incoming
            ON saved.kafka_partition = incoming.kafka_partition
                AND saved.kafka_offset = incoming.kafka_offset
            WHEN NOT MATCHED THEN INSERT *
        """)
        spark.sql(Path("/sql/materialize-owners.sql").read_text(encoding="utf-8"))
        print(f"Microbatch {batch_id}: materialized account history from {count} CDC records", flush=True)
    finally:
        spark.catalog.dropTempView("accounts_batch")
        events.unpersist()


def run(args):
    spark = SparkSession.builder.appName("Account owner history").getOrCreate()
    spark.sparkContext.setLogLevel("WARN")
    try:
        create_tables(spark)
        kafka_records = (
            spark.readStream.format("kafka")
            .option("kafka.bootstrap.servers", "kafka:9092")
            .option("subscribe", "operations.public.accounts")
            .option("startingOffsets", "earliest")
            .option("maxOffsetsPerTrigger", 1000)
            .load()
        )
        writer = kafka_records.writeStream.foreachBatch(apply_batch).option("checkpointLocation", args.checkpoint)
        if args.follow:
            writer = writer.trigger(processingTime="5 seconds")
        else:
            writer = writer.trigger(availableNow=True)
        writer.start().awaitTermination()
        print("Account owner history is up to date.", flush=True)
    finally:
        spark.stop()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Materialize account owner history from Debezium CDC.")
    parser.add_argument("--checkpoint", default="/checkpoints/accounts")
    parser.add_argument("--follow", action="store_true", help="Keep polling Kafka every five seconds.")
    args = parser.parse_args()

    with Path("/checkpoints/accounts-writer.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            raise SystemExit("Another Spark job is writing account owner history.") from None
        run(args)
