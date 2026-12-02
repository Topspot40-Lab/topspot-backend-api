begin;

create table public.campaign_playback_receipts (
    user_id uuid not null references public.topspot_users(id) on delete cascade,
    event text not null check (event in ('first_play', 'program_completed')),
    playback_id uuid not null,
    story_slug text not null,
    recorded_at timestamptz not null default now(),
    primary key (user_id, event, playback_id)
);

create unique index campaign_playback_one_first_play_per_account
    on public.campaign_playback_receipts (user_id)
    where event = 'first_play';

alter table public.campaign_playback_receipts enable row level security;
revoke all on public.campaign_playback_receipts from anon, authenticated;

commit;
