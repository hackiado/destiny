-- Your SQL goes here
insert into users (email, role, password_hash)
values ('admin@destiny.local', 'admin', 'hash_admin');

insert into workspaces (name, owner_user_id, theme)
values ('Kodo Dev', 1, '{
  "color": "#34d399"
}');

insert into cubes (workspace_id, name, slots, active_slot)
values (1, 'Cube Principal', 6, 1);

insert into capsules (cube_id, slot, name, icon)
values (1, 1, 'Edit', '📝'),
       (1, 2, 'Build', '🔨'),
       (1, 3, 'Test', '✅'),
       (1, 4, 'Deploy', '🚀'),
       (1, 5, 'Docs', '📚'),
       (1, 6, 'Monitor', '📊');

insert into actions (capsule_id, kind, spec)
values (1, 'command', '{
  "cmd": "code",
  "args": [
    "~/projets/kodo"
  ]
}'),
       (2, 'command', '{
         "cmd": "cargo",
         "args": [
           "build",
           "--manifest-path",
           "~/projets/kodo/Cargo.toml"
         ]
       }'),
       (3, 'command', '{
         "cmd": "cargo",
         "args": [
           "test",
           "--manifest-path",
           "~/projets/kodo/Cargo.toml"
         ]
       }'),
       (4, 'command', '{
         "cmd": "~/scripts/deploy_kodo.sh"
       }'),
       (5, 'command', '{
         "cmd": "firefox",
         "args": [
           "~/projets/kodo/docs/index.html"
         ]
       }'),
       (6, 'command', '{
         "cmd": "htop"
       }');

insert into devices (mac, kind, name, last_seen)
values ('AA:BB:CC:DD:EE:FF', 'watch', 'Destiny Watch #1', now());

insert into runs (capsule_id, device_id, status, exit_code, log_path)
values (2, 1, 'ok', 0, '/var/log/destiny/run_2.log');

insert into events (device_id, type, payload)
values (1, 'capsule.tap', '{
  "id": "build"
}');

insert into audits (actor_user_id, action, entity, entity_id, before, after)
values (1, 'create', 'capsule', 2, null, '{
  "name": "Build"
}');
