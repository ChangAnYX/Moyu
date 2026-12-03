-- Initial SQLite schema for Moyu.
-- Enable foreign keys on every application connection, not only during setup.
PRAGMA foreign_keys = ON;

-- @comment projects 作品项目
CREATE TABLE IF NOT EXISTS projects (
    -- @comment projects.id 项目唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment projects.title 书名
    title TEXT NOT NULL,
    -- @comment projects.genre 类型
    genre TEXT NOT NULL DEFAULT '',
    -- @comment projects.theme 题材／核心议题
    theme TEXT NOT NULL DEFAULT '',
    -- @comment projects.pov 叙事视角
    pov TEXT NOT NULL DEFAULT '',
    -- @comment projects.writing_style 默认文风；对应界面的“默认文风”
    writing_style TEXT NOT NULL DEFAULT '',
    -- @comment projects.synopsis 作品简介
    synopsis TEXT NOT NULL DEFAULT '',
    -- @comment projects.ai_rules AI 创作规则
    ai_rules TEXT NOT NULL DEFAULT '',
    -- @comment projects.master_outline 全文大纲／故事主线
    master_outline TEXT NOT NULL DEFAULT '',
    -- @comment projects.target_word_count 作品目标字数；实际字数由正文计算
    target_word_count INTEGER CHECK (target_word_count IS NULL OR target_word_count >= 0),
    -- @comment projects.writing_status 写作中、暂停、完结等创作进度；与归档状态分开
    writing_status TEXT NOT NULL DEFAULT '',
    -- @comment projects.sort_order 项目列表排序值
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment projects.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type projects.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment projects.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    -- @comment projects.last_opened_at_ms 最近打开时间，用于“继续写作”排序
    last_opened_at_ms INTEGER,
    -- @comment projects.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment projects.updated_at_ms 项目基本资料最后修改时间
    updated_at_ms INTEGER NOT NULL,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment volumes 卷
CREATE TABLE IF NOT EXISTS volumes (
    -- @comment volumes.id 卷唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment volumes.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment volumes.title 卷名
    title TEXT NOT NULL,
    -- @comment volumes.outline_text 卷大纲
    outline_text TEXT NOT NULL DEFAULT '',
    -- @comment volumes.sort_order 卷在项目内的顺序
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment volumes.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment volumes.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment volumes.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type volumes.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment volumes.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment chapters 章节
CREATE TABLE IF NOT EXISTS chapters (
    -- @comment chapters.id 章节唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment chapters.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment chapters.volume_id 所属卷 ID
    volume_id TEXT NOT NULL REFERENCES volumes(id),
    -- @comment chapters.title 章节标题
    title TEXT NOT NULL,
    -- @comment chapters.summary 章节内容／目标
    summary TEXT NOT NULL DEFAULT '',
    -- @comment chapters.body 章节正文
    body TEXT NOT NULL DEFAULT '',
    -- @comment chapters.target_word_count 本章目标字数；实际字数由正文计算
    target_word_count INTEGER CHECK (target_word_count IS NULL OR target_word_count >= 0),
    -- @comment chapters.beats_text 章节侧栏“节拍（每行一项）”原始文本
    beats_text TEXT NOT NULL DEFAULT '',
    -- @comment chapters.emotion 情绪方向
    emotion TEXT NOT NULL DEFAULT '',
    -- @comment chapters.dialogue 主要对话方向
    dialogue TEXT NOT NULL DEFAULT '',
    -- @comment chapters.focus 写作重点
    focus TEXT NOT NULL DEFAULT '',
    -- @comment chapters.status_code 审阅状态：草稿、待审阅、已定稿
    status_code TEXT NOT NULL DEFAULT '',
    -- @comment chapters.sort_order 章节在卷内的顺序；全书章节号按卷、章顺序计算
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment chapters.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment chapters.updated_at_ms 正文或大纲最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment chapters.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type chapters.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment chapters.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment scenes 场景
CREATE TABLE IF NOT EXISTS scenes (
    -- @comment scenes.id 场景唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment scenes.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment scenes.chapter_id 所属章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment scenes.title 场景标题；迁移旧数据时不自动解析标题里的地点或时间
    title TEXT NOT NULL,
    -- @comment scenes.summary 本场内容
    summary TEXT NOT NULL DEFAULT '',
    -- @comment scenes.goal 本场人物目标
    goal TEXT NOT NULL DEFAULT '',
    -- @comment scenes.conflict 阻碍或冲突
    conflict TEXT NOT NULL DEFAULT '',
    -- @comment scenes.outcome 场景结果及对后续的推动
    outcome TEXT NOT NULL DEFAULT '',
    -- @comment scenes.author_notes 不进入正文的作者备注
    author_notes TEXT NOT NULL DEFAULT '',
    -- @comment scenes.emotion 情绪方向
    emotion TEXT NOT NULL DEFAULT '',
    -- @comment scenes.dialogue 对话方向
    dialogue TEXT NOT NULL DEFAULT '',
    -- @comment scenes.focus 写作重点
    focus TEXT NOT NULL DEFAULT '',
    -- @comment scenes.sort_order 场景在章节内的顺序
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment scenes.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment scenes.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment scenes.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type scenes.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment scenes.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment personas 完整人物卡与临时角色
CREATE TABLE IF NOT EXISTS personas (
    -- @comment personas.id 人物唯一 ID；临时角色升级为人物卡时保留 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment personas.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment personas.profile_kind 档案类型：完整人物卡或临时角色
    profile_kind TEXT NOT NULL,
    -- @comment personas.name 姓名
    name TEXT NOT NULL,
    -- @comment personas.role 角色类型／临时角色身份
    role TEXT NOT NULL DEFAULT '',
    -- @comment personas.summary_text 人物简述；对应现有模型的简介内容
    summary_text TEXT NOT NULL DEFAULT '',
    -- @comment personas.intro 临时角色的简单介绍、动机与故事作用
    intro TEXT NOT NULL DEFAULT '',
    -- @comment personas.identity_text 实际身份
    identity_text TEXT NOT NULL DEFAULT '',
    -- @comment personas.tags_text 人物标签原始文本
    tags_text TEXT NOT NULL DEFAULT '',
    -- @comment personas.appearance 容貌／外貌特征
    appearance TEXT NOT NULL DEFAULT '',
    -- @comment personas.physique 身材、体态
    physique TEXT NOT NULL DEFAULT '',
    -- @comment personas.personality 性格
    personality TEXT NOT NULL DEFAULT '',
    -- @comment personas.background 背景经历
    background TEXT NOT NULL DEFAULT '',
    -- @comment personas.ability 能力／特长概述
    ability TEXT NOT NULL DEFAULT '',
    -- @comment personas.habits 习惯／行为
    habits TEXT NOT NULL DEFAULT '',
    -- @comment personas.speech 语言风格
    speech TEXT NOT NULL DEFAULT '',
    -- @comment personas.color 人物卡或关系图的颜色
    color TEXT NOT NULL DEFAULT '',
    -- @comment personas.initial_display_name 故事起点的对外名字
    initial_display_name TEXT NOT NULL DEFAULT '',
    -- @comment personas.initial_stage 故事起点的剧情阶段
    initial_stage TEXT NOT NULL DEFAULT '',
    -- @comment personas.initial_state 故事起点的此刻状态
    initial_state TEXT NOT NULL DEFAULT '',
    -- @comment personas.initial_reader_knowledge 故事起点读者对该人物的认知
    initial_reader_knowledge TEXT NOT NULL DEFAULT '',
    -- @comment personas.initial_disguise 故事起点是否处于伪装状态
    -- @cpp_type personas.initial_disguise bool
    initial_disguise INTEGER NOT NULL DEFAULT 0 CHECK (initial_disguise IN (0, 1)),
    -- @comment personas.initial_knowledge_json 故事起点其他人物对其身份的认知
    initial_knowledge_json TEXT NOT NULL DEFAULT '{}',
    -- @comment personas.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment personas.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment personas.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type personas.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment personas.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment scene_pov_personas 场景视角人物
CREATE TABLE IF NOT EXISTS scene_pov_personas (
    -- @comment scene_pov_personas.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment scene_pov_personas.chapter_id 所属章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment scene_pov_personas.scene_id 所属场景 ID
    scene_id TEXT NOT NULL REFERENCES scenes(id),
    -- @comment scene_pov_personas.persona_id 可用于本场视角写作的人物卡 ID；同一场景可关联多个人物
    persona_id TEXT NOT NULL REFERENCES personas(id),
    -- @comment scene_pov_personas.sort_order 视角人物显示顺序；首位为本场默认视角
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment scene_pov_personas.created_at_ms 加入本场视角名单的时间
    created_at_ms INTEGER NOT NULL,
    -- @comment scene_pov_personas.updated_at_ms 视角名单记录最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment scene_pov_personas.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type scene_pov_personas.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment scene_pov_personas.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    PRIMARY KEY (scene_id, persona_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment scene_beats 场景节拍
CREATE TABLE IF NOT EXISTS scene_beats (
    -- @comment scene_beats.id 节拍唯一 ID，可供剧情事件锚定
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment scene_beats.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment scene_beats.chapter_id 所属章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment scene_beats.scene_id 所属场景 ID
    scene_id TEXT NOT NULL REFERENCES scenes(id),
    -- @comment scene_beats.text 节拍内容
    text TEXT NOT NULL DEFAULT '',
    -- @comment scene_beats.pov_persona_id 本节拍采用的人物视角 ID；用于在场景内切换视角，为空时沿用上一节拍视角
    pov_persona_id TEXT,
    -- @comment scene_beats.sort_order 节拍在场景内的顺序
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment scene_beats.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment scene_beats.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment scene_beats.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type scene_beats.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment scene_beats.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    FOREIGN KEY (scene_id, pov_persona_id)
        REFERENCES scene_pov_personas(scene_id, persona_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment scene_interactions 场景互动
CREATE TABLE IF NOT EXISTS scene_interactions (
    -- @comment scene_interactions.id 互动唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment scene_interactions.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment scene_interactions.chapter_id 所属章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment scene_interactions.scene_id 所属场景 ID
    scene_id TEXT NOT NULL REFERENCES scenes(id),
    -- @comment scene_interactions.summary 互动如何推进情节或呈现关系
    summary TEXT NOT NULL DEFAULT '',
    -- @comment scene_interactions.sort_order 互动在场景内的顺序
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment scene_interactions.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment scene_interactions.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment scene_interactions.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type scene_interactions.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment scene_interactions.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment story_relations 人物与设定的关系
CREATE TABLE IF NOT EXISTS story_relations (
    -- @comment story_relations.id 关系唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment story_relations.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment story_relations.from_kind 起点类型：人物或世界设定
    from_kind TEXT NOT NULL,
    -- @comment story_relations.from_id 起点对象 ID
    from_id TEXT NOT NULL,
    -- @comment story_relations.to_kind 终点类型：人物或世界设定
    to_kind TEXT NOT NULL,
    -- @comment story_relations.to_id 终点对象 ID
    to_id TEXT NOT NULL,
    -- @comment story_relations.label 关系类型名称
    label TEXT NOT NULL DEFAULT '',
    -- @comment story_relations.direction 方向：双向或起点指向终点
    direction TEXT NOT NULL DEFAULT '',
    -- @comment story_relations.note 关系背景说明
    note TEXT NOT NULL DEFAULT '',
    -- @comment story_relations.initial_active 故事起点关系是否成立
    -- @cpp_type story_relations.initial_active bool
    initial_active INTEGER NOT NULL DEFAULT 1 CHECK (initial_active IN (0, 1)),
    -- @comment story_relations.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment story_relations.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment story_relations.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type story_relations.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment story_relations.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment scene_interaction_relations 互动关联关系
CREATE TABLE IF NOT EXISTS scene_interaction_relations (
    -- @comment scene_interaction_relations.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment scene_interaction_relations.interaction_id 场景互动 ID
    interaction_id TEXT NOT NULL REFERENCES scene_interactions(id),
    -- @comment scene_interaction_relations.relation_id 与该互动关联的关系 ID
    relation_id TEXT NOT NULL REFERENCES story_relations(id),
    -- @comment scene_interaction_relations.created_at_ms 关联建立时间
    created_at_ms INTEGER NOT NULL,
    -- @comment scene_interaction_relations.updated_at_ms 关联最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment scene_interaction_relations.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type scene_interaction_relations.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment scene_interaction_relations.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    PRIMARY KEY (interaction_id, relation_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment chapter_cast 章节登场名单
CREATE TABLE IF NOT EXISTS chapter_cast (
    -- @comment chapter_cast.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment chapter_cast.chapter_id 章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment chapter_cast.persona_id 登场人物卡或临时角色 ID
    persona_id TEXT NOT NULL REFERENCES personas(id),
    -- @comment chapter_cast.sort_order 名单显示顺序
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment chapter_cast.created_at_ms 加入章节名单的时间
    created_at_ms INTEGER NOT NULL,
    -- @comment chapter_cast.updated_at_ms 名单记录最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment chapter_cast.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type chapter_cast.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment chapter_cast.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    PRIMARY KEY (chapter_id, persona_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment scene_cast 场景登场名单
CREATE TABLE IF NOT EXISTS scene_cast (
    -- @comment scene_cast.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment scene_cast.chapter_id 所属章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment scene_cast.scene_id 场景 ID
    scene_id TEXT NOT NULL REFERENCES scenes(id),
    -- @comment scene_cast.persona_id 登场人物卡或临时角色 ID
    persona_id TEXT NOT NULL REFERENCES personas(id),
    -- @comment scene_cast.sort_order 名单显示顺序
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment scene_cast.created_at_ms 加入场景名单的时间
    created_at_ms INTEGER NOT NULL,
    -- @comment scene_cast.updated_at_ms 名单记录最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment scene_cast.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type scene_cast.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment scene_cast.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    PRIMARY KEY (scene_id, persona_id),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment lore_entries 设定
CREATE TABLE IF NOT EXISTS lore_entries (
    -- @comment lore_entries.id 设定唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment lore_entries.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment lore_entries.name 设定名称
    name TEXT NOT NULL,
    -- @comment lore_entries.category 分类／类型，如地点、规则、组织、技术、能力、道具
    category TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.initial_state 故事起点的设定状态
    initial_state TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.description 核心概述
    description TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.rule_text 规则与适用条件
    rule_text TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.limits_text 限制／代价
    limits_text TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.examples 故事表现／线索
    examples TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.author_notes 作者备注
    author_notes TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.connections_text 现有示例数据中的关联说明文本；正式关系另存
    connections_text TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.icon 列表展示图标
    icon TEXT NOT NULL DEFAULT '',
    -- @comment lore_entries.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment lore_entries.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment lore_entries.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type lore_entries.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment lore_entries.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment change_proposals 待确认变化候选
CREATE TABLE IF NOT EXISTS change_proposals (
    -- @comment change_proposals.id 候选唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment change_proposals.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment change_proposals.chapter_id 所属章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment change_proposals.scene_id 锚定场景；为空表示章末
    scene_id TEXT REFERENCES scenes(id),
    -- @comment change_proposals.beat_id 锚定节拍
    beat_id TEXT REFERENCES scene_beats(id),
    -- @comment change_proposals.title 事件名称
    title TEXT NOT NULL,
    -- @comment change_proposals.note 事件缘由／说明
    note TEXT NOT NULL DEFAULT '',
    -- @comment change_proposals.effects_json 待确认的各项变化；不参与当前状态计算
    effects_json TEXT NOT NULL DEFAULT '[]',
    -- @comment change_proposals.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment change_proposals.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment change_proposals.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type change_proposals.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment change_proposals.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK (beat_id IS NULL OR scene_id IS NOT NULL),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment story_events 已确认剧情事件
CREATE TABLE IF NOT EXISTS story_events (
    -- @comment story_events.id 已确认事件唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment story_events.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment story_events.chapter_id 所属章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment story_events.scene_id 锚定场景
    scene_id TEXT REFERENCES scenes(id),
    -- @comment story_events.beat_id 锚定节拍
    beat_id TEXT REFERENCES scene_beats(id),
    -- @comment story_events.event_order 同一锚点下的事件顺序
    event_order INTEGER NOT NULL DEFAULT 0,
    -- @comment story_events.title 事件名称
    title TEXT NOT NULL,
    -- @comment story_events.note 事件缘由／说明
    note TEXT NOT NULL DEFAULT '',
    -- @comment story_events.created_at_ms 确认时间
    created_at_ms INTEGER NOT NULL,
    -- @comment story_events.updated_at_ms 事件记录最后修改时间，含归档或恢复
    updated_at_ms INTEGER NOT NULL,
    -- @comment story_events.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type story_events.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment story_events.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    CHECK (beat_id IS NULL OR scene_id IS NOT NULL),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment event_effects 事件影响项
CREATE TABLE IF NOT EXISTS event_effects (
    -- @comment event_effects.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment event_effects.event_id 所属已确认事件 ID
    event_id TEXT NOT NULL REFERENCES story_events(id),
    -- @comment event_effects.sort_order 影响项在事件中的顺序
    sort_order INTEGER NOT NULL,
    -- @comment event_effects.effect_type 影响类型：人物、设定、认知、关系、道具、能力或故去
    effect_type TEXT NOT NULL,
    -- @comment event_effects.target_id 被影响的对象 ID，便于按对象查事件
    target_id TEXT NOT NULL,
    -- @comment event_effects.payload_json 变化字段、新值、操作及相关对象的完整内容
    payload_json TEXT NOT NULL DEFAULT '{}',
    -- @comment event_effects.created_at_ms 影响项创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment event_effects.updated_at_ms 影响项最后修改时间，含归档或恢复
    updated_at_ms INTEGER NOT NULL,
    -- @comment event_effects.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type event_effects.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment event_effects.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    PRIMARY KEY (event_id, sort_order),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment chapter_versions 章节正文版本
CREATE TABLE IF NOT EXISTS chapter_versions (
    -- @comment chapter_versions.id 版本唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment chapter_versions.project_id 所属项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment chapter_versions.chapter_id 所属章节 ID
    chapter_id TEXT NOT NULL REFERENCES chapters(id),
    -- @comment chapter_versions.label 版本名称
    label TEXT NOT NULL DEFAULT '',
    -- @comment chapter_versions.kind 自动记录、人工记录或重要版本
    kind TEXT NOT NULL,
    -- @comment chapter_versions.body 当时的正文快照
    body TEXT NOT NULL DEFAULT '',
    -- @comment chapter_versions.word_count 该快照的字数
    word_count INTEGER NOT NULL DEFAULT 0 CHECK (word_count >= 0),
    -- @comment chapter_versions.created_at_ms 版本创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment chapter_versions.updated_at_ms 版本名称最后修改时间；正文快照不应改写
    updated_at_ms INTEGER NOT NULL
);

-- @comment ideas 灵感
CREATE TABLE IF NOT EXISTS ideas (
    -- @comment ideas.id 灵感唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment ideas.project_id 关联项目；为空时仍是当前的全局灵感
    project_id TEXT REFERENCES projects(id),
    -- @comment ideas.title 一句话标题
    title TEXT NOT NULL,
    -- @comment ideas.content 灵感内容
    content TEXT NOT NULL DEFAULT '',
    -- @comment ideas.type_code 类型：情节、人物、世界设定、场景、对白、主题、资料、其他
    type_code TEXT NOT NULL DEFAULT '',
    -- @comment ideas.status_code 整理状态：待整理、已采用、暂存
    status_code TEXT NOT NULL DEFAULT '',
    -- @comment ideas.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type ideas.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment ideas.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    -- @comment ideas.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment ideas.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment idea_tags 灵感标签
CREATE TABLE IF NOT EXISTS idea_tags (
    -- @comment idea_tags.idea_id 所属灵感 ID
    idea_id TEXT NOT NULL REFERENCES ideas(id),
    -- @comment idea_tags.sort_order 标签显示顺序
    sort_order INTEGER NOT NULL DEFAULT 0,
    -- @comment idea_tags.tag 单个标签内容
    tag TEXT NOT NULL,
    -- @comment idea_tags.created_at_ms 标签加入时间
    created_at_ms INTEGER NOT NULL,
    -- @comment idea_tags.updated_at_ms 标签记录最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment idea_tags.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type idea_tags.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment idea_tags.archived_at_ms 最近一次归档时间；未归档时为空
    archived_at_ms INTEGER,
    PRIMARY KEY (idea_id, tag),
    CHECK ((is_archive = 0 AND archived_at_ms IS NULL)
        OR (is_archive = 1 AND archived_at_ms IS NOT NULL))
);

-- @comment idea_usages 灵感采用去向
CREATE TABLE IF NOT EXISTS idea_usages (
    -- @comment idea_usages.id 采用记录唯一 ID；同一灵感可对应多处作品内容
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment idea_usages.idea_id 来源灵感 ID
    idea_id TEXT NOT NULL REFERENCES ideas(id),
    -- @comment idea_usages.project_id 采用该灵感的项目 ID
    project_id TEXT NOT NULL REFERENCES projects(id),
    -- @comment idea_usages.target_kind 采用目标类型，如章节、场景、人物卡或世界设定
    target_kind TEXT NOT NULL,
    -- @comment idea_usages.target_id 采用目标 ID；与目标类型共同定位对象
    target_id TEXT NOT NULL,
    -- @comment idea_usages.used_at_ms 实际采用时间
    used_at_ms INTEGER NOT NULL,
    -- @comment idea_usages.created_at_ms 采用记录创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment idea_usages.updated_at_ms 采用记录最后修改时间
    updated_at_ms INTEGER NOT NULL,
    -- @comment idea_usages.is_archive 是否归档；true 为已归档，false 为正常使用
    -- @cpp_type idea_usages.is_archive bool
    is_archive INTEGER NOT NULL DEFAULT 0 CHECK (is_archive IN (0, 1)),
    -- @comment idea_usages.archived_at_ms 最近一次归档时间；未归档时为空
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
