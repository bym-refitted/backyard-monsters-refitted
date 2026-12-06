package com.monsters.replayableEvents.attacking.hellRaisers.popups {
    import com.monsters.display.ImageCache;
    import com.monsters.maproom_manager.MapRoomManager;
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.display.MovieClip;
    import flash.events.Event;
    import flash.events.MouseEvent;
    import flash.text.TextField;
    import flash.text.TextFormat;
    import flash.text.TextFormatAlign;

    public class HellRaisersBattleSummary {

        private static const k_winImageURL:String = "events/hellraisers/hellraisers_win.jpg";

        private static const k_loseImageURL:String = "events/hellraisers/hellraisers_lose.jpg";

        /** How far below the clip's image slot the original drew the picture's top, for its padding above. */
        private static const IMAGE_TOP_OFFSET:Number = 4;

        /** The gap between the bottom of the picture and the text under it. */
        private static const IMAGE_TEXT_GAP:Number = 4;

        private var m_graphic:HellRaisersBattleSummary_CLIP;

        public function HellRaisersBattleSummary(param1:Boolean, param2:uint) {
            var _loc3_:String = null;
            super();
            this.m_graphic = new HellRaisersBattleSummary_CLIP();
            if (param1) {
                _loc3_ = k_winImageURL;
            }
            else {
                _loc3_ = k_loseImageURL;
            }
            ImageCache.GetImageWithCallBack(_loc3_, this.loadedImage);
            // this.m_graphic.tBody.htmlText = ">YOU GOT SUM POINTS, LOL :" + param2;
            if (param1) {
                this.m_graphic.tBody.htmlText = "<b>" + KEYS.Get("aibase_victory_title") + "<br>" + KEYS.Get("hellraisers_points_earned", {"v1": param2}) + "</b>";
            }
            else {
                this.m_graphic.tBody.htmlText = "<b>" + KEYS.Get("hellraiser_attackended_title") + "</b><br>" + KEYS.Get("hellraiser_attackended_failed");
            }
            this.useFullFont(this.m_graphic.tBody);
            this.removeCloseButton();
            this.m_graphic.bAction.Setup(KEYS.Get("btn_openmap"));
            this.m_graphic.bAction.addEventListener(MouseEvent.CLICK, this.clickedActionButton);
        }

        /**
         * Sets the body text in Groboldov, centred. The clip's own font is a GROBOLD subset holding only the glyphs of
         * its placeholder text, so most letters of the real text were dropped.
         */
        private function useFullFont(body:TextField):void {
            var format:TextFormat = body.getTextFormat();
            format.font = "Groboldov";
            format.align = TextFormatAlign.CENTER;
            body.setTextFormat(format);
        }

        /**
         * Rebuilds the clip's frame without its close button: the original's summary could only be left by Open Map.
         * The frame isn't named in the clip, so it is found by its type.
         */
        private function removeCloseButton():void {
            for (var i:int = 0; i < this.m_graphic.numChildren; i++) {
                var summaryFrame:frame = this.m_graphic.getChildAt(i) as frame;
                if (summaryFrame) {
                    summaryFrame.Setup(false);
                }
            }
        }

        protected function clickedActionButton(param1:Event):void {
            MapRoomManager.instance.SetupAndShow();
        }

        private function loadedImage(param1:String, param2:BitmapData):void {
            var _loc3_:Bitmap = new Bitmap(param2);
            this.m_graphic.mcImage.addChild(_loc3_);
            this.layOutUnderImage(_loc3_);
        }

        /**
         * Lays the summary out as the original did: the picture centred over the button, the text between them.
         */
        private function layOutUnderImage(image:Bitmap):void {
            var buttonCentre:Number = this.m_graphic.bAction.x + this.m_graphic.bAction.width / 2;
            this.m_graphic.mcImage.x = Math.round(buttonCentre - image.width / 2);
            this.m_graphic.mcImage.y += IMAGE_TOP_OFFSET;
            this.m_graphic.tBody.y = Math.round(this.m_graphic.mcImage.y + image.height + IMAGE_TEXT_GAP);
        }

        public function get graphic():MovieClip {
            return this.m_graphic;
        }
    }
}
