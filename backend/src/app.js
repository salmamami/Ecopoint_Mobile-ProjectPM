import cors from 'cors';
import express from 'express';
import { rateLimit } from 'express-rate-limit';
import helmet from 'helmet';
import { z } from 'zod';

import { AuthError, createAuthService } from './auth/service.js';

const loginSchema = z.object({
  username: z
    .string()
    .trim()
    .min(3)
    .max(32)
    .regex(/^[a-zA-Z0-9._-]+$/),
  password: z
    .string()
    .min(8)
    .max(72)
    .refine((password) => Buffer.byteLength(password, 'utf8') <= 72),
});

const registerSchema = z.object({
  username: z.string().trim().min(3).max(32).regex(/^[a-zA-Z0-9._-]+$/),
  email: z.string().trim().email().max(254),
  password: z
    .string()
    .min(8)
    .max(72)
    .refine((password) => Buffer.byteLength(password, 'utf8') <= 72),
  partnerId: z.string().uuid(),
});

function errorResponse(res, status, code, message, details) {
  return res.status(status).json({
    error: {
      code,
      message,
      ...(details ? { details } : {}),
    },
  });
}

function isAllowedOrigin(origin, corsOrigins) {
  if (corsOrigins.includes(origin)) return true;

  return corsOrigins.some((allowedOrigin) => {
    if (allowedOrigin === 'http://localhost:*') {
      return /^http:\/\/localhost(?::\d+)?$/.test(origin);
    }
    if (allowedOrigin === 'http://127.0.0.1:*') {
      return /^http:\/\/127\.0\.0\.1(?::\d+)?$/.test(origin);
    }
    return false;
  });
}

export function createApp({ pool, jwtSecret, jwtExpiresIn = '1h', corsOrigins = [] }) {
  const app = express();
  const auth = createAuthService({ pool, jwtSecret, jwtExpiresIn });

  app.disable('x-powered-by');
  app.use(helmet());
  app.use(
    cors({
      origin(origin, callback) {
        if (
          !origin ||
          corsOrigins.length === 0 ||
          isAllowedOrigin(origin, corsOrigins)
        ) {
          callback(null, true);
          return;
        }
        callback(new Error('Origin is not allowed by CORS.'));
      },
    }),
  );
  app.use(express.json({ limit: '16kb' }));

  app.get('/api/v1/health', (_req, res) => {
    res.json({ status: 'ok' });
  });

  app.get('/api/v1/partners', async (_req, res, next) => {
    try {
      res.json({ data: await auth.listPartners() });
    } catch (error) {
      next(error);
    }
  });

  const authRateLimit = rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: 30,
    standardHeaders: 'draft-8',
    legacyHeaders: false,
  });

  app.post('/api/v1/auth/register', authRateLimit, async (req, res, next) => {
    const parsed = registerSchema.safeParse(req.body);
    if (!parsed.success) {
      return errorResponse(
        res,
        400,
        'VALIDATION_ERROR',
        'Periksa kembali data pendaftaran.',
        parsed.error.issues.map(({ path, message }) => ({
          field: path.join('.'),
          message,
        })),
      );
    }

    try {
      const result = await auth.register(parsed.data);
      res.status(201).json({ data: result });
    } catch (error) {
      next(error);
    }
  });

  app.post('/api/v1/auth/login', authRateLimit, async (req, res, next) => {
    const parsed = loginSchema.safeParse(req.body);
    if (!parsed.success) {
      return errorResponse(
        res,
        400,
        'VALIDATION_ERROR',
        'Masukkan username dan password.',
        parsed.error.issues.map(({ path, message }) => ({
          field: path.join('.'),
          message,
        })),
      );
    }

    try {
      const result = await auth.login(parsed.data);
      res.json({ data: result });
    } catch (error) {
      next(error);
    }
  });

  app.get('/api/v1/auth/me', async (req, res, next) => {
    const authorization = req.get('authorization') ?? '';
    const match = /^Bearer\s+(.+)$/i.exec(authorization);
    if (!match) {
      return errorResponse(
        res,
        401,
        'AUTH_REQUIRED',
        'Silakan login untuk melanjutkan.',
      );
    }

    try {
      res.json({ data: { user: await auth.authenticate(match[1]) } });
    } catch (error) {
      next(error);
    }
  });

  app.use((_req, res) => {
    errorResponse(res, 404, 'NOT_FOUND', 'Endpoint tidak ditemukan.');
  });

  app.use((error, _req, res, _next) => {
    if (error instanceof AuthError) {
      return errorResponse(res, error.status, error.code, error.message);
    }
    if (error instanceof SyntaxError && 'body' in error) {
      return errorResponse(res, 400, 'INVALID_JSON', 'Format JSON tidak valid.');
    }
    if (error.message === 'Origin is not allowed by CORS.') {
      return errorResponse(res, 403, 'CORS_ORIGIN_DENIED', error.message);
    }
    console.error('Unhandled API error:', error);
    return errorResponse(
      res,
      500,
      'INTERNAL_ERROR',
      'Terjadi kesalahan pada server.',
    );
  });

  return app;
}
