package com.monsters.replayableEvents.attacking.hellRaisers.messages {
    import com.monsters.frontPage.messages.KeywordMessage;
    import com.monsters.replayableEvents.attacking.hellRaisers.HellRaisers;

    /**
     * The front-page message at the end of Hell-Raisers. Its own class only so it can wait for the end, like the
     * event's other messages (see HellRaisers.isMessageDue).
     */
    public class HellRaisersEndMessage extends KeywordMessage {

        public function HellRaisersEndMessage() {
            super("hellraisersend", null, null, false);
        }

        override public function get areRequirementsMet():Boolean {
            return HellRaisers.isMessageDue(this);
        }
    }
}
