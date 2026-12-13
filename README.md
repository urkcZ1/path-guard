# path-guard

Deduplicates PATH entries, drops empty segments, and reports directories that do not exist. Settings live in `config/path-guard.toml`; command-line flags override them.

```sh
./path-guard.sh --config config/path-guard.toml
```

The command prints an `export PATH=...` line for a `.profile` snippet. Use `--raw` for the bare value. With `--strict`, the command exits 3 when a non-ignored directory is missing.
Review the generated export before adding it to a shell profile.
