## Reusable workflows

### `module-release.yml`

Bump a module using namespaced tags (e.g. `email/v1.2.3`) and generate
human-readable, git-cliff-style release notes via the Anthropic API. Modules
with no changes since their last tag are skipped.

#### Authentication: Workload Identity Federation (no secrets)

The workflow authenticates to Anthropic via
[Workload Identity Federation](https://platform.claude.com/docs/en/manage-claude/wif-providers/github-actions):
each run exchanges a short-lived GitHub OIDC token for an Anthropic access
token. **No API key or org secret is stored anywhere.**

One-time setup (Claude Console → Settings → Workload identity): a federation
issuer for `https://token.actions.githubusercontent.com`, a service account,
and a federation rule. The rule's `subject_prefix` decides which repos can
authenticate — scope it to the repos you want release notes for, e.g.
`repo:shepard-labs/go-clients:ref:refs/heads/main`, or `repo:shepard-labs/*`
with a `claims.ref` constraint for all org repos. Repos the rule doesn't
match simply fall back to plain commit-bullet notes; the release still
succeeds.

The WIF identifiers (rule/org/service-account/workspace IDs) live as plain
`env` values in the workflow — they are identifiers, not credentials.

#### Caller (multi-module monorepo)

```yaml
release:
  permissions:
    contents: write
    id-token: write
  uses: shepard-labs/.github/.github/workflows/module-release.yml@main
  with:
    module: 'email'
```

For a single-module repository, omit `module` or set it to `''` (the default)
to use plain `vX.Y.Z` tags:

```yaml
release:
  permissions:
    contents: write
    id-token: write
  uses: shepard-labs/.github/.github/workflows/module-release.yml@main
```

To override the default model (`claude-haiku-4-5`), set `ANTHROPIC_MODEL` as
an environment variable on the `Generate release notes` step, or edit
`scripts/generate-release-notes.sh`. The script also accepts a static
`ANTHROPIC_API_KEY` as a fallback auth method for local testing.
