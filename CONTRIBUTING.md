# Contributing

**English** · [中文](CONTRIBUTING.zh-CN.md)

You can help without writing code. Issues and pull requests are welcome in English or Chinese.

## What you can do

| You know | You can do | How to hand it in |
|---|---|---|
| Modelling, animation | Models of monsters, animals and machines that may be redistributed freely | Open an issue with the file and its licence, or make an example plugin and send a PR |
| Playing modules | Try it with your WSE2 version and modules and tell us how it went | [Test result form](https://github.com/Fldicoahkiin/warband-plugin-loader/issues/new?template=tested.yml) |
| English, Chinese or another language | Improve the translation, add a language | PR |
| Lua | Write plugins, improve the ones that come with the loader | PR, or your own repository and an issue that points to it |
| C++ | DLL plugins, support for new WSE2 versions | PR |

Report problems with the [bug form](https://github.com/Fldicoahkiin/warband-plugin-loader/issues/new?template=bug.yml) and attach the report exported from the F10 menu.

<a id="starter-tasks"></a>
## Starter tasks

These tasks do not depend on each other, and none needs the whole project understood first. Say in an issue that you are starting one, so that two people do not do the same.

- Run the cases `menu` and `race` on WSE2 versions before 1.1.5.7 and fill in the [tested versions table](docs/engine.md#versions).
- Play a large module with the loader for an hour and note what is wrong in the menu and the log.
- Add words to the action names that `creatures` guesses (`HINTS` in `plugins/creatures/main.lua`), such as the names other modelling programs use.
- Add a search box to the menu for people with many plugins.
- Make a waving flag or a door with `prop_rigs` and put it into `examples/`.
- Give `creatures` a setting that plays a sound when an attack hits.
- Translate the documentation into your language.

## Sending a PR

1. Branch from `main`. Change one thing at a time.
2. Run the [offline tests](docs/development.md#tests). Try engine-related changes in the real game and name the WSE2 version, the architecture and the module.
3. A bug fix comes with a test that failed before it.
4. A change of behaviour changes the documentation in the same PR.
5. Commit messages are in English and start with `feat:`, `fix:`, `docs:` or `test:`.

Code conventions are in [Development](docs/development.md#conventions).

## What cannot go in

- Files of the original game, WSE2 or other modules, including models, textures and sounds taken from them, and decompiled code.
- Material without a stated licence, or with one that forbids redistribution. Models and animations from Mixamo may not be distributed on their own.
- Code copied from GPL projects. Reading how they do it and writing your own is fine.

By sending a contribution you agree to publish the code under the [MIT licence](LICENSE). Material is published under the licence you state for it.
