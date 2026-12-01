CREATE TABLE IF NOT EXISTS public.push_dispatch_logs (
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    dispatch_key TEXT NOT NULL,
    sent_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (user_id, dispatch_key)
);
