# Contributing to devctl

For a bug or feature idea, search the [issue tracker](https://github.com/mashateayoub/devctl/issues) for an existing discussion. For a bug, include the command, devctl version, expected result and actual result. Redact credentials and personal paths from output. Report vulnerabilities through the [security policy](SECURITY.md).

## Making a change

1. Fork the repository and create a branch from `main`.
2. Keep the change focused. For cleanup commands, preserve the default preview and require explicit action before deleting data.
3. If you change a flag or add a tool, update its `--help`, the dispatcher entries and the README examples as applicable.
4. Run `bash tests/smoke.sh` from the checkout. The suite creates a temporary home directory. Put regression fixtures there so contributors can run the checks without modifying their own files.
5. Open a pull request against `main`. Describe the user-visible change, link any related issue and list the checks you ran.

CI also checks Bash syntax and runs ShellCheck on tracked Bash scripts. See the [workflow](.github/workflows/ci.yml) for the exact commands.

## Release strategy

devctl uses [Semantic Versioning](https://semver.org/) and tags releases as `vMAJOR.MINOR.PATCH`. Choose the bump based on how the release affects existing users.

| Bump | Use it for | Example |
| --- | --- | --- |
| Patch | A backward-compatible fix or documentation correction | `v1.0.0` → `v1.0.1` for restoring the documented cleanup behavior |
| Minor | Backward-compatible features or deprecations | `v1.0.1` → `v1.1.0` for adding a command while keeping existing commands working |
| Major | A breaking change to the public CLI | `v1.1.0` → `v2.0.0` for removing a supported flag or changing an exit code callers rely on |

Treat documented command names, aliases, flags, defaults, exit codes and machine-readable output as public interfaces. When a release includes several kinds of changes, use the highest applicable bump.

### Publishing a release

1. Merge the changes into `main` and choose the version based on the changes since the last release tag.
2. Update `DEVCTL_VERSION` in [devctl](devctl) and the expected version in [the smoke suite](tests/smoke.sh).
3. Verify the release commit with `./devctl --version`, `bash tests/smoke.sh`, and the syntax and ShellCheck commands in [CI](.github/workflows/ci.yml). Run CI on the release commit and record any checks that could not run.
4. Tag that exact commit on `main` and publish a [GitHub release](https://github.com/mashateayoub/devctl/releases). Summarize user-visible changes, link the relevant pull requests, and include migration steps for breaking changes.

Once a version is published, keep its tag fixed. Publish a new version for follow-up fixes.
