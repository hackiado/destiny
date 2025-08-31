// @generated automatically by Diesel CLI.

diesel::table! {
    actions (id) {
        id -> Int8,
        capsule_id -> Int8,
        #[max_length = 50]
        kind -> Varchar,
        spec -> Jsonb,
        timeout_s -> Nullable<Int4>,
        created_at -> Nullable<Timestamptz>,
    }
}

diesel::table! {
    audits (id) {
        id -> Int8,
        actor_user_id -> Nullable<Int8>,
        #[max_length = 50]
        action -> Varchar,
        #[max_length = 50]
        entity -> Varchar,
        entity_id -> Int8,
        before -> Nullable<Jsonb>,
        after -> Nullable<Jsonb>,
        at -> Nullable<Timestamptz>,
    }
}

diesel::table! {
    capsules (id) {
        id -> Int8,
        cube_id -> Int8,
        slot -> Int4,
        #[max_length = 255]
        name -> Varchar,
        #[max_length = 128]
        icon -> Nullable<Varchar>,
        enabled -> Nullable<Bool>,
        created_at -> Nullable<Timestamptz>,
        updated_at -> Nullable<Timestamptz>,
    }
}

diesel::table! {
    cubes (id) {
        id -> Int8,
        workspace_id -> Int8,
        #[max_length = 255]
        name -> Varchar,
        slots -> Int4,
        active_slot -> Nullable<Int4>,
        created_at -> Nullable<Timestamptz>,
        updated_at -> Nullable<Timestamptz>,
    }
}

diesel::table! {
    devices (id) {
        id -> Int8,
        #[max_length = 17]
        mac -> Varchar,
        #[max_length = 50]
        kind -> Varchar,
        #[max_length = 100]
        name -> Nullable<Varchar>,
        last_seen -> Nullable<Timestamptz>,
        public_key -> Nullable<Text>,
        created_at -> Nullable<Timestamptz>,
    }
}

diesel::table! {
    events (id) {
        id -> Int8,
        device_id -> Nullable<Int8>,
        #[sql_name = "type"]
        #[max_length = 50]
        type_ -> Varchar,
        payload -> Jsonb,
        created_at -> Nullable<Timestamptz>,
    }
}

diesel::table! {
    runs (id) {
        id -> Int8,
        capsule_id -> Int8,
        device_id -> Nullable<Int8>,
        started_at -> Nullable<Timestamptz>,
        ended_at -> Nullable<Timestamptz>,
        #[max_length = 20]
        status -> Nullable<Varchar>,
        exit_code -> Nullable<Int4>,
        log_path -> Nullable<Text>,
    }
}

diesel::table! {
    users (id) {
        id -> Int8,
        #[max_length = 255]
        email -> Varchar,
        #[max_length = 50]
        role -> Nullable<Varchar>,
        password_hash -> Text,
        created_at -> Nullable<Timestamptz>,
    }
}

diesel::table! {
    workspaces (id) {
        id -> Int8,
        #[max_length = 255]
        name -> Varchar,
        owner_user_id -> Nullable<Int8>,
        theme -> Nullable<Jsonb>,
        created_at -> Nullable<Timestamptz>,
        updated_at -> Nullable<Timestamptz>,
    }
}

diesel::joinable!(actions -> capsules (capsule_id));
diesel::joinable!(audits -> users (actor_user_id));
diesel::joinable!(capsules -> cubes (cube_id));
diesel::joinable!(cubes -> workspaces (workspace_id));
diesel::joinable!(events -> devices (device_id));
diesel::joinable!(runs -> capsules (capsule_id));
diesel::joinable!(runs -> devices (device_id));
diesel::joinable!(workspaces -> users (owner_user_id));

diesel::allow_tables_to_appear_in_same_query!(
    actions,
    audits,
    capsules,
    cubes,
    devices,
    events,
    runs,
    users,
    workspaces,
);
