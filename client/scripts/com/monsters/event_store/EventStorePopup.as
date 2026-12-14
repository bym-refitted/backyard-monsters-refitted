package com.monsters.event_store {
    import com.monsters.display.ImageCache;
    import com.monsters.replayableEvents.ReplayableEventHandler;
    import config.singletonlock.SingletonLock;
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.display.DisplayObject;
    import flash.display.Sprite;
    import flash.events.MouseEvent;
    import flash.text.TextField;
    import flash.text.TextFieldAutoSize;

    public class EventStorePopup extends EventStorePopupMC {

        private static var s_Instance:EventStorePopup = null;

        private static const DETAILS_IMAGE_URL:String = "events/hellraisers/hellraisers_event_store_details.jpg";

        private static const DETAILS_IMAGE_X:int = 107;

        private static const DETAILS_IMAGE_Y:int = 14;

        private static const DETAILS_TEXT_X:int = 128;

        private static const DETAILS_TEXT_Y:int = 292;

        private static const DETAILS_TEXT_WIDTH:int = 450;

        private static const FRAME_INNER_TOP:int = -254;

        private var m_TabButtons:Vector.<ButtonBrown>;

        private var m_TabDisplays:Vector.<DisplayObject>;

        private var m_EventStoreDisplayGrid:EventStoreDisplayGrid;

        private var m_TitleImage:Bitmap = null;

        private var m_SelectedTabButton:ButtonBrown = null;

        private var m_IsShowing:Boolean = false;

        public function EventStorePopup(param1:SingletonLock) {
            super();
            this.m_TitleImage = new Bitmap();
            titleImageHolder.addChild(this.m_TitleImage);
            this.m_TabButtons = new Vector.<ButtonBrown>();
            this.m_TabDisplays = new Vector.<DisplayObject>();
            var _loc2_:ButtonBrown = tabButton1 as ButtonBrown;
            _loc2_.SetupKey("event_store_details_tab");
            _loc2_.addEventListener(MouseEvent.CLICK, this.OnTabButtonClicked);
            this.m_TabButtons.push(_loc2_);
            var _loc3_:DisplayObject = new Sprite();
            this.buildDetailsDisplay(_loc3_ as Sprite);
            this.m_TabDisplays.push(_loc3_);
            displayContainer.addChild(_loc3_);
            var _loc4_:ButtonBrown;
            (_loc4_ = tabButton2 as ButtonBrown).SetupKey("event_store_prizes_tab");
            _loc4_.addEventListener(MouseEvent.CLICK, this.OnTabButtonClicked);
            this.m_TabButtons.push(_loc4_);
            this.m_EventStoreDisplayGrid = new EventStoreDisplayGrid(displayContainer);
            this.m_TabDisplays.push(this.m_EventStoreDisplayGrid);
            displayContainer.addChild(this.m_EventStoreDisplayGrid);
        }

        /**
         * Fills the Details tab, which this build left empty: the event's picture, with the store's introduction
         * (`event_store`) under it, laid out as in the original.
         */
        private function buildDetailsDisplay(details:Sprite):void {
            var picture:Bitmap = new Bitmap();
            picture.x = DETAILS_IMAGE_X;
            picture.y = DETAILS_IMAGE_Y;
            details.addChild(picture);

            ImageCache.GetImageWithCallBack(DETAILS_IMAGE_URL, function(url:String, image:BitmapData):void {
                    picture.bitmapData = image;
                });

            var introduction:TextField = new TextField();
            introduction.x = DETAILS_TEXT_X;
            introduction.y = DETAILS_TEXT_Y;
            introduction.width = DETAILS_TEXT_WIDTH;
            introduction.multiline = true;
            introduction.wordWrap = true;
            introduction.selectable = false;
            introduction.autoSize = TextFieldAutoSize.LEFT;
            introduction.text = KEYS.Get("event_store");
            details.addChild(introduction);
        }

        public static function get instance():EventStorePopup {
            return s_Instance = s_Instance || new EventStorePopup(new SingletonLock());
        }

        public function Show(param1:uint = 1):void {
            if (this.m_IsShowing == true) {
                return;
            }
            if (ReplayableEventHandler.activeEvent == null) {
            }
            POPUPS.Push(this);
            this.m_IsShowing = true;
            if (Boolean(ReplayableEventHandler.activeEvent) && Boolean(ReplayableEventHandler.activeEvent.eventStoreTitleImage)) {
                ImageCache.GetImageWithCallBack(ReplayableEventHandler.activeEvent.eventStoreTitleImage, this.OnTitleImageLoaded);
            }
            else {
                ImageCache.GetImageWithCallBack("events/hellraisers/hellraisers_event_store_title.png", this.OnTitleImageLoaded);
            }
            var _loc2_:uint = ReplayableEventHandler.eventXP;
            experienceDisplay.xpBalanceText.htmlText = KEYS.Get("event_store_xp_balance", {"v1": _loc2_});
            this.m_EventStoreDisplayGrid.Populate();
            this.SelectTab(this.m_TabButtons[param1]);
        }

        /** Shows the player's XP balance, as the server last reported it. */
        internal function showXPBalance():void {
            experienceDisplay.xpBalanceText.htmlText = KEYS.Get("event_store_xp_balance", {"v1": ReplayableEventHandler.eventXP});
        }

        /** Reloads the prizes and balance from the server, after a purchase. */
        internal function refreshPrizes():void {
            this.showXPBalance();
            this.m_EventStoreDisplayGrid.Populate();
        }

        private function OnTitleImageLoaded(param1:String, param2:BitmapData):void {
            this.m_TitleImage.bitmapData = param2;
            this.m_TitleImage.x = -(this.m_TitleImage.width * 0.5);
            var titleCentre:Number = (FRAME_INNER_TOP + tabButton1.y) / 2;
            this.m_TitleImage.y = Math.round(titleCentre - this.m_TitleImage.height / 2 - titleImageHolder.y);
        }

        public function Hide():void {
            if (this.m_IsShowing == false) {
                return;
            }
            this.m_EventStoreDisplayGrid.Clear();
            this.m_TitleImage.bitmapData = null;
            POPUPS.Next();
            this.m_IsShowing = false;
        }

        private function OnTabButtonClicked(param1:MouseEvent):void {
            var _loc2_:ButtonBrown = param1.currentTarget as ButtonBrown;
            if (_loc2_ == null || _loc2_ == this.m_SelectedTabButton) {
                return;
            }
            this.SelectTab(_loc2_);
        }

        private function SelectTab(param1:ButtonBrown):void {
            var _loc4_:ButtonBrown = null;
            var _loc5_:DisplayObject = null;
            var _loc2_:uint = this.m_TabButtons.length;
            var _loc3_:uint = 0;
            while (_loc3_ < _loc2_) {
                _loc4_ = this.m_TabButtons[_loc3_];
                _loc5_ = this.m_TabDisplays[_loc3_];
                if (_loc4_ == param1) {
                    _loc4_.Highlight = true;
                    _loc5_.visible = true;
                    this.m_SelectedTabButton = _loc4_;
                    displayContainer.gotoAndStop("tabSelected" + (_loc3_ + 1));
                }
                else {
                    _loc4_.Highlight = false;
                    _loc5_.visible = false;
                }
                _loc3_++;
            }
        }
    }
}
