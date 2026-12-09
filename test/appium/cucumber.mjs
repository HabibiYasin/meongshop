const suite = {
  paths: ['features/**/*.feature'],
  import: ['support/hooks.mjs', 'steps/*.steps.mjs'],
};

export default {
  ...suite,
  format: ['progress', 'html:reports/cucumber.html', 'json:reports/cucumber.json'],
};

export const dry = {
  ...suite,
  dryRun: true,
  format: ['summary'],
};
