// 给场景物件装上带动画的骨架。
//
// 引擎里画骨架、播放动画的是 rglEntity，人和物件都是一个 rglEntity，只是引擎从来不给物件建骨架。
// 这里照引擎生成人时的步骤给物件建一个，之后每帧的更新、绘制和销毁都由引擎自己完成。
// 所有位置都按名称从 WSE2 的 .pdb 里查，换版本后查不到就不加载。
#include <cmath>
#include <cstdint>
#include <cstring>
#include <iterator>
#include <string>
#include <vector>

#include "plugin_host.h"

namespace {

LuaApi lua;

struct Vector {
    float x, y, z, w;
};
struct Transform {
    Vector s, f, u, o;
};
struct Box {
    Vector min, max, center;
    float radius;
};

// 引擎的 std::vector<T*>
struct Pointers {
    void **first, **last, **end;
};

template <class T>
T& at(void* object, int offset) {
    return *reinterpret_cast<T*>(static_cast<std::uint8_t*>(object) + offset);
}

struct Engine {
    void** mission;
    void* resources;
    void* actions;
    void*(__cdecl* allocate)(std::size_t);
    void(__cdecl* release)(void*);
    void*(__thiscall* find_skeleton)(void*, const void*);
    void*(__thiscall* find_mesh)(void*, const void*);
    void*(__thiscall* copy_mesh)(void*);
    void(__thiscall* create_channels)(void*, int);
    void(__thiscall* set_model)(void*, void*);
    void(__thiscall* start_channel)(void*, int);
    const Transform*(__thiscall* bone_transform)(void*, int);
    void(__thiscall* destroy_skeleton)(void*);

    struct { int objects; } mission_at;
    struct { int capacity, items; } list_at;
    struct { int size, entity, valid; } object_at;
    struct { int skeleton, transform, box, meshes; } entity_at;
    struct { int size, bones, model, meshes, bones_dirty, channels, channel_count, frame_time, timer; } skeleton_at;
    struct { int size, factor, threshold, blend_speed, unblend_speed, rotated, rotations, progress, animation, spec, duration, cyclic; } channel_at;
    struct { int bones, count; } model_at;
    struct { int size, name; } bone_at;
    struct { int size, buffer, length; } string_at;
    struct { int size, animations, count; } action_at;
    struct { int list, count; } set_at;
    struct { int size, flags, spec; } animation_at;
    struct { int duration, animation; } spec_at;
    struct { int bones, bone_size; } track_at;
    struct { int flags; } mesh_at;

