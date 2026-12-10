import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';
import assert from 'node:assert/strict';

import bcrypt from 'bcryptjs';
import { newDb } from 'pg-mem';
import request from 'supertest';

import { createApp } from '../src/app.js';
import { initializeDatabase, PARTNERS } from '../src/db/schema.js';

const jwtSecret = 'test-secret-with-more-than-thirty-two-characters';

let pool;
let app;
let partnerToken;
let customerToken;
let customerId;
let otherPartnerCustomerId;

before(async () => {
  const database = newDb();
  const pg = database.adapters.createPg();
  pool = new pg.Pool();
  await initializeDatabase(pool);

  const partnerId = randomUUID();
  await pool.query(
    `INSERT INTO users (id, username, email, password_hash, role, partner_id)
     VALUES ($1, $2, $3, $4, 'PARTNER', NULL)`,
    [
      partnerId,
      'test.partner',
      'partner@example.com',
      await bcrypt.hash('partner-password', 4),
    ],
  );
  await pool.query(
    'INSERT INTO partner_accounts (user_id, partner_id) VALUES ($1, $2)',
    [partnerId, PARTNERS[0].id],
  );

  app = createApp({ pool, jwtSecret });
  const partnerLogin = await request(app)
    .post('/api/v1/auth/login')
    .send({ username: 'test.partner', password: 'partner-password' })
    .expect(200);
  partnerToken = partnerLogin.body.data.accessToken;

  const customer = await request(app)
    .post('/api/v1/auth/register')
    .send({
      username: 'test.customer',
      email: 'customer@example.com',
      password: 'customer-password',
      partnerId: PARTNERS[0].id,
    })
    .expect(201);
  customerToken = customer.body.data.accessToken;
  customerId = customer.body.data.user.id;

  const otherPartnerCustomer = await request(app)
    .post('/api/v1/auth/register')
    .send({
      username: 'other.customer',
      email: 'other@example.com',
      password: 'customer-password',
      partnerId: PARTNERS[1].id,
    })
    .expect(201);
  otherPartnerCustomerId = otherPartnerCustomer.body.data.user.id;
});

after(async () => {
  await pool.end();
});

test('partner can look up only customers registered with its bank', async () => {
  const member = await request(app)
    .get(`/api/v1/members/${customerId}`)
    .set('Authorization', `Bearer ${partnerToken}`)
    .expect(200);

  assert.equal(member.body.data.id, customerId);
  assert.equal(member.body.data.username, 'test.customer');
  assert.equal(member.body.data.totalWeightKg, 0);

  await request(app)
    .get(`/api/v1/members/${otherPartnerCustomerId}`)
    .set('Authorization', `Bearer ${partnerToken}`)
    .expect(404);
});

test('partner records deposits visible to both the customer and its bank', async () => {
  const deposit = await request(app)
    .post('/api/v1/deposits')
    .set('Authorization', `Bearer ${partnerToken}`)
    .send({ customerId, weightKg: 1.25 })
    .expect(201);

  assert.equal(deposit.body.data.customerId, customerId);
  assert.equal(deposit.body.data.customerName, 'test.customer');
  assert.equal(deposit.body.data.weightKg, 1.25);
  assert.ok(deposit.body.data.createdAt);

  const customerHistory = await request(app)
    .get('/api/v1/deposits')
    .set('Authorization', `Bearer ${customerToken}`)
    .expect(200);
  assert.equal(customerHistory.body.data.length, 1);
  assert.equal(customerHistory.body.data[0].partnerName, PARTNERS[0].name);

  const member = await request(app)
    .get(`/api/v1/members/${customerId}`)
    .set('Authorization', `Bearer ${partnerToken}`)
    .expect(200);
  assert.equal(member.body.data.totalWeightKg, 1.25);

  const partnerHistory = await request(app)
    .get('/api/v1/deposits')
    .set('Authorization', `Bearer ${partnerToken}`)
    .expect(200);
  assert.equal(partnerHistory.body.data.length, 1);
});

test('rejects unauthorized and invalid deposit requests', async () => {
  await request(app).get('/api/v1/deposits').expect(401);

  await request(app)
    .post('/api/v1/deposits')
    .set('Authorization', `Bearer ${customerToken}`)
    .send({ customerId, weightKg: 0 })
    .expect(400);

  await request(app)
    .post('/api/v1/deposits')
    .set('Authorization', `Bearer ${partnerToken}`)
    .send({ customerId: otherPartnerCustomerId, weightKg: 0.5 })
    .expect(404);
});
