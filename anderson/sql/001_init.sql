CREATE SCHEMA IF NOT EXISTS anderson;
CREATE SCHEMA IF NOT EXISTS n8n;

CREATE TABLE anderson.contacts (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  chat_id text NOT NULL UNIQUE,
  display_name text,
  manual_opened boolean NOT NULL DEFAULT false,
  automation_enabled boolean NOT NULL DEFAULT false,
  opted_out boolean NOT NULL DEFAULT false,
  human_owner text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CHECK (NOT automation_enabled OR (manual_opened AND NOT opted_out AND human_owner IS NULL))
);

CREATE TABLE anderson.messages (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  channel text NOT NULL DEFAULT 'waha',
  external_id text NOT NULL,
  contact_id bigint NOT NULL REFERENCES anderson.contacts(id),
  direction text NOT NULL CHECK (direction IN ('inbound', 'outbound')),
  kind text NOT NULL CHECK (kind IN ('text', 'audio', 'other')),
  body text NOT NULL DEFAULT '',
  media_url text,
  media_mime text,
  received_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (channel, external_id)
);
CREATE INDEX messages_contact_time_idx ON anderson.messages(contact_id, received_at DESC);

CREATE TABLE anderson.deliverables (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  contact_id bigint NOT NULL REFERENCES anderson.contacts(id),
  campaign text NOT NULL,
  title text NOT NULL,
  version text NOT NULL,
  approved_url text,
  status text NOT NULL DEFAULT 'sent'
    CHECK (status IN ('sent', 'feedback_requested', 'changes_requested', 'approved')),
  sent_at timestamptz NOT NULL DEFAULT now(),
  feedback_due_at timestamptz,
  reminder_count integer NOT NULL DEFAULT 0 CHECK (reminder_count BETWEEN 0 AND 1),
  owner text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE anderson.tasks (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  contact_id bigint NOT NULL REFERENCES anderson.contacts(id),
  deliverable_id bigint REFERENCES anderson.deliverables(id),
  kind text NOT NULL,
  due_at timestamptz NOT NULL,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'reserved', 'sent', 'cancelled', 'failed')),
  idempotency_key text NOT NULL UNIQUE,
  attempt_count integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);
