/** Conventional commits. Enforced on PRs by the `commits` job in ci.yml. */
module.exports = {
  extends: ['@commitlint/config-conventional'],
  rules: {
    'scope-enum': [
      2,
      'always',
      // Feature-first scopes, matching lib/features/* plus the shared layers.
      [
        'onboarding',
        'reveal',
        'paywall',
        'home',
        'log',
        'forecast',
        'services',
        'settings',
        'domain',
        'ui',
        'data',
        'sync',
        'ci',
        'deps',
        'docs',
        'android',
        'ios',
      ],
    ],
    'scope-empty': [1, 'never'],
  },
};
