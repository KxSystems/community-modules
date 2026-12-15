# Contributors

KDB-X Community Modules is a shared catalogue of modules written by the KDB-X community. Each module is installed with [qmamba](https://github.com/KxSystems/qmamba) from the `kx-community` Conda channel on [anaconda.org](https://anaconda.org/channels/kx-community).

## How it works

- **Contributors own their code.** The source for each module lives in the contributor's own GitHub repository, and the contributor maintains it there.
- **This repo holds the packaging.** It contains only a `module.yml` metadata file and a conda recipe for each module. It never holds the module source.
- **The community approves modules.** Modules are reviewed and approved by the community through pull requests to this repo.
- **KX hosts the builds.** KX runs the build and publishes the packages to the community channel.
- **Community modules are not maintained by KX.** Their authors maintain them. Review the source and trust the author before you install one.

## Where to start

1. **Read the overview:** [docs/overview.md](docs/overview.md). It covers the contribution steps, from writing the module to what happens after merge.
2. **Write your `module.yml`:** [docs/module-yml.md](docs/module-yml.md) lists every field.
3. **Write or find a recipe:** [docs/recipe.md](docs/recipe.md) explains how recipes work and who can write one.
4. **Pick a version:** [docs/version.md](docs/version.md) explains how `source.version` maps to tags and to Conda package versions.
5. **Start from a template:** the [KDB-X module template](https://github.com/KxSystems/module-template) has a starting layout and GitHub Actions tests for your module.

## Before you open a pull request

- Validate your metadata: `python3 scripts/validate_schema.py modules/<name>/module.yml`
- Add a build job for your module in `.github/workflows/build.yml`.

## Code reviews

- PRs will be reviewed by the repository maintainers. If you wish to be added to this list, please reach out to KX via the [KX community slack channel](http://kx.com/slack).
- Add a line to `.github/CODEOWNERS` so your module's changes are routed to the appropriate group for review. See [here](https://github.com/KxSystems/logging/blob/main/.github/CODEOWNERS) for an example

