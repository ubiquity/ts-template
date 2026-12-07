# CI optimization report

## Checklist

- [x] Read the repository guidance, README, workflow files, and CI entry points. Inventory the baseline using public Actions history.
- [x] Add a shared pull-request change detector. Exercise it during validation.
- [x] Wire detection and shared dependency caching into Build, Cypress, Jest, and Knip.
- [x] Finish commit-message and spelling CI, deployment and reporter gates, and job limits.
- [ ] Validate all workflows and local commands. Document change examples, savings, and owner actions.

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
