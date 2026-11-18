# Overview

This is a central location to host KDB-X community modules so that they can be used with our KDB-X package manager [qmamba](https://github.com/KxSystems/qmamba). 

The community can write a module and KX will build and deploy the artefacts to the KX community conda channel on [anaconda.org](https://anaconda.org/channels/kx-community).

This will be a community driven initiative with modules contributed by the community, reviewed and approved by the community and hosted by KX.

Community means that the modules are created by external contributors and not maintained by [KX](https://kx.com/).

We are piloting this with modules contributed by [Data Intellect](https://github.com/DataIntellectTech/kdbx-modules) and long time q developer [Andras Dotsch](https://github.com/adotsch/kdb-x).


## How do I contribute a module to the community? 

1. Write the module in your own repo first

Write the module in your own GitHub project, as normal. This repo never holds your source code, only a pointer to it. KX has a [module-template](https://github.com/KxSystems/module-template) which can serve as a starting point. It includes a template showing how github-actions can be used to test your module's APIs in your own repo.

2. Module recipe 

A recipe is required to publish a module here (`build.recipe` in `module.yml`). If you're not familiar with conda, someone else (e.g. a different contributor) can write it for you. If you only want to share the module via GitHub, you don't need to submit it here. See the existing modules under `modules/` for examples, and [recipe.md](recipe.md) for details.

3. `module.yml`

The meta data about the module is included in the module.yml file. More on the fields involved [here](module-yml.md)

The type of information being captured includes:

- module name
- description of the module 
- [version](version.md)
- maintainer
- license type
- source repository

4. Get source.version right 

This is an important field. `source.version` becomes the conda package's version number and also equates to the exact git ref the build checks out in the source repo. More on this [here](version.md)

5. Build Instuction

You need to add a build step to the file `.github/workflows/build.yml`. Look at existing entries for a template


6. Review and merge

A list of approvers (internal and external to KX) reviews PRs. `.github/CODEOWNERS` routes review of `modules/<name>/**` to that module's own maintainer (e.g. `@adotsch` for `modules/q-dot/**`).

7. What happens after merge

Once merged, the CI (github actions) builds and publishes the conda artifact to the KX community channel. Separately, your module's metadata also appears on the [KDB-X modules index page](https://developer.kx.com/products/kdb-x#modules) populated straight from module.yml. 


## What makes a good module?

The aim is to have the community drive the development of modules with KX hosting these modules so they can be easily downloaded.

KX has created a [module-template](https://github.com/KxSystems/module-template) which acts as a starting point and includes the pages we believe should be included

Beyond the required fields, other points to be aware of:

- Tag your releases. A SHA pin works, but a tag is far better for users wanting to inspect what code they're running.
- Include a reference.md in your source repo.
- The name should reflect its purpose.
- Include tests in your source repo, ideally using KX's github-actions and the unit-test module. This gives confidence to the approver but also end-users

## Validating

You can check the validity of your `module.yml` file with these scripts. 

The list of fields relevant to a `module.yml` is listed on the [`module-yml.md`](module-yml.md) page.

The validation script will verify you have all of the required fields.


```bash
python3 scripts/validate_schema.py                              # every modules/*/module.yml
python3 scripts/validate_schema.py modules/di-timer/module.yml   # just one
```

## Building

The script to build requires [micromamba](https://mamba.readthedocs.io/en/latest/) to be installed on your machine.

We have a [wiki](https://github.com/KxSystems/qmamba/wiki/Build) which goes into more details on the steps involved to install micromamba, build a conda package and how you can host a channel on your machine

```bash
micromamba activate build
bash scripts/build_all.sh              # every module
bash scripts/build_all.sh di-timer      # just one, by directory name
```

## Installing

To download a community module using qmamba
```q
qmamba:use`kx.qmamba;
qmamba.create"community";
qmamba.activate"community";
qmamba.install ([SPECS:enlist"di-timer";CHANNEL:enlist"kx-community"]);
tm:use`di.timer;
```

## Security considerations for using community modules

!!! warning "Security"
    Community modules are contributed by third parties. They are not written, audited, or maintained by members of KX Systems. They can run with the same privileges as KDB-X itself, including access to your data, filesystem, and network. Install and load community modules only if you trust their author and source.


## Issue reporting

- For issues such as bugs or security vulnerabilities issues should be raised against the relevant Github repository where the source code lives
- KX will not be scanning for vulnerabilities. We would encourage the community to be proactive in reporting issues.
