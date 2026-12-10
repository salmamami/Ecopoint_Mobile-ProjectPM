import { test } from 'node:test';
import assert from 'node:assert/strict';

import { loadConfig } from '../src/config.js';

const validEnvironment = {
  PORT: '3000',
  DATABASE_URL: 'postgres://ecopoint:local-password@localhost:5432/ecopoint',
  JWT_SECRET: 'test-secret-with-more-than-thirty-two-characters',
  JWT_EXPIRES_IN: '1h',
};

test('loads a valid PostgreSQL and JWT configuration', () => {
  const config = loadConfig(validEnvironment);

  assert.equal(config.port, 3000);
  assert.equal(config.databaseUrl, validEnvironment.DATABASE_URL);
  assert.equal(config.jwtExpiresIn, '1h');
  assert.deepEqual(config.corsOrigins, []);
});

test('requires complete partner seed credentials and a strong JWT secret', () => {
  assert.throws(
    () =>
      loadConfig({
        ...validEnvironment,
        INITIAL_PARTNER_USERNAME: 'partner',
      }),
    /must be set together/,
  );

  assert.throws(
    () => loadConfig({ ...validEnvironment, JWT_SECRET: 'short' }),
    /Invalid server configuration/,
  );
});
