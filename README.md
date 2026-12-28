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
mapped are reported. This first pass imports canonical records; legacy UI/payroll
tables still need a separate mapping.
