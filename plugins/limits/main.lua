-- 放开引擎写死的上限。改动都在 limits_x64.dll 里，见 docs/limits.md。
-- bones 是骨架最多能有的骨头数，guarded() 是引擎差点越界、被拦下来的次数。
plugin.provide({ version = 1, bones = 255, guarded = plugin.native.guarded })
