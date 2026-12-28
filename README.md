# Gerah Rails

Rails rewrite of the Gerah HRIS data-control prototype. The original Python/SQLite
app remains in its own `Gerah` repository; this repository contains the Rails app.

## Requirements

- Ruby 3.2 or newer
- Bundler

## Setup

```sh
bundle install
bin/rails db:prepare
bin/rails test
```

The app currently uses SQLite to keep local development and the first data import
close to the prototype. The initial core includes effective-dated records,
tenant-scoped command submission, role checks, idempotency, pending commands,
audit events, hire/leave/termination/pay/location/reporting-line handlers, JD
review gates, and role-evolution snapshots. Authentication, UI/API endpoints,
and operations not implemented by the prototype's canonical dispatcher remain
for later passes.

## HR Integrity Center

The Rails app now exposes a Gerah-style `HR Integrity Center` at `/integrity-center`.
It follows the original Python prototype's control workflow:

1. Submit an HR change in the canonical mutation command format.
2. Run it through a rolled-back pre-flight evaluation.
3. Review blocked policy findings such as stale JD reviews, level mismatches,
   and leave/termination conflicts.
4. Use segregation-of-duties approval or a reasoned, authorized exception.
5. Apply approved changes through the canonical mutation queue.
6. Review append-only Integrity Center events alongside canonical audit events.

This is still a local demo: the current UI uses demo tenant, requester, and
reviewer values instead of a production authentication provider.

The Integrity Center also accepts O*NET occupation CSV uploads. It imports the
`O*NET-SOC Code`, `Title`, and `Description` columns into a code-keyed
occupation library, updating existing codes on re-import. The upload is limited
to 500 KB per batch to match the Python prototype; split larger official files
into CSV batches with the same headers.

The occupation library supports job-description drafts and immutable version
history. A different approver must approve each draft; approval creates an
active `JdReview` and role-evolution snapshot used by the existing mutation
pre-flight gates. Demo actor and reviewer fields are not production
authentication.

## Import canonical data

The legacy repository does not track its local `data/demo.sqlite3` database.
When you have that database file locally, import its canonical HRIS tables into
an empty Rails database:

```sh
LEGACY_DB=/absolute/path/to/demo.sqlite3 bin/rails db:import_legacy
```

The importer reads the source database only, preserves source IDs and tenant IDs,
and runs in a Rails transaction. It refuses to overwrite an existing target row
or discard a source column. Missing canonical tables and legacy tables not yet
mapped are reported. The migration now also maps legacy Gerah employees,
findings/events, payroll simulations, benefits exceptions, life-event requests,
unified exceptions, performance records, employee history, job descriptions,
JD versions, wage references, demo users/sessions, and request sign-off records
into Rails-compatible tables.
