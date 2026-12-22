# ObiLabs shared vocabulary

Helios, Aegis and MTP describe many of the same things: people, managers,
departments, groups, roles, licences, the audit log. Each product grew its own
words for them, so the same idea ended up with three names and the same word
ended up meaning three different things. That drift is costly. A field that
means "sign-in accounts" in one product and "everyone in the directory" in
another gives a wrong number on a shared dashboard, and nobody notices.

The rule from now on:

- **One name per idea, in every product, from the database up.** The table
  column, the API field and the screen label use the same words. The screen
  word is the column word.
- **Check this file before you create** a table, column, API field or screen
  idea. If the idea is here, use its name. If it is not, add a row in the same
  pull request.
- **Data before screens.** A rename lands in the database and the API first;
  the screen follows.
- **CI refuses replaced names.** [`vocabulary/replaced-names.txt`](vocabulary/replaced-names.txt)
  lists every old name, and [`tooling/check-vocabulary.sh`](tooling/check-vocabulary.sh)
  fails a repository that still uses one (see *The check* below).
- **Settled at v1.0.0.** Until the first release, renames carry nothing over.
  After it, a rename needs a migration and a deprecation, so get the name right
  now.

**One shared core.** The shared core will become one package, `@obilabs/core`,
used by both products. It covers people, accounts, departments, job titles,
locations, groups, roles and permissions, the audit log, API keys, settings and
feature flags. The package uses the names on this page.

**APIs.** Every API lives under `/api/v1` and uses snake_case field names, like
the database. That covers external, MTP-facing and each product's own frontend
API. Plain English wins. Foreign keys are `<thing>_id`.

## The vocabulary

