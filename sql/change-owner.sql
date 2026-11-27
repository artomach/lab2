UPDATE public.accounts
SET owner = 'Борис'
WHERE account_id = 101 AND owner = 'Анна'
RETURNING account_id, owner;
