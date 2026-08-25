## Reusable workflows

### `module-release.yml`

Bump a module using namespaced tags (e.g. `email/v1.2.3`) and generate human-readable release notes.

```yaml
release:
  permissions:
    contents: write
    models: read
  uses: shepard-labs/.github/.github/workflows/module-release.yml@main
  with:
    module: 'email'
```

For a single-module repository, omit `module` or set it to `''` (the default) to use plain `vX.Y.Z` tags.

```yaml
release:
  permissions:
    contents: write
    models: read
  uses: shepard-labs/.github/.github/workflows/module-release.yml@main
```
