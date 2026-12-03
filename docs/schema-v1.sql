-- Initial SQLite schema for Moyu.
-- Enable foreign keys on every application connection, not only during setup.
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS projects (
    id TEXT PRIMARY KEY NOT NULL,
    title TEXT NOT NULL,
    genre TEXT NOT NULL DEFAULT '',
    theme TEXT NOT NULL DEFAULT '',
    pov TEXT NOT NULL DEFAULT '',
    writing_style TEXT NOT NULL DEFAULT '',
    synopsis TEXT NOT NULL DEFAULT '',
    ai_rules TEXT NOT NULL DEFAULT '',
    master_outline TEXT NOT NULL DEFAULT '',
    target_word_count INTEGER CHECK (target_word_count IS NULL OR target_word_count >= 0),
    writing_status TEXT NOT NULL DEFAULT '',
    sort_order INTEGER NOT NULL DEFAULT 0,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    last_opened_at_ms INTEGER,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS volumes (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    title TEXT NOT NULL,
    outline_text TEXT NOT NULL DEFAULT '',
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS chapters (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    volume_id TEXT NOT NULL REFERENCES volumes(id),
    title TEXT NOT NULL,
    summary TEXT NOT NULL DEFAULT '',
    body TEXT NOT NULL DEFAULT '',
    target_word_count INTEGER CHECK (target_word_count IS NULL OR target_word_count >= 0),
    beats_text TEXT NOT NULL DEFAULT '',
    emotion TEXT NOT NULL DEFAULT '',
    dialogue TEXT NOT NULL DEFAULT '',
    focus TEXT NOT NULL DEFAULT '',
    status_code TEXT NOT NULL DEFAULT '',
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS scenes (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    title TEXT NOT NULL,
    summary TEXT NOT NULL DEFAULT '',
    goal TEXT NOT NULL DEFAULT '',
    conflict TEXT NOT NULL DEFAULT '',
    outcome TEXT NOT NULL DEFAULT '',
    author_notes TEXT NOT NULL DEFAULT '',
    emotion TEXT NOT NULL DEFAULT '',
    dialogue TEXT NOT NULL DEFAULT '',
    focus TEXT NOT NULL DEFAULT '',
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS personas (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    profile_kind TEXT NOT NULL,
    name TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT '',
    summary_text TEXT NOT NULL DEFAULT '',
    intro TEXT NOT NULL DEFAULT '',
    identity_text TEXT NOT NULL DEFAULT '',
    tags_text TEXT NOT NULL DEFAULT '',
    appearance TEXT NOT NULL DEFAULT '',
    physique TEXT NOT NULL DEFAULT '',
    personality TEXT NOT NULL DEFAULT '',
    background TEXT NOT NULL DEFAULT '',
    ability TEXT NOT NULL DEFAULT '',
    habits TEXT NOT NULL DEFAULT '',
    speech TEXT NOT NULL DEFAULT '',
    color TEXT NOT NULL DEFAULT '',
    initial_display_name TEXT NOT NULL DEFAULT '',
    initial_stage TEXT NOT NULL DEFAULT '',
    initial_state TEXT NOT NULL DEFAULT '',
    initial_reader_knowledge TEXT NOT NULL DEFAULT '',
    initial_disguise INTEGER NOT NULL DEFAULT 0 CHECK (initial_disguise IN (0, 1)),
    initial_knowledge_json TEXT NOT NULL DEFAULT '{}',
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS scene_pov_personas (
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    scene_id TEXT NOT NULL REFERENCES scenes(id),
    persona_id TEXT NOT NULL REFERENCES personas(id),
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    PRIMARY KEY (scene_id, persona_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS scene_beats (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    scene_id TEXT NOT NULL REFERENCES scenes(id),
    text TEXT NOT NULL DEFAULT '',
    pov_persona_id TEXT,
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    FOREIGN KEY (scene_id, pov_persona_id)
        REFERENCES scene_pov_personas(scene_id, persona_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS scene_interactions (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    scene_id TEXT NOT NULL REFERENCES scenes(id),
    summary TEXT NOT NULL DEFAULT '',
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS story_relations (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    from_kind TEXT NOT NULL,
    from_id TEXT NOT NULL,
    to_kind TEXT NOT NULL,
    to_id TEXT NOT NULL,
    label TEXT NOT NULL DEFAULT '',
    direction TEXT NOT NULL DEFAULT '',
    note TEXT NOT NULL DEFAULT '',
    initial_active INTEGER NOT NULL DEFAULT 1 CHECK (initial_active IN (0, 1)),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS scene_interaction_relations (
    project_id TEXT NOT NULL REFERENCES projects(id),
    interaction_id TEXT NOT NULL REFERENCES scene_interactions(id),
    relation_id TEXT NOT NULL REFERENCES story_relations(id),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    PRIMARY KEY (interaction_id, relation_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS chapter_cast (
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    persona_id TEXT NOT NULL REFERENCES personas(id),
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    PRIMARY KEY (chapter_id, persona_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS scene_cast (
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    scene_id TEXT NOT NULL REFERENCES scenes(id),
    persona_id TEXT NOT NULL REFERENCES personas(id),
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    PRIMARY KEY (scene_id, persona_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS character_capabilities (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    persona_id TEXT NOT NULL REFERENCES personas(id),
    name TEXT NOT NULL,
    note TEXT NOT NULL DEFAULT '',
    initial_unlocked INTEGER NOT NULL DEFAULT 0 CHECK (initial_unlocked IN (0, 1)),
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS important_items (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    name TEXT NOT NULL,
    note TEXT NOT NULL DEFAULT '',
    initial_owner_id TEXT REFERENCES personas(id),
    initial_held INTEGER NOT NULL DEFAULT 0 CHECK (initial_held IN (0, 1)),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS lore_entries (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    name TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT '',
    initial_state TEXT NOT NULL DEFAULT '',
    description TEXT NOT NULL DEFAULT '',
    rule_text TEXT NOT NULL DEFAULT '',
    limits_text TEXT NOT NULL DEFAULT '',
    examples TEXT NOT NULL DEFAULT '',
    author_notes TEXT NOT NULL DEFAULT '',
    connections_text TEXT NOT NULL DEFAULT '',
    icon TEXT NOT NULL DEFAULT '',
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS change_proposals (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    scene_id TEXT REFERENCES scenes(id),
    beat_id TEXT REFERENCES scene_beats(id),
    title TEXT NOT NULL,
    note TEXT NOT NULL DEFAULT '',
    effects_json TEXT NOT NULL DEFAULT '[]',
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK (beat_id IS NULL OR scene_id IS NOT NULL),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS story_events (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    scene_id TEXT REFERENCES scenes(id),
    beat_id TEXT REFERENCES scene_beats(id),
    event_order INTEGER NOT NULL DEFAULT 0,
    title TEXT NOT NULL,
    note TEXT NOT NULL DEFAULT '',
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK (beat_id IS NULL OR scene_id IS NOT NULL),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS event_effects (
    project_id TEXT NOT NULL REFERENCES projects(id),
    event_id TEXT NOT NULL REFERENCES story_events(id),
    sort_order INTEGER NOT NULL,
    effect_type TEXT NOT NULL,
    target_id TEXT NOT NULL,
    payload_json TEXT NOT NULL DEFAULT '{}',
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    PRIMARY KEY (event_id, sort_order),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS chapter_versions (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT NOT NULL REFERENCES projects(id),
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    label TEXT NOT NULL DEFAULT '',
    kind TEXT NOT NULL,
    body TEXT NOT NULL DEFAULT '',
    word_count INTEGER NOT NULL DEFAULT 0 CHECK (word_count >= 0),
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS ideas (
    id TEXT PRIMARY KEY NOT NULL,
    project_id TEXT REFERENCES projects(id),
    title TEXT NOT NULL,
    content TEXT NOT NULL DEFAULT '',
    type_code TEXT NOT NULL DEFAULT '',
    status_code TEXT NOT NULL DEFAULT '',
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS idea_tags (
    idea_id TEXT NOT NULL REFERENCES ideas(id),
    sort_order INTEGER NOT NULL DEFAULT 0,
    tag TEXT NOT NULL,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    PRIMARY KEY (idea_id, tag),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE TABLE IF NOT EXISTS idea_usages (
    id TEXT PRIMARY KEY NOT NULL,
    idea_id TEXT NOT NULL REFERENCES ideas(id),
    project_id TEXT NOT NULL REFERENCES projects(id),
    target_kind TEXT NOT NULL,
    target_id TEXT NOT NULL,
    used_at_ms INTEGER NOT NULL,
    created_at_ms INTEGER NOT NULL,
    updated_at_ms INTEGER NOT NULL,
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

CREATE INDEX IF NOT EXISTS idx_volumes_project_order
    ON volumes(project_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_chapters_volume_order
    ON chapters(volume_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_scenes_chapter_order
    ON scenes(chapter_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_scene_pov_scene_order
    ON scene_pov_personas(scene_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_scene_beats_scene_order
    ON scene_beats(scene_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_interactions_scene_order
    ON scene_interactions(scene_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_interaction_relations_relation
    ON scene_interaction_relations(relation_id);
CREATE INDEX IF NOT EXISTS idx_chapter_cast_order
    ON chapter_cast(chapter_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_scene_cast_order
    ON scene_cast(scene_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_personas_project
    ON personas(project_id);
CREATE INDEX IF NOT EXISTS idx_capabilities_persona_order
    ON character_capabilities(persona_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_items_project
    ON important_items(project_id);
CREATE INDEX IF NOT EXISTS idx_lore_project
    ON lore_entries(project_id);
CREATE INDEX IF NOT EXISTS idx_relations_project
    ON story_relations(project_id);
CREATE INDEX IF NOT EXISTS idx_proposals_chapter
    ON change_proposals(chapter_id);
CREATE INDEX IF NOT EXISTS idx_events_chapter_order
    ON story_events(chapter_id, scene_id, event_order);
CREATE INDEX IF NOT EXISTS idx_effects_target
    ON event_effects(project_id, target_id);
CREATE INDEX IF NOT EXISTS idx_versions_chapter_created
    ON chapter_versions(chapter_id, created_at_ms);
CREATE INDEX IF NOT EXISTS idx_ideas_project_created
    ON ideas(project_id, created_at_ms);
CREATE INDEX IF NOT EXISTS idx_idea_tags_order
    ON idea_tags(idea_id, sort_order);
CREATE INDEX IF NOT EXISTS idx_idea_usages_idea_used
    ON idea_usages(idea_id, used_at_ms);
