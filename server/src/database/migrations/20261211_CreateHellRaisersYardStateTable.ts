import { Migration } from "@mikro-orm/migrations";

/**
 * Creates bym.hell_raisers_yard_state, the shared state of a Hell-Raisers Moloch yard in one run: its damage,
 * defenders and when it was destroyed. Keyed by the run, so rows from earlier runs are never read again; they can be
 * deleted by hand (see docs/hell-raisers-plan.md).
 */
export class CreateHellRaisersYardStateTable extends Migration {
  async up(): Promise<void> {
    await this.execute(`
      CREATE TABLE IF NOT EXISTS bym.hell_raisers_yard_state (
        id                 SERIAL PRIMARY KEY,
        worldid            VARCHAR(255) NOT NULL REFERENCES bym.world(uuid) ON DELETE CASCADE,
        run_start          INTEGER NOT NULL,
        x                  INTEGER NOT NULL,
        y                  INTEGER NOT NULL,
        damage             INTEGER NOT NULL DEFAULT 0,
        buildinghealthdata JSONB NOT NULL DEFAULT '{}',
        monsters           JSONB,
        destroyed_at       TIMESTAMP,
        created_at         TIMESTAMP NOT NULL DEFAULT NOW(),
        CONSTRAINT hell_raisers_yard_state_worldid_run_start_x_y_unique UNIQUE (worldid, run_start, x, y)
      )
    `);

    await this.execute(`CREATE INDEX IF NOT EXISTS hell_raisers_yard_state_run_start_index ON bym.hell_raisers_yard_state (run_start)`);
  }
}
