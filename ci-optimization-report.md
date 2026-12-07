# CI optimization report

## Checklist

- [x] Read the repository guidance, README, workflow files, and CI entry points. Inventory the baseline using public Actions history.
- [x] Add and exercise a shared pull-request change detector.
- [x] Wire detection and shared dependency caching into Build, Cypress, Jest, and Knip.
- [x] Finish commit-message and spelling CI, deployment and reporter gates, and job limits.
- [x] Validate all workflows and local commands. Document change examples, savings, and owner actions.

## Original workflow inventory

Durations are medians of completed jobs from the public Actions API. The sample starts with [the latest 30 runs](https://api.github.com/repos/ubiquity/ts-template/actions/runs?per_page=30), with five recent successful job records each from the [Jest](https://api.github.com/repos/ubiquity/ts-template/actions/workflows/88277887/runs?per_page=10) and [Knip](https://api.github.com/repos/ubiquity/ts-template/actions/workflows/86669684/runs?per_page=10) workflow histories. Durations exclude queue time. The sample includes failed jobs where indicated.

| Workflow | Original triggers | Job / check | Runner | Verification or task | Typical runner time |
| --- | --- | --- | --- | --- | --- |
| `build.yml` | All pushes, pull requests, manual | `build` | Ubuntu 22.04 | Installs Bun dependencies, bundles JS and CSS with esbuild, uploads `static` for deployment | 20 s, 5 builds |
| `conventional-commits.yml` | All pushes | `Conventional Commits` | Ubuntu latest | Checks the latest commit message with the Ubiquity action | 24 s, 5 failed jobs |
| `cspell.yml` | All pushes | `Check for spelling errors` | Ubuntu latest | Installs CSpell and runs `format:cspell` across the checkout | 24 s, 5 jobs |
| `cypress-testing.yml` | Manual, every completed Build | `cypress-run` | Ubuntu latest | Builds and serves the checkout, runs browser tests, uploads failure artifacts. The default workflow-run checkout tested the default branch even when Build ran on a feature branch. | 33 s, 6 jobs |
| `deploy.yml` | Every completed Build | `Automatic Cloudflare Deploy` | Ubuntu 22.04 | On Build success, publishes the `static` artifact to Cloudflare Pages with the upstream branch and SHA | 10 s, 6 jobs, 5 failed |
| `jest-testing.yml` | Pull requests, manual | `testing` | Ubuntu latest | Runs Jest with coverage and publishes the dashboard in the job summary | 21 s, 5 successful jobs |
| `knip-reporter.yml` | Completed Knip runs whose conclusion is other than `success` | `knip-reporter` | Ubuntu latest | Downloads Knip output and reports it on the PR | 5 s, 1 failed job |
| `knip.yml` | Pull requests | `run-knip` | Ubuntu latest | Checks repository-wide unused files, exports and dependencies, with a JSON retry for reporting | 23 s, 5 successful jobs |
| `release-please.yml` | Push to `main`, manual | `release-please` | Ubuntu latest | Creates release PRs and publishes releases for `main`. GitHub lists this workflow as manually disabled. | Estimated 10–30 s from one API-based action, with no public runs |

There are no scheduled jobs or runner matrices. No local composite actions existed at baseline.

## Verification and deployment rules

- Build, Cypress, Jest, and Knip each call the same short `changes` job. It fetches Git history, compares each PR head to its merge base, and compares the previous and current SHAs on branch pushes. It uses NUL-delimited paths and treats a rename as removal plus addition. A missing commit or ambiguous merge base enables all checks. If the detector job itself fails, the dependent checks also run unless the workflow was cancelled.
- Documentation-only changes are recognized for `README.md`, `AGENTS.md`, this report, Markdown under `docs/`, the PR template, and `CODEOWNERS`. `tests/` and `jest.config.*` affect Jest and Knip. `cypress/` and `cypress.config.*` affect Cypress and Knip. Other paths run all four jobs. This includes application and static assets, build code, workflow files, local actions, manifests, lockfiles, runtime versions and shared configuration. If the template later adds a dependency across the Jest, Cypress, or documentation directories, update these rules with that dependency.
- The repository has one Jest suite and one Cypress spec. Each eligible run executes the full suite. Jest's import-based affected mode offers no useful split here and can miss an indirect input. Eligible pushes to `development` and manual runs use the full test commands. Cypress checks out the PR merge commit or the push SHA and retains its build, local server, browser test, and failure artifacts.
- Spelling and commit-message checks run directly on PRs and on pushes to `development` and tags. CSpell takes the intersection of changed files and the original `format:cspell` scope on ordinary PRs. It retains the original full command on pushes, workflow and configuration changes, and uncertain comparisons. Conventional Commits uses the original accepted types and Git-generated prefixes, checks the latest PR head or last push message, and needs neither an external clone nor a dependency install.
- There are no workflow-level PR path filters or draft exclusions. Each PR retains job results even when its expensive jobs are skipped. Branch CI cancels stale runs for the same ref and event. Feature branches with a PR use the PR event in place of a duplicate push run. For a branch without a PR, manual Build remains available for a preview and Cypress can be dispatched directly.
- Deploy still consumes the same `static` artifact and passes the same deployment inputs to Cloudflare. Failed Builds skip the deploy job before it starts. A successful workflow with a skipped build starts only the lightweight API guard. The guard requires a successful `build` job in the triggering run attempt before invoking Cloudflare. Deploy and Release Please have non-cancelling concurrency groups. Release Please retains its `main` target and existing disabled state.
- The shared Bun install caches downloads by OS, architecture, Bun version, and lockfile. Cypress caches its binary by OS, architecture, and lockfile. Each job still performs a frozen install and executes its check. Jobs that never launch Cypress skip its binary download. No build output, test result, or lint result is cached. Verification checkouts are shallow where history is unnecessary and do not persist Git credentials. Every runner job has a timeout.

## Example PRs

The `changes` jobs and Conventional Commits run in every example. The deployment guard column assumes Build finishes successfully. The Knip reporter runs only when Knip reports a workflow failure.

| PR change set | `build` | `cypress-run` | `testing` | `run-knip` | `Check for spelling errors` | `Automatic Cloudflare Deploy` | `knip-reporter` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Docs only, `docs/setup.md` | Skipped | Skipped | Skipped | Skipped | Changed documentation | API guard only | Skipped |
| Unit test area, `tests/main.test.ts` | Skipped | Skipped | Full Jest suite | Runs | Changed test file | API guard only | Runs on Knip workflow failure |
| Browser test area, `cypress/e2e/main.cy.ts` | Skipped | Full Cypress suite | Skipped | Runs | Changed spec | API guard only | Runs on Knip workflow failure |
| Application area, `src/main.ts` | Builds and uploads | Full Cypress suite | Full Jest suite | Runs | Changed source file | Deploys the new artifact | Runs on Knip workflow failure |
| Workflow file, `.github/workflows/build.yml` | Builds and uploads | Full Cypress suite | Full Jest suite | Runs | Original full scan | Deploys the new artifact | Runs on Knip workflow failure |

Release Please has no PR trigger in any example. A workflow file changes which checks run on the PR, while the release workflow continues to use its existing events.

## Local validation

- Official `actionlint` 1.7.12, invoked as `/tmp/ts-template-actionlint/actionlint -no-color`, exited 0 with no diagnostics across all 10 workflow files. PyYAML parsed all 10 workflows and both composite action definitions. ShellCheck passed for both local shell scripts.
- Temporary Git histories exercised the five example path sets, a docs PR diverged from a base that changed application code, a default-branch push, a lockfile change, a rename out of `src/`, and an unavailable push base. All produced the expected detector outputs.
- `bun install --frozen-lockfile` and `bun run build` passed. A fresh install with `CYPRESS_INSTALL_BINARY=0` left the Cypress binary cache empty and still built successfully.
- `NODE_ENV=test bun run test` passed one suite and one test with coverage. The Jest dashboard was generated. `bun run build`, `bun run start`, and `bun run cy:run` passed one Cypress spec and one test.
- `bun run format:cspell` checked 25 files with zero issues. The affected command checked only the changed documentation or source file, caught an intentional misspelling, and returned to the full scan for a workflow edit. Seven Conventional Commits event fixtures passed, including valid and invalid latest-message cases.
- `bun run knip` reported the pre-existing unused `tsx` development dependency and exited 1. The unchanged CI fallback `bun run knip-ci` produced valid JSON and exited 0 as before. The reporter's existing treatment of those findings is preserved.
- The public GitHub Jobs API returned the successful `build` job for a historical run attempt using the same endpoint and filter as the deploy guard. No live deployment, publication, or GitHub Actions run was started. `git diff --check` passed and changes are confined to the owned paths.

## Estimated savings and owner actions

These are estimates of runner time, based on the history above and assumed post-change times of 8 seconds each for detection, the commit-message job and an artifact guard, 15 seconds for spelling with warm downloads, and 12 seconds for a deploy including its guard. They exclude further savings from cancellation and cache hits on Build and test jobs.

| Scenario for one PR update | Estimated runner time saved | Estimated whole-job minutes saved if billed per started minute |
| --- | --- | --- |
| Same-repository docs-only PR | About 2.6 min, from 218 s to 63 s | 3 min |
| Same-repository unit-test-only PR | About 1.9 min, from 218 s to 107 s | 1 min |
| Same-repository application-code PR | About 0.9 min, from 218 s to 164 s | 1 additional min |
| Fork application-code PR | About 1 min additional, from 107 s to 164 s, with Cypress now testing the PR tree and spelling and commit-message checks added | 6 additional min |

The five feature-branch pushes in the public sample had no associated PR. At five comparable pushes per month, omitting their original five jobs saves about 9.3 runner-minutes. With two fork application-code PR updates per month, close to the recent PR rate, the net estimate is **7.4 runner-minutes saved per month**, or **13 whole-job minutes** under a per-job rounding model. The actual mix of changes and number of updates determine the savings. Standard GitHub-hosted runners on this public repository are free. [GitHub Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions)

### Owner actions

No check names were renamed. No branch protection, secrets, or release settings need changes. Use manual Build if you need a preview for a branch without a PR. Manual Cypress runs are available from the Cypress workflow.
