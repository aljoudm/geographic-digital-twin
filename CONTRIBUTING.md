# Contributing

## Ask a question or report a problem

Open an issue on GitHub. For a question, say what you want to do and what you tried. For an error, give:

- the MATLAB release and the operating system,
- the output of `sitetwin.about()`,
- the shortest code that shows the problem, and the full message,
- the centre and radius of the place (not imagery or terrain files).

Do not paste keys, passwords or private files.

## Change the code

Every change goes through a pull request; nobody pushes to `main` directly. A pull request is merged only when all tests pass on GitHub (the `tests` workflow: MATLAB R2022a, R2022b, R2024a and the newest release on Linux, and the newest release on Windows and macOS; the Python check of the exported files).

1. Fork the repository and make a branch.
2. Keep the rules of the toolbox: no site names and no coordinates of real facilities inside `toolbox/+sitetwin`; no downloaded data (imagery, terrain tiles, bathymetry) in the repository; layers are facts with a unit, not scores; credit text on every figure.
3. Every public function has an `arguments` block and the fixed help layout: summary, Syntax, Description, Inputs (with units and defaults), Outputs (with units), Example, Limits, See also. A test checks the headings and that the examples run.
4. Run the tests: `buildtool check test` in the repository folder. Add a test for what you add, and a test that fails without your change.
5. A change that alters a number listed in `NUMBERS.md` must say so in the pull request and update the file and its result files. Defaults do not change.
6. Add a line to `CHANGELOG.md`.
7. Open the pull request and describe what you changed, why, and how you tested it.

## Cite

Use [CITATION.cff](CITATION.cff) (GitHub shows a "Cite this repository" button) and name the version from `sitetwin.about()`. The data have their own credits; print them with your figures.

## Data and licences

The code is MIT ([license.txt](license.txt)). The data come from other sources with their own licences: see [docs/reference/data_sources.md](docs/reference/data_sources.md) and the credit text printed on every figure.
