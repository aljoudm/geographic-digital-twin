# Contributing

Ours, not in the MathWorks guide.

## Report a problem or ask a question
Open an issue. Say the MATLAB release, the operating system, `sitetwin.about()` (after it exists), and the shortest code that shows the problem.
Do not paste API keys or private files. Do not attach imagery or terrain files; give the place (centre and radius) instead.

## Change the code
1. Fork the repository and make a branch.
2. Keep the rules of the project: the library has no site names, no coordinates of real facilities and no downloaded data in it;
   examples and tests may use real terrain. Imagery is optional and always shown with its credit.
3. Every public function has an `arguments` block and the standard help layout (summary, syntax, inputs, outputs, example, limits, See also).
4. Run the checks and the offline tests: `buildtool check test` (from the structure of part 3 on; until then `run_tests`).
5. A change that alters a number in `NUMBERS.md` must say so in the pull request and update the file and its result files.
6. Open a pull request and describe what you changed and how you tested it.

## Data and licences
The toolbox code is MIT. The data come from other sources with their own licences; see `docs/` and the credit line printed on every figure.
