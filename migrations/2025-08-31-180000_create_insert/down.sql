-- This file should undo anything in `up.sql`
drop trigger if exists trg_capsules_updated_at on capsules;
drop trigger if exists trg_cubes_updated_at on cubes;
drop trigger if exists trg_ws_updated_at on workspaces;
drop function if exists set_updated_at;

drop table if exists audits;
drop table if exists events;
drop table if exists runs;
drop table if exists actions;
drop table if exists capsules;
drop table if exists cubes;
drop table if exists devices;
drop table if exists workspaces;
drop table if exists users;
