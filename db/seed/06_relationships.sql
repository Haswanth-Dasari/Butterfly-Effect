-- Social graph of Alderbrook villagers for rumour propagation.
INSERT INTO relationship (actor_a, actor_b, kind, strength)
SELECT a1.actor_id, a2.actor_id, v.kind, v.strength
FROM (VALUES
    ('Maren',        'Tobin',         'neighbor', 4),
    ('Maren',        'Elspeth Dunn',  'kin',      5),
    ('Maren',        'Ines',          'friend',   4),
    ('Tobin',        'Rowan Hollis',  'guild',    4),
    ('Tobin',        'Old Wick',      'rival',    2),
    ('Ines',         'Hugh Hartley',  'neighbor', 3),
    ('Hugh Hartley', 'Silas Brook',   'guild',    3),
    ('Silas Brook',  'Garth Thorn',   'friend',   3),
    ('Garth Thorn',  'Bram Thorn',    'kin',      5),
    ('Bram Thorn',   'Roger Carter',  'friend',   3)
) AS v(n1, n2, kind, strength)
JOIN actor a1 ON a1.name = v.n1
JOIN actor a2 ON a2.name = v.n2
ON CONFLICT DO NOTHING;
