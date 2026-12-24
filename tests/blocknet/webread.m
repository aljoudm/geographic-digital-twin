function varargout = webread(varargin)
%WEBREAD  Test helper: replaces the MATLAB function so that any internet call fails at once.
error('sitetwin:test:networkBlocked', 'Network blocked by the test (%s).', 'webread');
varargout = {};
end
