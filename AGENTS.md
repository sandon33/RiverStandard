# Instructions for contributors

[Project index](gameplan.md) · Revision 0.1 · Design proposal

Read the repository’s existing instructions first. Merge this guide into the project only after checking for conflicts. Preserve local changes.

1. Read [progress](docs/progress.md) and select the first unblocked row in [tasks](docs/development_tasks.md). Read only its domain specification and associated test.
2. Inspect the actual scene tree, project settings and version control diff. Treat proposed paths as suggestions. Reuse the existing conventions. Never open the only copy in an unverified engine version.
3. For logic changes read architecture and balancing. For presentation read assets, ui_ux or audio_vfx. For connections read mcp_setup. Keep generated imports separate from authored sources.
4. Implement the smallest testable change in scope. Avoid unrelated refactoring. Run the phase check plus the adjacent regression. Record build, seed, result and evidence path. A skipped check stays open.
5. Update progress and CHANGELOG. Write a reproduction in known_issues for failures. Leave a specific next task. Never mark planned work as shipped.
6. After completing and verifying each phase, commit all changes and push to `origin main` (`https://github.com/sandon33/RiverStandard.git`).

Documentation tasks do not authorize game implementation. Do not publish builds, replace source art or change editor integrations without the appropriate project authorization.
