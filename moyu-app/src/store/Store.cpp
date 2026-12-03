#include "Store.h"
#include "conn/SqliteConnection.h"

Store::Store()
    : m_connection(std::make_unique<SqliteConnection>()),
      m_projects(*m_connection), m_writing(*m_connection), m_story(*m_connection),
      m_timeline(*m_connection), m_versions(*m_connection), m_ideas(*m_connection)
{
}

Store::~Store() = default;
bool Store::open(const QString &path) { return m_connection->open(path); }
QString Store::error() const { return m_connection->error(); }
