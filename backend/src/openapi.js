export function buildOpenApiSpec() {
  return {
    openapi: '3.0.3',
    info: {
      title: 'Butterfly Effect API',
      version: '2.0.0',
      description: 'Thin Express API over the PostgreSQL 16/18 Butterfly Effect simulation and story engine.',
    },
    components: {
      securitySchemes: {
        bearerAuth: { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
      },
    },
    paths: {
      '/healthz': {
        get: { summary: 'Database and event-chain health check', responses: { 200: { description: 'Healthy' }, 503: { description: 'Degraded' } } },
      },
      '/api/openapi.json': {
        get: { summary: 'OpenAPI 3.0 specification', responses: { 200: { description: 'OpenAPI JSON' } } },
      },
      '/api/join': {
        post: { summary: 'Join the Alderbrook village', responses: { 200: { description: 'JWT + actorId + branchId' }, 400: { description: 'Validation error' } } },
      },
      '/api/actions': {
        post: { summary: 'Execute a player action via apply_action()', security: [{ bearerAuth: [] }], responses: { 200: { description: 'Event ID' }, 400: { description: 'Validation/rule error' } } },
      },
      '/api/places': {
        get: { summary: 'List village places and branch stock', security: [{ bearerAuth: [] }], responses: { 200: { description: 'Places array' } } },
      },
      '/api/story/bookshelf': {
        get: { summary: 'List available story scenarios', responses: { 200: { description: 'Scenarios list' } } },
      },
      '/api/story/chapters/{scenarioKey}': {
        get: { summary: 'List chapter cards for a scenario', responses: { 200: { description: 'Chapters list' } } },
      },
      '/api/story/start': {
        post: { summary: 'Start a private story playthrough', responses: { 200: { description: 'JWT + actorId + branchId' } } },
      },
      '/api/story/journal': {
        get: { summary: 'Get reader margin journal entries', security: [{ bearerAuth: [] }], responses: { 200: { description: 'Journal entries' } } },
      },
      '/api/story/journal/search': {
        get: { summary: 'Full-text search over held clues', security: [{ bearerAuth: [] }], responses: { 200: { description: 'Ranked FTS hits' } } },
      },
      '/api/story/character': {
        get: { summary: 'Get protagonist character sheet', security: [{ bearerAuth: [] }], responses: { 200: { description: 'Character sheet' } } },
      },
      '/api/story/npc-memory/{npcId}': {
        get: { summary: 'Get events witnessed by an NPC', responses: { 200: { description: 'Witnessed events' } } },
      },
      '/api/story/turn-back': {
        post: { summary: 'Fork an alternate edition at a past tick', security: [{ bearerAuth: [] }], responses: { 201: { description: 'New edition metadata' } } },
      },
      '/api/story/editions': {
        get: { summary: 'List alternate editions for a playthrough', responses: { 200: { description: 'Editions list' } } },
      },
      '/api/story/export': {
        get: { summary: 'Export printable HTML edition of the playthrough', security: [{ bearerAuth: [] }], responses: { 200: { description: 'HTML book edition' } } },
      },
      '/api/admin/explain': {
        get: { summary: 'Run EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) for a hot SQL function', responses: { 200: { description: 'Query plan JSON' } } },
      },
      '/api/admin/slow-queries': {
        get: { summary: 'Read v_slow_queries (pg_stat_statements)', responses: { 200: { description: 'Slow queries' } } },
      },
      '/api/admin/mv-staleness': {
        get: { summary: 'Check materialized view staleness', responses: { 200: { description: 'Staleness report' } } },
      },
      '/api/admin/isolation-lab': {
        post: { summary: 'Run live last-loaf anomaly under READ COMMITTED vs SERIALIZABLE', responses: { 200: { description: 'Comparison results' } } },
      },
      '/api/admin/validate-scenario': {
        get: { summary: 'Validate scenario data integrity in SQL', responses: { 200: { description: 'Validation issues' } } },
      },
      '/api/admin/auth/register': {
        post: { summary: 'Register a database-backed user account', responses: { 201: { description: 'User ID' } } },
      },
      '/api/admin/auth/login': {
        post: { summary: 'Authenticate against pgcrypto password hash', responses: { 200: { description: 'User ID + JWT tokens' } } },
      },
      '/api/admin/auth/refresh': {
        post: { summary: 'Exchange refresh JWT for a new access + refresh token pair', responses: { 200: { description: 'New token pair' } } },
      },
    },
  };
}
