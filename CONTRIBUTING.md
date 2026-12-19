# Contributing to devctl

For a bug or feature idea, search the [issue tracker](https://github.com/mashateayoub/devctl/issues) for an existing discussion. For a bug, include the command, devctl version, expected result and actual result. Redact credentials and personal paths from output. Report vulnerabilities through the [security policy](SECURITY.md).

## Making a change

1. Fork the repository and create a branch from `main`.
2. Keep the change focused. For cleanup commands, preserve the default preview and require explicit action before deleting data.
3. If you change a flag or add a tool, update its `--help`, the dispatcher entries and the README examples as applicable.
4. Run `bash tests/smoke.sh` from the checkout. The suite creates a temporary home directory. Put regression fixtures there so contributors can run the checks without modifying their own files.
5. Open a pull request against `main`. Describe the user-visible change, link any related issue and list the checks you ran.

CI also checks Bash syntax and runs ShellCheck on tracked Bash scripts. See the [workflow](.github/workflows/ci.yml) for the exact commands.
