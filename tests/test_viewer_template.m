function rows = test_viewer_template()
%TEST_VIEWER_TEMPLATE  Static checks of the viewer page template: colour management and light budget (no browser needed).
%   The pixel check (known colour patches on flat ground) needs WebGL: tests/viewer_colour_page.m + tests/viewer_colour_check.js.
rows = struct('name', {}, 'required', {}, 'actual', {}, 'pass', {}, 'skipped', {});
res = fullfile(fileparts(fileparts(mfilename('fullpath'))), 'resources', 'viewer', 'viewer_template.html');
h = fileread(res);
rows(end+1) = mkrow('viewer: output encoding is sRGB', 'renderer.outputEncoding = THREE.sRGBEncoding', string(contains(h, 'renderer.outputEncoding = THREE.sRGBEncoding')), contains(h, 'renderer.outputEncoding = THREE.sRGBEncoding'));
hemi = str2double(regexp(h, 'LIGHT_HEMI=([0-9.]+)', 'tokens', 'once'));
sun = str2double(regexp(h, 'LIGHT_SUN=([0-9.]+)', 'tokens', 'once'));
el = str2double(regexp(h, 'el=(\d+)\*Math\.PI', 'tokens', 'once'));
flat = hemi + sun * sind(el);
rows(end+1) = mkrow('viewer: light on flat ground', '1.00 +- 0.03 (image colour kept)', sprintf('%.3f (hemisphere %.2f + sun %.2f x sin %d deg)', flat, hemi, sun, el), abs(flat - 1) <= 0.03);
rows(end+1) = mkrow('viewer: brightest slope does not clip bright sand badly', 'hemisphere + sun <= 1.3', sprintf('%.2f', hemi + sun), hemi + sun <= 1.3);
bare = regexp(h, 'Material\(\{[^}]*color:(0x[0-9a-fA-F]{6})', 'tokens');
bad = string(cellfun(@(c) c{1}, bare, 'UniformOutput', false));  bad = bad(~ismember(lower(bad), "0xffffff"));
rows(end+1) = mkrow('viewer: no plain colour bypasses the sRGB conversion', 'every material colour is C(0x..) (white excepted)', sprintf('%d bare colours: %s', numel(bad), strjoin(bad, ' ')), isempty(bad));
rows(end+1) = mkrow('viewer: building colours converted', 'cT, cA mapped through s2l', string(contains(h, 'cT=[0.93,0.93,0.90].map(s2l)')), contains(h, 'cT=[0.93,0.93,0.90].map(s2l)') && contains(h, '.map(s2l)'));
end
