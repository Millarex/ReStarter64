#include "core.hpp"
#include <filesystem>
#include <cstdio>
#include <sys/stat.h>
#define MINIZ_NO_ZLIB_COMPATIBLE_NAMES
#include "vendor/miniz/miniz.h"

namespace ei
{
namespace fs = std::filesystem;
namespace
{
using File = std::unique_ptr<FILE, decltype(&fclose)>;

struct Writer
{
    mz_zip_archive zip{};
    explicit Writer(FILE *out)
    {
        if (!mz_zip_writer_init_cfile(&zip, out, 0))
            fail(L"ZIP: init");
    }
    ~Writer() { mz_zip_writer_end(&zip); }

    void add(const fs::path &path, const fs::path &relative, bool folder)
    {
        auto name = relative.generic_u8string();
        if (folder)
        {
            name += '/';
            if (!mz_zip_writer_add_mem(&zip, name.c_str(), nullptr, 0, 0))
                fail(path.wstring());
            return;
        }

        File input(_wfopen(path.c_str(), L"rb"), fclose);
        struct _stat64 info{};
        if (!input || _fstat64(_fileno(input.get()), &info) != 0 ||
            !mz_zip_writer_add_cfile(&zip, name.c_str(), input.get(), info.st_size,
                                     &info.st_mtime, nullptr, 0, MZ_BEST_SPEED, nullptr, 0, nullptr, 0) ||
            ferror(input.get()) || _ftelli64(input.get()) != info.st_size)
            fail(path.wstring());
    }
};

DWORD attributes(const fs::path &path)
{
    DWORD flags = GetFileAttributesW(path.c_str());
    if (flags == INVALID_FILE_ATTRIBUTES)
        check(GetLastError(), path.wstring());
    // Do not follow junctions or symlinks outside the log tree.
    if (flags & FILE_ATTRIBUTE_REPARSE_POINT)
        fail(path.wstring());
    return flags;
}
}

S collectLogs(const S &base)
{
    const fs::path logs = fs::path(base) / L"Logs64";
    if (!fs::exists(logs))
        return {};
    attributes(logs);
    wchar_t temporary[MAX_PATH];
    if (!GetTempFileNameW(base.c_str(), L"rst", 0, temporary))
        check(GetLastError(), base);
    struct Cleanup
    {
        const wchar_t *path;
        ~Cleanup() { if (path) DeleteFileW(path); }
    } cleanup{temporary};

    File out(_wfopen(temporary, L"wb"), fclose);
    if (!out)
        fail(temporary);
    {
        Writer writer(out.get());
        bool hasFiles = false;
        for (const auto &entry : fs::recursive_directory_iterator(logs))
        {
            const auto &path = entry.path();
            bool folder = (attributes(path) & FILE_ATTRIBUTE_DIRECTORY) != 0;
            writer.add(path, path.lexically_relative(base), folder);
            hasFiles |= !folder;
        }
        if (!hasFiles)
            return {};
        if (!mz_zip_writer_finalize_archive(&writer.zip))
            fail(temporary);
    }
    if (fclose(out.release()) != 0)
        fail(temporary);

    SYSTEMTIME now{};
    GetLocalTime(&now);
    wchar_t stem[64];
    swprintf_s(stem, L"Dejavu-Logs-%04u-%02u-%02u_%02u-%02u-%02u",
               now.wYear, now.wMonth, now.wDay, now.wHour, now.wMinute, now.wSecond);
    for (unsigned i = 0; ; ++i)
    {
        S target = join(base, S(stem) + (i ? L"-" + std::to_wstring(i) : L"") + L".zip");
        if (MoveFileW(temporary, target.c_str()))
        {
            cleanup.path = nullptr;
            return target;
        }
        DWORD code = GetLastError();
        if (code != ERROR_ALREADY_EXISTS && code != ERROR_FILE_EXISTS)
            check(code, target);
    }
}
}
