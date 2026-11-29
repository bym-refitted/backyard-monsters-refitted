import z from "zod";

import { MAX_FRIENDS } from "../config/FriendConfig.js";
import { GiftTarget } from "../enums/Gift.js";

/**
 * Gift ids the client reports in a save: the sacks it collected, and the accepted
 * gifts it has shown the sender. Sent as a JSON array of numbers.
 */
export const GiftIdsSchema = z
  .string()
  .optional()
  .transform((data) => {
    if (!data) return [];

    try {
      const parsed = JSON.parse(data);

      if (!Array.isArray(parsed)) return [];

      return parsed.map(Number).filter((id) => Number.isInteger(id) && id > 0);
    } catch (_) {
      return [];
    }
  });

const userIdSchema = z.coerce.number().int().positive();

/**
 * Schema for sending gifts: `recipients` is `GiftTarget.ALL` for every friend,
 * or the ids of the friends picked.
 */
export const SendGiftSchema = z.object({
  recipients: z.union([z.enum(GiftTarget), z.array(userIdSchema).min(1).max(MAX_FRIENDS)]),
});
