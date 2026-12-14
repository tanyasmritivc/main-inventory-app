begin;
alter table public.items add column suggested_part_number boolean not null default false;

-- Generated identifiers are protected, while existing vendor numbers may repeat.
create unique index findez_part_number_taken on public.items
    (coalesce(inventory_id,user_id), lower(trim(location)), upper(trim(part_number)))
    where suggested_part_number;

create function public.guard_suggested_part_number() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
    code text := upper(coalesce(nullif(trim(new.part_number),''),trim(new.name)));
    destination text := lower(trim(new.location));
    scope_id uuid := coalesce(new.inventory_id,new.user_id);
begin
    if code is null or code = '' then return new; end if;
    perform pg_advisory_xact_lock(hashtextextended(scope_id::text || ':' || destination || ':' || code,0));
    if exists (
        select 1 from public.items i where i.item_id <> new.item_id
        and coalesce(i.inventory_id,i.user_id) = scope_id and lower(trim(i.location)) = destination
        and upper(coalesce(nullif(trim(i.part_number),''),trim(i.name))) = code
        and (new.suggested_part_number or i.suggested_part_number)
    ) then
        raise exception using errcode = '23505', message = 'findez_part_number_taken';
    end if;
    return new;
end $$;
revoke all on function public.guard_suggested_part_number() from public;
create trigger guard_suggested_part_number before insert or update of part_number,name,location,inventory_id,user_id,suggested_part_number
    on public.items for each row execute function public.guard_suggested_part_number();
commit;
