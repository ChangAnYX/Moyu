-- AI 配置数据库结构；本文件用于独立的 ai.sqlite，不与项目业务数据库混用。
-- API Key 不写入此数据库，key_ref 只保存系统凭据存储中的引用。
PRAGMA foreign_keys = ON;

-- @comment ai_providers AI 服务厂商配置
CREATE TABLE IF NOT EXISTS ai_providers (
    -- @comment ai_providers.id 配置唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment ai_providers.vendor_name 厂商名称或用户自定义名称
    vendor_name TEXT NOT NULL,
    -- @comment ai_providers.adapter_type C++ Provider 适配器类型；由代码校验，不硬编码厂商名单
    adapter_type TEXT NOT NULL DEFAULT 'openai_compatible',
    -- @comment ai_providers.base_url API 基础地址
    base_url TEXT NOT NULL,
    -- @comment ai_providers.key_ref 系统凭据存储中的 API Key 引用
    key_ref TEXT NOT NULL DEFAULT '',
    -- @comment ai_providers.selected_model 当前选中的模型标识；模型列表可由 API 动态发现并缓存在内存
    selected_model TEXT NOT NULL DEFAULT '',
    -- @comment ai_providers.timeout_ms 请求超时时间（毫秒）
    timeout_ms INTEGER NOT NULL DEFAULT 60000
        CHECK (timeout_ms >= 1000 AND timeout_ms <= 600000),
    -- @comment ai_providers.is_enabled 是否启用；true 为启用，false 为停用
    -- @cpp_type ai_providers.is_enabled bool
    is_enabled INTEGER NOT NULL DEFAULT 1
        CHECK (is_enabled IN (0, 1)),
    -- @comment ai_providers.is_default 是否为默认服务配置；true 为默认
    -- @cpp_type ai_providers.is_default bool
    is_default INTEGER NOT NULL DEFAULT 0
        CHECK (is_default IN (0, 1)),
    -- @comment ai_providers.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment ai_providers.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL
);

-- @comment ai_settings AI 全局设置
CREATE TABLE IF NOT EXISTS ai_settings (
    -- @comment ai_settings.setting_key 设置键
    setting_key TEXT PRIMARY KEY NOT NULL,
    -- @comment ai_settings.setting_value 设置值；由应用层按键名解释
    setting_value TEXT NOT NULL DEFAULT '',
    -- @comment ai_settings.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL
);

-- @comment ai_sessions AI 会话索引和元数据
-- 聊天正文保存在 transcript_path 指向的 JSON 文件中，本表不保存完整消息内容。
CREATE TABLE IF NOT EXISTS ai_sessions (
    -- @comment ai_sessions.id 会话唯一 ID
    id TEXT PRIMARY KEY NOT NULL,
    -- @comment ai_sessions.project_id 所属项目 ID
    project_id TEXT NOT NULL,
    -- @comment ai_sessions.title 会话标题
    title TEXT NOT NULL DEFAULT '',
    -- @comment ai_sessions.provider_id 使用的服务配置 ID；配置删除后允许为空
    provider_id TEXT,
    -- @comment ai_sessions.model_name 会话使用的模型快照；服务配置删除后仍保留
    model_name TEXT NOT NULL DEFAULT '',
    -- @comment ai_sessions.transcript_path 聊天正文文件路径；建议保存相对于 AI 数据目录的路径
    transcript_path TEXT NOT NULL,
    -- @comment ai_sessions.message_count 消息数量
    message_count INTEGER NOT NULL DEFAULT 0
        CHECK (message_count >= 0),
    -- @comment ai_sessions.last_message_at_ms 最后一条消息时间
    last_message_at_ms INTEGER,
    -- @comment ai_sessions.status 会话状态：active、archived 或 error
    status TEXT NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'archived', 'error')),
    -- @comment ai_sessions.parent_session_id 分支来源会话 ID；非分支会话为空
    parent_session_id TEXT,
    -- @comment ai_sessions.created_at_ms 创建时间
    created_at_ms INTEGER NOT NULL,
    -- @comment ai_sessions.updated_at_ms 最后修改时间
    updated_at_ms INTEGER NOT NULL,
    FOREIGN KEY (provider_id) REFERENCES ai_providers(id) ON DELETE SET NULL,
    FOREIGN KEY (parent_session_id) REFERENCES ai_sessions(id) ON DELETE SET NULL,
    UNIQUE (transcript_path)
);

-- @comment ai_providers.is_default 默认服务配置唯一约束
CREATE UNIQUE INDEX IF NOT EXISTS idx_ai_providers_one_default
    ON ai_providers (is_default)
    WHERE is_default = 1;

-- @comment ai_providers.enabled 厂商配置启用状态查询索引
CREATE INDEX IF NOT EXISTS idx_ai_providers_enabled
    ON ai_providers (is_enabled, vendor_name);

-- @comment ai_sessions.project_updated 按项目和最近更新时间查询会话
CREATE INDEX IF NOT EXISTS idx_ai_sessions_project_updated
    ON ai_sessions (project_id, updated_at_ms DESC);

-- @comment ai_sessions.provider 服务配置关联查询
CREATE INDEX IF NOT EXISTS idx_ai_sessions_provider
    ON ai_sessions (provider_id);

