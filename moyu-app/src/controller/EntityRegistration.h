#pragma once

#include "service/store/GenericRepository.h"

#include <initializer_list>

class EntityConfigBuilder final
{
public:
    explicit EntityConfigBuilder(const char *table, const char *scopeField = "",
                                 bool allowArchive = false, bool allowDelete = false)
    {
        m_config.table = QString::fromLatin1(table);
        m_config.scopeField = QString::fromLatin1(scopeField);
        m_config.allowArchive = allowArchive;
        m_config.allowDelete = allowDelete;
    }

    EntityConfigBuilder &fields(std::initializer_list<const char *> names,
                                bool creatable = false, bool updatable = false,
                                bool filterable = false)
    {
        for (const char *name : names) {
            auto &rule = m_config.fields[QString::fromLatin1(name)];
            rule.readable = true;
            rule.creatable = creatable;
            rule.updatable = updatable;
            rule.filterable = filterable;
        }
        return *this;
    }

    EntityConfigBuilder &label(const char *name, const char *text)
    {
        m_config.fields[QString::fromLatin1(name)].label = QString::fromUtf8(text);
        return *this;
    }

    void registerAs(GenericRepository &repo, const char *name) const
    {
        repo.registerEntity(QString::fromLatin1(name), m_config);
    }

private:
    GenericRepository::EntityConfig m_config;
};
