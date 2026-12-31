# The engine the released game runs on

Godot 4.7.2-stable with the three small patches in `patches/`. The release workflow (`.github/workflows/release-builds.yml`, job `engine`) builds
the Linux and Windows export templates from Godot's own source and these. The editor, the tests and running from source use the official Godot, as before.

- `1-driver-specializes-shaders.patch`: Godot keeps a parsed copy of every shader to make the variants for each pipeline from. With this game's shaders
  the copies came to 3 GB, and the graphics driver took about twice as long over what was made of them. Now the driver makes the variants, as Godot does for a
  shader it can't parse. The memory is known upstream: https://github.com/godotengine/godot/issues/126317
- `2-request-pipelines-together.patch`: drawing went through a frame's objects one by one, and at each pipeline that was missing it waited before it asked for the
  next, so one to three processors worked. Now it asks for all that are missing first.
- `3-pipelines-in-the-background.patch`: `RenderingServer.set_scene_pipelines_wait(false)` leaves out of the picture what isn't ready, and
  `get_scene_pipelines_compiled()` counts what is.

To build one here (Linux; https://docs.godotengine.org/en/4.7/engine_details/development/compiling/ says what it needs):

    git clone --depth 1 --branch 4.7.2-stable https://github.com/godotengine/godot
    cd godot && git apply ../engine/patches/*.patch
    scons platform=linuxbsd target=template_release production=yes lto=none

Don't commit the patches in that clone: Godot names its cached shaders after the commit it was built from, and the ones that come with the game
(`assets/shaders/shaders.pack`) are made by the official editor.

When the Godot version changes: apply the patches to the new source and see whether they are still needed (1 may be, when the issue above is closed).
