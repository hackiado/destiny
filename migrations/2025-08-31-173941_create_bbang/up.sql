-- Your SQL goes here
create table if not exists devices
(
    id         bigserial primary key,
    mac        varchar(17) not null unique,
    kind       varchar(50) not null, -- watch / pad / other
    name       varchar(100),
    last_seen  timestamptz,
    public_key text,
    created_at timestamptz default now()
);

create table if not exists users
(
    id            bigserial primary key,
    email         varchar(255) not null unique,
    role          varchar(50) default 'user',
    password_hash text         not null,
    created_at    timestamptz default now()
);

create table if not exists workspaces
(
    id            bigserial primary key,
    name          varchar(255) not null unique,
    owner_user_id bigint       references users (id) on delete set null,
    theme         jsonb       default '{}'::jsonb,
    created_at    timestamptz default now(),
    updated_at    timestamptz default now()
);

-- TABLE DES CUBES
create table if not exists cubes
(
    id           bigserial primary key,
    workspace_id bigint       not null references workspaces (id) on delete cascade,
    name         varchar(255) not null,
    slots        int          not null default 6 check (slots in (6, 12, 36)),
    active_slot  int                   default 1,
    created_at   timestamptz           default now(),
    updated_at   timestamptz           default now()
);

create index if not exists idx_cubes_workspace on cubes (workspace_id);

-- TABLE DES CAPSULES
create table if not exists capsules
(
    id         bigserial primary key,
    cube_id    bigint       not null references cubes (id) on delete cascade,
    slot       int          not null,
    name       varchar(255) not null,
    icon       varchar(128),
    enabled    boolean     default true,
    created_at timestamptz default now(),
    updated_at timestamptz default now(),
    unique (cube_id, slot)
);

-- TABLE DES ACTIONS (liées à une capsule)
create table if not exists actions
(
    id         bigserial primary key,
    capsule_id bigint      not null references capsules (id) on delete cascade,
    kind       varchar(50) not null, -- command / url / macro
    spec       jsonb       not null, -- description flexible de l’action
    timeout_s  int         default 60,
    created_at timestamptz default now()
);

-- TABLE DES EXÉCUTIONS DE CAPSULES (runs)
create table if not exists runs
(
    id         bigserial primary key,
    capsule_id bigint not null references capsules (id) on delete set null,
    device_id  bigint references devices (id) on delete set null,
    started_at timestamptz default now(),
    ended_at   timestamptz,
    status     varchar(20) check (status in ('running', 'ok', 'error')),
    exit_code  int,
    log_path   text
);

create index if not exists idx_runs_capsule on runs (capsule_id);

-- TABLE DES DEVICES (montres, pads…)


-- TABLE DES EVENTS (télémétrie / actions brutes)
create table if not exists events
(
    id         bigserial primary key,
    device_id  bigint references devices (id) on delete cascade,
    type       varchar(50) not null,
    payload    jsonb       not null,
    created_at timestamptz default now()
);

create index if not exists idx_events_device on events (device_id);

-- TABLE DES USERS (utilisateurs humains)

-- TABLE D’AUDIT (traçabilité des changements)
create table if not exists audits
(
    id            bigserial primary key,
    actor_user_id bigint      references users (id) on delete set null,
    action        varchar(50) not null,
    entity        varchar(50) not null,
    entity_id     bigint      not null,
    before        jsonb,
    after         jsonb,
    at            timestamptz default now()
);
