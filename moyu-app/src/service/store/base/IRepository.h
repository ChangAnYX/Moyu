#ifndef IREPOSITORY_H
#define IREPOSITORY_H

class RepositoryRuntime;
class SqliteConnection;
class LogRuntime;
class ParamRuntime;
class IRepository
{
public:
    explicit IRepository(RepositoryRuntime& runtime);
    virtual ~IRepository() = default;

protected:
    SqliteConnection &connect() const;
    LogRuntime &log() const;
    ParamRuntime &params() const;

private:
    RepositoryRuntime& m_runtime;
};

#endif // IREPOSITORY_H
