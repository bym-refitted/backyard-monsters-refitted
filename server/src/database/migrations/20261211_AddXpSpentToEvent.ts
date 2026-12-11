import { Migration } from "@mikro-orm/migrations";

/**
 * Adds bym.event.xp_spent, the XP a player has spent in an event's store during a run. Their XP balance is the run's
 * score (all XP earned) less this.
 */
export class AddXpSpentToEvent extends Migration {
  async up(): Promise<void> {
    await this.execute(`
      ALTER TABLE bym.event
        ADD COLUMN IF NOT EXISTS xp_spent INTEGER NOT NULL DEFAULT 0
    `);
  }
}
