module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: {
    'type-enum': [2, 'always', [
      'feat', 'fix', 'docs', 'style', 'refactor', 'perf', 'test',
      'build', 'ci', 'chore', 'revert'
    ]],
    'scope-enum': [1, 'always', [
      'kernel', 'ir', 'parse', 'eval', 'emit', 'builder', 'ai',
      'cloud', 'convex', 'stripe', 'credits', 'design', 'wizard',
      'mcp', 'release', 'deps', 'test', 'docs', 'web', 'gen'
    ]],
    'subject-empty': [2, 'never'],
    'type-empty': [2, 'never']
  }
};
