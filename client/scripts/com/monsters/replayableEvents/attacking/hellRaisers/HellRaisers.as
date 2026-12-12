package com.monsters.replayableEvents.attacking.hellRaisers {
    import com.monsters.enums.EnumYardType;
    import com.monsters.events.AttackEvent;
    import com.monsters.frontPage.messages.KeywordMessage;
    import com.monsters.frontPage.messages.Message;
    import com.monsters.managers.InstanceManager;
    import com.monsters.maproom3.MapRoom3Cell;
    import com.monsters.maproom_manager.MapRoomManager;
    import com.monsters.replayableEvents.IReplayableEventUI;
    import com.monsters.replayableEvents.Maproom3EventHUD;
    import com.monsters.replayableEvents.ReplayableEvent;
    import com.monsters.replayableEvents.ReplayableEventHandler;
    import com.monsters.replayableEvents.attacking.hellRaisers.messages.HellRaisersEndMessage;
    import com.monsters.replayableEvents.attacking.hellRaisers.messages.HellRaisersPromoMessage;
    import com.monsters.replayableEvents.attacking.hellRaisers.messages.HellRaisersStartMessage;
    import com.monsters.replayableEvents.attacking.hellRaisers.popups.HellRaisersBattleSummary;
    import flash.utils.setTimeout;

    public class HellRaisers extends ReplayableEvent {

        // public static const k_eventPage:String = "http://www.kixeye.com/hell-raisers";
        public static const k_eventPage:String = "https://backyardmonsters.fandom.com/wiki/Hell-Raisers";

        private static const k_hellRaisersTribeID:uint = uint("derp");

        public static const MOLOCH_PORTRAIT:String = "worldmap/rollover/tribe_moloch.png";

        private static const k_xpByYardLevel:Object = {15: 19, 20: 28, 25: 42, 30: 66, 35: 78, 40: 138, 45: 220, 50: 330, 55: 395};

        public function HellRaisers() {
            _name = "Hell Raisers";
            _progress = -1;
            _priority = 0;
            _id = 7;
            _buttonCopy = KEYS.Get("btn_info");
            // _titleImage = "events/hellraisers/hellraisers_title.png";
            _eventStoreTitleImage = "events/hellraisers/hellraisers_event_store_title.png";
            // _imageURL = "events/hellraisers/hellraisers_reward.png";
            // _messages = Vector.<Message>([new HellRaisersPromoMessage("hellraiserspop1"), new HellRaisersPromoMessage("hellraiserspop2"), new HellRaisersPromoMessage("hellraiserspop3"), new HellRaisersStartMessage(), new KeywordMessage("hellraisersend", null, null, false)]);
            _messages = Vector.<Message>([new HellRaisersPromoMessage("hellraiserspop1"), new HellRaisersPromoMessage("hellraiserspop2"), new HellRaisersPromoMessage("hellraiserspop3"), new HellRaisersStartMessage(), new HellRaisersEndMessage()]);
            super();
            _originalStartDate = 0;
            _duration = _DEFAULT_EVENT_DURATION;
        }

        override public function get preEventHUDImageURL():String {
            return "events/hellraisers/preEventHud.png";
        }

        override public function get eventHUDImageURL():String {
            return "events/hellraisers/eventHud.png";
        }

        /**
         * Runs on every base load. The server awards the XP for each Moloch yard destroyed, so the score is fetched
         * here, as Wrath of the Champion does, and coming home shows it without reloading the game.
         */
        override protected function onInitialize():void {
            GLOBAL.eventDispatcher.addEventListener(AttackEvent.ATTACK_OVER, this.onAttackEnd);
            getServerScore();
        }

        protected function onAttackEnd(param1:AttackEvent):void {
            var xpEarned:uint = 0;
            // if (param1.attackType == k_hellRaisersTribeID) {
            if (isMolochYardAttack()) {
                // _loc2_ = this.getBasesWorthInXP();
                xpEarned = param1.wasBaseDestroyed ? getYardXP() : 0;
                POPUPS.Push(new HellRaisersBattleSummary(param1.wasBaseDestroyed, xpEarned).graphic);
                // score += _loc2_;
                // The server awarded the XP with the destroy; only shown here until the next load fetches its score
                if (_score >= 0)
                    _score += xpEarned;

                ReplayableEventHandler.eventXP += xpEarned;
            }
        }

        /**
         * Shows the player's XP balance (XP earned less XP spent in the event store) as the server reports it: the
         * event HUD and the event store read ReplayableEventHandler.eventXP, which nothing else sets.
         */
        override protected function setScoreFromServer(param1:Object):void {
            super.setScoreFromServer(param1);

            if (param1 && param1.hasOwnProperty("xpbalance"))
                ReplayableEventHandler.eventXP = uint(param1.xpbalance);
        }

        /** Whether the yard loaded is a Moloch yard, scouted or attacked; set by prepareYardLoad. */
        private static var s_isInMolochYard:Boolean = false;

        /**
         * Called for every yard load. Map Room 3 sends Moloch yards as Inferno yard cells, which is how the map draws
         * them, but they load as an ordinary tribe yard: the player attacks from the overworld, with their housed
         * monsters, flinger and catapult, in the overworld HUD. Only the yard's own side is Moloch's: its Inferno
         * buildings, the Sulphur venom on overworld monsters and the Inferno music.
         *
         * @param baseMode The mode the yard loads in
         * @param baseType The yard type the load was asked for
         * @return The yard type to load it as
         */
        public static function prepareYardLoad(baseMode:String, baseType:int):int {
            var isScoutOrAttack:Boolean = baseMode == GLOBAL.e_BASE_MODE.VIEW || baseMode == GLOBAL.e_BASE_MODE.WMVIEW || baseMode == GLOBAL.e_BASE_MODE.ATTACK || baseMode == GLOBAL.e_BASE_MODE.WMATTACK;

            s_isInMolochYard = MapRoomManager.instance.isInMapRoom3 && isScoutOrAttack && baseType == EnumYardType.INFERNO_YARD;

            return s_isInMolochYard ? EnumYardType.EMPTY : baseType;
        }

        /**
         * Checks whether one of the event's front-page messages is the one for now: the promo for how long is left
         * before the start (more than 3 days, more than 1 day, under 1 day), the start message while it runs, or the
         * end message once it's over, as getCurrentMessage picks them. The front page shows the first message it
         * hasn't shown before, so without this the messages followed each other one per session, whatever the date.
         *
         * @param message One of the event's messages
         * @return Whether it is due
         */
        public static function isMessageDue(message:Message):Boolean {
            var hellRaisers:HellRaisers = ReplayableEventHandler.activeEvent as HellRaisers;

            return Boolean(hellRaisers) && hellRaisers.getCurrentMessage() == message;
        }

        /**
         * Whether the yard loaded is a Moloch yard, scouted or attacked. A tribe id can't tell them apart, as player
         * yards have the same `wmid` 0.
         */
        public static function isInMolochYard():Boolean {
            return s_isInMolochYard;
        }

        /**
         * Puts back the normal Map Room 3 state when the map opens from a Moloch yard: the overworld buildings and
         * the normal music, in place of the Inferno ones the yard used.
         */
        public static function leaveMolochYard():void {
            s_isInMolochYard = false;
            GLOBAL.SetBuildingProps();
            SOUNDS.PlayMusic("musicbuild");
        }

        /**
         * Whether the attack under way is on a Moloch yard.
         */
        public static function isMolochYardAttack():Boolean {
            var isAttacking:Boolean = GLOBAL.mode == GLOBAL.e_BASE_MODE.ATTACK || GLOBAL.mode == GLOBAL.e_BASE_MODE.WMATTACK;

            return isInMolochYard() && isAttacking;
        }

        /**
         * Ends the attack as soon as a Moloch yard's Under Hall falls, which shows the battle summary. Deferred to the
         * next frame so the attack doesn't end in the middle of the damage that destroyed it.
         */
        public static function onUnderHallDestroyed():void {
            if (isMolochYardAttack()) {
                setTimeout(ATTACK.End, 0);
            }
        }

        /**
         * The XP for the Moloch yard being attacked, by the level of its Map Room 3 cell.
         */
        private function getYardXP():uint {
            var yardCell:MapRoom3Cell = GLOBAL._currentCell as MapRoom3Cell;
            var yardLevel:int = yardCell ? yardCell.baseLevel : 0;

            return uint(k_xpByYardLevel[yardLevel]);
        }

        private function getBasesWorthInXP():Number {
            var _loc1_:uint = 0;
            var _loc3_:BFOUNDATION = null;
            var _loc2_:Vector.<Object> = InstanceManager.getInstancesByClass(BFOUNDATION);
            for each (_loc3_ in _loc2_) {
                _loc1_++;
            }
            return _loc1_;
        }

        override public function createNewUI():IReplayableEventUI {
            return new Maproom3EventHUD();
        }

        override public function doesQualify():Boolean {
            // return MapRoomManager.instance.isInMapRoom3;
            var isAtHome:Boolean = GLOBAL.mode == GLOBAL.e_BASE_MODE.BUILD && BASE.isMainYard;

            return isAtHome && MapRoomManager.instance.isInMapRoom3;
        }
    }
}
