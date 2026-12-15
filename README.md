# KDB-X Community modules

KDB-X Community Modules provides a central route for discovering and installing modules created by the KDB-X community.

Contributors keep their source code in their own GitHub repositories and remain responsible for maintaining it. This repository holds the metadata and build instructions KX needs to package each module, publish it to the [KX community Conda channel](https://anaconda.org/channels/kx-community), and include it in the [KDB-X modules index](https://developer.kx.com/products/kdb-x#modules).

## Why contribute?

You build and maintain the module. KX helps developers discover, install, and use it.

KX will:

- **Build and publish your module to the KX community Conda channel**, giving users a consistent, versioned way to access it without requiring you to operate your own package channel.
- **Make it installable through [qmamba](https://github.com/KxSystems/qmamba)**, reducing the manual work required to install the module and its dependencies.
- **Include it in the KDB-X modules index**, helping more KDB-X developers discover your work.

You retain ownership of the source code and continue to develop and maintain the module in your own repository.

## Find out more

- [Browse KDB-X modules](https://developer.kx.com/products/kdb-x#modules)
- [Learn how community modules work and how to contribute](docs/overview.md)
- [Read the contributors guide](CONTRIBUTORS.md)
- [Start a new module with the KDB-X module template](https://github.com/KxSystems/module-template)
- [Learn about qmamba](https://github.com/KxSystems/qmamba)
