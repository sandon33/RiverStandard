# Build, distribution and maintenance

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Source and builds

Use small reviewed branches from the stable development branch. Keep authored sources and import settings under version control. Exclude generated caches, credentials and local saves. Store large source assets with a team-approved binary workflow. Tag the engine version, templates, content revision and save schema for each candidate.

On a clean checkout validate content IDs, import assets, run simulation fixtures, export the intended desktop preset and launch from a directory without developer tools. Include all required licenses. Keep a ledger with asset ID, author, source, permitted uses, attribution, modification date and proof location.

## Candidate checklist

- [ ] Launch offline with a fresh profile, choose settings and finish the tutorial.
- [ ] Complete skirmish, save, exit, restart and load. Confirm keyboard remaps persist.
- [ ] Test 720p and 1080p, muted audio and long translated strings.
- [ ] Check packaging excludes editor-only sources, debug overlays and personal paths.
- [ ] Archive build, export log, test summary, known issues and rollback copy.
- [ ] Verify the previous release against a backup save before distributing an update.

For a failed patch, preserve affected saves, restore the earlier build and matching backup profile, reproduce the failure and add a migration fixture. Do not overwrite newer saves during rollback. Keep public distribution separate from local packaging.

After launch prioritize data loss and crash reports, then pathing and balance. Evaluate a data-only scenario editor before script mods. Validate IDs, map reachability and objective completion before accepting custom scenarios.
