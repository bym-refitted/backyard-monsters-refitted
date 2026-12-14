import { BaseType } from "../../enums/Base.js";
import { SaveKeys } from "../../enums/SaveKeys.js";
import { Status } from "../../enums/StatusCodes.js";
import { permissionErr } from "../../errors/errors.js";
import { ClientSafeError } from "../../middleware/clientSafeError.js";
import { Save } from "../../database/models/save.model.js";
import { User } from "../../database/models/user.model.js";
import { postgres, redis } from "../../server.js";
import { scaledInfernoTribes } from "../../services/maproom/inferno/scaledInfernoTribes.js";
import { FilterFrontendKeys } from "../../utils/FrontendKey.js";
import { getCurrentDateTime } from "../../utils/getCurrentDateTime.js";
import type { KoaController } from "../../utils/KoaController.js";
import { logger } from "../../utils/logger.js";
import { BaseSaveSchema } from "../../schemas/BaseSaveSchema.js";
import { academyHandler } from "../base/save/handlers/academyHandler.js";
import { attackLootHandler } from "../base/save/handlers/attackLootHandler.js";
import { attackerSiegeHandler } from "../base/save/handlers/attackerSiegeHandler.js";
import { buildingDataHandler } from "../base/save/handlers/buildingDataHandler.js";
import { defenderLootHandler } from "../base/save/handlers/defenderLootHandler.js";
import { purchaseHandler } from "../base/save/handlers/purchaseHandler.js";
import { resourcesHandler } from "../base/save/handlers/resourceHandler.js";
import { damageProtection } from "../../services/maproom/v2/damageProtection.js";
import { advanceBuildingTimers } from "../../services/base/advanceBuildingTimers.js";
import { visibleCredits } from "../../services/user/shinyLock.js";
import { calculateBaseLevel } from "../../services/base/calculateBaseLevel.js";
import { isEventBase, saveEventBaseAttack } from "../../services/events/replayable/eventBases.js";
import { isMolochBaseId, saveMolochYardAttack } from "../../services/events/hellRaisers/hellRaiserYards.js";

export const infernoSave: KoaController = async (ctx) => {
  const user: User = ctx.authUser;
  await postgres.em.populate(user, ["save", "infernosave"]);
  
  const userSave = user.save!;
  const userInfernoSave = user.infernosave;

  try {
    const body = ctx.request.body as Record<string, unknown>;
    const saveData = BaseSaveSchema.parse(body);

    // Fist attempt to find a user's Inferno base save
    const { basesaveid } = saveData;
    let baseSave = await postgres.em.findOne(Save, { basesaveid });

    // Otherwise, retrieve an event base, a Hell-Raisers Moloch yard or a moloch tribe and handle tribe save logic
    if (!baseSave) {
      const saveTribeAttack = isMolochBaseId(userSave.worldid, saveData.baseid)
        ? saveMolochYardAttack
        : isEventBase(saveData.baseid) ? saveEventBaseAttack : scaledInfernoTribes;

      const tribeSave = await saveTribeAttack(user, saveData);

      const filteredSave = FilterFrontendKeys(tribeSave);

      ctx.status = Status.OK;
      ctx.body = {
        error: 0,
        ...filteredSave,
      };
      return;
    }

    // Standard save logic for user or attacking another user
    const isOwner = baseSave.saveuserid === user.userid;
    const isAttack = !isOwner && baseSave.attackid !== 0;

    if (!isOwner && baseSave.attackid === 0) throw permissionErr();

    const storedHealthData = baseSave.buildinghealthdata;

    for (const key of isAttack ? Save.attackSaveKeys : Save.saveKeys) {
      const value = body[key] as string;

      switch (key) {
        case SaveKeys.RESOURCES:
          resourcesHandler(baseSave, value);
          userSave.iresources = baseSave.resources;
          break;

        case SaveKeys.POINTS:
          baseSave.points = value.toString();
          break;

        case SaveKeys.BASEVALUE:
          baseSave.basevalue = value.toString();
          break;

        case SaveKeys.ACADEMY:
          academyHandler(ctx, baseSave);
          break;

        case SaveKeys.BUILDINGDATA:
          if (saveData.buildingdata == null) break;

          if (isAttack) {
            buildingDataHandler(saveData.buildingdata, baseSave);
          } else {
            baseSave[SaveKeys.BUILDINGDATA] = saveData.buildingdata;
          }
          break;

        // Inferno attacks can't use siege weapons, but the client still sends them. Without this
        // case the default below would write the attacker's weapons onto the defender's save.
        case SaveKeys.ATTACKERSIEGE:
          if (isAttack) attackerSiegeHandler(saveData.attackersiege, userSave);
          break;

        default:
          if (value) {
            const save = baseSave as unknown as Record<string, unknown>;
            try {
              save[key] = JSON.parse(value);
            } catch (_) {
              save[key] = value;
            }
          }
      }
    }

    if (!isAttack && saveData.purchase) {
      purchaseHandler(ctx, saveData.purchase, baseSave);
    }

    if (isAttack && saveData.attackcreatures && userInfernoSave) {
      userInfernoSave.monsters = saveData.attackcreatures;
    }

    if (isAttack && !isOwner) {
      attackLootHandler(saveData.attackloot, userSave, SaveKeys.IRESOURCES);

      if (saveData.resources) {
        const defenderMainSave = await postgres.em.findOne(Save, {
          saveuserid: baseSave.saveuserid,
          type: BaseType.MAIN,
        });

        if (defenderMainSave) {
          defenderLootHandler(saveData.resources, defenderMainSave, SaveKeys.IRESOURCES);
          postgres.em.persist(defenderMainSave);

          baseSave.resources = { ...defenderMainSave.iresources };
        }
      }
    }

    if (isAttack) postgres.em.persist(userSave);

    if (isAttack) baseSave.attackid = saveData.over ? 0 : baseSave.attackid;

    if (isAttack && saveData.over) {
      await damageProtection(baseSave);
    }

    const now = getCurrentDateTime();

    if (isAttack && baseSave.buildingdata) {
      baseSave.buildingdata = advanceBuildingTimers(baseSave.buildingdata, storedHealthData, now - baseSave.savetime);
    }

    baseSave.id = baseSave.savetime;
    baseSave.savetime = now;

    if (baseSave.type === BaseType.INFERNO) {
      baseSave.level = calculateBaseLevel(baseSave.points, baseSave.basevalue);
    }

    if (!isAttack) {
      await redis.setex(`last-seen:inferno:${user.userid}`, 120, getCurrentDateTime().toString());
    }

    baseSave.champion = [];

    postgres.em.persist(baseSave);
    await postgres.em.flush();

    const filteredSave = FilterFrontendKeys(baseSave);
    const credits = visibleCredits(user, userSave.credits);

    ctx.status = Status.OK;
    ctx.body = {
      error: 0,
      ...filteredSave,
      champion: [],
      credits,
    };
  } catch (err) {
    logger.error(`Failed to save inferno base for user: ${user.username}: ${err}`);

    if (err instanceof ClientSafeError) throw err;
    throw new Error("An unexpected error occurred while saving this base.");
  }
};
