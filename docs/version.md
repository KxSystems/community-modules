# Versioning

To help users establish what version of a module they are using, you are encouraged to create tags which will be used to build the conda artefacts.

This allows users to have a look at the code behind a conda artefact. We also want to have the version of the artefacts on the conda channel match the version (tag) of the source code.

A [recipe](recipe.md) contains the build instructions needed to build the conda artefacts.

For the community modules, the recipe can reside in the source repo or in this community-modules monorepo.

The build steps have subtle differences depending on whether the recipe is in the source repo or not. We'll explain this here:

### Local recipe 

Inside of the `module.yml`, there is a version. This version will match a release tag in the source repo.
The conda artefacts published to the conda channel should be labelled with the same version/tag as the source code for the module. To do this, the version in `module.yml` is injected into the `recipe.yaml`

If no tags are available in the source code then a commit hash (SHA) can be input. However, we'd encourage users to include versions that follow semantic versioning.

```yml
# module.yml
source:
  version: 1.0.1

# recipe.yaml
context:
  version: ${{ env.get("MODULE_VERSION") }}
```

In this example, the conda artefacts will be built with the source code matching the 1.0.1 tag. The conda artefacts will be labelled with this version. 

### Upstream recipe 

Since the recipe does not exist within this repo, it's not possible to inject the `source.version` into the recipe.yaml as the `context.version` in the same way as a local recipe.

But we do still want the `source.version` in module.yml to match the `context.version` in the upstream recipe.

To do this, the build works as follows:
1. The version in module.yml defines the tag in the source code that we want to build the conda artefacts from.
1. Read module.yml's `source.version` to build the download URL of the tag we want to build from.
1. Read the downloaded recipe.yaml's `context.version`.
1. Compare the two versions, if they do not match then the build will fail.
1. The name of the conda artefacts will include this version.

!!! note "Version naming convention limitations"
    1. Versions cannot be branch names. It has to be a fixed point like a tag or a SHA not a moving branch.
    1. Conda artefacts cannot contain a `-` symbol. If the version is input as `1-0-1` we will rename this as `1_0_1` in the conda artefact name.
