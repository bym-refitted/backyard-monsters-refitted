package com.monsters.event_store {
    import com.monsters.display.ImageCache;
    import com.monsters.replayableEvents.ReplayableEvent;
    import com.monsters.replayableEvents.ReplayableEventHandler;
    import com.monsters.replayableEvents.attackDefend.brukkargWar.rewards.SpurtzCannonReward1;
    import com.monsters.replayableEvents.attackDefend.brukkargWar.rewards.SpurtzCannonReward2;
    import com.monsters.replayableEvents.attackDefend.brukkargWar.rewards.SpurtzCannonReward3;
    import com.monsters.replayableEvents.attackDefend.brukkargWar.rewards.SpurtzCannonRewards;
    import com.monsters.replayableEvents.looting.wotc.rewards.KorathReward;
    import com.monsters.replayableEvents.looting.wotc.rewards.KorathRewards;
    import com.monsters.rewarding.RewardHandler;
    import com.monsters.rewarding.RewardLibrary;
    import config.singletonlock.SingletonLock;
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.events.MouseEvent;

    public class EventStoreItemSelectedPopup extends EventStoreItemSelectedPopupMC {

        private static var s_Instance:EventStoreItemSelectedPopup = null;

        private var m_PrizeBeingDisplayed:EventStorePrize = null;

        private var m_TitleImage:Bitmap = null;

        private var m_PreviewImage:Bitmap = null;

        public function EventStoreItemSelectedPopup(param1:SingletonLock) {
            super();
            this.m_TitleImage = new Bitmap();
            titleImageHolder.addChild(this.m_TitleImage);
            this.m_PreviewImage = new Bitmap();
            previewImageHolder.addChild(this.m_PreviewImage);
        }

        public static function get instance():EventStoreItemSelectedPopup {
            return s_Instance = s_Instance || new EventStoreItemSelectedPopup(new SingletonLock());
        }

        public function Show(param1:EventStorePrize):void {
            var _loc4_:int = 0;
            if (this.m_PrizeBeingDisplayed != null) {
                this.Hide();
            }
            this.m_PrizeBeingDisplayed = param1;
            GLOBAL.BlockerAdd(GLOBAL._layerTop);
            POPUPS.Add(this);
            POPUPSETTINGS.AlignToCenter(this);
            if (Boolean(ReplayableEventHandler.activeEvent) && Boolean(ReplayableEventHandler.activeEvent.eventStoreTitleImage)) {
                ImageCache.GetImageWithCallBack(ReplayableEventHandler.activeEvent.eventStoreTitleImage, this.OnTitleImageLoaded);
            }
            else {
                ImageCache.GetImageWithCallBack("events/hellraisers/hellraisers_event_store_title.png", this.OnTitleImageLoaded);
            }
            ImageCache.GetImageWithCallBack(this.m_PrizeBeingDisplayed.previewImageURL, this.OnPreviewImageLoaded);
            var _loc2_:uint = ReplayableEventHandler.eventXP;
            var _loc3_:String = KEYS.Get(this.m_PrizeBeingDisplayed.nameKey);
            prizeNameText.htmlText = KEYS.Get("prize_title", {"v1": _loc3_});
            descriptionText.htmlText = KEYS.Get(this.m_PrizeBeingDisplayed.descriptionKey);
            experienceDisplay.xpBalanceText.htmlText = KEYS.Get("event_store_xp_balance", {"v1": _loc2_});
            xpCostText.htmlText = KEYS.Get("event_store_cost", {"v1": this.m_PrizeBeingDisplayed.xpCost});

            if (this.m_PrizeBeingDisplayed.isOwned) {
                purchaseButton.Setup(KEYS.Get("event_store_prize_purchased"));
                purchaseButton.Enabled = false;
            }
            else if (this.m_PrizeBeingDisplayed.lockIcon.visible) {
                purchaseButton.Setup(KEYS.Get("event_store_prize_locked"));
                purchaseButton.Enabled = false;
            }
            else if (_loc2_ < this.m_PrizeBeingDisplayed.xpCost) {
                _loc4_ = this.m_PrizeBeingDisplayed.xpCost - _loc2_;
                purchaseButton.Setup(KEYS.Get("event_store_xp_needed", {"v1": _loc4_}));
                purchaseButton.Enabled = false;
            }
            else {
                purchaseButton.Setup(KEYS.Get("event_store_purchase"));
                purchaseButton.Enabled = true;
                purchaseButton.addEventListener(MouseEvent.CLICK, this.OnPurchaseClicked);
            }
        }

        private function OnTitleImageLoaded(param1:String, param2:BitmapData):void {
            this.m_TitleImage.bitmapData = param2;
            this.m_TitleImage.x = -(this.m_TitleImage.width * 0.5);
        }

        private function OnPreviewImageLoaded(param1:String, param2:BitmapData):void {
            this.m_PreviewImage.bitmapData = param2;
        }

        public function Hide():void {
            if (this.m_PrizeBeingDisplayed == null) {
                return;
            }
            purchaseButton.removeEventListener(MouseEvent.CLICK, this.OnPurchaseClicked);
            purchaseButton.Enabled = false;
            this.m_TitleImage.bitmapData = null;
            this.m_PreviewImage.bitmapData = null;
            POPUPS.Remove(this);
            GLOBAL.BlockerRemove();
            this.m_PrizeBeingDisplayed = null;
        }

        private function OnPurchaseClicked(param1:MouseEvent):void {
            if (this.m_PrizeBeingDisplayed == null)
                return;

            var activeEvent:ReplayableEvent = ReplayableEventHandler.activeEvent;

            if (!activeEvent)
                return;

            purchaseButton.Enabled = false;
            ReplayableEventHandler.callServerMethod("buyeventprize", [["eventid", activeEvent.eventID], ["prizeid", this.m_PrizeBeingDisplayed.id]], this.onPrizeBought);
        }

        /**
         * Applies a prize the server sold: the new XP balance and the reward it granted, then refreshes the store.
         */
        private function onPrizeBought(response:Object):void {
            if (!response || response.error) {
                GLOBAL.Message(response && response.error ? String(response.error) : KEYS.Get("event_store_purchase"));
                this.Hide();
                return;
            }

            ReplayableEventHandler.eventXP = uint(response.xpbalance);
            this.applyBoughtReward(response.reward);
            EventStorePopup.instance.refreshPrizes();
            this.Hide();
        }

        /**
         * Applies a reward the server granted, the way the events that grant it do: Korath's level and the Spurtz
         * Cannon tier through their own sync (a tier replaces the one before), anything else as a plain reward.
         */
        private function applyBoughtReward(reward:Object):void {
            if (!reward || !reward.id)
                return;

            switch (String(reward.id)) {
                case KorathReward.k_REWARD_ID:
                    KorathRewards.sync(int(reward.value));
                    break;

                case SpurtzCannonReward1.ID:
                case SpurtzCannonReward2.ID:
                case SpurtzCannonReward3.ID:
                    SpurtzCannonRewards.sync(String(reward.id));
                    break;

                default:
                    RewardHandler.instance.addAndApplyReward(RewardLibrary.getRewardByID(String(reward.id)));
            }
        }
    }
}
