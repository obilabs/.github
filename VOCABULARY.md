# ObiLabs shared vocabulary

Helios, Aegis and MTP describe many of the same things: people, managers,
departments, groups, roles, licences, the audit log. Each product grew its own
words for them. The result was one idea under three names, and one word meaning
three different things. That drift is costly: a field that means "sign-in
accounts" in one product and "everyone in the directory" in another quietly
gives a wrong number on a shared dashboard.

The rule from now on:

- **One name per idea, in every product, from the database up.** The table
  column, the API field and the screen label use the same words. The screen
  word is the column word.
- **Check this file before you create** a table, column, API field or screen
  idea. If the idea is here, use its name. If it is not, add a row in the same
  pull request.
- **Data before screens.** A rename lands in the database and API first; the
  screen follows.
- **CI refuses replaced names.** [`vocabulary/replaced-names.txt`](vocabulary/replaced-names.txt)
  lists every old name, and [`tooling/check-vocabulary.sh`](tooling/check-vocabulary.sh)
  fails a repository that still uses one (see *The check* below).
- **Settled at v1.0.0.** Until the first release nothing is carried over. After
  it, a rename needs a migration and a deprecation, so get the name right now.

Plain English wins. Foreign keys are `<thing>_id`. Every API uses snake_case
field names: external, MTP-facing and each product's own frontend API.

## The vocabulary

