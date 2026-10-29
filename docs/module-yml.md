# `module.yml` reference

Every module under `modules/<name>/` requires a `module.yml`. The file gives info on the location of the source code, license, versioning and build instructions.
The existing modules serve as useful templates to follow.

| Field | What it is | Required |
|---|---|---|
| `name` | The conda package name | `true` |
| `description`, `homepage` | Free text + a link for the catalog/index page | `true` |
| `namespace` | What `use` loads it as, e.g. `` use`di.timer `` | `false` |
| `source.repo` | Your repo's git URL (always the root, even if your repo holds several modules) | `true` |
| `source.path` | Where the module lives inside that repo (`"."` if the whole repo is the module) | `true` |
| `source.version` | See [source.version](#sourceversion) below | `true` |
| `license` | An SPDX identifier (`MIT`, `Apache-2.0`, etc.) | `true` |
| `maintainers` | The GitHub handle(s) of the module's maintainer(s) | `true` |
| `platforms` | Which of `linux`/`linux-arm`/`mac`/`mac-arm`/`windows` you support | `false` |
| `build.recipe` | `recipe` or `"upstream:<dir>"`, see [build.recipe](#buildrecipe) | `true` |
| `compatibility.kdbx` | Minimum KDB-X version, e.g. `">=5.0.0"` | `true` |


## `source.version`

The source code for the module. This is an important field. It becomes the conda package's version number on the conda channel and also equates to the exact git ref the build checks out in the source repo. More on this [here](version.md)

!!! note "Version naming convention limitations"
    1. Versions cannot be branch names. It has to be a fixed point like a tag or a SHA not a moving branch.
    1. Conda artefacts cannot contain a `-` symbol. If the version is input as `1-0-1` we will rename this as `1_0_1` in the conda artefact name.


## `build.recipe`

The recipe folder is used to build the conda artefact(s) that are published. It can live in this repo or in the source repo.

More on this [here](recipe.md).
