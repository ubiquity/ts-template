# Deno and lint-only TypeScript programs

## Lint-only TSConfig for ESLint `parserOptions.project`

Type-aware ESLint rules lint against a TypeScript program selected by
`parserOptions.project`. That program must contain every file ESLint
checks; a file outside the program produces a not-included parsing error
instead of lint results. Point `parserOptions.project` at a lint-only
TSConfig that includes every linted file:

```jsonc
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "Bundler",
    "strict": true,
    "noEmit": true,
    "skipLibCheck": true,
  },
  "include": ["src/**/*.ts", "src/**/*.tsx"],
}
```

## Covering JSX (`.jsx`) files

TypeScript excludes `.jsx` files from a program unless JavaScript inputs
are enabled. Adding `.jsx` to `include` and setting a JSX compiler option
is not enough: without `allowJs`, the files never enter the program, and
ESLint reports that they are not included in the lint project (surfacing
as `error TS18003: No inputs were found in config file ...`) instead of
checking them.

When the lint target contains `.jsx` files, the lint-only TSConfig must
enable JavaScript inputs alongside the JSX option:

```jsonc
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "Bundler",
    "strict": true,
    "noEmit": true,
    "skipLibCheck": true,
    "allowJs": true,
    "jsx": "preserve",
  },
  "include": ["src/**/*.ts", "src/**/*.tsx", "src/**/*.jsx"],
}
```

Notes:

- `allowJs: true` is what admits `.jsx` (and `.js`) files into the
  program. It is required for ESLint project inclusion; the JSX option
  alone does not admit them.
- Keep the JSX option (`"jsx": "preserve"` above, or the project's
  runtime equivalent such as `"jsx": "react-jsx"`) so `.jsx` syntax
  parses as JSX rather than failing as invalid JavaScript.
- `checkJs` stays off unless the project also wants type errors reported
  inside JavaScript files. It is not required for project inclusion, and
  enabling it can surface unrelated errors in existing `.js`/`.jsx`
  sources.
- The same applies to plain `.js` files covered by type-aware rules:
  they also need `allowJs: true` to enter the lint program.

## Verify coverage

With a real `.jsx` fixture in the lint target:

1. `tsc -p tsconfig.lint.json --listFilesOnly` lists the `.jsx` file.
2. ESLint with `parserOptions.project` pointing at the lint TSConfig
   lints the `.jsx` file with no not-included / TS18003 parsing error.

If either check fails, confirm `allowJs: true` is set in the lint
TSConfig (not only in the build TSConfig) and that the `include` globs
match the `.jsx` paths.
