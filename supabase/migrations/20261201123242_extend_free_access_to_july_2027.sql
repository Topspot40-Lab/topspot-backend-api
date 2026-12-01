begin;

-- Prevent a signup from using the old trigger after the backfill has run.
lock table public.topspot_users in share row exclusive mode;

create or replace function public.create_topspot_offer_entitlement_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
    free_access_end constant timestamptz :=
        timestamp '2027-07-01 00:00:00' at time zone 'America/Chicago';
    founding_member_cutoff constant timestamptz :=
        timestamp '2027-01-01 00:00:00' at time zone 'America/Chicago';
    founding_member_grace_end constant timestamptz :=
        timestamp '2027-07-31 00:00:00' at time zone 'America/Chicago';
    founding_member boolean := new.created_at < founding_member_cutoff;
begin
    if new.created_at < free_access_end then
        insert into public.topspot_offer_entitlements (
            user_id,
            offer_code,
            eligibility_source,
            qualified_user_created_at,
            free_access_expires_at,
            grace_access_expires_at,
            standard_transition_at
        )
        values (
            new.id,
            'topspot_2026_free_2027_discount',
            'topspot_users.created_at',
            new.created_at,
            free_access_end,
            case when founding_member then founding_member_grace_end
                else free_access_end end,
            case when founding_member then
                timestamp '2028-01-01 00:00:00' at time zone 'America/Chicago'
                else free_access_end end
        )
        on conflict (user_id, offer_code) do nothing;
    end if;

    return new;
end;
$$;

-- Keep the original 30-day early-member checkout window after free access ends.
update public.topspot_offer_entitlements
set free_access_expires_at = timestamp '2027-07-01 00:00:00' at time zone 'America/Chicago',
    grace_access_expires_at = timestamp '2027-07-31 00:00:00' at time zone 'America/Chicago'
where offer_code = 'topspot_2026_free_2027_discount'
    and free_access_expires_at = (timestamp '2027-01-01 00:00:00' at time zone 'America/Chicago')
    and grace_access_expires_at = (timestamp '2027-01-31 00:00:00' at time zone 'America/Chicago')
    and standard_transition_at = (timestamp '2028-01-01 00:00:00' at time zone 'America/Chicago');

commit;
