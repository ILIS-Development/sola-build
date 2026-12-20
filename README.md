# SOLA build scripts

Builds SOLA Community Server and Web Admin from the source code in the `ILIS-Development` repositories on GitHub. The result is one
file, `cs-services.ear`, which contains both applications and runs on Payara 7 with Java 21.

These repositories are modified copies of FAO's SOLA Community Server and Web Admin. This is not an official FAO project.

## What you need
- A Linux computer with `git` and Docker, and permission to run Docker. You don't need to install Java or Maven.
- An internet connection.
- About 2 GB of free disk space and 2 GB of free memory.

## Build
```bash
./build-from-github.sh ~/sola-build-1
```
Use a new folder name each time. The script changes nothing outside that folder, apart from downloading the Maven image to Docker.
It took about 11 minutes, plus download time, on our test server.

The folder then contains:

| File | What it is |
|---|---|
| `cs-services.ear` | The application package |
| `BUILD-INFO.txt` | The exact version of each repository, and the package's checksum |
| `wa.log`, `cs.log` | The full build logs for Web Admin and Community Server |

If a build fails, the script shows the main errors, and the log has the rest.

### Options
| Setting | Use |
|---|---|
| `MEM=2200m` | Memory limit for the build (normally `1500m`) |
| `REF=<name>` | Build a branch or tag other than `master`. It must exist in all 10 repositories |
| `LOCAL_SRC=<folder>` | Build from a folder on your computer that holds `wa/` and `cs/`, to test changes before publishing them |

Put the setting before the command, for example `MEM=2200m ./build-from-github.sh ~/sola-build-2`.

## Compare two builds
```bash
./compare-ear.py first.ear second.ear
```
This needs Python 3. It compares every file inside the two packages. Use it instead of the checksum: two builds of the same code have
different checksums, because the package also stores dates.

## Automated tests
The build **skips the automated tests**. Of the 85 tests, 47 fail both in FAO's original code and in this version, so they can't yet show
whether a build is good. Test the application itself before you rely on a new build.

## Build records
`records/` holds the `BUILD-INFO.txt` of builds we have checked.

| Record | Result |
|---|---|
| `cs-2024a-github-20261220.txt` | Same application files as the build tested on Payara 7. Only five packed `pom.xml` build files differ, because download addresses were corrected |
