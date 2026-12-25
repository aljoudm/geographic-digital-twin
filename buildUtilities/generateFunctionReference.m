function file = generateFunctionReference()
%GENERATEFUNCTIONREFERENCE  Write docs/reference/function_reference.md from the help text of the public functions (one section per function).
cfg = toolboxConfig();
files = dir(fullfile(cfg.toolboxFolder, "+" + cfg.namespace, "*.m"));
out = ["# Function reference"; ""; "Made from the help text of the functions by `buildUtilities/generateFunctionReference.m`. Do not edit by hand."; ""];
for k = 1:numel(files)
    fn = erase(string(files(k).name), ".m");
    out = [out; "- [" + cfg.namespace + "." + fn + "](#" + lower(fn) + ")"]; %#ok<AGROW>
end
out = [out; ""];
for k = 1:numel(files)
    fn = erase(string(files(k).name), ".m");
    h = splitlines(string(help(cfg.namespace + "." + fn)));
    h = regexprep(h, '^ ', '');
    out = [out; "## " + fn; ""; "```text"; h(1:end-(h(end) == "")); "```"; ""]; %#ok<AGROW>
end
file = fullfile(cfg.root, "docs", "reference", "function_reference.md");
writelines(out, file);
end
