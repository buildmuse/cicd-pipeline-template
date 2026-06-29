# Component 1 — Wiring branch protection

Branch protection is *part of* the pipeline. Without it, anyone can land code
that bypasses every other component. Wire it once, treat it as config.

## Apply via `gh` (one command, idempotent)

```bash
OWNER=buildmuse
REPO=cicd-pipeline-template

gh api -X PUT "repos/$OWNER/$REPO/branches/main/protection" \
  --input - <<'JSON'
{
  "required_status_checks": {
    "strict": true,
    "contexts": [
      "ci / build",
      "ci / test",
      "ci / scan",
      "ci / artifact",
      "pr-checks / fast"
    ]
  },
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "required_approving_review_count": 1,
    "require_code_owner_reviews": true,
    "dismiss_stale_reviews": true
  },
  "restrictions": null,
  "required_linear_history": true,
  "allow_force_pushes": false,
  "allow_deletions": false,
  "required_conversation_resolution": true
}
JSON
```

## Environments (for the manual gate in component 8)

Create GitHub Environments `staging` and `production`:

```bash
gh api -X PUT "repos/$OWNER/$REPO/environments/production" --input - <<'JSON'
{
  "wait_timer": 0,
  "reviewers": [{ "type": "User", "id": <YOUR_USER_ID> }],
  "deployment_branch_policy": { "protected_branches": true, "custom_branch_policies": false }
}
JSON
```

The `reviewers` array on the `production` environment is the manual approval —
the deploy pauses there until a human clicks "Approve."
