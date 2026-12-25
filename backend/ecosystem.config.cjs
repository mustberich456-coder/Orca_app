module.exports = {
  apps: [{
    name: 'orca-backend',
    script: 'src/server.js',
    cwd: __dirname,
    env: { NODE_ENV: 'production' },
  }],
};
