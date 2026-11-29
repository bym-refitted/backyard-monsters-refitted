package com.monsters.ui {
    import flash.display.Sprite;

    /**
     * The container UI_BOTTOM puts the bottom of the screen's UI in, beneath the top bar.
     *
     * GLOBAL.ResizeLayer only resizes the direct children of the UI layer that have a Resize method,
     * so this passes the resize on to everything inside it.
     */
    public class BottomUILayer extends Sprite {

        public function BottomUILayer() {
            super();
            mouseEnabled = false;
        }

        /**
         * Resizes everything in the container, as GLOBAL.ResizeLayer does for the UI layer.
         */
        public function Resize():void {
            GLOBAL.ResizeLayer(this);
        }
    }
}
