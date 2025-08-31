-- Users
create table if not exists users
(
    id            bigserial primary key,
    email         varchar(255) not null unique,
    role          varchar(50)  not null default 'user',
    password_hash text         not null,
    created_at    timestamptz  not null default now()
);

-- Workspaces
create table if not exists workspaces
(
    id            bigserial primary key,
    name          varchar(255) not null,
    owner_user_id bigint       references users (id) on delete set null,
    theme         jsonb        not null default '{}'::jsonb,
    created_at    timestamptz  not null default now(),
    updated_at    timestamptz  not null default now(),
    unique (name)
);

-- Devices (montres, pads…)
create table if not exists devices
(
    id         bigserial primary key,
    mac        varchar(17) not null unique,
    kind       varchar(50) not null, -- watch | pad | other
    name       varchar(100),
    last_seen  timestamptz,
    public_key text,
    created_at timestamptz not null default now()
);

-- Cubes
create table if not exists cubes
(
    id           bigserial primary key,
    workspace_id bigint       not null references workspaces (id) on delete cascade,
    name         varchar(255) not null,
    slots        int          not null default 6 check (slots in (6, 12, 36)),
    active_slot  int          not null default 1,
    created_at   timestamptz  not null default now(),
    updated_at   timestamptz  not null default now(),
    -- un cube nommé par workspace
    unique (workspace_id, name),
    -- active_slot borné localement au cube
    check (active_slot between 1 and slots)
);
create index if not exists idx_cubes_workspace on cubes (workspace_id);

-- Capsules (1..36 par cube)
create table if not exists capsules
(
    id         bigserial primary key,
    cube_id    bigint       not null references cubes (id) on delete cascade,
    slot       int          not null check (slot between 1 and 36),
    name       varchar(255) not null,
    icon       varchar(128),
    enabled    boolean      not null default true,
    created_at timestamptz  not null default now(),
    updated_at timestamptz  not null default now(),
    unique (cube_id, slot)
);
create index if not exists idx_capsules_cube on capsules (cube_id);

-- Actions (définition du “lot” d’une capsule)
-- kind borné via CHECK pour rester simple (plutôt qu’un type enum)
create table if not exists actions
(
    id         bigserial primary key,
    capsule_id bigint      not null references capsules (id) on delete cascade,
    kind       varchar(50) not null check (kind in ('command', 'url', 'macro')),
    spec       jsonb       not null, -- ex: {"cmd":"cargo","args":["build"]}
    timeout_s  int         not null default 60,
    created_at timestamptz not null default now()
);
create index if not exists idx_actions_capsule on actions (capsule_id);

-- Runs (exécutions)
-- IMPORTANT: capsule_id peut devenir NULL si la capsule est supprimée → donc nullable
create table if not exists runs
(
    id         bigserial primary key,
    capsule_id bigint      references capsules (id) on delete set null,
    device_id  bigint      references devices (id) on delete set null,
    started_at timestamptz not null default now(),
    ended_at   timestamptz,
    status     varchar(20) check (status in ('running', 'ok', 'error')),
    exit_code  int,
    log_path   text
);
create index if not exists idx_runs_capsule on runs (capsule_id);
create index if not exists idx_runs_device on runs (device_id);

-- Events (télémétrie / boutons / heartbeats)
create table if not exists events
(
    id         bigserial primary key,
    device_id  bigint references devices (id) on delete cascade,
    type       varchar(50) not null, -- hb | capsule.tap | crown.rotate | ...
    payload    jsonb       not null,
    created_at timestamptz not null default now()
);
create index if not exists idx_events_device on events (device_id);
-- si tu veux rechercher dans payload: create index idx_events_payload on events using gin(payload);

-- Audits (traçabilité)
create table if not exists audits
(
    id            bigserial primary key,
    actor_user_id bigint      references users (id) on delete set null,
    action        varchar(50) not null,
    entity        varchar(50) not null,
    entity_id     bigint      not null,
    before        jsonb,
    after         jsonb,
    at            timestamptz not null default now()
);

-- Triggers pour updated_at
create or replace function set_updated_at() returns trigger as
$$
begin
    new.updated_at = now();
    return new;
end;
$$ language plpgsql;

drop trigger if exists trg_ws_updated_at on workspaces;
create trigger trg_ws_updated_at
    before update
    on workspaces
    for each row
execute function set_updated_at();

drop trigger if exists trg_cubes_updated_at on cubes;
create trigger trg_cubes_updated_at
    before update
    on cubes
    for each row
execute function set_updated_at();

drop trigger if exists trg_capsules_updated_at on capsules;
create trigger trg_capsules_updated_at
    before update
    on capsules
    for each row
execute function set_updated_at();
