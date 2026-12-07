begin;

create table public.campaign_first_plays (
    user_id uuid primary key references public.topspot_users(id) on delete cascade,
    recorded_at timestamptz not null default now()
);

alter table public.campaign_first_plays enable row level security;
revoke all on public.campaign_first_plays from anon, authenticated;

commit;
