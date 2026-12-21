# Deno and lint-only TypeScript programs

## Lint-only TSConfig for ESLint `parserOptions.project`

When ESLint uses type-aware rules, point `parserOptions.project` at a
lint-only TSConfig that includes every file ESLint will lint. A minimal
lint-only program looks like:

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
is not enough: without `allowJs`, the files are not part of the program,
and ESLint reports that they are not included in the lint project instead
of checking them.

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
  program. `checkJs` stays off unless the project also wants type errors
  reported inside JavaScript files; it is not required for ESLint project
  inclusion.
- Keep the JSX option (`"jsx": "preserve"` above, or the project's
  runtime equivalent such as `"jsx": "react-jsx"`) so `.jsx` syntax
  parses as JSX rather than failing as invalid JavaScript.
- Verify with a real `.jsx` fixture: `tsc -p tsconfig.lint.json
  --listFilesOnly` should list the `.jsx` file, and ESLint with
  `parserOptions.project` pointing at the lint TSConfig should lint it
  without a not-included error.
