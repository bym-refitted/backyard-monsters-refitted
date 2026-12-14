package com.monsters.replayableEvents.attacking.hellRaisers.messages {
    import com.monsters.frontPage.messages.KeywordMessage;
    import com.monsters.replayableEvents.attacking.hellRaisers.HellRaisers;
    import flash.net.URLRequest;
    import flash.net.navigateToURL;

    public class HellRaisersStartMessage extends KeywordMessage {

        public function HellRaisersStartMessage() {
            super("hellraisersstart", "btn_info", null, false);
        }

        override public function get areRequirementsMet():Boolean {
            return HellRaisers.isMessageDue(this);
        }

        override protected function onButtonClick():void {
            POPUPS.Next();
            // GLOBAL.Message(">Show Event Details Page");
            navigateToURL(new URLRequest(HellRaisers.k_eventPage));
        }
    }
}
