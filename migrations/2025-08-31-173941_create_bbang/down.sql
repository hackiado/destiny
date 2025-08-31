-- This file should undo anything in `up.sql`
-- Your SQL goes here
drop table if exists workspaces cascade;
drop table if exists cubes cascade;
drop index if exists idx_cubes_workspace;
drop table if exists capsules cascade;
drop table if exists actions;
drop table if exists runs;
drop index if exists idx_runs_capsule;
drop table if exists devices cascade;
drop table if exists events;
drop index if exists idx_events_device;
drop table if exists users cascade;
drop table if exists audits;