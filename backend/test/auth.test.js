import { after, before, test } from 'node:test';
import assert from 'node:assert/strict';

import { newDb } from 'pg-mem';
import request from 'supertest';

import { createApp } from '../src/app.js';
import { initializeDatabase, PARTNERS } from '../src/db/schema.js';

const jwtSecret = 'test-secret-with-more-than-thirty-two-characters';

let pool;
let app;

before(async () => {
  const database = newDb();
  const pg = database.adapters.createPg();
  pool = new pg.Pool();
  await initializeDatabase(pool);
  app = createApp({ pool, jwtSecret });
});

after(async () => {
  await pool.end();
});

test('lists available partners for registration', async () => {
  const response = await request(app).get('/api/v1/partners').expect(200);

  assert.equal(response.body.data.length, PARTNERS.length);
  assert.ok(response.body.data.every(({ id, name }) => id && name));
});

test('allows configured local web origins on any port', async () => {
  const localWebApp = createApp({
    pool,
    jwtSecret,
    corsOrigins: ['http://localhost:*', 'http://127.0.0.1:*'],
  });
  const origin = 'http://localhost:55475';

  await request(localWebApp)
    .get('/api/v1/partners')
    .set('Origin', origin)
    .expect('Access-Control-Allow-Origin', origin)
    .expect(200);

  await request(localWebApp)
    .get('/api/v1/partners')
    .set('Origin', 'https://localhost:55475')
    .expect(403);
});

test('registers a customer, hashes the password, and returns a usable token', async () => {
  const response = await request(app)
    .post('/api/v1/auth/register')
    .send({
      username: '  Test.Cust  ',
      email: 'Test.Customer@example.com',
      password: 'secure-password-1',
      partnerId: PARTNERS[0].id,
    })
    .expect(201);

  assert.equal(response.body.data.user.username, 'test.cust');
  assert.equal(response.body.data.user.email, 'test.customer@example.com');
  assert.equal(response.body.data.user.role, 'CUSTOMER');
  assert.equal(response.body.data.user.partnerId, PARTNERS[0].id);
  assert.ok(response.body.data.accessToken);
  assert.equal(JSON.stringify(response.body).includes('password_hash'), false);

  const stored = await pool.query(
    'SELECT password_hash FROM users WHERE username = $1',
    ['test.cust'],
  );
  assert.notEqual(stored.rows[0].password_hash, 'secure-password-1');
});

test('rejects duplicate usernames and emails without exposing account details', async () => {
  await request(app)
    .post('/api/v1/auth/register')
    .send({
      username: 'TEST.CUST',
      email: 'another@example.com',
      password: 'secure-password-2',
      partnerId: PARTNERS[0].id,
    })
    .expect(409);

  await request(app)
    .post('/api/v1/auth/register')
    .send({
      username: 'another.customer',
      email: 'TEST.CUSTOMER@example.com',
      password: 'secure-password-2',
      partnerId: PARTNERS[0].id,
    })
    .expect(409);
});

test('rejects invalid partners and malformed registration requests', async () => {
  await request(app)
    .post('/api/v1/auth/register')
    .send({
      username: 'another.customer',
      email: 'another@example.com',
      password: 'secure-password-2',
      partnerId: '00000000-0000-4000-8000-000000000000',
    })
    .expect(400);

  await request(app)
    .post('/api/v1/auth/register')
    .send({ username: 'x', email: 'not-an-email', password: 'short' })
    .expect(400);
});

test('logs in, serves the current user, and rejects incorrect credentials', async () => {
  const login = await request(app)
    .post('/api/v1/auth/login')
    .send({ username: 'TEST.CUST', password: 'secure-password-1' })
    .expect(200);
  const token = login.body.data.accessToken;

  const me = await request(app)
    .get('/api/v1/auth/me')
    .set('Authorization', `Bearer ${token}`)
    .expect(200);
  assert.equal(me.body.data.user.username, 'test.cust');
  assert.equal(me.body.data.user.role, 'CUSTOMER');

  await request(app)
    .post('/api/v1/auth/login')
    .send({ username: 'test.cust', password: 'incorrect-password' })
    .expect(401);
});

test('rejects missing and invalid bearer tokens', async () => {
  await request(app).get('/api/v1/auth/me').expect(401);
  await request(app)
    .get('/api/v1/auth/me')
    .set('Authorization', 'Bearer invalid-token')
    .expect(401);
});
