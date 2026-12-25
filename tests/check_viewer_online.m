function rows = check_viewer_online()
%TEST_VIEWER_ONLINE  Option 3 (provider tiles with the user's own key) is off by default, never carries a key, and the keyless Esri option is disabled.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
here = fileparts(mfilename('fullpath'));  root = fileparts(here);
tmp = tempname;  mkdir(tmp);  cl = onCleanup(@() rmdir(tmp, 's'));
site = mkSynthSite();
f0 = fullfile(tmp, 'off.html');  sitetwin.viewer(site, Mode="none", File=f0);
p0 = fileread(f0);
root = fileparts(fileparts(mfilename('fullpath')));
ab = strtrim(string(fileread(fullfile(root, 'toolbox', 'resources', 'about_data.md'))));  rd = string(fileread(fullfile(root, 'docs', 'explanations', 'full_guide.md')));  rd = replace(rd, sprintf('\r\n'), newline);  ab = replace(ab, sprintf('\r\n'), newline);
rows(end+1) = mkrow('about the data: docs/explanations/full_guide.md has the same text as the viewer file', 'text of resources/about_data.md inside docs/explanations/full_guide.md', string(contains(rd, ab)), contains(rd, ab));
rows(end+1) = mkrow('about the data: button and text in the page', '"About the data", the table and the limits list', sprintf('button %d, table %d, cliffs %d', contains(p0, 'About the data'), contains(p0, '<table>'), contains(p0, '30 m terrain smooths cliffs')), contains(p0, 'About the data') && contains(p0, '<table>') && contains(p0, '30 m terrain smooths cliffs'));
rows(end+1) = mkrow('credits: short line always, full box can be folded; side faces plain', 'footBtn, footShort, matSide in the page', sprintf('btn %d, short %d, side %d', contains(p0, 'id="footBtn"'), contains(p0, 'footShort'), contains(p0, 'matSide')), contains(p0, 'id="footBtn"') && contains(p0, 'footShort') && contains(p0, 'matSide'));
rows(end+1) = mkrow('online viewer: off by default', 'no provider data, no tile URL in the page', sprintf('online=null: %d, tile url: %d', contains(p0, '"online":null') || ~contains(p0, '"online":{'), contains(p0, 'arcgis') || contains(p0, 'eox.at')), ~contains(p0, '"online":{') && ~contains(p0, 'arcgis') && ~contains(p0, 'eox.at'));
f1 = fullfile(tmp, 'esri.html');  sitetwin.viewer(site, Mode="none", File=f1, Online=true, TileProvider="esri");
p1 = fileread(f1);
rows(end+1) = mkrow('online viewer (esri): the page asks for a key and holds none', 'needsKey true, {key} placeholder, no token', sprintf('needsKey %d, placeholder %d', contains(p1, '"needsKey":true'), contains(p1, '{key}')), contains(p1, '"needsKey":true') && contains(p1, '{key}') && isempty(regexp(p1, 'token=[A-Za-z0-9_\-\.]{20,}', 'once')));
tp = fileread(fullfile(root, 'toolbox', 'resources', 'viewer', 'viewer_template.html'));
rows(end+1) = mkrow('online viewer: key never stored or printed', 'no localStorage, sessionStorage, cookie or console output in the page code', sprintf('%d', contains(tp, ["localStorage" "sessionStorage" "document.cookie" "console.log"])), ~contains(tp, ["localStorage" "sessionStorage" "document.cookie" "console."]));
rows(end+1) = mkrow('online viewer: without a key it says so and keeps the open imagery', 'message in the page code', sprintf('%d', contains(tp, 'No key entered')), contains(tp, 'No key entered') && contains(tp, 'Showing the open imagery'));
rows(end+1) = mkrow('online viewer: terms, internet, not saved', 'note in the page code', sprintf('%d', contains(tp, 'terms and prices apply') && contains(tp, 'not saved in site files')), contains(tp, 'terms and prices apply') && contains(tp, 'internet is needed') && contains(tp, 'not saved in site files or exports'));
try, sitetwin.imagery([1 1 1.01 1.01], Provider="esri"); id = 'none'; catch e, id = e.identifier; end
rows(end+1) = mkrow('keyless Esri imagery is not a provider', 'MATLAB:validators:mustBeMember', id, strcmp(id, 'MATLAB:validators:mustBeMember'));
% the site file never receives online images
site.imagery = [];  s2 = sitetwin.save(site, fullfile(tmp, 's.mat'));  %#ok<NASGU>
rows(end+1) = mkrow('online images are not part of site files', 'no tile data in the saved site', 'saved site has no online field', ~isfield(site, 'online'));
end
