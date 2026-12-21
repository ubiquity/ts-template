# Canonical style reference

## Type-aware linting programs

Type-aware ESLint setups lint against a TypeScript program selected by
`parserOptions.project`. That program must include every file ESLint
checks; a file outside the program produces a not-included error instead
of lint results.

For targets that include JSX written in JavaScript (`.jsx` files), the
lint-only program must enable JavaScript inputs:

- Set `"allowJs": true` in the lint TSConfig. Without it, TypeScript
  excludes `.jsx` files from the program even when they match `include`
  and a JSX compiler option is set.
- Set the JSX compiler option the project uses (for example
  `"jsx": "preserve"` or `"jsx": "react-jsx"`) so `.jsx` syntax parses.
- `checkJs` is optional: enable it only when the project wants type
  errors surfaced inside JavaScript files. Project inclusion does not
  require it.
- Confirm coverage with a `.jsx` fixture: the file appears in
  `tsc -p <lint-tsconfig> --listFilesOnly` output and lints without a
  not-included error.

See `deno.md` in this directory for the worked lint-only TSConfig
example.
