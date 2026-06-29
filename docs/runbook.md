# Rollback runbook

> "Make rollback as routine as deploy."

## When to roll back

- Component 10 (`verify`) job failed: 5xx > 1% or p95 > 500ms.
- A user-facing regression escalated within ~10 min of the rollout completing.
- A Flyway migration applied but the app crashes on the new schema (rare; this is why migrations must be backward-compatible).

## How

### Fast path — re-deploy the previous SHA

```bash
PREV_SHA=$(gh run list --workflow cd-production.yml --status success \
  --limit 2 --json headSha -q '.[1].headSha')

gh workflow run cd-production.yml -f sha="$PREV_SHA"
```

Because we promote the **same artifact**, rollback is just another deploy of the SHA that was previously green. No rebuild. No surprises.

### If a migration is implicated

Backward-compatible migrations let the previous container keep running against the new schema. If you broke that rule:

1. Stop the rollout (`aws deploy stop-deployment`).
2. Decide: roll forward with a fix migration, or roll back the schema with a *new* `V<n+1>__revert.sql`. Never delete or edit a Flyway file in place.

## What we don't do

- We do not "rebuild and redeploy fast" under pressure — that's how you lose the artifact provenance that makes rollback safe in the first place.
- We do not skip `verify`. If signals don't agree, the deploy isn't done.
