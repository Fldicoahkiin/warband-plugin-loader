// AI 客户端按 MCP 的约定启动的程序。MCP 本身由游戏里的 bridge 插件实现，这里只把标准输入的每一行交给
// 游戏，把游戏的每一行回答写到标准输出。
//
//   warband_mcp.exe            连接正在运行的游戏，没有时最多等两分钟
#include <windows.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cstdio>
#include <iterator>
#include <string>
#include <thread>

namespace {

constexpr wchar_t kPrefix[] = L"warband-bridge-";

std::wstring folder_of(std::wstring path, int levels) {
    for (; levels > 0; --levels) path.resize(path.find_last_of(L'\\') == std::wstring::npos ? 0 : path.find_last_of(L'\\'));
    return path;
}

// 别的程序也能建一个类似的管道，所以要核对对面确实是战团：进程编号和名称里的一致，而且就是这个程序所在的那份游戏。
// 这个程序在 <游戏>\plugins\bridge\ 里
bool is_game(HANDLE pipe, const wchar_t* number) {
    ULONG id = 0;
    if (!GetNamedPipeServerProcessId(pipe, &id) || std::to_wstring(id) != number) return false;
    HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, id);
    wchar_t path[MAX_PATH];
    DWORD length = MAX_PATH;
    const bool known = process && QueryFullProcessImageNameW(process, 0, path, &length);
    if (process) CloseHandle(process);
    if (!known) return false;
    const std::wstring game(path, length);
    wchar_t own[MAX_PATH];
    const std::wstring self(own, GetModuleFileNameW(nullptr, own, MAX_PATH));
    const std::wstring home = folder_of(self, 3);
    return !home.empty() && _wcsicmp(folder_of(game, 1).c_str(), home.c_str()) == 0 && _wcsnicmp(game.c_str() + home.size() + 1, L"mb_warband_wse2", 15) == 0;
}

HANDLE connect_to_game() {
    WIN32_FIND_DATAW found;
    HANDLE search = FindFirstFileW(L"\\\\.\\pipe\\*", &found);
    HANDLE pipe = INVALID_HANDLE_VALUE;
    if (search == INVALID_HANDLE_VALUE) return pipe;
    do {
        constexpr std::size_t kLength = std::size(kPrefix) - 1;
        if (wcsncmp(found.cFileName, kPrefix, kLength) != 0) continue;
        const std::wstring name = std::wstring(L"\\\\.\\pipe\\") + found.cFileName;
        // 对面只能知道是谁连接的，不能借用这个身份
        pipe = CreateFileW(name.c_str(), GENERIC_READ | GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, FILE_FLAG_OVERLAPPED | SECURITY_SQOS_PRESENT | SECURITY_IDENTIFICATION, nullptr);
        if (pipe != INVALID_HANDLE_VALUE && !is_game(pipe, found.cFileName + kLength)) {
            CloseHandle(pipe);
            pipe = INVALID_HANDLE_VALUE;
        }
    } while (pipe == INVALID_HANDLE_VALUE && FindNextFileW(search, &found));
    FindClose(search);
    return pipe;
}

bool finish(HANDLE file, OVERLAPPED& work, BOOL started, DWORD& bytes) {
    if (!started && GetLastError() != ERROR_IO_PENDING) return false;
    return GetOverlappedResult(file, &work, &bytes, TRUE) != 0;
}

// 还没有回答的请求。带 id 的每行会得到一行回答
std::atomic<int> waiting = 0;
int requests(const std::string& text) {
    int count = 0;
    for (std::size_t at = 0; (at = text.find("\"id\"", at)) != std::string::npos; ++count) {
        at = text.find('\n', at);
        if (at == std::string::npos) return count + 1;
    }
    return count;
}

}  // namespace

int main() {
    HANDLE pipe = INVALID_HANDLE_VALUE;
    for (int i = 0; i < 480 && pipe == INVALID_HANDLE_VALUE; ++i) {
        if (i) Sleep(250);
        pipe = connect_to_game();
    }
    if (pipe == INVALID_HANDLE_VALUE) {
        std::fputs("No running game with the bridge plugin was found. Start Warband and turn on “Let AI programs connect” in the F10 menu.\n", stderr);
        return 1;
    }
    std::thread([pipe] {
        HANDLE input = GetStdHandle(STD_INPUT_HANDLE);
        std::array<char, 1 << 16> chunk;
        OVERLAPPED work{};
        work.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
        DWORD bytes = 0, written = 0;
        while (ReadFile(input, chunk.data(), DWORD(chunk.size()), &bytes, nullptr) && bytes) {
            waiting += requests(std::string(chunk.data(), bytes));
            ResetEvent(work.hEvent);
            if (!finish(pipe, work, WriteFile(pipe, chunk.data(), bytes, nullptr, &work), written)) break;
        }
        // 客户端关掉输入以后，把已经发出的请求的回答等完
        for (int i = 0; i < 1300 && waiting > 0; ++i) Sleep(100);
        ExitProcess(0);
    }).detach();
    HANDLE output = GetStdHandle(STD_OUTPUT_HANDLE);
    std::array<char, 1 << 16> chunk;
    OVERLAPPED work{};
    work.hEvent = CreateEventW(nullptr, TRUE, FALSE, nullptr);
    DWORD bytes = 0, written = 0;
    for (;;) {
        ResetEvent(work.hEvent);
        if (!finish(pipe, work, ReadFile(pipe, chunk.data(), DWORD(chunk.size()), nullptr, &work), bytes) || !bytes) return 0;
        for (DWORD done = 0; done < bytes; done += written) {
            if (!WriteFile(output, chunk.data() + done, bytes - done, &written, nullptr)) return 0;
        }
        waiting -= int(std::count(chunk.data(), chunk.data() + bytes, '\n'));
    }
}
