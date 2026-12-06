create table if not exists file_ids (
  id text primary key,
  slug text not null,
  repo text not null,
  path text not null,
  created_at timestamptz not null default now(),
  unique (repo, path)
);

create index if not exists file_ids_repo_path_idx on file_ids (repo, path);
create index if not exists file_ids_slug_id_idx on file_ids (slug, id);