| Idea | Meaning | Database | API field | Screen label | Replaces |
|---|---|---|---|---|---|
| Organization | The one company an install serves | `organizations`, `organization_id` | `organization_id` | Organization | `tenant`, `tenant_id` |
| Person | A human the organization knows about, staff or outside | *not settled* (see below) | `person`, at `/people` | People / Person | "user" or "contact" for a directory person |
| Person type | What kind of person this is | `person_type`: `employee`, `guest`, `customer`, `vendor`, `partner` | `person_type` | Person type | `contact_type`, `user_type`, `is_guest`; values `staff`, `local`, `client` |
| Account | A person's sign-in to the product | *not settled* (see below) | `account` | Account | "user" for a sign-in |
| Manager | The person someone reports to | `manager_id` | `manager_id`, `manager_name` | Manager | `reports_to_id`, `reporting_manager_id`, `reportingManagerId`, "Reports to", "Reporting manager" |
| Department | The team or unit a person belongs to | `departments`, `department_id`; `departments.parent_id` | `department_id`, `department_name` | Department | `department_legacy`, free-text `department`, `parent_department_id` |
| Department head | The person who leads a department | `departments.head_id` | `head_id`, `head_name` | Department head | `head_contact_id`, "Head" |
| Job title | What a person's job is called | `job_titles` (`name`), `job_title_id` | `job_title_id`, `job_title_name` | Job title | free-text `job_title`, `title` on a person, `job_titles.title`, `jobTitle`, "Title" |
| Employment type | Full-time, part-time, contractor and so on | `employment_types` (`name`), `employment_type_id` | `employment_type_id`, `employment_type_name` | Employment type | `employee_type` |
| Cost center | The budget a person or department is charged to | `cost_centers` (`name`), `cost_center_id` | `cost_center_id`, `cost_center_name` | Cost center | free-text `cost_center` |
| Location | An office or site where people or assets are | `locations` (`name`, `type`, `parent_id`, `address_line1`, `address_line2`, `city`, `state_province`, `postal_code`, `country`), `location_id` | `location_id`, `location_name` | Location | `office_locations`, free-text `location`, `address`, `state`, `zip`, "Office", "Site" |
| Organization address | Where the organization is | `organizations` with the same address columns as a location | same as the columns | Address | `address`, `state`, `zip` |
| Work phone, mobile phone | A person's phone numbers | `work_phone`, `mobile_phone` | `work_phone`, `mobile_phone` | Work phone, Mobile phone | `phone`, `mobile` on a person |
| Photo | A person's picture | `photo_url` | `photo_url` | Photo | `avatar_url` |
| Employee ID, start and end date | HR identifiers and dates | `employee_id`, `start_date`, `end_date` | same | Employee ID, Start date, End date | (already shared) |
| Status | Whether a person's account is live | `status`: `active`, `pending`, `suspended`, `deleted`; Helios also `staged`, `blocked` | `status` | Active, Pending, Suspended; a deleted person shows as **Former** | `disabled`, `is_active` and `is_deleted` on a person, `banned` |
| Suspended | Sign-in turned off, reversible | `suspended_at`, `suspended_reason` | same | Suspended | `disabled_at`, `disabled_reason` |
| Blocked | Security lockout of a person | `blocked_at`, `blocked_by`, `blocked_reason` | same | Blocked | (Helios only) |
| Deleted | Soft-deleted and restorable | `deleted_at`, `deleted_by`, `deleted_reason`, `restored_at`, `restored_by` | same | Former (a person); Deleted (anything else) | `is_deleted`, `delete_reason`, `deleted_by_user_id`, `restored_by_user_id` |
| Archived | Kept but out of use: content only (templates, articles), never a person | `status` = `archived` | `status` | Archived | (none) |
| Created, updated | Row timestamps and author | `created_at`, `updated_at`, `created_by` | same | Created, Updated | `"timestamp"` in the audit log |
| Last sign-in | When the person last signed in | `last_sign_in_at` | `last_sign_in_at` | Last sign-in | `last_login`, `last_login_at`, `portal_last_login` |
| Group | A named set of people | `groups`, `group_members`, `group_id` | `group_id` | Groups | `access_groups`, `access_group_members`, `dynamic_groups`, `dynamic_group_members`, `user_groups`, `user_group_memberships` |
| Rule-based group | A group whose members follow rules | `groups.membership_type`: `manual` or `rule_based`; `rule_logic`, `refresh_interval_minutes`, `last_evaluated_at`; `group_rules` (`field`, `operator`, `value`); `group_members.membership_source`: `manual` or `rule_based` | same | Rule-based group, Manual group | `dynamic`, `static`, `refresh_interval`, `last_rule_evaluation`, `dynamic_group_rules`, `field_name`, "Dynamic group" |
| Role | What an account may do | `roles` (`name`, `capabilities`), `role_id` where roles are configurable; `role` (`admin`, `people_editor`, `user`) where they are fixed | `role`, `role_id`, `capabilities` | Role, Capabilities | `user_roles`, `user_roles.permissions` |
| People editor | A role that may edit other people's records (custom fields, facts, someone's manager) but is not an admin | role value `people_editor` | `people_editor` | People editor | role value `manager` |
| Asset | A device or piece of hardware the organization tracks. Aegis owns assets | `assets`, `asset_id` | `asset_id` | Assets | Helios `assets`, `user_assets` |
| Service | Software or a service the organization runs or pays for | `services`, `service_id` | `service_id` | Services | "Applications" for a service |
| Connected app | A third-party app that people have granted access to their accounts | `connected_apps` | `connected_app_id` | Connected apps | `oauth_apps`, "OAuth apps" |
| License | Something paid for that comes with seats | product tables named `*_licenses` | `license_id` | Licenses | (none) |
| Seats | How many a license allows and how many are used | `seat_count`, `seats_assigned`, `seats_available` | same | Seats, Assigned, Available | `total_units`, `consumed_units`, `available_units` |
| Audit log | The append-only record of who did what | `audit_log` (one table per product) | `audit_log` entries | Audit log | `audit_logs`, `security_audit_logs`, `activity_logs`, `provider_audit_log` |
| Audit entry fields | What each audit entry records | `actor_type`, `actor_id`, `actor_email`, `actor_ip`, `action`, `action_category`, `target_type`, `target_id`, `target_name`, `changes_before`, `changes_after`, `outcome` (`success`, `failure`, `partial`, `blocked`), `created_at`, `previous_hash`, `record_hash` | same | Actor, Action, Target, Before, After, Outcome | `entity_type`, `entity_id`, `entity_name`, `target_identifier`, `old_values`, `new_values`, `success` |
| Audit action | The name of the action recorded | `<thing>.<verb>`: lowercase, present tense, words joined with `_` (`user.delete`, `auth.sign_in.failure`, `auth.two_factor.enable`) | same | (shown as written) | `auth.login.*`, `auth.mfa.*`, `two_factor_enabled`-style past-tense names |
| Two-factor authentication | A second sign-in factor | `two_factor`, `two_factor_enabled` | `two_factor_enabled` | Two-factor authentication | `mfa`, "MFA", "2FA", `twoFactor`, `two_factor_secret` on a person |
| Passkey | A device-bound sign-in credential | `passkeys` | `passkeys` | Passkeys | `passkey` (table) |
| Feature flag | A switch for a feature | `feature_flags` (`feature_key`, `is_enabled`); the registry lives in code | `feature_key`, `maturity`, `is_enabled` | Stable, Preview, Experimental | `feature_registry`, `organization_feature_flags`, `status` on a feature, `beta`, `alpha`, `coming_soon` |
| Maturity | How finished a feature is. A release ships stable only | `stable`, `preview`, `experimental` | `maturity` | Stable, Preview, Experimental | `FeatureStatus` |
| Settings | Organization-wide configuration | `<area>_settings` (e.g. `email_settings`) | same | Settings | (none) |
| API key | A credential for an integration | `api_keys` (`key_type`, `scopes`, `revoked_at`, `revoked_by`) | `key_type`, `scopes` | API keys | `type` and `permissions` on a key, `is_revoked` |
| Scope | What an API key may do | `<thing>:<verb>` (`users:read`, `groups:write`, `users:offboard`) | same | (shown as written) | `read:users`, `write:groups`, `mtp:offboard` and the other `verb:thing` forms |
| Telemetry | What an install sends home | env `TELEMETRY_ENABLED` (off turns everything off), `TELEMETRY_USAGE_ENABLED` (opt-in usage report), `TELEMETRY_URL`; `telemetry_settings.enabled` | `telemetry_enabled` | Telemetry | `HELIOS_TELEMETRY_ENABLED`, `HELIOS_TELEMETRY_URL` |
| Person count | People who are not deleted (MTP poll) | (computed) | `person_count` | People | `user_count`, `active_user_count` |
| Account count | People with a sign-in account the product manages, not deleted (MTP poll) | (computed) | `account_count`, `suspended_account_count` | Accounts | `user_count`, `suspended_user_count` |
| Paused client | An install MTP has stopped polling | MTP `clients.status` = `paused` | `status` | Paused | `suspended` for a client |

## Not settled yet

- **The person and account tables.** Options: `people` and `accounts`, or keep
  the current tables (`contacts` / `users` in Aegis, `organization_users` in
  Helios). The API and screen names above stand either way.
- **An outside person of no listed kind.** Helios has a person type `external`.
  Choose between a value `other` and mapping each one to `vendor`, `customer` or
  `partner`.
- **The `admin:full` scope.** The shared scope list has no "everything" scope.
  Either add one or give admin keys the full list.
- **The Helios meaning of `account_count`.** Which accounts count: Google
  Workspace and Microsoft 365 accounts, or Helios sign-ins as well?
- **Licence tables.** A purchased licence (Aegis) and a licence synced from
  Microsoft (Helios) share the screen word and seat fields. One table, or two?
- **Aegis contact groups.** Are they groups (above), or a separate idea?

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

Common words that were also replaced (`state`, `zip`, `title`, `phone`) are too
common to match. The list names them in comments, and reviewers catch them.
