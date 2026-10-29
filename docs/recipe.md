# Recipe folder

A conda artefact is built using a recipe. This provides the dependencies and build instructions required to build the module.

Every module needs a recipe (`build.recipe` in `module.yml`), but the module author doesn't have to write it.

Developers may not be familiar with conda and may be content making the module available via GitHub. Someone else can contribute the recipe.
Consider the following:
1. Joe writes a pivot module but doesn't write a recipe, he's not familiar with conda and doesn't need one to use the module from GitHub
1. Bob may want to use the pivot module but prefers it to be through qmamba
1. Bob could raise a PR linking to Joe's pivot module and write a recipe that builds the conda artefacts. The PR adds the `module.yml` and the recipe to this repo


The recipe can live in the source code:
```yaml
build:
  recipe: "upstream:recipe" # recipe lives in the source code
```

Or it can be a part of this repo alongside the `module.yml`:

```yaml
build:
  recipe: recipe # recipe lives in PR
```
