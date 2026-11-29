package {
    import com.monsters.enums.EnumPlayerType;
    import flash.display.MovieClip;
    import flash.system.Capabilities;
    import flash.text.TextField;
    import SWC_ALL_fla.loading_210;
    import utils.DisplayScaler;

    [Embed(source="/_assets/assets.swf", symbol="PLEASEWAITMC")]
    public dynamic class PLEASEWAITMC extends MovieClip {

        public var mcFrame:frame2_CLIP;

        public var tMessage:TextField;

        public var mcLoading:loading_210;

        public function PLEASEWAITMC() {
            super();
        }

        /**
         * Centres the box and fits its backdrop to the screen. On Android the whole box (frame, message and
         * spinner) is scaled up with DisplayScaler first; FitBackdrop undoes that scale for the backdrop.
         */
        public function Resize():void {
            if (Capabilities.playerType == EnumPlayerType.DESKTOP) {
                this.scaleX = this.scaleY = DisplayScaler.getUIScale();
            }
            POPUPSETTINGS.AlignToCenter(this);
            POPUPSETTINGS.FitBackdrop(this);
        }
    }
}
