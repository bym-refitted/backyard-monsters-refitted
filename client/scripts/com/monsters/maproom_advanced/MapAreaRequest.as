package com.monsters.maproom_advanced {
    import flash.geom.Point;

    internal final class MapAreaRequest {
        public var id:int;
        public var point:Point;
        public var sendResources:Boolean;
        public var opening:Boolean;
        public var resourceSequence:uint;
        public var loading:Boolean;
        public var refreshAfterLoad:Boolean;
        public var retried:Boolean;

        public function MapAreaRequest(id:int, point:Point, sendResources:Boolean, opening:Boolean) {
            this.id = id;
            this.point = point;
            this.sendResources = sendResources;
            this.opening = opening;
        }
    }
}
