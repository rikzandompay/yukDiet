ALTER TABLE public.users
    ADD COLUMN IF NOT EXISTS token_version INTEGER NOT NULL DEFAULT 1;

ALTER TABLE public.users
    DROP CONSTRAINT IF EXISTS users_email_key;

CREATE INDEX IF NOT EXISTS idx_users_email ON public.users(email);
