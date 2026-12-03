# AI Platform Engineering

A local platform engineering project using OrbStack Kubernetes, Gitea, Argo CD, and
spec-driven development. The article review inbox is currently in the planning stage;
the application has not been implemented yet.

## Local setup

Install [mise](https://mise.jdx.dev/getting-started.html), then from the repository root:

```sh
mise install
mise exec -- pre-commit install
```

The [mise configuration](./mise.toml) manages Kubernetes tools, Python, uv, Score,
pre-commit, and Gitleaks. Some tools use `latest`; the pre-commit and Gitleaks versions
are pinned. Install the Git hook once per checkout and ensure `mise` is on your Git
client's PATH, including when committing from a GUI.

With OrbStack Kubernetes enabled, check the local toolchain and cluster with:

```sh
mise run status
```

## Git safety checks

The local pre-commit hook scans staged changes for secrets, merge-conflict markers, and
oversized new files. Run the checks manually with:

```sh
mise exec -- pre-commit run --all-files
```

The secret scan checks staged changes even when `--all-files` is used. Hooks can be
bypassed and cannot detect every secret; never commit credentials. `.env.local` is
gitignored and is not loaded by mise unless explicitly enabled.

## Project documentation

- [Project plan](./PROJECT_PLAN.md)
- [Article inbox specification](./specs/001-article-review-inbox/spec.md)
- [Implementation plan](./specs/001-article-review-inbox/plan.md)
- [Validation guide](./specs/001-article-review-inbox/quickstart.md)
- [Constitution](./.specify/memory/constitution.md)
