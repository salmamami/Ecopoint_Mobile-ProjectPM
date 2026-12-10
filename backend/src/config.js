import { z } from 'zod';

const configSchema = z.object({
  port: z.coerce.number().int().min(1).max(65535).default(3000),
  databaseUrl: z
    .string()
    .url()
    .refine((value) =>
      ['postgres:', 'postgresql:'].includes(new URL(value).protocol),
    ),
  jwtSecret: z.string().min(32),
  jwtExpiresIn: z.string().regex(/^\d+[smhd]$/).default('1h'),
  corsOrigins: z.array(z.string()).default([]),
  initialPartnerUsername: z.string().optional(),
  initialPartnerEmail: z.string().optional(),
  initialPartnerPassword: z
    .string()
    .min(8)
    .refine((password) => Buffer.byteLength(password, 'utf8') <= 72)
    .optional(),
});

export function loadConfig(env = process.env) {
  const parsed = configSchema.safeParse({
    port: env.PORT,
    databaseUrl: env.DATABASE_URL,
    jwtSecret: env.JWT_SECRET,
    jwtExpiresIn: env.JWT_EXPIRES_IN,
    corsOrigins: (env.CORS_ORIGIN ?? '')
      .split(',')
      .map((origin) => origin.trim())
      .filter(Boolean),
    initialPartnerUsername: env.INITIAL_PARTNER_USERNAME || undefined,
    initialPartnerEmail: env.INITIAL_PARTNER_EMAIL || undefined,
    initialPartnerPassword: env.INITIAL_PARTNER_PASSWORD || undefined,
  });

  if (!parsed.success) {
    throw new Error(`Invalid server configuration: ${parsed.error.message}`);
  }

  const values = parsed.data;
  const seedFields = [
    values.initialPartnerUsername,
    values.initialPartnerEmail,
    values.initialPartnerPassword,
  ];
  if (seedFields.some(Boolean) && !seedFields.every(Boolean)) {
    throw new Error(
      'INITIAL_PARTNER_USERNAME, INITIAL_PARTNER_EMAIL, and INITIAL_PARTNER_PASSWORD must be set together.',
    );
  }

  return values;
}
