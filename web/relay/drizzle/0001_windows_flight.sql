-- A second authorized Sites publisher has its own lease and live snapshot.
-- Leave the original flight and single-publisher Node storage untouched.
CREATE TABLE windows_flight (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  run TEXT NOT NULL,
  seq INTEGER NOT NULL,
  received INTEGER NOT NULL,
  snapshot TEXT NOT NULL
);
