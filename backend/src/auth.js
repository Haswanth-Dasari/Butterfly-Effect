import jwt from 'jsonwebtoken';
import 'dotenv/config';

const SECRET = process.env.SESSION_SECRET;
const IS_PROD = process.env.NODE_ENV === 'production';

if (IS_PROD && (!SECRET || SECRET.length < 32)) {
  throw new Error('SESSION_SECRET must be at least 32 characters in production');
}

export function issueToken(actorId, branchId, userId = null) {
  return jwt.sign({ actorId, branchId, userId, type: 'access' }, SECRET, { expiresIn: '2h' });
}

export function issueRefreshToken(actorId, branchId, userId = null) {
  return jwt.sign({ actorId, branchId, userId, type: 'refresh' }, SECRET, { expiresIn: '30d' });
}

export function verifyRefreshToken(token) {
  const claim = jwt.verify(token, SECRET);
  if (claim.type !== 'refresh') {
    throw new Error('invalid refresh token type');
  }
  return claim;
}

export function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) {
    return res.status(401).json({ error: 'missing bearer token', code: 'UNAUTHORIZED', request_id: req.id });
  }
  try {
    const claim = jwt.verify(token, SECRET);
    if (claim.type && claim.type !== 'access') {
      return res.status(401).json({ error: 'invalid token type', code: 'UNAUTHORIZED', request_id: req.id });
    }
    req.actor = { actorId: claim.actorId, branchId: claim.branchId, userId: claim.userId ?? null };
    next();
  } catch {
    return res.status(401).json({ error: 'invalid or expired token', code: 'UNAUTHORIZED', request_id: req.id });
  }
}
