function varargout = urlread(varargin)
%URLREAD  Test helper: replaces the MATLAB function so that any internet call fails at once.
error('sitetwin:test:networkBlocked', 'Network blocked by the test (%s).', 'urlread');
varargout = {};
end
