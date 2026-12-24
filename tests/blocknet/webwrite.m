function varargout = webwrite(varargin)
%WEBWRITE  Test helper: replaces the MATLAB function so that any internet call fails at once.
error('sitetwin:test:networkBlocked', 'Network blocked by the test (%s).', 'webwrite');
varargout = {};
end
