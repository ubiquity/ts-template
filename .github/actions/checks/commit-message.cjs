const { readFileSync } = require("node:fs");
const { execFileSync } = require("node:child_process");

const event = JSON.parse(readFileSync(process.env.GITHUB_EVENT_PATH, "utf8"));
const message = event.pull_request
  ? execFileSync("git", ["log", "-1", "--format=%B"], { encoding: "utf8" })
  : event.commits?.at(-1)?.message;

if (message === undefined) {
  console.log("No commits to check.");
  process.exit(0);
}

// Match the previous Ubiquity action's latest-commit types and Git-generated prefixes.
const gitPrefixes = ["Merge ", "Revert ", "Update ", "Initial commit"];
const types = ["feat", "fix", "docs", "style", "refactor", "test", "build", "perf", "ci", "chore", "revert", "merge", "update", "wip"];
const type = message.split(":", 1)[0].toLowerCase().replace(/\(\S*?\)/, "").replace(/[^a-z]/g, "");

if (gitPrefixes.some((prefix) => message.startsWith(prefix)) || types.includes(type)) {
  console.log("The latest commit follows the Conventional Commits check.");
} else {
  console.error("The latest commit fails the Conventional Commits check.");
  process.exitCode = 1;
}
