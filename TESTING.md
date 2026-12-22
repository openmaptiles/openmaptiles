
# OpenMapTiles SQL Testing

The OpenMapTiles SQL tests ensure that OSM data is properly imported and updated in the OpenMapTiles data schema. The tests work by injecting test OSM data into the database and checking to ensure that the data is properly reflected in the SQL output. 

Usage:

`make clean && make test-sql`

## How it works

The SQL tests consist of the following parts:

 1. **Test import data**, located in `tests/import`. This test data is in the [OSM XML](https://wiki.openstreetmap.org/wiki/OSM_XML) format and contains the data that should be initially injected into the database. The files are numbered in order to ensure that each test data file OSM id numbers that are unique from the other files. For example, the file starting with `100` will use node ids from 100000-199999, way ids from 1000-1999, and relation ids from 100-199.
 2. **Test update data**, located in `tests/update`. This test data is in the [osmChange XML](https://wiki.openstreetmap.org/wiki/OsmChange) format, and contains the data that will be used to update the test import data (in order to verify that the update process is working correctly). These files are also numbered using the same scheme as the test import data.
 3. **Import SQL test script**, located at `tests/test-post-import.sql`. This script is executed after the test import data has been injected, and runs SQL-based checks to ensure that the import data was properly imported. If there are failures in the tests, an entry will be added to the table `omt_test_failures`, with one record per error that occurs during the import process. A test failure will also fail the build. To inspect the test failure messages, run `make psql` and issue the comment `SELECT * FROM omt_test_failures`.
 4. **Update SQL test script**, located at `tests/test-post-update.sql`. This script performs the same function as the import test script, except that it occurs after the test update data has been applied to the database. Note that script will only run if the import script passes all tests.

## Adding an update fixture

Update fixtures live in `tests/update` and are paired by number with the import
fixture of the same group, for example `tests/import/800_import-landuse.osm` and
`tests/update/800_update-landuse.osc`. Use the id ranges belonging to that group
(see the numbering scheme above) and do not reuse an id that already exists in
another import or update file.

All update files are merged into a single diff before it is imported:

```
osmconvert tests/update/*.osc --merge-versions -o=data/changes.osc && gzip -f data/changes.osc
```

(`Makefile:670-672`). An update file is an [osmChange XML](https://wiki.openstreetmap.org/wiki/OsmChange)
document and may combine the three operations:

- `<create>` - new objects, with `version="1"`;
- `<modify>` - existing objects, with an increased version and the full list of
  tags and nodes;
- `<delete>` - existing objects, with their id and version.

A complete example is `tests/update/800_update-landuse.osc`, which creates a new
way, changes `landuse=landfill` to `landuse=quarry` on an existing way, and
deletes another way.

## Writing update assertions

Update assertions belong to `tests/test-post-update.sql` and run after
`make import-diff`. The `import-diff` tool only runs `imposm diff`; it does not
re-run `import-sql`. Layers that define update scripts refresh their derived
tables through triggers, but data that is only derived during the initial SQL
import can remain stale. For that reason, assert the output at z14, where the
layer functions read the imposm source table directly, unless you have verified
that a lower zoom level is refreshed. For example, `layer_landuse` reads
`osm_landuse_polygon` at z14 (`layers/landuse/landuse.sql:420-432`).

Check both the new state and the absence of the old one (e.g. `quarry` exists and
`landfill` no longer does). An "expected 0" check is only meaningful if the import
test asserted that the object existed before the update.

## Running and debugging the tests

`make clean && make test-sql` is the same command CI uses
(`.github/workflows/sql-tests.yml`). It requires Docker.

`make clean` removes `build/` and the temporary replication files
`data/changes.state.txt`, `data/last.state.txt` and `data/changes.repl.json`
(`Makefile:316-323`). `test-sql` additionally recreates the Docker database
volume through `destroy-db` (`Makefile:674`, `Makefile:327-332`).

When a test fails, run `make show-test-failures`, or run `make psql` and query:

```sql
SELECT * FROM omt_test_failures ORDER BY test_id;
```