| Idea | Meaning | Database | API field | Screen label | Replaces |
|---|---|---|---|---|---|
| Organization | The one company an install serves | `organizations`, `organization_id` | `organization_id` | Organization | `tenant`, `tenant_id` |
| Person | A human the organization knows about | `people`, `person_id` | `person_id`, at `/api/v1/people` | People / Person | `organization_users`; `contacts` as the all-people table; "user" for a directory person |
| Person type | Whether the person works here | `people.person_type`: `staff` or `contact` | `person_type` | Staff, Guests, Contacts | `contact_type`, `user_type`, `is_guest`; values `employee`, `local`, `guest`, `external`, `client` |
| Contact | A person outside the organization, linked to a company. A contact with a guest account is shown as Guest | `person_type = 'contact'` + `company_id`. The company's type says customer, vendor or partner: `companies.company_type` | `company_id`, `company_type` | Contact; Guest for a contact with a guest account | "external person"; "guest" as a person type |
| Account | A person's sign-in. A person has one or none | `accounts`, `account_id` (`person_id` on the account). The sign-in library's user model maps here | `account_id`, at `/api/v1/accounts` | Account | `users` (Aegis sign-in table), the library's `"user"` table, "user" for a sign-in |
| Sign-in library tables | The library's own records | `auth_accounts`, `auth_sessions`, `auth_verifications`, `two_factor`, `passkeys`. Each points at its account with `account_id`; the library's own `accountId` (the provider's id) is `provider_account_id` | (library) | (none) | Aegis `account`, `session`, `verification`, `"twoFactor"`, `passkey`; `user_sessions` |
| Account state | Whether an account can sign in | `accounts.status`: `invited`, `active`, `suspended`, `locked`, `deleted` | `status` | Invited, Active, Suspended, Locked, Deleted | `disabled`, `blocked`, `banned`, `inactive`, `staged`, `pending`; `is_active` on a person or account |
| Invited | Created, never signed in. Clears on first sign-in | `status = 'invited'` | `status` | Invited | `staged`, `pending` |
| Suspended | An admin stopped sign-in. Needs a reason; may have an end date. Google's "archived" is a flag on a suspended account | `suspended_at`, `suspended_by`, `suspended_reason`, `suspended_until`, `is_archived` | same | Suspended; "Suspended (archived)" | `disabled_at`, `disabled_reason`, `blocked_at`, `blocked_by`, `blocked_reason`, `banned`, `banReason`, `banExpires` |
| Locked | The system stopped sign-in (failed attempts, expired password). Clears itself, or an admin clears it | `locked_at`, `locked_reason`, `locked_until` | same | Locked | "locked out" |
| Deleted | Soft-deleted. Kept in history and restorable for a set time | `deleted_at`, `deleted_by`, `deleted_reason`, `restored_at`, `restored_by` | same | Deleted. In history: "Jane Smith (deleted)" | `is_deleted`, `delete_reason`, `deleted_by_user_id`, `restored_by_user_id`, "Former" |
| Erase | An action, not a state: blank a deleted person's personal fields | audit action `person.erase`; `erase_person(person_id, erased_by)` in `@obilabs/core`; `people.erased_at`, `people.erased_by` record that it happened | `erased_at`, `erased_by` | In history after erasure: "Deleted user" | "purge" as a state |
| Reports to | The person someone reports to (their manager) | `reports_to_id` | `reports_to_id`, `reports_to_name` | Reports to | `reporting_manager_id`, `reportingManagerId`, `manager_id`, `managerId` (when they mean this), "Reporting manager" |
| Manager | Prose word for the person someone reports to, as in "Manager approves". **Never** a role or permission name | (the person in `reports_to_id`) | approval value `manager` | Manager (in sentences and approval choices) | role value `manager` |
| Department | The team or unit a person belongs to | `departments`, `department_id`; `departments.parent_id` | `department_id`, `department_name` | Department | `department_legacy`, free-text `department`, `parent_department_id` |
| Department head | The person who leads a department | `departments.head_id` | `head_id`, `head_name` | Department head | `head_contact_id`, "Head" |
| Job title | What a person's job is called. Google and Microsoft 365 sync matches the text to an entry and creates one if it is missing | `job_titles` (`name`), `job_title_id` | `job_title_id`, `job_title_name` | Job title | free-text `job_title`, `title` on a person, `job_titles.title`, `jobTitle`, "Title" |
| Employment type | Full-time, part-time, contractor and so on | `employment_types` (`name`), `employment_type_id` | `employment_type_id`, `employment_type_name` | Employment type | `employee_type` |
| Cost center | The budget a person or department is charged to | `cost_centers` (`name`), `cost_center_id` | `cost_center_id`, `cost_center_name` | Cost center | free-text `cost_center` |
| Location | A place, held as one tree: country, region, city, site | `locations` (`name`, `type`: `country`, `region`, `city`, `site`; `parent_id`). A site also has `address_line1`, `address_line2`, `postal_code`. Organization and company addresses are a `location_id` pointing at a site, never their own address columns | `location_id`, `location_name` | Location | `office_locations`, free-text `location`, `state`, `state_province`, `zip`, "Office" |
| Work phone, mobile phone | A person's phone numbers | `work_phone`, `mobile_phone` | `work_phone`, `mobile_phone` | Work phone, Mobile phone | `phone`, `mobile` on a person |
| Photo | A person's picture | `photo_url` | `photo_url` | Photo | `avatar_url` |
| Employee ID, start and end date | HR identifiers and dates | `employee_id`, `start_date`, `end_date` | same | Employee ID, Start date, End date | (already shared) |
| Archived | Kept but out of use. Content only (templates, articles); for accounts see Suspended | `status = 'archived'` | `status` | Archived | (none) |
| Created, updated | Row timestamps and author | `created_at`, `updated_at`, `created_by` | same | Created, Updated | `"timestamp"` in the audit log |
| Last sign-in | When the account last signed in | `last_sign_in_at` | `last_sign_in_at` | Last sign-in | `last_login`, `last_login_at`, `portal_last_login` |
| Group | A named set of people, staff and contacts | `groups`, `group_members`, `group_id` | `group_id` | Groups | `access_groups`, `access_group_members`, `dynamic_groups`, `dynamic_group_members`, `user_groups`, `user_group_memberships`, `contact_groups`, `contact_group_members` |
| Membership type | How a group gets its members | `groups.membership_type`: `assigned` or `dynamic`; `group_members.membership_source`: `assigned`, `dynamic` or `synced` (copied by a sync from Google Workspace or Microsoft 365; only in a group with an `external_source`, core 0.6.0); `rule_logic`, `refresh_interval_minutes`, `last_evaluated_at` | same | Assigned group, Dynamic group | `manual`, `static`, `rule_based`, "Rule-based group", `refresh_interval`, `last_rule_evaluation` |
| Group rule | One condition of a dynamic group | `group_rules` (`field`, `operator`, `value`) | same | Rule | `dynamic_group_rules`, `field_name` |
| Role | A named set of permissions. An admin grants it; it is never self-served | `roles` (`name`, `is_built_in`), `role_permissions` (`role_id`, `permission`), `account_roles` (`account_id`, `role_id`, `granted_by`, `granted_at`) | `role_id`, `permissions`, `granted_by`, `granted_at` | Role | `user_roles`, `user_roles.permissions`, `role` text on a person, "capabilities" |
| Built-in roles | The roles every install starts with. Admins add custom roles | `owner`, `admin`, `technician`, `reader`, `member` | same | Owner, Admin, Technician, Reader, Member | `manager` and `people_editor` roles, "System Admin", "End user" |
| Permission | One thing a role or an API key allows. Role permissions and API key scopes are the same list, with the verbs `read`, `write`, `delete`. Shared names where the idea is shared | `<thing>:<verb>` (e.g. `people:read`, `people:write`, `groups:write`, `settings:write`); `admin:full` the one wildcard. One list per product | `permissions` (role), `scopes` (key): same names | Permissions | capability names (`triage`, `user_management`, …), `hasCapability`, `requireCapability`; the verbs `edit`, `manage`, `view`; `read:users`-style names |
| Permission names | The names in the lists, held in `@obilabs/core` (`PERMISSIONS`). Each core thing has `read`, `write` and `delete` unless noted | Shared: `admin:full`, `organization:read`/`write`, `people:*`, `accounts:*`, `companies:*`, `departments:*`, `job_titles:*`, `employment_types:*`, `cost_centers:*`, `locations:*`, `groups:*`, `roles:*`, `audit:read`, `api_keys:*`, `settings:read`/`write` (settings and feature flags), `ai:write` (use the AI assistant), `passwords:write` (reset a password, set an initial password, send a setup link; core 0.6.0). Aegis adds `tickets:*`, `kb:*`, `assets:*`, `credentials:*` (the credential vault), `services:*`, `licenses:*` (`licenses:read` includes everyone's license costs), `documents:*`, `requests:*`, `reports:read` (core 0.2.0). Which tickets a role sees (own, team, all) is an Aegis role setting, not a permission. Helios adds `people:offboard`, `sync:read`/`write`, `mtp:read` (the summary MTP polls), `training:read`, `training:write`, and from core 0.6.0 `signatures:*`, `lifecycle:read`/`write`, `security:read`/`write`, `platform_licenses:read`/`write`, `mail_forwarding:write` (forwarding and auto-replies), `mail_delegates:write`, `mail_messages:read`/`delete` (search and remove mail across mailboxes), `data_transfers:write`, `impersonation:write` (act as a user through the platform). Sensitive actions are ordinary grantable permissions listed in `SENSITIVE_PERMISSIONS`, so a custom role can hold them; bulk actions need the permission of the action they perform | same | (shown as written) | `ai:chat`, `mtp:poll`, `write:training-completions`, `users:*`, `contacts:*` |
| Asset | A device or piece of hardware the organization tracks. Aegis owns assets | `assets`, `asset_id` | `asset_id` | Assets | Helios `assets`, `user_assets` |
| Service | Software or a service the organization runs or pays for | `services`, `service_id` | `service_id` | Services | "Applications" for a service |
| Connected app | A third-party app that people have granted access to their accounts | `connected_apps` | `connected_app_id` | Connected apps | `oauth_apps`, "OAuth apps" |
| License (Aegis) | Something the organization pays for, entered by a person (the paperwork view), under a service | `licenses` (`service_id`, `name` = the vendor's plan name, cost, `currency_code`, `billing_period`, `renews_on`, `seat_limit`, `seat_count`, `seat_unit`, `assigned_to`, `source`, `external_id`, `last_synced_at`) | `license_id` | Licenses | `service_licenses` |
| Platform account (Helios) | An account Google Workspace or Microsoft 365 holds for the tenant (a person's mailbox, a shared mailbox, a service account). Not a person and not a sign-in; linked to a person when it is one | `platform_accounts` (`source`: `google_workspace`, `microsoft_365`; `external_id`; `account_purpose`; nullable `person_id`) | `platform_account_id` | Platform accounts | Google and Microsoft 365 users stored as people |
| Guest account (Helios) | Google Workspace or Microsoft 365 reports the account as a guest (an outside person invited into the tenant). A fact about the platform account, stored as the vendor reports it and cleared by the next sync when it stops; never typed by hand | `platform_accounts.is_guest_account` (boolean). On the person view: `has_guest_account`, true when any live account of theirs is one | `is_guest_account` on an account, `has_guest_account` on a person | Guest account; a contact with one is a Guest | `is_guest`, `isGuest`, `guest_expires_at`, `user_type = 'guest'` |
| Platform license (Helios) | A license Google Workspace or Microsoft 365 reports for the tenant (the tenant view). Filled by sync only | `platform_licenses` (`source`: `google_workspace`, `microsoft_365`; `external_id` = the vendor's product ID; seat fields; `last_synced_at`) | `platform_license_id` | Platform licenses | `ms_licenses`, Google licences read live and not stored |
| Seat unit | What one seat counts. The vendor's own words stay data, never column names | `seat_unit`: `seat` (default), `device`, `employee`, … | `seat_unit` | (the unit word) | (none) |
| Source | Where a row came from: entered by hand or filled by an integration. On licenses and on seat links | `source`: `manual` (default) or the integration's name; `external_id`, `last_synced_at` | same | "from <integration>, synced <time>" | (none) |
| Seats | How many a license allows and how many are used | `seat_count`, `seats_assigned`, `seats_available` | same | Seats, Assigned, Available | `total_units`, `consumed_units`, `available_units` |
| Audit log | The append-only record of who did what | `audit_logs` (one table per product) | `audit_logs` entries | Audit log | `audit_log`, `security_audit_logs`, `activity_logs`, `audit_logs_unified`, `provider_audit_log` |
| Audit entry fields | What each audit entry records | `actor_type`, `actor_id`, `actor_email`, `actor_ip`, `action`, `action_category`, `target_type`, `target_id`, `target_name`, `changes_before`, `changes_after`, `outcome` (`success`, `failure`, `partial`, `blocked`), `created_at`, `previous_hash`, `record_hash` | same | Actor, Action, Target, Before, After, Outcome | `entity_type`, `entity_id`, `entity_name`, `target_identifier`, `old_values`, `new_values`, `success` |
| Audit action | The name of the action recorded | `<thing>.<verb>`: lowercase, present tense, words joined with `_` (`person.delete`, `auth.sign_in.failure`, `auth.two_factor.enable`) | same | (shown as written) | `auth.login.*`, `auth.mfa.*`, past-tense names such as `two_factor_enabled` |
| Two-factor authentication | A second sign-in factor | `two_factor`, `accounts.two_factor_enabled` | `two_factor_enabled` | Two-factor authentication | `mfa`, "MFA", "2FA", `two_factor_secret` on a person |
| Passkey | A device-bound sign-in credential | `passkeys` | `passkeys` | Passkeys | `passkey` (table) |
| Feature flag | A switch for a feature | `feature_flags` (`feature_key`, `is_enabled`); the registry lives in code | `feature_key`, `maturity`, `is_enabled` | (feature name) | `feature_registry`, `organization_feature_flags` |
| Maturity | How finished a feature is. A release ships stable only | `stable`, `preview`, `experimental` | `maturity` | Stable, Preview, Experimental | `FeatureStatus`; `status` on a feature; `beta`, `alpha`, `coming_soon` |
| Settings | Organization-wide configuration | `<area>_settings` (e.g. `email_settings`) | same | Settings | (none) |
| API | The products' HTTP interface | (none) | everything under `/api/v1`, snake_case | (none) | `/api/portal`, `/api/admin`, `/api/settings`, `/api/kb`, `/api/ai`, `/api/features`, `/api/setup`; camelCase fields. The sign-in library keeps `/api/auth` |
| API key | A credential for an integration | `api_keys` (`key_type`, `scopes`, `revoked_at`, `revoked_by`) | `key_type`, `scopes` | API keys | `type` and `permissions` on a key, `is_revoked` |
| Scope | What an API key may do | `<thing>:<verb>` (`people:read`, `groups:write`, `people:offboard`). `admin:full` is the one wildcard, and only an admin can set it | same | (shown as written) | `read:users`, `write:groups`, `mtp:offboard` and the other `verb:thing` forms |
| Telemetry | What an install sends home | env `TELEMETRY_ENABLED` (off turns everything off), `TELEMETRY_USAGE_ENABLED` (opt-in usage report), `TELEMETRY_URL`; `telemetry_settings.enabled` | `telemetry_enabled` | Telemetry | `HELIOS_TELEMETRY_ENABLED`, `HELIOS_TELEMETRY_URL` |
| Person count | People who are not deleted (MTP poll) | (computed) | `person_count` | People | `user_count`, `active_user_count` |
| Account count | Sign-ins to that product that are not deleted (MTP poll). For Helios: Helios sign-ins only, never the Google or Microsoft 365 accounts it manages | (computed) | `account_count`, `suspended_account_count` | Accounts | `user_count`, `suspended_user_count` |
| Paused client | An install MTP has stopped polling | MTP `clients.status = 'paused'` | `status` | Paused | `suspended` for a client |

## Not settled yet

Nothing open.

## Licences (decided 2026-12-12)

- **Two ideas, two tables, not in the shared core.** Aegis keeps what the
  organization pays for (`licenses`); Helios keeps what Google and Microsoft
  report (`platform_licenses`). Neither product holds the other's kind, so
  nothing is stored twice. MTP shows both side by side through each product's
  API. Aegis does not import from Microsoft or Google itself; if it ever wants
  those numbers it asks Helios.
- **Sync rule.** A sync only changes rows and seat links it created
  (`source` = that integration). It never deletes or overwrites what a person
  entered (cost, renewal, notes, seats given by hand). Fields a sync fills are
  read-only on screen.
- **Seat types** (Figma Full / Dev / Collab, HubSpot Core / Sales / View-only,
  Azure DevOps Basic / Stakeholder) are separate licenses under one service; a
  free type has cost 0 and unlimited seats.
- **Not seats, added later when an integration needs them:** usage (an amount,
  unit and period against a license: DocuSign envelopes, build minutes, AI
  credits, cloud spend) and optional included free seats. Concurrent licenses
  would be a fourth `seat_limit` kind.
- **Cloud platforms** (Azure, AWS, Google Cloud) are services with access
  requests and approvals, not licenses; their spend is usage.

## The check

`tooling/check-vocabulary.sh` reads `vocabulary/replaced-names.txt` and fails
when a tracked code, SQL or UI file uses a replaced name as a whole word. It
skips Markdown, `docs/`, `CHANGELOG*`, `UPGRADING*` and archived migrations. To
quote a legacy name on purpose (an upstream API field, the migration that
renames a column), put `vocabulary-allow` in a comment on that line.

Run it in a clone:

```sh
sh tooling/check-vocabulary.sh --dir path/to/repo
sh tooling/check-vocabulary.sh --dir path/to/repo --rev origin/main --summary
```

A product opts in from its hygiene workflow **after** its rename pull request
has landed:

```yaml
jobs:
  hygiene:
    uses: obilabs/.github/.github/workflows/hygiene.yml@main
    with:
      vocabulary: true
```

Some replaced names (`users`, `contacts`, `state`, `zip`, `title`, `phone`) are
too common to grep for. The list names them in comments, and reviewers catch
them.
