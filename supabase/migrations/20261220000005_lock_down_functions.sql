-- Lock down SECURITY DEFINER functions flagged by the Supabase security advisor.
-- Every RLS policy that uses these helpers targets `authenticated`, so the
-- anonymous role never needs them.

-- Callable helpers and RPCs: signed-in users only.
revoke execute on function public.check_in(uuid, text)          from public, anon;
revoke execute on function public.has_waved(text, text, text)    from public, anon;
revoke execute on function public.incoming_waves(text)          from public, anon;
revoke execute on function public.is_mutual(text, text)         from public, anon;
revoke execute on function public.is_squad_member(uuid)         from public, anon;
revoke execute on function public.organiser_stats(text)         from public, anon;
revoke execute on function public.social_edges()                from public, anon;
grant  execute on function public.check_in(uuid, text)          to authenticated;
grant  execute on function public.has_waved(text, text, text)    to authenticated;
grant  execute on function public.incoming_waves(text)          to authenticated;
grant  execute on function public.is_mutual(text, text)         to authenticated;
grant  execute on function public.is_squad_member(uuid)         to authenticated;
grant  execute on function public.organiser_stats(text)         to authenticated;
grant  execute on function public.social_edges()                to authenticated;

-- Trigger functions: only ever run by their triggers, never over the API.
revoke execute on function public.demo_arrive()        from public, anon, authenticated;
revoke execute on function public.demo_exchange_back() from public, anon, authenticated;
revoke execute on function public.demo_wave_back()     from public, anon, authenticated;
revoke execute on function public.pass_scan_checkin()  from public, anon, authenticated;
revoke execute on function public.sync_checkin()       from public, anon, authenticated;

-- Pin search_path on the two functions that had none.
alter function public.uid() set search_path = public;
alter function public.seed_ts(int, int) set search_path = public;
