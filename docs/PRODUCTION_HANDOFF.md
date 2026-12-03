# Production and development handoff

**Application:** Develop with Raman  
**Production URL:** https://ramans.pages.dev  
**Repository:** https://github.com/ramanmanoharsingh/portfolio  
**Production branch:** `main`  
**Cloudflare Pages project:** `ramans`  
**Pages root:** `develop-with-raman/`  
**Stack:** static HTML, CSS and vanilla JavaScript; Supabase Auth, PostgreSQL and Storage where configured

## Current release

- Release commit: `0494fe7c6e91fbf2927a6d0cd531fb19e190ea5c`
- GitHub Actions portal validation: passed for this commit.
- Cloudflare Pages production deployment: succeeded for this commit.
- Static site build: no framework build step; Pages publishes `develop-with-raman/`.
- Database migrations or live data changes: none performed as part of this release.
- Homepage project-detail action: uses the same `top-action` class as the Sign in control, so font, weight, size, border, and responsive padding are shared.

The GitHub and Cloudflare checks confirm static validation and deployment. They do not replace real browser journeys or database authorization tests. The site owner has reported completing functional testing of the main user flows.

## Local development

From the repository root, serve the static site:

```bash
python3 -m http.server 4173 --directory develop-with-raman
```

Then open `http://localhost:4173`.

This is a static preview only. OAuth callbacks will not work on localhost unless the exact local callback URL is intentionally added to the Supabase redirect allow-list and the provider configuration. Do not add broad wildcard redirects.

## Automated checks

Run the same core checks used by the repository workflow:

```bash
find develop-with-raman -type f -name '*.js' -print0 | while IFS= read -r -d '' file; do
  node --check "$file" || exit 1
done
python3 scripts/ui-audit.py
```

GitHub Actions runs the portal validation workflow on pushes to `main`. Check the latest run before considering a code release validated.

## Deployment

Cloudflare Pages is connected to this repository and deploys the `main` branch. Its configured destination is `develop-with-raman/`; the current static build command is `exit 0`.

1. Make a focused, reviewed change directly on `main` (the current maintenance preference).
2. Wait for the GitHub portal-validation workflow.
3. Confirm Cloudflare Pages deployed the exact same commit to the production environment.
4. Check the canonical production URL and the relevant browser journeys.
5. If a release needs reverting, use a focused revert commit. Do not force-push or rewrite shared history.

## Application architecture and safety boundaries

- Public pages and static route rewrites live in `develop-with-raman/`.
- Shared Supabase initialization and auth/session helpers are separate JavaScript files in that directory.
- Client and administrator workspaces have separate route shells and role-aware data loading.
- Keep authorization in database RLS and trusted database functions. Frontend route guards and hidden buttons are usability controls, not security boundaries.
- Preserve existing Supabase users, profiles, projects, enquiries, proposals, messages, files and all other records.
- Do not run initial setup SQL against the live project, drop tables, or reset the database.
- Keep service-role keys, database credentials and OAuth client secrets out of frontend files and Git. The browser may use only the project's public publishable/anon key.

## Supabase review status (3 December 2026)

The connected Supabase project is active and healthy. The latest security advisor run reported **no critical findings**, but it did report warnings that must remain visible to future maintainers:

- 21 anonymous-access-policy findings. Several policies intentionally allow narrowly scoped public enquiry/feedback/question inserts or published-content reads; the rest need policy-by-policy review with the anonymous-auth model in mind. Do not bulk-remove policies to silence the advisor.
- Four `SECURITY DEFINER` functions are executable by the `authenticated` role. Their current definitions were inspected: the administrator functions call the private admin predicate, and pending-project attachment requires the signed-in user's confirmed email. The private admin predicate checks the current auth UID against the administrator profile and uses an empty search path. Keep these guards intact and re-review them if the functions change.
- Leaked-password protection is disabled in Supabase Auth. Enable it in the Supabase Auth settings when appropriate, then test signup and password-reset flows.
- Performance advisors report overlapping permissive policies and unused indexes. Do not remove policies or indexes without reviewing the query patterns and access model first.

The advisor warnings are not proof of a data leak, but neither are they a security certification. Before onboarding real client-confidential work, verify that anonymous visitors, two separate client accounts, and an administrator each see only the records intended for their role. Use test accounts and non-sensitive test data.

## Release test checklist

- [ ] Anonymous enquiry submission and confirmation
- [ ] Email/password and configured OAuth sign-in; callback and session restoration
- [ ] Client A cannot access Client B's projects, requests, messages, deliverables or invoices
- [ ] Administrator-only actions reject ordinary clients
- [ ] Sign-out clears the active session and returns to the public homepage
- [ ] Project detail dialog works by pointer and keyboard
- [ ] Desktop and mobile navigation, account controls and dashboard layouts
- [ ] No browser console errors or failed required network requests
- [ ] Cloudflare production deployment matches the latest validated `main` commit

## Change discipline

Keep changes small and reversible. Inspect references before removing files. Avoid introducing frameworks or dependencies for this static site without a clear requirement. Any database change must be an additive, reviewed migration with a clear ownership/RLS impact assessment and a recovery plan.
