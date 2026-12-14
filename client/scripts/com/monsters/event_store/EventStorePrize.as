package com.monsters.event_store {
    import com.monsters.display.ImageCache;
    import com.monsters.replayableEvents.ReplayableEventHandler;
    import com.monsters.rewarding.Reward;
    import com.monsters.rewarding.RewardHandler;
    import com.monsters.rewarding.RewardLibrary;
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.display.Shape;
    import flash.events.MouseEvent;
    import flash.geom.ColorTransform;
    import flash.geom.Matrix;
    import flash.geom.Rectangle;

    public class EventStorePrize extends EventStoreDisplayItem {

        private static const k_XP_BAR_BASE_TINT:ColorTransform = new ColorTransform(223 / 251, 116 / 185, 1);

        private static const k_LOCKED_LABEL_SHORTEN_ABOVE:int = 12;

        private static const k_LOCKED_LABEL_KEEP:int = 15;

        private var m_XPBarBase:Bitmap;

        private var m_Id:String;

        private var m_NameKey:String;

        private var m_DescriptionKey:String;

        private var m_ImageURL:String;

        private var m_LockedImageURL:String;

        private var m_PreviewImageURL:String;

        private var m_CorrespondingReward:Reward;

        private var m_CorrespondingRewardValue:Number;

        private var m_XPCost:uint;

        private var m_IsOwned:Boolean = false;

        private var m_Image:Bitmap;

        public function EventStorePrize(param1:Object) {
            this.m_Image = new Bitmap();
            super();
            this.m_Id = param1.id;
            this.m_NameKey = param1.name_key;
            this.m_DescriptionKey = param1.description_key;
            this.m_ImageURL = param1.image;
            this.m_LockedImageURL = param1.locked_image;
            this.m_PreviewImageURL = param1.preview_image;
            this.m_XPCost = param1.xpcost;
            this.m_Image = new Bitmap();
            buttonMode = true;
            nameText.htmlText = KEYS.Get(this.m_NameKey);
            imageHolder.addChild(this.m_Image);
            addEventListener(MouseEvent.CLICK, this.OnClicked, false, 0, true);
            this.showXPProgress(ReplayableEventHandler.eventXP);
            if (param1.hasOwnProperty("owned")) {
                this.showServerState(Boolean(param1.owned), Boolean(param1.locked), param1.requires);
                return;
            }
            var _loc3_:String = String(param1.correspondingRewardId);
            this.m_CorrespondingRewardValue = param1.correspondingRewardValue;
            this.m_CorrespondingReward = RewardHandler.instance.getRewardByID(_loc3_);
            if (this.m_CorrespondingReward != null && this.m_CorrespondingReward.value >= this.m_CorrespondingRewardValue) {
                lockIcon.visible = false;
                tickIcon.visible = true;
                xpBarBlue.visible = true;
                xpBarGreen.visible = false;
                xpBarYellow.visible = false;
                xpText.htmlText = KEYS.Get("event_store_prize_purchased");
                ImageCache.GetImageWithCallBack(this.m_ImageURL, this.OnImageLoaded);
                return;
            }
            if (this.m_CorrespondingReward == null) {
                this.m_CorrespondingReward = RewardLibrary.getRewardByID(_loc3_);
            }
            if (this.m_CorrespondingReward == null) {
                lockIcon.visible = true;
                tickIcon.visible = false;
                ImageCache.GetImageWithCallBack(this.m_LockedImageURL, this.OnImageLoaded);
                return;
            }
            var _loc4_:String;
            if ((_loc4_ = String(param1.requiredReward)) == null || _loc4_ == "") {
                lockIcon.visible = false;
                tickIcon.visible = false;
                ImageCache.GetImageWithCallBack(this.m_ImageURL, this.OnImageLoaded);
                return;
            }
            var _loc5_:Reward = RewardHandler.instance.getRewardByID(_loc4_);
            var _loc6_:Number = Number(param1.requiredRewardValue);
            if (_loc5_ == null || _loc5_.value < _loc6_) {
                lockIcon.visible = true;
                tickIcon.visible = false;
                ImageCache.GetImageWithCallBack(this.m_LockedImageURL, this.OnImageLoaded);
                return;
            }
            lockIcon.visible = false;
            tickIcon.visible = false;
            ImageCache.GetImageWithCallBack(this.m_ImageURL, this.OnImageLoaded);
        }

        /**
         * Shows whether the prize is owned or locked as the server says. The server knows what the client's rewards
         * can't show (a Spurtz Cannon tier is owned once a higher one is, as each replaces the one before), and this
         * build's catalog has Korath's levels off by one, so its own checks would mark Breath of Fire as bought.
         */
        private function showServerState(isOwned:Boolean, isLocked:Boolean, requiredPrizeId:String):void {
            this.m_IsOwned = isOwned;
            tickIcon.visible = isOwned;
            lockIcon.visible = !isOwned && isLocked;

            if (isOwned) {
                this.m_XPBarBase.visible = false;
                xpBarBlue.visible = true;
                xpBarGreen.visible = false;
                xpBarYellow.visible = false;
                xpText.htmlText = KEYS.Get("event_store_prize_purchased");
            }
            else if (isLocked) {
                this.showLockedBar(requiredPrizeId);
            }

            ImageCache.GetImageWithCallBack(lockIcon.visible ? this.m_LockedImageURL : this.m_ImageURL, this.OnImageLoaded);
        }

        /**
         * Draws the bar as the live event did: the price over a dark orange bar, with the light orange bar showing from
         * the left for the share of the price the player's XP covers.
         *
         * @param xpBalance The player's XP balance
         */
        private function showXPProgress(xpBalance:uint):void {
            var barBounds:Rectangle = xpBarYellow.getBounds(xpBarYellow);
            var baseData:BitmapData = new BitmapData(Math.ceil(barBounds.width), Math.ceil(barBounds.height), true, 0);

            baseData.draw(xpBarYellow, new Matrix(1, 0, 0, 1, -barBounds.x, -barBounds.y), k_XP_BAR_BASE_TINT);
            this.m_XPBarBase = new Bitmap(baseData);
            this.m_XPBarBase.x = xpBarYellow.x + barBounds.x;
            this.m_XPBarBase.y = xpBarYellow.y + barBounds.y;
            addChildAt(this.m_XPBarBase, getChildIndex(xpBarYellow));

            var share:Number = this.m_XPCost > 0 ? Math.min(1, xpBalance / this.m_XPCost) : 1;
            var fillMask:Shape = new Shape();

            fillMask.graphics.beginFill(0);
            fillMask.graphics.drawRect(this.m_XPBarBase.x, this.m_XPBarBase.y, barBounds.width * share, barBounds.height);
            fillMask.graphics.endFill();
            addChild(fillMask);
            xpBarYellow.mask = fillMask;

            xpBarYellow.visible = true;
            xpBarGreen.visible = false;
            xpBarBlue.visible = false;
            xpText.htmlText = String(this.m_XPCost);
        }

        /**
         * Draws the bar of a prize the player can't buy yet as the live event did: grey, naming the prize it needs.
         * Names are cut as in footage of the event, which adds "..." after the first 15 characters of any name longer
         * than 12, even one that isn't cut ("Spurtz Cannon...", "Spurtz Cannon x...", "Korath's Breath...").
         *
         * @param requiredPrizeId The id of the prize it needs
         */
        private function showLockedBar(requiredPrizeId:String):void {
            this.m_XPBarBase.visible = false;
            xpBarYellow.visible = false;
            xpBarGreen.visible = false;
            xpBarBlue.visible = false;

            var requiredPrize:Object = requiredPrizeId ? EventStorePrizeData.FindEventStorePrizeData(requiredPrizeId) : null;
            var label:String = requiredPrize ? KEYS.Get(requiredPrize.name_key) : KEYS.Get("event_store_prize_locked");

            if (label.length > k_LOCKED_LABEL_SHORTEN_ABOVE)
                label = label.substr(0, k_LOCKED_LABEL_KEEP) + "...";

            xpText.htmlText = label;
        }

        /** Whether the player already owns the prize. */
        internal function get isOwned():Boolean {
            return this.m_IsOwned;
        }

        internal function get id():String {
            return this.m_Id;
        }

        internal function get nameKey():String {
            return this.m_NameKey;
        }

        internal function get descriptionKey():String {
            return this.m_DescriptionKey;
        }

        internal function get imageURL():String {
            return this.m_ImageURL;
        }

        internal function get lockedImageURL():String {
            return this.m_LockedImageURL;
        }

        internal function get previewImageURL():String {
            return this.m_PreviewImageURL;
        }

        internal function get correspondingReward():Reward {
            return this.m_CorrespondingReward;
        }

        internal function get correspondingRewardValue():Number {
            return this.m_CorrespondingRewardValue;
        }

        internal function get xpCost():uint {
            return this.m_XPCost;
        }

        private function OnImageLoaded(param1:String, param2:BitmapData):void {
            if (this.m_Image != null) {
                this.m_Image.bitmapData = param2;
            }
        }

        public function Destroy():void {
            removeEventListener(MouseEvent.CLICK, this.OnClicked);
            imageHolder.removeChild(this.m_Image);
            this.m_Image.bitmapData = null;
            this.m_Image = null;
            this.m_CorrespondingReward = null;
        }

        private function OnClicked(param1:MouseEvent):void {
            EventStoreItemSelectedPopup.instance.Show(this);
        }
    }
}
