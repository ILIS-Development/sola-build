# SOLA build scripts

Builds SOLA from the source code in the `ILIS-Development` repositories on GitHub:
- **Community Server and its Web Admin** (`build-from-github.sh`): one file, `cs-services.ear`, which runs on Payara 7 with Java 21.
- **Registry and State Land 1503a** (`build-reg-sl.sh`): the server package and the desktop program files.
- **Registry and State Land Web Admin 1504a** (`build-reg-admin.sh`): one file, `web-admin.war`, used by both applications.

These repositories are modified copies of FAO's SOLA applications. This is not an official FAO project.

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

## Registry and State Land (1503a)
```bash
./build-reg-sl.sh reg ~/reg-build-1      # Registry; use sl for State Land
./build-reg-admin.sh ~/admin-build-1     # Web Admin, used by both
```
Both use Java 8, as FAO did, skip the automated tests and start with an empty library cache. Each took about 3 to 6 minutes on our test server.

| Script | Result in the new folder |
|---|---|
| `build-reg-sl.sh` | `server.ear` (the server package), `lib/` (the desktop program files), `BUILD-INFO.txt`, logs |
| `build-reg-admin.sh` | `web-admin.war`, `BUILD-INFO.txt`, logs |

- `build-reg-sl.sh` does not make the signed web start package, because that step signs the files with FAO's signing key.
- `build-reg-admin.sh` first builds the Community Server 1712a libraries that Web Admin needs, from branch `release-1712a` of the
  `cs-*` repositories, and the Registry 1503a libraries.
- Options: `REF=<name>` (Registry or State Land branch, normally `master`), `CS_REF=<name>` (Community Server branch for Web Admin),
  `MEM=<limit>`. To test changes before publishing them, `LOCAL_SRC` (`build-reg-sl.sh`) or `LOCAL_CS` (`build-reg-admin.sh`); see the top of each script.

To compare a build with FAO's released file:
```bash
./compare-ear-text.py fao.ear ours.ear
```
It sorts the differences into line endings only (FAO built on Windows), build records (dates and versions) and real differences.

## Automated tests
The build **skips the automated tests**. Of the 85 tests, 47 fail both in FAO's original code and in this version, so they can't yet show
whether a build is good. Test the application itself before you rely on a new build.

## Build records
`records/` holds the `BUILD-INFO.txt` of builds we have checked.

| Record | Result |
|---|---|
| `cs-2024a-github-20261220.txt` | Same application files as the build tested on Payara 7. Only five packed `pom.xml` build files differ, because download addresses were corrected |
| `reg-1503a-github-20261221.txt` | Registry: all 5,368 compiled classes identical to FAO's 1503a release |
| `sl-1503a-github-20261221.txt` | State Land: all 5,454 compiled classes identical to FAO's 1503a release |

Web Admin (`build-reg-admin.sh`, 2026-12-23): all 13,346 compiled classes identical to FAO's `sola-web-admin-1504a.war`.
