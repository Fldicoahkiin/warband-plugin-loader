// AI 客户端按 MCP 的约定启动的程序。MCP 本身由游戏里的 bridge 插件实现，这里只把标准输入的每一行交给
// 游戏，把游戏的每一行回答写到标准输出。
//
//   warband_mcp.exe            连接正在运行的游戏，没有时最多等两分钟
#include <windows.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cstdio>
#include <string>
#include <thread>

namespace {

std::wstring running_game() {
    WIN32_FIND_DATAW found;
    HANDLE search = FindFirstFileW(L"\\\\.\\pipe\\*", &found);
    std::wstring name;
    if (search == INVALID_HANDLE_VALUE) return name;
    do {
        if (wcsncmp(found.cFileName, L"warband-bridge-", 15) == 0) name = std::wstring(L"\\\\.\\pipe\\") + found.cFileName;
    } while (name.empty() && FindNextFileW(search, &found));
    FindClose(search);
    return name;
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
        const std::wstring name = running_game();
        if (!name.empty()) pipe = CreateFileW(name.c_str(), GENERIC_READ | GENERIC_WRITE, 0, nullptr, OPEN_EXISTING, FILE_FLAG_OVERLAPPED, nullptr);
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
