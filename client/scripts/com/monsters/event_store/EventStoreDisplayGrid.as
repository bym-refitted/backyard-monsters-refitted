package com.monsters.event_store {
    import com.monsters.display.ScrollSetV;
    import com.monsters.replayableEvents.ReplayableEvent;
    import com.monsters.replayableEvents.ReplayableEventHandler;
    import com.monsters.rewarding.RewardLibrary;
    import com.monsters.rewarding.rewards.UnblockUnlockMonsterAward;
    import flash.display.Sprite;

    public class EventStoreDisplayGrid extends Sprite {

        private static const MAX_ITEMS_PER_ROW:uint = 5;

        private static const X_BUFFER:Number = 10;

        private static const Y_BUFFER:Number = 10;

        private var m_ScrollContents:Sprite;

        private var m_ScrollSpacer:Sprite;

        private var m_ScrollMask:Sprite;

        private var m_ScrollBar:ScrollSetV;

        private var m_DisplayItems:Vector.<EventStorePrize>;

        private var m_AvailablePrizes:Array = null;

        public function EventStoreDisplayGrid(param1:Sprite) {
            this.m_DisplayItems = new Vector.<EventStorePrize>();
            super();
            this.m_ScrollContents = new Sprite();
            addChild(this.m_ScrollContents);
            this.m_ScrollSpacer = new Sprite();
            this.m_ScrollSpacer.graphics.beginFill(16777215, 0.01);
            this.m_ScrollSpacer.graphics.drawRect(0, 0, 2, 2);
            this.m_ScrollSpacer.graphics.endFill();
            this.m_ScrollContents.addChild(this.m_ScrollSpacer);
            this.m_ScrollMask = new Sprite();
            this.m_ScrollMask.graphics.beginFill(16777215, 0.01);
            this.m_ScrollMask.graphics.drawRect(0, 0, param1.width, param1.height);
            this.m_ScrollMask.graphics.endFill();
            this.m_ScrollMask.mouseEnabled = false;
            this.m_ScrollMask.mouseChildren = false;
            this.m_ScrollContents.mask = this.m_ScrollMask;
            addChild(this.m_ScrollMask);
            this.m_ScrollBar = new ScrollSetV(this.m_ScrollContents, this.m_ScrollMask, true);
            this.m_ScrollBar.x = param1.width - this.m_ScrollBar.width;
            addChild(this.m_ScrollBar);
        }

        internal function Populate():void {
            var activeEvent:ReplayableEvent = ReplayableEventHandler.activeEvent;

            if (!activeEvent)
                return;

            ReplayableEventHandler.callServerMethod("geteventstore", [["eventid", activeEvent.eventID]], this.onStoreLoaded);
        }

        /**
         * Shows the store the server sent: the player's XP balance and its prizes.
         */
        private function onStoreLoaded(response:Object):void {
            if (!response || response.error || !(response.items is Array))
                return;

            ReplayableEventHandler.eventXP = uint(response.xpbalance);
            EventStorePopup.instance.showXPBalance();
            this.Clear();
            this.OnAvailableItemsLoaded(response.items as Array);
        }

        private function OnAvailableItemsLoaded(storeItems:Array):void {
            this.m_AvailablePrizes = [];

            for each (var storeItem:Object in storeItems) {
                var prizeData:Object = EventStorePrizeData.FindEventStorePrizeData(storeItem.id);

                if (!prizeData)
                    continue;

                prizeData.xpcost = storeItem.xpcost;
                prizeData.owned = storeItem.owned || isMonsterUnlockedInLocker(prizeData.correspondingRewardId);
                prizeData.locked = storeItem.locked;
                prizeData.requires = storeItem.requires;
                this.m_AvailablePrizes.push(prizeData);
            }

            this._Populate();
        }

        /**
         * Checks whether a prize that unlocks a monster has nothing left to give, because the player has already
         * unlocked that monster in the Monster Locker. Town Hall 5 only un-hides Vorg and Slimeattikus, so a player
         * who then unlocked them there holds neither event reward but has no use for the prize.
         *
         * @param rewardId The reward the prize grants
         * @return Whether the prize's monster is already unlocked
         */
        private static function isMonsterUnlockedInLocker(rewardId:String):Boolean {
            var monsterReward:UnblockUnlockMonsterAward = RewardLibrary.getRewardByID(rewardId) as UnblockUnlockMonsterAward;

            if (!monsterReward || !CREATURELOCKER._lockerData)
                return false;

            var lockerEntry:Object = CREATURELOCKER._lockerData[monsterReward.monsterID];

            return Boolean(lockerEntry) && lockerEntry.t == 2;
        }

        private function _Populate():void {
            var _loc1_:int = 0;
            var _loc5_:EventStorePrize = null;
            if (this.m_AvailablePrizes == null) {
                return;
            }
            var _loc2_:Number = X_BUFFER;
            var _loc3_:Number = Y_BUFFER;
            var _loc4_:Object = null;
            _loc5_ = null;
            var _loc6_:uint = this.m_AvailablePrizes.length;
            _loc1_ = 0;
            while (_loc1_ < _loc6_) {
                _loc4_ = this.m_AvailablePrizes[_loc1_];
                _loc5_ = new EventStorePrize(_loc4_);
                this.m_DisplayItems.push(_loc5_);
                this.m_ScrollContents.addChild(_loc5_);
                _loc5_.x = _loc2_;
                _loc5_.y = _loc3_;
                if ((_loc1_ + 1) % MAX_ITEMS_PER_ROW == 0) {
                    _loc2_ = X_BUFFER;
                    _loc3_ += _loc5_.height + Y_BUFFER;
                }
                else {
                    _loc2_ += _loc5_.width + X_BUFFER;
                }
                _loc1_++;
            }
            this.m_ScrollSpacer.width = 1;
            // this.m_ScrollSpacer.height = this.m_ScrollContents.height + Y_BUFFER;
            this.m_ScrollSpacer.height = 1;
            var prizesHeight:Number = this.m_ScrollContents.height;
            var doPrizesFit:Boolean = prizesHeight <= this.m_ScrollMask.height;
            this.m_ScrollSpacer.height = doPrizesFit ? prizesHeight : prizesHeight + Y_BUFFER;
            this.m_ScrollBar.checkResize();
        }

        internal function Clear():void {
            var _loc1_:EventStorePrize = null;
            var _loc2_:uint = this.m_DisplayItems.length;
            var _loc3_:uint = 0;
            while (_loc3_ < _loc2_) {
                _loc1_ = this.m_DisplayItems[_loc3_];
                this.m_ScrollContents.removeChild(_loc1_);
                _loc1_.Destroy();
                _loc3_++;
            }
            this.m_DisplayItems.length = 0;
        }
    }
}
