import z from "zod";

import { getFlags } from "../../../game-data/flags.js";
import { BaseMode, BaseType } from "../../../enums/Base.js";
import { Status } from "../../../enums/StatusCodes.js";
import { saveFailureErr } from "../../../errors/errors.js";
import { Save } from "../../../database/models/save.model.js";
import { User } from "../../../database/models/user.model.js";
import { postgres, redis } from "../../../server.js";
import { getCurrentDateTime } from "../../../utils/getCurrentDateTime.js";
import type { KoaController } from "../../../utils/KoaController.js";
import { baseModeBuild } from "../load/modes/baseModeBuild.js";
import { baseModeView } from "../load/modes/baseModeView.js";
import { infernoModeView } from "../load/modes/infernoModeView.js";
import { extractTownHall } from "../../../utils/extractTownHall.js";
import { mapSaveData } from "../../../services/base/mapSaveData.js";
import { getAllianceData } from "../../../services/alliance/allianceData.js";
import { runningPowerups } from "../../../services/alliance/powerups.js";
import { visibleCredits } from "../../../services/user/shinyLock.js";
import { isInKrallenMapRoom } from "../../../services/events/krallen/krallenRound.js";
import { isEventBase, loadEventBase } from "../../../services/events/replayable/eventBases.js";
import { isMolochBaseId, loadMolochYard } from "../../../services/events/hellRaisers/hellRaiserYards.js";

const UpdateSavedSchema = z.object({
  type: z.string(),
  version: z.string(),
  lastupdate: z.string(),
  baseid: z.string(),
  mapversion: z.coerce.number(),
});

/**
 * Controller responsible for handling periodic polling updates from the client every 30 seconds.
 * The update can occur in either "build" or "view" mode, depending on the type sent from the client.
 *
 * @param {object} ctx - The Koa context object.
 * @throws Will throw an error if the save operation fails.
 */
export const updateSaved: KoaController = async (ctx) => {
  const user: User = ctx.authUser;
  await postgres.em.populate(user, ["save"]);

  const userSave = user.save!;
  const worldid = user.save?.worldid;
  const { baseid, type, mapversion } = UpdateSavedSchema.parse(ctx.request.body);

  let baseSave: Save | null = null;

  switch (type) {
    case BaseMode.BUILD:
      baseSave = await baseModeBuild(user, baseid);
      redis.setex(`last-seen:main:${user.userid}`, 120, getCurrentDateTime().toString());
      break;

    case BaseMode.IVIEW:
    case BaseMode.IATTACK:
      baseSave = await infernoModeView(user, baseid);
      break;

    default:
      if (isEventBase(baseid)) {
        baseSave = await loadEventBase(user, baseid);
        break;
      }

      if (isMolochBaseId(worldid, baseid)) {
        baseSave = await loadMolochYard(user, baseid);
        break;
      }

      baseSave = await baseModeView(baseid, mapversion, worldid, user);
      break;
  }

  if (!baseSave) throw saveFailureErr();

  const isOwner = user.userid === baseSave.userid;
  const isInferno = baseSave.type === BaseType.INFERNO;

  const filteredSave = await mapSaveData(baseSave, user);
  const savetime = getCurrentDateTime();

  filteredSave.savetime = savetime;
  filteredSave.id = savetime;

  const flags = getFlags();
  flags.discordOldEnough = Number(ctx.meetsDiscordAgeCheck);

  const townHall = extractTownHall(userSave.buildingdata || {});
  flags.maproom2 = userSave.mr2upgraded || (townHall && townHall.l >= 6) ? 1 : 0;
  flags.mr2upgraded = userSave.mr2upgraded ? 1 : 0;
  flags.krallen = isInKrallenMapRoom(userSave) ? 1 : 0;

  const credits = visibleCredits(user, userSave.credits);

  const isOwnMainYard = isOwner && !isInferno;
  
  const alliance = isOwnMainYard ? await getAllianceData(user) : null;
  const powerups = isOwnMainYard ? await runningPowerups(user.alliance_id) : null;

  ctx.status = Status.OK;
  ctx.body = {
    error: 0,
    flags,
    ...filteredSave,
    credits,
    ...(alliance && { alliancedata: alliance }),
    ...(powerups && { powerups }),
  };
};
