// 放开引擎里写死的上限。
//
// 骨头：动画和蒙皮都按实际数量申请内存，顶点里的骨头编号是一个字节，所以最多 255 根。挡在 64 根的有
// 这几处，换掉它们就够了：
//   1. rglSkeletonModel 的骨头位置只申请了 64 格，读取骨架时会写出界。先换成大的再读。
//   2. rglMesh::readStream 遇到用了更多骨头的网格时报错退出。放过这一条。
//   3. rglRenderMesh::setMesh 把骨头矩阵抄进一个 64 格的数组。超过 32 根的部分本来就由处理器算好
//      顶点位置，绘制时用不到矩阵，所以这样的网格不带矩阵过去。
//   4. 人物倒下时，mbAgent::createRagdoll 和 mbAgent::updatePosition 用 64 格的数组存每根骨头的刚体和
//      位置。让它们只管前 64 根，其余的跟着父骨头。
// 读取资源发生在模组的 Lua 启动以前，所以这个插件在早期阶段就要打开。
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <map>
#include <vector>

#include "plugin_host.h"

namespace {

LuaApi lua;
constexpr int kSlots = 64, kBones = 256, kVector = 16;
constexpr int kLargestMesh = 4096;
struct { int size, bones, transforms; } mesh_at;
struct { int size, bones, positions, pointer; } model_at;
struct { int entity, state, skeleton, count, model; } agent_at;
void*(__cdecl* allocate)(std::size_t) = nullptr;
void(__cdecl* release)(void*) = nullptr;
long long guarded = 0;
bool installed = false;

// 32 位的成员函数用 ecx 传 this，其余参数走栈。__fastcall 多写一个占住 edx 的参数，效果相同
#ifdef _WIN64
using Member = void(__fastcall*)(void* self, void* argument);
#else
using Member = void(__fastcall*)(void* self, int, void* argument);
#endif
Member read_original = nullptr, mesh_original = nullptr;
void call(Member function, void* self, void* argument) {
#ifdef _WIN64
    function(self, argument);
#else
    function(self, 0, argument);
#endif
}
#ifdef _WIN64
#define REPLACEMENT(name, argument) void __fastcall name(void* self, void* argument)
#else
#define REPLACEMENT(name, argument) void __fastcall name(void* self, int, void* argument)
#endif

// rglError 的参数个数不定，照样多传几个过去，它只会按格式取用
using Error = void(__cdecl*)(const char*, void*, void*, void*, void*, void*, void*, void*);
Error error_original = nullptr;
void __cdecl error(const char* format, void* a, void* b, void* c, void* d, void* e, void* f, void* g) {
    // 顶点里的骨头编号是一个字节，所以网格不会用到第 256 根以后
    if (std::strcmp(format, "Too many bones in mesh %s") != 0) error_original(format, a, b, c, d, e, f, g);
}
[[noreturn]] void refuse(const char* format, int value) {
    error_original(format, reinterpret_cast<void*>(std::intptr_t(value)), nullptr, nullptr, nullptr, nullptr, nullptr, nullptr);
    std::abort();
}

// 骨架里第一个整数是骨头数，它来自文件。引擎读到以后马上按它写数据，所以在读的时候就检查。做法是在读取
// 骨架期间，把流的虚函数表换成一份副本，改掉读整数的几项：读小数和读整数的代码相同，编译器合并成了
// 同一个函数。骨架里先读名称，再读骨头数，所以第一次调用就是它
void* read_integers[2] = {};  // 两种文件流的 readInt32
Member integer_original = nullptr;
bool counting = false;
REPLACEMENT(read_integer, result) {
    call(integer_original, self, result);
    int count;
    std::memcpy(&count, result, sizeof count);
    if (counting && (count < 0 || count > kBones)) refuse("Too many bones in a skeleton: %d", count);
    counting = false;
}

REPLACEMENT(read_skeleton, stream) {
    void*& positions = *reinterpret_cast<void**>(static_cast<char*>(self) + model_at.positions + model_at.pointer);
    void* larger = allocate(kBones * kVector);
    if (!larger) refuse("Out of memory for %d bones", kBones);
    std::memset(larger, 0, kBones * kVector);
    release(positions);
    positions = larger;

    void**& table = *static_cast<void***>(stream);
    void** const own = table;
    void* copy[96];
    std::memcpy(copy, own, sizeof copy);
    integer_original = nullptr;
    for (void*& entry : copy) {
        if (entry == read_integers[0] || entry == read_integers[1]) {
            integer_original = reinterpret_cast<Member>(entry);
            entry = reinterpret_cast<void*>(&read_integer);
        }
    }
    if (!integer_original) refuse("The limits plugin does not know this file stream (%d)", 0);
    counting = true;
    table = copy;
    call(read_original, self, stream);
    table = own;
    counting = false;
}

REPLACEMENT(set_mesh, mesh) {
    int bones;
    std::memcpy(&bones, static_cast<const char*>(mesh) + mesh_at.bones, sizeof bones);
    if (bones <= kSlots) return call(mesh_original, self, mesh);
    // 几个线程会同时准备同一个网格，不能改它本身
    alignas(16) char copy[kLargestMesh];
    std::memcpy(copy, mesh, mesh_at.size);
    std::memset(copy + mesh_at.bones, 0, sizeof bones);
    std::memset(copy + mesh_at.transforms, 0, sizeof(void*));
    call(mesh_original, self, copy);
    ++guarded;
}

// 32 位和 64 位都是只有 this 的成员函数
using Plain = void(__fastcall*)(void* self);
Plain ragdoll_original = nullptr, position_original = nullptr;

template <class T>
T& at(void* object, int offset) {
    return *reinterpret_cast<T*>(static_cast<char*>(object) + offset);
}
// 骨头多于 64 根的骨架，其他情况返回空
void* wide_skeleton(void* agent) {
    void* entity = at<void*>(agent, agent_at.entity);
    void* skeleton = entity ? at<void*>(entity, agent_at.skeleton) : nullptr;
    return skeleton && at<int>(skeleton, agent_at.count) > kSlots ? skeleton : nullptr;
}

void __fastcall create_ragdoll(void* agent) {
    void* skeleton = wide_skeleton(agent);
    if (!skeleton) return ragdoll_original(agent);
    // 这个函数按骨架模型的骨头数循环。模型是共用的，换成一份只有前 64 根的副本。副本一直留着，引擎记下
    // 它的地址也没有关系
    static std::map<void*, std::vector<char>> trimmed;
    void* model = at<void*>(skeleton, agent_at.model);
    std::vector<char>& copy = trimmed[model];
    if (copy.empty()) {
        copy.assign(static_cast<char*>(model), static_cast<char*>(model) + model_at.size);
        at<int>(copy.data(), model_at.bones) = kSlots;
    }
    at<void*>(skeleton, agent_at.model) = copy.data();
    ragdoll_original(agent);
    at<void*>(skeleton, agent_at.model) = model;
}

void __fastcall update_position(void* agent) {
    void* skeleton = at<int>(agent, agent_at.state) ? wide_skeleton(agent) : nullptr;
    if (!skeleton) return position_original(agent);
    const int bones = at<int>(skeleton, agent_at.count);
    at<int>(skeleton, agent_at.count) = kSlots;
    position_original(agent);
    at<int>(skeleton, agent_at.count) = bones;
}

const char* install(const PluginHost* host) {
    if (installed) return nullptr;
    bool found = true;
    auto symbol = [&](const char* name) {
        void* at = host->symbol(name);
        found = found && at;
        return at;
    };
    auto offset = [&](const char* type, const char* member) {
        int at = host->offset(type, member);
        found = found && at >= 0;
        return at;
    };
#ifdef _WIN64
    allocate = reinterpret_cast<decltype(allocate)>(symbol("??_U@YAPEAX_K@Z"));
    release = reinterpret_cast<decltype(release)>(symbol("??_V@YAXPEAX@Z"));
#else
    allocate = reinterpret_cast<decltype(allocate)>(symbol("??_U@YAPAXI@Z"));
    release = reinterpret_cast<decltype(release)>(symbol("??_V@YAXPAX@Z"));
#endif
    void* read = symbol("rglSkeletonModel::readStream");
    read_integers[0] = symbol("rglBinaryStream::readInt32");
    read_integers[1] = symbol("rglInputBinaryFileStreamNoCache::readInt32");
    void* report = symbol("rglError");
    void* prepare = symbol("rglRenderMesh::setMesh");
    void* ragdoll = symbol("mbAgent::createRagdoll");
    void* position = symbol("mbAgent::updatePosition");
    agent_at = {offset("mbAgent", "m_entity"), offset("mbAgent", "m_ragdollState"), offset("rglEntity", "m_skeleton"), offset("rglSkeleton", "m_numBones"), offset("rglSkeleton", "m_model")};
    model_at = {host->size("rglSkeletonModel"), offset("rglSkeletonModel", "m_numBones"), offset("rglSkeletonModel", "m_bonePositions"), offset("rglSkeletonModelBonePositions", "m_positions")};
    mesh_at = {host->size("rglMesh"), offset("rglMesh", "m_numBones"), offset("rglMesh", "m_boneTransforms")};
    if (!found || model_at.size <= 0 || mesh_at.size <= 0 || mesh_at.size > kLargestMesh) return "这个 WSE2 版本里找不到需要的函数\na needed function was not found in this WSE2";
    // 先挡住几处越界，最后才放行大骨架
    const char* why = host->hook(read, reinterpret_cast<void*>(&read_skeleton), reinterpret_cast<void**>(&read_original));
    if (!why) why = host->hook(prepare, reinterpret_cast<void*>(&set_mesh), reinterpret_cast<void**>(&mesh_original));
    if (!why) why = host->hook(ragdoll, reinterpret_cast<void*>(&create_ragdoll), reinterpret_cast<void**>(&ragdoll_original));
    if (!why) why = host->hook(position, reinterpret_cast<void*>(&update_position), reinterpret_cast<void**>(&position_original));
    if (!why) why = host->hook(report, reinterpret_cast<void*>(&error), reinterpret_cast<void**>(&error_original));
    installed = !why;
    return why;
}

// 拦下过多少次会越界的复制
int __cdecl guarded_count(lua_State* L) {
    lua.pushnumber(L, double(guarded));
    return 1;
}

}  // namespace

extern "C" __declspec(dllexport) const char* plugin_early(const PluginHost* host) { return install(host); }

extern "C" __declspec(dllexport) const char* plugin_open(const PluginHost* host, lua_State* L) {
    if (!lua.load(host)) return "Lua 库缺少需要的函数\nthe Lua library lacks a needed function";
    if (!installed) return "启动时没有打开。从 plugins.txt 里去掉 - limits，再重启游戏\nit was not opened at startup. Remove - limits from plugins.txt and restart the game";
    lua.createtable(L, 0, 1);
    lua.pushcclosure(L, guarded_count, 0);
    lua.setfield(L, -2, "guarded");
    return nullptr;
}
