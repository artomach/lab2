BEGIN;

CREATE TABLE public.accounts (
    account_id BIGINT PRIMARY KEY,
    owner TEXT NOT NULL
);

INSERT INTO public.accounts (account_id, owner)
VALUES (101, 'Анна');

ALTER TABLE public.accounts REPLICA IDENTITY FULL;
CREATE PUBLICATION accounts_publication FOR TABLE public.accounts;

CREATE ROLE cdc_reader WITH LOGIN REPLICATION PASSWORD 'cdc-reader-local';
GRANT CONNECT ON DATABASE operations TO cdc_reader;
GRANT USAGE ON SCHEMA public TO cdc_reader;
GRANT SELECT ON public.accounts TO cdc_reader;

COMMIT;