    // 返回第一个没有查到的名称，全部查到时返回空
    std::string load(const PluginHost* host) {
        std::string missing;
        auto symbol = [&](auto& slot, const char* name) {
            slot = reinterpret_cast<std::remove_reference_t<decltype(slot)>>(host->symbol(name));
            if (!slot && missing.empty()) missing = name;
        };
        auto member = [&](int& slot, const char* type, const char* name) {
            slot = host->offset(type, name);
            if (slot < 0 && missing.empty()) missing = std::string(type) + "." + name;
        };
        auto size = [&](int& slot, const char* type) {
            slot = host->size(type);
            if (slot < 0 && missing.empty()) missing = type;
        };
        symbol(mission, "g_mission");
        symbol(resources, "g_resourceManager");
        symbol(actions, "g_actionSet");
#ifdef _WIN64
        symbol(allocate, "??2@YAPEAX_K@Z");
        symbol(release, "??3@YAXPEAX@Z");
#else
        symbol(allocate, "??2@YAPAXI@Z");
        symbol(release, "??3@YAXPAX@Z");
#endif
        symbol(find_skeleton, "rglResourceManager::tryGetSkeletonModel");
        symbol(find_mesh, "rglResourceManager::tryGetMetaMesh");
        symbol(copy_mesh, "rglMetaMesh::getCopy");
        symbol(create_channels, "rglSkeleton::createChannels");
        symbol(set_model, "rglSkeleton::setModel");
        symbol(start_channel, "rglSkeleton::initializeChannel");
        symbol(bone_transform, "rglSkeleton::getBoneTransform");
        symbol(destroy_skeleton, "rglSkeleton::~rglSkeleton");
        member(mission_at.objects, "mbMission", "m_missionObjects");
        member(list_at.capacity, "rglStableVector<mbMissionObject>", "m_capacity");
        member(list_at.items, "rglStableVector<mbMissionObject>", "m_items");
        size(object_at.size, "mbMissionObject");
        member(object_at.entity, "mbMissionObject", "m_entity");
        member(object_at.valid, "rglGameObject", "m_valid");
        member(entity_at.skeleton, "rglEntity", "m_skeleton");
        member(entity_at.transform, "rglEntity", "m_transform");
        member(entity_at.box, "rglEntity", "m_meshBoundingBox");
        member(entity_at.meshes, "rglEntity", "m_metaMeshes");
        size(skeleton_at.size, "rglSkeleton");
        member(skeleton_at.bones, "rglSkeleton", "m_numBones");
        member(skeleton_at.model, "rglSkeleton", "m_model");
        member(skeleton_at.meshes, "rglSkeleton", "m_metaMeshes");
        member(skeleton_at.bones_dirty, "rglSkeleton", "m_meshBonesDirty");
        member(skeleton_at.channels, "rglSkeleton", "m_channels");
        member(skeleton_at.channel_count, "rglSkeleton", "m_numChannels");
        member(skeleton_at.frame_time, "rglSkeleton", "m_frameTime");
        member(skeleton_at.timer, "rglSkeleton", "m_timerNo");
        size(channel_at.size, "rglChannel");
        member(channel_at.factor, "rglChannel", "m_blendFactor");
        member(channel_at.threshold, "rglChannel", "m_blendThreshold");
        member(channel_at.blend_speed, "rglChannel", "m_blendSpeed");
        member(channel_at.unblend_speed, "rglChannel", "m_unblendSpeed");
        member(channel_at.rotated, "rglChannel", "m_rotatedBones");
        member(channel_at.rotations, "rglChannel", "m_boneRotations");
        member(channel_at.progress, "rglChannel", "m_totalProgress");
        member(channel_at.animation, "rglChannel", "m_animation");
        member(channel_at.spec, "rglChannel", "m_animationSpec");
        member(channel_at.duration, "rglChannel", "m_duration");
        member(channel_at.cyclic, "rglChannel", "m_cyclic");
        member(model_at.bones, "rglSkeletonModel", "m_bones");
        member(model_at.count, "rglSkeletonModel", "m_numBones");
        size(bone_at.size, "rglSkeletonModelBone");
        member(bone_at.name, "rglSkeletonModelBone", "m_name");
        size(string_at.size, "rglString");
        member(string_at.buffer, "rglString", "m_buffer");
        member(string_at.length, "rglString", "m_strLength");
        size(action_at.size, "mbAction");
        member(action_at.animations, "mbAction", "m_animations");
        member(action_at.count, "mbAction", "m_numAnimations");
        member(set_at.list, "mbActionSet", "m_actions");
        member(set_at.count, "mbActionSet", "m_numActions");
        size(animation_at.size, "mbAnimation");
        member(animation_at.flags, "mbAnimation", "m_flags");
        member(animation_at.spec, "mbAnimation", "m_spec");
        member(spec_at.duration, "rglSkeletonAnimationSpec", "m_duration");
        member(spec_at.animation, "rglSkeletonAnimationSpec", "m_animation");
        member(track_at.bones, "rglSkeletonAnimation", "m_bones");
        size(track_at.bone_size, "rglSkeletonAnimationBone");
        member(mesh_at.flags, "rglMetaMesh", "m_visibilityFlags");
        return missing;
    }
} engine;

// 引擎的字符串。查找函数只读取它，不接管内存，所以可以借用 Lua 的文字。
class Name {
public:
    explicit Name(const char* text) : words_(engine.string_at.size / sizeof(void*) + 1) {
        at<const char*>(words_.data(), engine.string_at.buffer) = text;
        at<int>(words_.data(), engine.string_at.length) = static_cast<int>(std::strlen(text));
    }
    const void* get() const { return words_.data(); }

private:
    std::vector<void*> words_;
};

// 物件编号对应的 rglEntity，物件不存在时返回 nullptr
void* entity_of(int prop) {
    void* mission = *engine.mission;
    if (!mission || prop < 0) return nullptr;
    void* list = &at<char>(mission, engine.mission_at.objects);
    if (prop >= at<int>(list, engine.list_at.capacity)) return nullptr;
    // 每 16 个物件一块
    char* block = at<char**>(list, engine.list_at.items)[prop / 16];
    void* object = block + std::size_t(prop % 16) * engine.object_at.size;
    return at<int>(object, engine.object_at.valid) ? at<void*>(object, engine.object_at.entity) : nullptr;
}

void* channel_of(void* skeleton, int channel) {
    return &at<char>(at<void*>(skeleton, engine.skeleton_at.channels), channel * engine.channel_at.size);
}

void append(Pointers& list, void* item) {
    if (list.last == list.end) {
        std::size_t count = list.last - list.first, room = count ? count * 2 : 4;
        auto** grown = static_cast<void**>(engine.allocate(room * sizeof(void*)));
        if (count) std::memcpy(grown, list.first, count * sizeof(void*));
        if (list.first) engine.release(list.first);
        list = {grown, grown + count, grown + room};
    }
    *list.last++ = item;
}

// 引擎按这个范围决定物件是否在画面里。动作会让模型伸出静止时的范围，所以放大一些。
void fit_box(void* entity, void* skeleton) {
    Vector low{0, 0, 0, 1}, high{0, 0, 0, 1};
    for (int i = 0; i < at<int>(skeleton, engine.skeleton_at.bones); ++i) {
        const Vector& o = engine.bone_transform(skeleton, i)->o;
        low = {std::fmin(low.x, o.x), std::fmin(low.y, o.y), std::fmin(low.z, o.z), 1};
        high = {std::fmax(high.x, o.x), std::fmax(high.y, o.y), std::fmax(high.z, o.z), 1};
    }
    float across = std::sqrt(std::pow(high.x - low.x, 2.0f) + std::pow(high.y - low.y, 2.0f) + std::pow(high.z - low.z, 2.0f));
    float radius = across + 0.5f;
    Vector c{(low.x + high.x) / 2, (low.y + high.y) / 2, (low.z + high.z) / 2, 1};
    at<Box>(entity, engine.entity_at.box) = {{c.x - radius, c.y - radius, c.z - radius, 1}, {c.x + radius, c.y + radius, c.z + radius, 1}, c, radius};
}

void remove_skeleton(void* entity) {
    void*& slot = at<void*>(entity, engine.entity_at.skeleton);
    if (!slot) return;
    void* skeleton = slot;
    slot = nullptr;
    engine.destroy_skeleton(skeleton);
    engine.release(skeleton);
}

// ---------------------------------------------------------------- Lua

// 说明写成“中文\nEnglish”，Lua 那边按游戏语言取一行
int fail(lua_State* L, const std::string& zh, const std::string& en) {
    lua.pushnil(L);
    lua.pushstring(L, (zh + "\n" + en).c_str());
    return 2;
}
int integer(lua_State* L, int index) { return static_cast<int>(lua.tonumber(L, index)); }
float number(lua_State* L, int index) { return static_cast<float>(lua.tonumber(L, index)); }
const char* text(lua_State* L, int index) { return lua.type(L, index) == kLuaString ? lua.tolstring(L, index, nullptr) : ""; }

// 第一个参数是物件编号，要求它已经装上骨架
void* rig(lua_State* L) {
    void* entity = entity_of(integer(L, 1));
    return entity ? at<void*>(entity, engine.entity_at.skeleton) : nullptr;
}
int no_rig(lua_State* L) { return fail(L, "这个场景物件不存在，或者还没有装骨架", "this scene prop does not exist or has no skeleton yet"); }
int no_prop(lua_State* L) { return fail(L, "场景物件不存在", "no such scene prop"); }
int no_bone(lua_State* L) { return fail(L, "骨头编号不在骨架里", "bone number is outside the skeleton"); }

// attach(物件, 骨架名, { 模型名, ... })
int __cdecl attach(lua_State* L) {
    void* entity = entity_of(integer(L, 1));
    if (!entity) return no_prop(L);
    void* model = engine.find_skeleton(engine.resources, Name(text(L, 2)).get());
    if (!model) return fail(L, std::string("没有骨架 ") + text(L, 2), std::string("no skeleton ") + text(L, 2));
    if (lua.type(L, 3) != kLuaTable) return fail(L, "第三个参数是模型名的列表", "the third argument is a list of mesh names");
    std::vector<void*> meshes;
    for (int i = 1; i <= static_cast<int>(lua.objlen(L, 3)); ++i) {
        lua.rawgeti(L, 3, i);
        void* mesh = engine.find_mesh(engine.resources, Name(text(L, -1)).get());
        if (!mesh) return fail(L, std::string("没有模型 ") + text(L, -1), std::string("no mesh ") + text(L, -1));
        meshes.push_back(mesh);
        lua.settop(L, 3);
    }
    remove_skeleton(entity);
    void* skeleton = engine.allocate(engine.skeleton_at.size);
    std::memset(skeleton, 0, engine.skeleton_at.size);
    at<bool>(skeleton, engine.skeleton_at.bones_dirty) = true;
    at<float>(skeleton, engine.skeleton_at.frame_time) = 100;
    at<int>(skeleton, engine.skeleton_at.timer) = 2;
    engine.create_channels(skeleton, 2);
    engine.set_model(skeleton, model);
    for (void* mesh : meshes) append(at<Pointers>(skeleton, engine.skeleton_at.meshes), engine.copy_mesh(mesh));
    fit_box(entity, skeleton);
    at<void*>(entity, engine.entity_at.skeleton) = skeleton;
    lua.pushboolean(L, 1);
    return 1;
}

int __cdecl detach(lua_State* L) {
    if (void* entity = entity_of(integer(L, 1))) remove_skeleton(entity);
    return 0;
}

// hide(物件, 是否隐藏)：物件自己的模型
int __cdecl hide(lua_State* L) {
    void* entity = entity_of(integer(L, 1));
    if (!entity) return no_prop(L);
    const Pointers& meshes = at<Pointers>(entity, engine.entity_at.meshes);
    for (void** mesh = meshes.first; mesh != meshes.last; ++mesh) at<std::uint32_t>(*mesh, engine.mesh_at.flags) = lua.toboolean(L, 2) ? 0 : ~0u;
    lua.pushboolean(L, 1);
    return 1;
}

// play(物件, 通道, 动作编号, 变体, 倍速, 过渡秒数, 循环)，循环不写时按动作自己的设置
int __cdecl play(lua_State* L) {
    void* skeleton = rig(L);
    if (!skeleton) return no_rig(L);
    int channel = integer(L, 2), action = integer(L, 3), variation = integer(L, 4);
    if (channel < 0 || channel >= at<int>(skeleton, engine.skeleton_at.channel_count)) return fail(L, "通道只有 0 和 1", "there are only channels 0 and 1");
    if (action < 0 || action >= at<int>(engine.actions, engine.set_at.count)) return fail(L, "动作编号不在动作表里", "action number is outside actions.txt");
    void* entry = &at<char>(at<void*>(engine.actions, engine.set_at.list), action * engine.action_at.size);
    if (variation < 0 || variation >= at<int>(entry, engine.action_at.count)) return fail(L, "动作没有这个变体", "the action has no such variation");
    void* animation = &at<char>(at<void*>(entry, engine.action_at.animations), variation * engine.animation_at.size);
    void* spec = &at<char>(animation, engine.animation_at.spec);
    void* track = at<void*>(spec, engine.spec_at.animation);
    if (!track) return fail(L, "动作引用的动画没有载入", "the animation of this action is not loaded");
    // 骨头数对不上时引擎会读到数组外面
    const Pointers& tracks = at<Pointers>(track, engine.track_at.bones);
    int animated = static_cast<int>((reinterpret_cast<char*>(tracks.last) - reinterpret_cast<char*>(tracks.first)) / engine.track_at.bone_size);
    int bones = at<int>(skeleton, engine.skeleton_at.bones);
    if (animated != bones) {
        std::string a = std::to_string(animated), b = std::to_string(bones);
        return fail(L, "动画有 " + a + " 根骨头，骨架有 " + b + " 根", "the animation has " + a + " bones, the skeleton has " + b);
    }

    void* to = channel_of(skeleton, channel);
    float speed = number(L, 5), blend = number(L, 6);
    at<void*>(to, engine.channel_at.spec) = spec;
    at<void*>(to, engine.channel_at.animation) = track;
    at<float>(to, engine.channel_at.duration) = at<float>(spec, engine.spec_at.duration) / (speed > 0 ? speed : 1);
    at<float>(to, engine.channel_at.blend_speed) = std::fmax(blend, 0.001f);
    engine.start_channel(skeleton, channel);
    if (blend <= 0) at<float>(to, engine.channel_at.factor) = 1;
    bool cyclic = at<std::uint32_t>(animation, engine.animation_at.flags) >> 28 & 1;
    if (lua.type(L, 7) > kLuaNil) cyclic = lua.toboolean(L, 7) != 0;
    at<bool>(to, engine.channel_at.cyclic) = cyclic;
    lua.pushboolean(L, 1);
    return 1;
}

// stop(物件, 通道, 过渡秒数)：退回到下面的通道或静止姿势
int __cdecl stop(lua_State* L) {
    void* skeleton = rig(L);
    int channel = integer(L, 2);
    if (!skeleton || channel < 0 || channel >= at<int>(skeleton, engine.skeleton_at.channel_count)) return no_rig(L);
    void* to = channel_of(skeleton, channel);
    at<float>(to, engine.channel_at.threshold) = 0;
    at<float>(to, engine.channel_at.unblend_speed) = std::fmax(number(L, 3), 0.001f);
    lua.pushboolean(L, 1);
    return 1;
}

// progress(物件, 通道[, 新的进度])：0 到 1
int __cdecl progress(lua_State* L) {
    void* skeleton = rig(L);
    int channel = integer(L, 2);
    if (!skeleton || channel < 0 || channel >= at<int>(skeleton, engine.skeleton_at.channel_count)) return no_rig(L);
    float& value = at<float>(channel_of(skeleton, channel), engine.channel_at.progress);
    if (lua.type(L, 3) == kLuaNumber) value = number(L, 3);
    lua.pushnumber(L, value);
    return 1;
}

// turn(物件, 骨头[, x, y, z, w])：在动作之外再转动一根骨头，不写四元数时还原
int __cdecl turn(lua_State* L) {
    void* skeleton = rig(L);
    if (!skeleton) return no_rig(L);
    int bone = integer(L, 2);
    if (bone < 0 || bone >= at<int>(skeleton, engine.skeleton_at.bones)) return no_bone(L);
    void* to = channel_of(skeleton, 0);
    auto& turned = at<std::uint64_t>(to, engine.channel_at.rotated);
    if (lua.type(L, 3) == kLuaNumber) {
        // 引擎的四元数把 w 放在最前面
        float* q = &at<float>(at<void*>(to, engine.channel_at.rotations), bone * int(sizeof(Vector)));
        for (int i = 0; i < 3; ++i) q[i + 1] = number(L, 3 + i);
        q[0] = number(L, 6);
        turned |= std::uint64_t(1) << bone;
    } else {
        turned &= ~(std::uint64_t(1) << bone);
    }
    lua.pushboolean(L, 1);
    return 1;
}

// bone(物件, 骨头)：骨头在场景里的位置和三个轴，共 12 个数：o、s、f、u
int __cdecl bone(lua_State* L) {
    void* entity = entity_of(integer(L, 1));
    void* skeleton = rig(L);
    if (!skeleton) return no_rig(L);
    int index = integer(L, 2);
    if (index < 0 || index >= at<int>(skeleton, engine.skeleton_at.bones)) return no_bone(L);
    const Transform local = *engine.bone_transform(skeleton, index);
    const Transform& world = at<Transform>(entity, engine.entity_at.transform);
    auto put = [&](const Vector& v, float origin) {
        for (float Vector::*axis : {&Vector::x, &Vector::y, &Vector::z}) {
            lua.pushnumber(L, world.s.*axis * v.x + world.f.*axis * v.y + world.u.*axis * v.z + world.o.*axis * origin);
        }
    };
    put(local.o, 1);
    put(local.s, 0);
    put(local.f, 0);
    put(local.u, 0);
    return 12;
}

// bones(物件)：骨头名称的列表，第一个对应编号 0
int __cdecl bones(lua_State* L) {
    void* skeleton = rig(L);
    if (!skeleton) return no_rig(L);
    void* model = at<void*>(skeleton, engine.skeleton_at.model);
    int count = at<int>(model, engine.model_at.count);
    lua.createtable(L, count, 0);
    for (int i = 0; i < count; ++i) {
        void* entry = &at<char>(at<void*>(model, engine.model_at.bones), i * engine.bone_at.size);
        lua.pushstring(L, at<const char*>(&at<char>(entry, engine.bone_at.name), engine.string_at.buffer));
        lua.rawseti(L, -2, i + 1);
    }
    return 1;
}

}  // namespace

extern "C" __declspec(dllexport) const char* plugin_open(const PluginHost* host, lua_State* L) {
    static std::string error;
    if (!lua.load(host)) return "Lua 库缺少需要的函数\nthe Lua library lacks a needed function";
    if (std::string missing = engine.load(host); !missing.empty()) {
        error = "这个 WSE2 版本里没有 " + missing + "\nthis WSE2 version has no " + missing;
        return error.c_str();
    }
    const struct {
        const char* name;
        int(__cdecl* call)(lua_State*);
    } functions[] = {{"attach", attach}, {"detach", detach}, {"hide", hide}, {"play", play}, {"stop", stop},
                     {"progress", progress}, {"turn", turn}, {"bone", bone}, {"bones", bones}};
    lua.createtable(L, 0, int(std::size(functions)));
    for (const auto& function : functions) {
        lua.pushcclosure(L, function.call, 0);
        lua.setfield(L, -2, function.name);
    }
    return nullptr;
}
