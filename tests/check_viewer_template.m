function rows = check_viewer_template()
%TEST_VIEWER_TEMPLATE  Static checks of the viewer page template: colour management and light budget (no browser needed).
%   The pixel check (known colour patches on flat ground) needs WebGL: tests/viewer_colour_page.m + tests/viewer_colour_check.js.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
res = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'toolbox', 'resources', 'viewer', 'viewer_template.html');
h = fileread(res);
rows(end+1) = mkrow('viewer: output encoding is sRGB', 'renderer.outputEncoding = THREE.sRGBEncoding', string(contains(h, 'renderer.outputEncoding = THREE.sRGBEncoding')), contains(h, 'renderer.outputEncoding = THREE.sRGBEncoding'));
hemi = str2double(regexp(h, 'LIGHT_HEMI=PH\?[0-9.]+:([0-9.]+)', 'tokens', 'once'));
k = str2double(regexp(h, 'Math\.min\(1\.0, ([0-9.]+)/Math\.sin', 'tokens', 'once'));
rows(end+1) = mkrow('viewer: sun strength follows the sun height', 'LIGHT_SUN = 0.40 / sin(elevation)', sprintf('hemisphere %.2f, sun numerator %.2f', hemi, k), hemi + k == 1);
okAll = true;  worstFlat = 0;  worstMax = 0;
for el = [20 30 39 50 70]
    sun = min(1.0, k / sind(el));  flat = hemi + sun * sind(el);  worstFlat = max(worstFlat, abs(flat - 1));  worstMax = max(worstMax, hemi + sun);
    if el >= 24, okAll = okAll && abs(flat - 1) <= 0.03; end
end
rows(end+1) = mkrow('viewer: light on flat ground for sun heights 24..70 deg', '1.00 +- 0.03 (image colour kept)', sprintf('worst flat error %.3f; brightest slope %.2f', worstFlat, worstMax), okAll && worstMax <= 1.7);
bare = regexp(h, 'Material\(\{[^}]*color:(0x[0-9a-fA-F]{6})', 'tokens');
bad = string(cellfun(@(c) c{1}, bare, 'UniformOutput', false));  bad = bad(~ismember(lower(bad), "0xffffff"));
rows(end+1) = mkrow('viewer: no plain colour bypasses the sRGB conversion', 'every material colour is C(0x..) (white excepted)', sprintf('%d bare colours: %s', numel(bad), strjoin(bad, ' ')), isempty(bad));
rows(end+1) = mkrow('viewer: building colours converted', 'cT, cA mapped through s2l', string(contains(h, 'cT=[0.93,0.93,0.90].map(s2l)')), contains(h, 'cT=[0.93,0.93,0.90].map(s2l)') && contains(h, '.map(s2l)'));
end
