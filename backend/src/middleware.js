import crypto from 'node:crypto';

export function requestIdMiddleware(req, res, next) {
  const id = String(req.headers['x-request-id'] || crypto.randomUUID());
  req.id = id;
  res.setHeader('X-Request-Id', id);
  next();
}

export function structuredLogger(req, res, next) {
  const start = process.hrtime.bigint();
  res.on('finish', () => {
    if (process.env.NODE_ENV === 'test') return;
    const durationMs = Number(process.hrtime.bigint() - start) / 1e6;
    console.log(JSON.stringify({
      level: res.statusCode >= 500 ? 'error' : 'info',
      request_id: req.id,
      method: req.method,
      path: req.originalUrl,
      status: res.statusCode,
      duration_ms: Math.round(durationMs * 100) / 100,
    }));
  });
  next();
}

export function validate(schema, source = 'body') {
  return (req, res, next) => {
    const parsed = schema.safeParse(req[source] ?? {});
    if (!parsed.success) {
      return res.status(400).json({
        error: parsed.error.issues.map((i) => `${i.path.join('.') || source}: ${i.message}`).join('; '),
        code: 'VALIDATION_ERROR',
        details: parsed.error.issues,
        request_id: req.id,
      });
    }
    req.validated = parsed.data;
    next();
  };
}

// eslint-disable-next-line no-unused-vars
export function errorHandler(err, req, res, next) {
  if (process.env.NODE_ENV !== 'test') {
    console.error(JSON.stringify({
      level: 'error',
      request_id: req.id,
      message: err.message,
      code: err.code || 'INTERNAL_ERROR',
    }));
  }
  const status = err.statusCode || 500;
  res.status(status).json({
    error: status >= 500 ? 'internal error' : err.message,
    code: err.code || 'INTERNAL_ERROR',
    request_id: req.id,
  });
}
