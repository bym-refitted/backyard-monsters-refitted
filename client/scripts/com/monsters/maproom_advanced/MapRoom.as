package com.monsters.maproom_advanced {

    import com.cc.utils.SecNum;
    import com.monsters.alliances.ALLIANCES;
    import com.monsters.chat.Chat;
    import com.monsters.effects.smoke.Smoke;
    import com.monsters.enums.EnumYardType;
    import com.monsters.mailbox.FriendPicker;
    import com.monsters.mailbox.MailBox;
    import com.monsters.mailbox.Thread;
    import com.monsters.maproom_manager.IMapRoom;
    import com.monsters.maproom_manager.IMapRoomCell;
    import com.monsters.maproom_manager.MapRoomManager;
    import com.monsters.player.Player;
    import com.monsters.ui.UI_BOTTOM;
    import flash.display.BitmapData;
    import flash.display.DisplayObjectContainer;
    import flash.display.Sprite;
    import flash.display.StageDisplayState;
    import flash.events.*;
    import flash.geom.Point;
    import flash.utils.Dictionary;
    import flash.utils.Timer;
    import flash.utils.getTimer;
    import flash.utils.setTimeout;

    public class MapRoom implements IMapRoom {

        internal static var _homePoint:Point;

        private static var _zoneWidth:int = 10;

        private static var _zoneHeight:int = 10;

        internal static var _mapWidth:int = 100;

        internal static var _mapHeight:int = 100;

        internal static var _mc:MapRoomPopup;

        internal static var _bookmarks:Array = [];

        internal static var _currentPosition:Point;

        internal static var _open:Boolean;

        internal static var _monsterTransferInProgress:Boolean = false;

        internal static var _resourceTransferInProgress:Boolean = false;

        internal static var _homeCell:MapRoomCell;

        private static var _resourceTransfer:Object = {};

        internal static var _monsterTransfer:Object = {};

        internal static var _pendingTransferRequest:Boolean = false;

        private static var _bookmarkData:Object = {};

        private static var _saveErrors:int;

        private static var _zones:Object = {};

        private static var _bubbleSelectTarget:bubble_selecttarget;

        private static var _monsterSource:MapRoomCell;

        private static var _monsterSourceRef:MapRoomCell;

        private static var _monsterTargetRef:MapRoomCell;

        private static var _showEnemyWait:Boolean = false;

        private static var _resourceCounter:int = 0;

        private static var _monstersTransferred:int = 0;

        private static var _allMonstersTransferred:Boolean = false;

        internal static var _flingerInRange:Boolean = false;

        private static var _worldID:String = "";

        internal static var _inviteBaseID:Number = 0;

        internal static var _inviteLocation:Point = new Point();

        internal static var _viewOnly:Boolean = false;

        private static var _bubbleAcceptInvite:bubble_acceptInvite;

        private static var _migrateThread:Thread = null;

        private static var _reposition:Boolean = false;

        private static var _popupRelocateMe:PopupRelocateMe;

        private static var _empiredestroyed:Boolean = false;

        private static var _showAttackWait:Boolean = false;

        private static const MAX_OPENING_AREA_LOADS:int = 4;
        private static var _queuedAreaRequests:Vector.<MapAreaRequest> = new Vector.<MapAreaRequest>();
        // This index owns both queued and in-flight requests for the current map.
        private static var _areaRequests:Object = {};
        // Discarded in-flight requests still occupy slots until their callbacks arrive.
        private static var _activeAreaLoads:int;
        private static var _resourceSequence:uint;
        private static var _appliedResourceSequence:uint;

        private static const PREPARATION_REFRESH_MS:int = 22000;
        private static const PREPARATION_LIFETIME_MS:int = 30000;
        private static const PREPARATION_FRAME_BUDGET_MS:int = 5;
        private static const PREPARATION_START_DELAY_MS:int = 400;
        private static var _preparedPopup:MapRoomPopup;
        private static var _preparedPlayer:Player;
        private static var _preparedYard:Number;
        private static var _preparedHome:Point;
        private static var _preparationStarted:int;
        private static var _preparedDataAt:int;
        private static var _lastPreparationFrame:int;
        private static var _prepareAfter:int;
        private static var _lastStageWidth:int;
        private static var _lastStageHeight:int;

        internal static var _smokeBMD:BitmapData;

        internal static var _smokeParticles:Array;

        internal static var _frame:int;

        public function MapRoom() {
            super();
        }

        public static function get homeCell():IMapRoomCell {
            return _homeCell;
        }

        public static function set migrateThread(param1:Thread):void {
            _migrateThread = param1;
        }

        public static function set inviteBaseID(param1:Number):void {
            _inviteBaseID = param1;
        }

        public static function set showAttackWait(param1:Boolean):void {
            _showAttackWait = param1;
        }

        public static function set showEnemyWait(param1:Boolean):void {
            _showEnemyWait = param1;
        }

        public static function set empireDestroyed(param1:Boolean):void {
            _empiredestroyed = param1;
        }

        public static function _Setup(param1:Point, param2:String = "", param3:Number = 0, param4:Boolean = false, param5:Thread = null):void {
            if (_viewOnly != param4 || param4 && _worldID != param2) {
                ClearAreas();
            }
            _homePoint = param1;
            _worldID = param2;
            _inviteBaseID = param3;
            _viewOnly = param4;
            if (_viewOnly) {
                _inviteLocation = new Point(param1.x, param1.y);
                if (param5) {
                    _migrateThread = param5;
                }
            }
            else {
                _migrateThread = param5;
            }
            _bubbleSelectTarget = new bubble_selecttarget();
            _bubbleSelectTarget.tDesc.htmlText = "<b>" + KEYS.Get("bubble_selecttarget_desc") + "</b>";
            _bubbleSelectTarget.bCancel.SetupKey("btn_cancel");
            _bubbleSelectTarget.bCancel.addEventListener(MouseEvent.CLICK, TransferCancel);
            _bubbleSelectTarget.x = 270;
            _bubbleSelectTarget.y = 415;
            _saveErrors = 0;
            _showEnemyWait = false;
            _showAttackWait = false;
            FriendPicker.ClearContacts();
        }

        internal static function HideFromViewOnly():void {
            if (_open && GLOBAL.mode != GLOBAL.e_BASE_MODE.ATTACK && GLOBAL.mode != GLOBAL.e_BASE_MODE.WMATTACK) {
                SOUNDS.Play("close");
                ClosePopup();
                _viewOnly = false;
                GLOBAL._currentCell = null;
                _Setup(GLOBAL._mapHome);
            }
            _open = false;
        }

        private static function ClosePopup():void {
            var popup:MapRoomPopup = _mc;
            _mc = null;
            ClearCells();
            if (popup) {
                if (popup.parent) {
                    popup.parent.removeChild(popup);
                }
                popup.Cleanup();
            }
        }

        internal static function ClearCells():void {
            ClearAreas();
            if (_homeCell) {
                _homeCell.StopTimelines();
            }
            if (GLOBAL._currentCell is MapRoomCell) {
                (GLOBAL._currentCell as MapRoomCell).StopTimelines();
            }
        }

        private static function ClearAreas():void {
            var prepared:MapRoomPopup = TakePreparation();
            _zones = {};
            _areaRequests = {};
            _queuedAreaRequests.length = 0;
            _resourceCounter = 0;
            _saveErrors = 0;
            if (prepared) {
                prepared.Cleanup();
            }
        }

        private static function TakePreparation():MapRoomPopup {
            var prepared:MapRoomPopup = _preparedPopup;
            _preparedPopup = null;
            _preparedPlayer = null;
            _preparedHome = null;
            return prepared;
        }

        public static function DiscardPreparation():void {
            if (_preparedPopup) {
                ClearAreas();
            }
        }

        internal static function JumpTo(param1:Point):void {
            if (_mc.parent) {
                _mc.JumpTo(param1);
            }
        }

        public static function SetPendingInvitation():void {
            _mc._popupInfoMine.PendingInvite();
        }

        public static function PreAcceptInvitation(param1:DisplayObjectContainer):void {
            if (ALLIANCES._myAlliance) {
                GLOBAL.Message(KEYS.Get("msg_mustleavealliance"));
                return;
            }
            _popupRelocateMe = new PopupRelocateMe();
            _popupRelocateMe.Setup(null, "invite");
            if (param1) {
                GLOBAL.BlockerAdd(param1 as Sprite);
                param1.addChild(_popupRelocateMe);
            }
        }

        internal static function AcceptInvitation(param1:Boolean = false):void {
            var handleAcceptSuccessful:Function;
            var handleAcceptError:Function;
            var url:String = null;
            var loadvars:Array = null;
            var SHINYCOST:SecNum = null;
            var RESOURCECOST:SecNum = null;
            var useShiny:Boolean = param1;
            if (ALLIANCES._myAlliance) {
                GLOBAL.Message(KEYS.Get("msg_mustleavealliance"));
                return;
            }
            if (Boolean(_migrateThread) && _inviteBaseID != 0) {
                handleAcceptSuccessful = function(param1:Object):void {
                    PLEASEWAIT.Hide();
                    if (param1.error == 0) {
                        if (param1.cantMoveTill) {
                            if (_open) {
                                GLOBAL.Message(KEYS.Get("movebase_warning", {"v1": GLOBAL.ToTime(param1.cantMoveTill - param1.currenttime)}), KEYS.Get("btn_returnhome"), ReturnFromFailedInvite);
                            }
                            else {
                                GLOBAL.Message(KEYS.Get("movebase_warning", {"v1": GLOBAL.ToTime(param1.cantMoveTill - param1.currenttime)}));
                                GLOBAL.BlockerRemove();
                            }
                        }
                        else {
                            if (param1.coords && param1.coords.length == 2 && param1.coords[0] > -1 && param1.coords[1] > -1) {
                                GLOBAL._mapHome = new Point(param1.coords[0], param1.coords[1]);
                                _Setup(GLOBAL._mapHome);
                            }
                            MapRoomManager.instance.BookmarksClear();
                            BASE._loadedFriendlyBaseID = 0;
                            GLOBAL._homeBaseID = 0;
                            GLOBAL._currentCell = null;
                            GLOBAL._mapOutpost = [];
                            if (_open) {
                                MapRoomManager.instance.Hide();
                            }
                            ClearCells();
                            _Setup(GLOBAL._mapHome);
                            _reposition = true;
                            GLOBAL._showMapWaiting = 1;
                        }
                    }
                    else {
                        GLOBAL.Message(param1.error);
                    }
                };
                handleAcceptError = function(param1:IOErrorEvent):void {
                    LOGGER.Log("err", "MapRoom.AcceptInvitation HTTP");
                };
                url = GLOBAL._baseURL + "migratetofriend";
                loadvars = [["baseid", _inviteBaseID], ["threadid", _migrateThread.data.threadid]];
                SHINYCOST = new SecNum(1200);
                RESOURCECOST = new SecNum(10000000);
                if (_popupRelocateMe) {
                    _popupRelocateMe.Cleanup();
                    _popupRelocateMe.Hide();
                    _popupRelocateMe = null;
                }
                if (useShiny) {
                    if (GLOBAL._credits.Get() < SHINYCOST.Get()) {
                        POPUPS.DisplayGetShiny();
                        return;
                    }
                    loadvars.push(["shiny", SHINYCOST.Get()]);
                }
                else {
                    if (GLOBAL._resources.r1.Get() < RESOURCECOST.Get() || GLOBAL._resources.r2.Get() < RESOURCECOST.Get() || GLOBAL._resources.r3.Get() < RESOURCECOST.Get() || GLOBAL._resources.r4.Get() < RESOURCECOST.Get()) {
                        GLOBAL.Message(KEYS.Get("map_rel_res"));
                        return;
                    }
                    loadvars.push(["resources", JSON.stringify({
                                        "r1": RESOURCECOST.Get(),
                                        "r2": RESOURCECOST.Get(),
                                        "r3": RESOURCECOST.Get(),
                                        "r4": RESOURCECOST.Get()
                                    })]);
                }
                PLEASEWAIT.Show(KEYS.Get("wait_movebase"));
                MailBox.Hide();
                if (_migrateThread.parent) {
                    if (_migrateThread.numChildren > 0) {
                        _migrateThread.removeChildAt(1);
                    }
                    _migrateThread.parent.removeChild(_migrateThread);
                }
                new URLLoaderApi().load(url, loadvars, handleAcceptSuccessful, handleAcceptError);
            }
        }

        internal static function ReturnFromFailedInvite():void {
            MapRoomManager.instance.Hide();
            BASE.Load();
        }

        public static function RejectInvitation(param1:MouseEvent = null):void {
            var handleRejectSuccessful:Function;
            var handleRejectError:Function;
            var url:String = null;
            var loadvars:Array = null;
            var e:MouseEvent = param1;
            if (Boolean(_migrateThread) && _inviteBaseID != 0) {
                handleRejectSuccessful = function(param1:Object):void {
                    PLEASEWAIT.Hide();
                    if (param1.error == 0) {
                        GLOBAL._currentCell = null;
                        if (_open) {
                            MapRoomManager.instance.Hide();
                            ClearCells();
                            _Setup(GLOBAL._mapHome);
                            BASE.LoadBase(null, 0, GLOBAL._homeBaseID, GLOBAL.e_BASE_MODE.BUILD, false, EnumYardType.MAIN_YARD);
                        }
                        else {
                            MAILBOX.Show();
                        }
                    }
                    else {
                        LOGGER.Log("err", "MapRoom.RejectInvitation", param1.error);
                    }
                };
                handleRejectError = function(param1:IOErrorEvent):void {
                    LOGGER.Log("err", "MapRoom.RejectInvitation HTTP");
                };
                PLEASEWAIT.Show(KEYS.Get("wait_rejecting"));
                url = GLOBAL._baseURL + "rejectmigratetofriend";
                loadvars = [["baseid", _inviteBaseID], ["threadid", _migrateThread.data.threadid]];
                if (_migrateThread.parent) {
                    if (_migrateThread.numChildren > 0) {
                        _migrateThread.removeChildAt(1);
                    }
                    _migrateThread.data.Changed();
                    _migrateThread.parent.removeChild(_migrateThread);
                    _migrateThread = null;
                    MAILBOX.Hide();
                }
                new URLLoaderApi().load(url, loadvars, handleRejectSuccessful, handleRejectError);
            }
        }

        internal static function BookmarkDataGet(param1:String):int {
            var _loc2_:int = 0;
            if (_bookmarkData[param1]) {
                _loc2_ = int(_bookmarkData[param1]);
            }
            return _loc2_;
        }

        internal static function BookmarkDataSet(param1:String, param2:int, param3:Boolean = true):void {
            var _loc4_:Boolean = false;
            if (!_bookmarkData) {
                _bookmarkData = {};
            }
            if (param2 == 0 && Boolean(_bookmarkData[param1])) {
                delete _bookmarkData[param1];
                if (param3) {
                    BookmarksSave();
                }
                _loc4_ = true;
            }
            else if (!_bookmarkData[param1]) {
                _bookmarkData[param1] = param2;
                if (param3) {
                    BookmarksSave();
                }
                _loc4_ = true;
            }
            else if (_bookmarkData[param1] != param2) {
                _bookmarkData[param1] = param2;
                if (param3) {
                    BookmarksSave();
                }
                _loc4_ = true;
            }
        }

        internal static function BookmarkDataGetStr(param1:String):String {
            var _loc2_:String = "";
            if (_bookmarkData[param1]) {
                _loc2_ = String(_bookmarkData[param1]);
            }
            return _loc2_;
        }

        internal static function BookmarkDataSetStr(param1:String, param2:String, param3:Boolean = true):void {
            var _loc4_:Boolean = false;
            if (!_bookmarkData) {
                _bookmarkData = {};
            }
            if (param2.length == 0 && Boolean(_bookmarkData[param1])) {
                delete _bookmarkData[param1];
                if (param3) {
                    BookmarksSave();
                }
                _loc4_ = true;
            }
            else if (!_bookmarkData[param1]) {
                _bookmarkData[param1] = param2;
                if (param3) {
                    BookmarksSave();
                }
                _loc4_ = true;
            }
            else if (_bookmarkData[param1] != param2) {
                _bookmarkData[param1] = param2;
                if (param3) {
                    BookmarksSave();
                }
                _loc4_ = true;
            }
        }

        internal static function BookmarksSave():void {
            var handleBMSaveSuccessful:Function = null;
            var handleBMSaveError:Function = null;
            handleBMSaveSuccessful = function(param1:Object):void {
                if (param1.error != 0) {
                    LOGGER.Log("err", "MapRoom.BookmarksSave", param1.error);
                }
            };
            handleBMSaveError = function(param1:IOErrorEvent):void {
                LOGGER.Log("err", "MapRoom.BookmarksSave HTTP");
            };
            var url:String = GLOBAL._apiURL + "player/savebookmarks";
            var loadvars:Array = [["bookmarks", JSON.stringify(_bookmarkData)]];
            new URLLoaderApi().load(url, loadvars, handleBMSaveSuccessful, handleBMSaveError);
        }

        internal static function AddBookmark(param1:String, param2:Boolean = true):Object {
            var _loc3_:Object = null;
            param1 = param1.replace(/^\s+|\s+$/g, "");

            if (param1.length == 0) {
                return {
                        "hide": false,
                        "message": KEYS.Get("newmap_bm_name")
                    };
            }
            if (param1.length > 20) {
                return {
                        "hide": false,
                        "message": KEYS.Get("newmap_bm_long")
                    };
            }
            if (_currentPosition.x < 0 || _currentPosition.x >= _mapWidth || _currentPosition.y < 0 || _currentPosition.y >= _mapHeight) {
                return {
                        "hide": true,
                        "message": "ERROR: Bookmark point is not on the map."
                    };
            }
            if (_bookmarks.length >= 8) {
                return {
                        "hide": true,
                        "message": KEYS.Get("newmap_bm_full")
                    };
            }
            var _loc5_:int = int(_bookmarks.length);
            var _loc6_:int = 0;
            while (_loc6_ < _loc5_) {
                if (_bookmarks[_loc6_].location.x == _currentPosition.x && _bookmarks[_loc6_].location.y == _currentPosition.y) {
                    return {
                            "hide": true,
                            "message": KEYS.Get("newmap_bm_done")
                        };
                }
                _loc6_++;
            }
            if (param2) {
                BookmarkDataSet("mbm" + _loc5_, _currentPosition.x * 10000 + _currentPosition.y, false);
                BookmarkDataSetStr("mbmn" + _loc5_, param1, false);
                BookmarkDataSet("mbms", _loc5_ + 1);
            }
            _bookmarks.push({
                        "name": param1,
                        "location": _currentPosition
                    });
            return {
                    "hide": true,
                    "message": "SUCCESS"
                };
        }

        internal static function PrefetchCellArea(cellX:int, cellY:int, force:Boolean = false):void {
            RequestData(GetCellZone(cellX, cellY).point, force, true);
        }

        private static function RequestData(point:Point, force:Boolean = false, opening:Boolean = false):void {
            var zoneId:int = point.x * 10000 + point.y;
            var now:int = GLOBAL.Timestamp();
            // A yard's resources are managed by the yard until the map actually opens.
            var sendResources:Boolean = (_open || BASE._needCurrentCell) && (force || now > _resourceCounter + 20);
            var pending:MapAreaRequest = _areaRequests[zoneId];
            if (pending) {
                pending.opening ||= opening;
                if (sendResources) {
                    if (!pending.loading) {
                        pending.sendResources = true;
                    }
                    else if (force || !pending.sendResources) {
                        pending.refreshAfterLoad = true;
                    }
                    _resourceCounter = now;
                }
                return;
            }

            var zone:objZone = _zones[zoneId];
            if (zone && !force && !sendResources && now <= zone.refreshAfter) {
                return;
            }
            if (!zone) {
                zone = new objZone();
                _zones[zoneId] = zone;
            }
            zone.refreshAfter = now + 30 + int(Math.random() * 10);
            if (sendResources) {
                _resourceCounter = now;
            }
            var request:MapAreaRequest = new MapAreaRequest(zoneId, point, sendResources, opening);
            _areaRequests[zoneId] = request;
            _queuedAreaRequests.push(request);
            SendAreaRequests();
        }

        private static function SendAreaRequests():void {
            for (var index:int = 0; index < _queuedAreaRequests.length && _activeAreaLoads < MAX_OPENING_AREA_LOADS;) {
                var request:MapAreaRequest = _queuedAreaRequests[index];
                // Panning and refreshes keep their normal request pace after the first viewport.
                if ((_activeAreaLoads > 0 && !request.opening) || ZoneHasPendingTransferRequest(request.id)) {
                    ++index;
                    continue;
                }
                _queuedAreaRequests.splice(index, 1);
                LoadArea(request);
            }
        }

        private static function LoadArea(request:MapAreaRequest):void {
            request.loading = true;
            ++_activeAreaLoads;
            if (request.sendResources) {
                request.resourceSequence = ++_resourceSequence;
            }
            var vars:Array = [["x", int(request.point.x)], ["y", int(request.point.y)], ["width", _zoneWidth],
                ["height", _zoneHeight], ["sendresources", int(request.sendResources)]];
            if (_viewOnly) {
                vars.push(["worldid", _worldID]);
            }
            try {
                new URLLoaderApi().load(GLOBAL._mapURL + "getarea", vars,
                    function(data:Object):void { AreaLoaded(request, data); },
                    function(error:IOErrorEvent):void { AreaLoadFailed(request); }, true);
            }
            catch (error:Error) {
                // A synchronous loader failure must release its slot too.
                setTimeout(AreaLoadFailed, 0, request);
            }
        }

        private static function FinishAreaLoad(request:MapAreaRequest):Boolean {
            --_activeAreaLoads;
            // Requests already in flight may finish after leaving or switching worlds.
            var current:Boolean = _areaRequests[request.id] === request;
            if (current) {
                delete _areaRequests[request.id];
                if (request.refreshAfterLoad) {
                    RequestData(request.point, true);
                }
            }
            SendAreaRequests();
            return current && (_open || _preparedPopup != null || BASE._needCurrentCell);
        }

        private static function AreaLoaded(request:MapAreaRequest, serverData:Object):void {
            if (!FinishAreaLoad(request)) {
                return;
            }
            if (!serverData || serverData.error || !serverData.data) {
                LOGGER.Log("err", "MapRoom.Data", serverData && serverData.error ? serverData.error : "NO DATA");
                return;
            }

            _saveErrors = 0;
            var zone:objZone = _zones[request.id];
            zone.data = serverData.data;
            zone.loadedAt = getTimer();
            if (serverData.resources && request.resourceSequence > _appliedResourceSequence) {
                _appliedResourceSequence = request.resourceSequence;
                for (var index:int = 1; index < 5; ++index) {
                    var resource:String = "r" + index;
                    GLOBAL._resources[resource].Set(serverData.resources[resource]);
                    GLOBAL._hpResources[resource] = GLOBAL._resources[resource].Get();
                    GLOBAL._resources[resource + "max"] = serverData.resources[resource + "max"];
                    GLOBAL._hpResources[resource + "max"] = GLOBAL._resources[resource + "max"];
                }
            }
            if (serverData.alliancedata) {
                ALLIANCES.ProcessAlliances(serverData.alliancedata);
            }
            if (_open && _mc) {
                _mc.QueueAreaUpdate();
            }
            else if (BASE._needCurrentCell && BASE._currentCellLoc) {
                var location:Point = BASE._currentCellLoc;
                var column:Object = zone.data[location.x];
                if (column && column[location.y]) {
                    var cell:MapRoomCell = new MapRoomCell();
                    cell.Setup(column[location.y]);
                    cell.cellX = location.x;
                    cell.cellY = location.y;
                    cell.StopTimelines();
                    GLOBAL._currentCell = cell;
                    ClearAreas();
                }
            }
        }

        private static function AreaLoadFailed(request:MapAreaRequest):void {
            if (_areaRequests[request.id] === request && !request.retried) {
                --_activeAreaLoads;
                request.loading = false;
                request.retried = true;
                _queuedAreaRequests.push(request);
                SendAreaRequests();
                return;
            }
            if (FinishAreaLoad(request) && (_open || BASE._needCurrentCell) && ++_saveErrors >= 3) {
                LOGGER.Log("err", "MapRoom.RequestData HTTP");
                GLOBAL.ErrorMessage("WorldMapRoom.RequestData HTTP");
            }
        }

        internal static function GetCell(cellX:int, cellY:int, param3:Boolean = false):Object {
            var zone:Object = GetCellZone(cellX, cellY);
            RequestData(zone.point, param3);
            return CachedCell(cellX, cellY, zone.id, 0);
        }

        internal static function ReadCell(cellX:int, cellY:int, loadedSince:int = 0):Object {
            return CachedCell(cellX, cellY, GetCellZone(cellX, cellY).id, loadedSince);
        }

        private static function CachedCell(cellX:int, cellY:int, zoneId:int, loadedSince:int):Object {
            var zone:objZone = _zones[zoneId];
            if (zone && zone.loadedAt >= loadedSince && zone.data && zone.data[cellX]) {
                return zone.data[cellX][cellY];
            }
            return null;
        }

        internal static function Update():void {
            if (_open && _mc && Boolean(_mc.parent)) {
                _mc.Update(true);
            }
        }

        internal static function Cleanup():void {
        }

        internal static function TransferMonstersA(cell:MapRoomCell, monsters:Object):void {
            var monsterId:String = null;
            _monsterTransfer = {};
            var hasMonsters:Boolean = false;
            for (monsterId in monsters) {
                _monsterTransfer[monsterId] = new SecNum(monsters[monsterId].Get());
                if (monsters[monsterId].Get() > 0) {
                    hasMonsters = true;
                }
            }
            if (hasMonsters) {
                // Preserve map room cell
                var foundCell:Object = GetCell(cell.X, cell.Y);
                if (foundCell) {
                    _monsterSource = new MapRoomCell();
                    _monsterSource.Setup(foundCell);
                    _monsterSource.Cleanup(); // remove event listeners
                    _monsterSource.cellX = cell.X;
                    _monsterSource.cellY = cell.Y;
                    _monsterSourceRef = cell;
                }
                if (_bubbleSelectTarget.parent) {
                    _bubbleSelectTarget.parent.removeChild(_bubbleSelectTarget);
                }
                _mc.addChild(_bubbleSelectTarget);
                _monsterTransferInProgress = true;
            }
            else {
                _monsterTransfer = {};
                _monsterTransferInProgress = false;
            }
        }

        internal static function TransferMonstersB(cell:MapRoomCell):void {
            if (_monsterTransferInProgress) {
                if (cell._mine) {
                    if (cell._baseID == _monsterSource._baseID) {
                        if (_bubbleSelectTarget.parent) {
                            _bubbleSelectTarget.parent.removeChild(_bubbleSelectTarget);
                        }
                        _mc.ShowMonstersA(_monsterSource, true);
                        return;
                    }
                    _mc.ShowMonstersB(_monsterTransfer, cell);
                }
            }
        }

        internal static function TransferMonstersC(targetCell:MapRoomCell):String {
            var transferSuccessful:Function;
            var transferError:Function;
            var trySendTransfer:Function = null;
            var actualTransfer:Object = null;
            var finalMonsters:Object = null;
            var finalSrcMonsters:Object = null;
            var dst:String = null;
            var src:String = null;
            var spaceRemaining:int = 0;
            var baseUpdateFrom:Array = null;
            var baseUpdateTo:Array = null;
            var srcMonsterData:Object = null;
            var targetMonsterData:Object = null;
            var transferVars:Array = null;
            var cost:int = 0;
            var transferRetryTimer:Timer = null;
            var zoneSource:Object = GetCellZone(_monsterSource.cellX, _monsterSource.cellY);
            _monsterTargetRef = targetCell;
            var zoneTarget:Object = GetCellZone(_monsterTargetRef.cellX, _monsterTargetRef.cellY);
            var addedToPriority:Boolean = false;
            if (_monsterTransferInProgress) {
                if (_monsterTargetRef._mine && _monsterSource._mine) {
                    PLEASEWAIT.Show(KEYS.Get("wait_processing"));
                    _mc.HideMonstersB();
                    if (_monsterTargetRef._monsters && _monsterSource && _monsterTargetRef._monsterData.space.Get() > 0) {
                        transferSuccessful = function(param1:Object):void {
                            PLEASEWAIT.Hide();
                            if (param1.error == 0) {
                                if (_allMonstersTransferred) {
                                    GLOBAL.Message(KEYS.Get("newmap_tr_done"));
                                }
                                else {
                                    GLOBAL.Message(KEYS.Get("newmap_tr_space", {"v1": _monstersTransferred}));
                                    if (_monstersTransferred == 0) {
                                        _monsterTransfer = {};
                                        ResumeAreaRequests();
                                        return;
                                    }
                                }
                                // update target cell monsters
                                for (dst in finalMonsters) {
                                    if (_monsterTargetRef._monsters[dst]) {
                                        _monsterTargetRef._monsters[dst].Set(finalMonsters[dst]);
                                        _monsterTargetRef._hpMonsters[dst] = finalMonsters[dst];
                                    }
                                    else {
                                        _monsterTargetRef._monsters[dst] = new SecNum(finalMonsters[dst]);
                                        _monsterTargetRef._hpMonsters[dst] = finalMonsters[dst];
                                    }
                                }
                                // update source cell monsters
                                if (_monsterSourceRef.cellX == _monsterSource.cellX && _monsterSourceRef.cellY == _monsterSource.cellY) {
                                    // source cell is rendered on map
                                    for (src in finalSrcMonsters) {
                                        if (finalSrcMonsters[src] > 0) {
                                            _monsterSourceRef._monsters[src].Set(finalSrcMonsters[src]);
                                            _monsterSourceRef._hpMonsters[src] = finalSrcMonsters[src];
                                        }
                                        else {
                                            delete _monsterSourceRef._monsters[src];
                                            delete _monsterSourceRef._hpMonsters[src];
                                        }
                                    }
                                }
                                // update the cells within their zone data
                                if (_zones) {
                                    if (_zones[zoneSource.id] && _zones[zoneSource.id].data) {
                                        _zones[zoneSource.id].data[_monsterSource.cellX][_monsterSource.cellY].m.housed = finalSrcMonsters;
                                    }
                                    else {
                                        _zones[zoneSource.id] = new objZone();
                                    }
                                    if (_zones[zoneTarget.id] && _zones[zoneTarget.id].data) {
                                        _zones[zoneTarget.id].data[_monsterTargetRef.cellX][_monsterTargetRef.cellY].m.housed = finalMonsters;
                                    }
                                    else {
                                        _zones[zoneTarget.id] = new objZone();
                                    }
                                }
                            }
                            else {
                                GLOBAL.Message(KEYS.Get("msg_err_transfer") + param1.error);
                            }
                            _monsterTransfer = {};
                            ResumeAreaRequests();
                        };
                        transferError = function(param1:IOErrorEvent):void {
                            PLEASEWAIT.Hide();
                            GLOBAL.Message(KEYS.Get("msg_err_transfer") + param1.text);
                            _monsterTransfer = {};
                            ResumeAreaRequests();
                        };
                        actualTransfer = {};
                        finalMonsters = {};
                        finalSrcMonsters = {};
                        spaceRemaining = int(_monsterTargetRef._monsterData.space.Get());
                        baseUpdateFrom = ["BMU"];
                        baseUpdateTo = ["BMU"];
                        if (_bubbleSelectTarget.parent) {
                            _bubbleSelectTarget.parent.removeChild(_bubbleSelectTarget);
                        }
                        _monsterTransferInProgress = false;
                        for (dst in _monsterTargetRef._monsters) {
                            finalMonsters[dst] = _monsterTargetRef._monsters[dst].Get();
                            spaceRemaining -= _monsterTargetRef._monsters[dst].Get() * CREATURES.GetProperty(dst, "cStorage");
                        }
                        for (src in _monsterSource._monsters) {
                            finalSrcMonsters[src] = _monsterSource._monsters[src].Get();
                        }
                        _monstersTransferred = 0;
                        _allMonstersTransferred = true;
                        for (src in _monsterTransfer) {
                            if (_monsterTransfer[src].Get() > 0) {
                                cost = CREATURES.GetProperty(src, "cStorage");
                                if (spaceRemaining >= _monsterTransfer[src].Get() * cost) {
                                    actualTransfer[src] = _monsterTransfer[src].Get();
                                    _monstersTransferred += _monsterTransfer[src].Get();
                                }
                                else {
                                    _allMonstersTransferred = false;
                                    actualTransfer[src] = int(spaceRemaining / cost);
                                    _monstersTransferred += int(spaceRemaining / cost);
                                }
                                if (_monsterTargetRef._monsters[src]) {
                                    finalMonsters[src] = _monsterTargetRef._monsters[src].Get() + actualTransfer[src];
                                }
                                else {
                                    finalMonsters[src] = actualTransfer[src];
                                }
                                if (_monsterSource._monsters[src]) {
                                    finalSrcMonsters[src] = _monsterSource._monsters[src].Get() - actualTransfer[src];
                                }
                                spaceRemaining -= actualTransfer[src] * cost;
                                baseUpdateFrom.push({
                                            "creatureID": src,
                                            "count": actualTransfer[src]
                                        });
                                baseUpdateTo.push({
                                            "creatureID": src,
                                            "count": -actualTransfer[src]
                                        });
                                if (spaceRemaining <= 0) {
                                    break;
                                }
                            }
                        }
                        if (!_monsterTargetRef.Check()) {
                            LOGGER.Log("err", "BASE.Save:  transfer target Cell " + _monsterTargetRef.X + "," + _monsterTargetRef.Y + "does not check out before doing monster transfer!  " + JSON.stringify(_monsterTargetRef._hpMonsterData));
                        }
                        if (!_monsterSource.Check()) {
                            LOGGER.Log("err", "BASE.Save:  transfer source Cell " + _monsterSource.X + "," + _monsterSource.Y + "does not check out before doing monster transfer!  " + JSON.stringify(_monsterSource._hpMonsterData));
                        }
                        srcMonsterData = {
                                "hcount": _monsterSource._hpMonsterData.hcount,
                                "overdrivepower": _monsterSource._monsterData.overdrivepower.Get(),
                                "hcc": _monsterSource._hpMonsterData.hcc,
                                "space": _monsterSource._monsterData.space.Get(),
                                "h": _monsterSource._hpMonsterData.h,
                                "finishtime": _monsterSource._hpMonsterData.finishtime,
                                "overdrivetime": _monsterSource._monsterData.overdrivetime.Get(),
                                "housed": finalSrcMonsters,
                                "hid": _monsterSource._hpMonsterData.hid,
                                "hstage": _monsterSource._hpMonsterData.hstage,
                                "saved": GLOBAL.Timestamp()
                            };
                        targetMonsterData = {
                                "hcount": _monsterTargetRef._hpMonsterData.hcount,
                                "overdrivepower": _monsterTargetRef._monsterData.overdrivepower.Get(),
                                "hcc": _monsterTargetRef._hpMonsterData.hcc,
                                "space": _monsterTargetRef._monsterData.space.Get(),
                                "h": _monsterTargetRef._hpMonsterData.h,
                                "finishtime": _monsterTargetRef._hpMonsterData.finishtime,
                                "overdrivetime": _monsterTargetRef._monsterData.overdrivetime.Get(),
                                "housed": finalMonsters,
                                "hid": _monsterTargetRef._hpMonsterData.hid,
                                "hstage": _monsterTargetRef._hpMonsterData.hstage,
                                "saved": GLOBAL.Timestamp()
                            };
                        transferVars = [["frombaseid", _monsterSource._baseID], ["tobaseid", _monsterTargetRef._baseID], ["monsters", JSON.stringify([srcMonsterData, targetMonsterData])]];
                        trySendTransfer = function():void {
                            // send transfer request after any getarea requests containing the source/target cells finish, to ensure the cells are up-to-date.
                            var sourceRequest:MapAreaRequest = _areaRequests[zoneSource.id];
                            var targetRequest:MapAreaRequest = _areaRequests[zoneTarget.id];
                            if (!sourceRequest && !targetRequest) {
                                if (transferRetryTimer) {
                                    transferRetryTimer.stop();
                                    transferRetryTimer.removeEventListener(TimerEvent.TIMER, trySendTransfer);
                                    transferRetryTimer = null;
                                }
                                _pendingTransferRequest = true;
                                new URLLoaderApi().load(GLOBAL._mapURL + "transferassets", transferVars, transferSuccessful, transferError);
                            }
                            else {
                                if (!transferRetryTimer) {
                                    transferRetryTimer = new Timer(200, 1);
                                    transferRetryTimer.addEventListener(TimerEvent.TIMER, trySendTransfer);
                                }
                                transferRetryTimer.reset();
                                transferRetryTimer.start();
                                if (!addedToPriority) {
                                    PrioritizeAreaRequest(targetRequest);
                                    PrioritizeAreaRequest(sourceRequest);
                                    addedToPriority = true;
                                }
                            }
                        };
                        trySendTransfer();
                        return "";
                    }
                    if (_monsterTargetRef._monsterData.space.Get() == 0) {
                        GLOBAL.Message(KEYS.Get("newmap_tr_err1"));
                    }
                    PLEASEWAIT.Hide();
                    return KEYS.Get("newmap_tr_err1");
                }
                GLOBAL.Message(KEYS.Get("newmap_tr_err2"));
                PLEASEWAIT.Hide();
                return KEYS.Get("newmap_tr_err2");
            }
            PLEASEWAIT.Hide();
            return KEYS.Get("newmap_tr_err3");
        }

        internal static function TransferCancel(param1:MouseEvent = null):void {
            if (_bubbleSelectTarget.parent) {
                _bubbleSelectTarget.parent.removeChild(_bubbleSelectTarget);
            }
            _resourceTransfer = {};
            _monsterTransfer = {};
            _resourceTransferInProgress = false;
            _monsterTransferInProgress = false;
            ResumeAreaRequests();
        }

        internal static function Resize():void {
            _mc.x = 0;
            _mc.y = 0;
            MapRoomManager.instance.ResizeHandler();
        }

        internal static function SmokeAdd():void {
            if (_smokeBMD) {
                return;
            }
            SmokeRemove();
            _smokeBMD = new BitmapData(100, 100, true, 16777215);
            _smokeParticles = [];
        }

        internal static function SmokeRemove():void {
            _smokeBMD = null;
        }

        internal static function SmokeTick(param1:Event = null):void {
            var _loc2_:int = 0;
            var _loc3_:Object = null;
            var _loc4_:int = 0;
            var _loc5_:BitmapData = null;
            if (!_smokeBMD) {
                return;
            }
            _frame += 1;
            if (_frame == 1000) {
                _frame = 0;
            }
            if (_frame % 2 == 0) {
                if (_smokeParticles.length < 200) {
                    _smokeParticles.push({
                                "position": new Point(2 + Math.random() * 15, 90),
                                "speed": 3 + Math.random(),
                                "wind": 0.6 + Math.random() * 0.4
                            });
                }
                _smokeBMD.fillRect(_smokeBMD.rect, 16777215);
                _loc2_ = 0;
                while (_loc2_ < _smokeParticles.length) {
                    _loc3_ = _smokeParticles[_loc2_];
                    _loc3_.position.x += _loc3_.wind * 0.4;
                    _loc3_.position.y -= _loc3_.speed * 0.2;
                    if (_loc3_.speed > 0.1) {
                        _loc3_.speed -= 0.02;
                    }
                    if ((_loc4_ = int(100 - 100 / 4 * _loc3_.speed)) < 60) {
                        _loc4_ = 60;
                    }
                    _loc5_ = Smoke._smokeParticleBMD[_loc4_];
                    _smokeBMD.copyPixels(_loc5_, _loc5_.rect, _loc3_.position, null, null, true);
                    if (_loc4_ >= 95) {
                        _smokeParticles[_loc2_] = {
                                "position": new Point(2 + Math.random() * 15, 90),
                                "speed": 3 + Math.random(),
                                "wind": 0.6 + Math.random() * 0.5
                            };
                    }
                    _loc2_++;
                }
            }
        }

        private static function PrioritizeAreaRequest(request:MapAreaRequest):void {
            var index:int = _queuedAreaRequests.indexOf(request);
            if (index > 0) {
                _queuedAreaRequests.splice(index, 1);
                _queuedAreaRequests.unshift(request);
            }
        }

        private static function ResumeAreaRequests():void {
            _pendingTransferRequest = false;
            SendAreaRequests();
        }

        internal static function ZoneHasPendingTransferRequest(zoneId:int):Boolean {
            if (!_pendingTransferRequest) {
                return false;
            }
            var sourceZoneId:int;
            var targetZoneId:int;
            if (_monsterSource) {
                sourceZoneId = GetCellZone(_monsterSource.cellX, _monsterSource.cellY).id;
            }
            if (_monsterTargetRef) {
                targetZoneId = GetCellZone(_monsterTargetRef.cellX, _monsterTargetRef.cellY).id;
            }
            return (zoneId == sourceZoneId || zoneId == targetZoneId);
        }

        internal static function GetCellZone(cellX:int, cellY:int):Object {
            var zonePoint:Point = new Point(int(cellX / _zoneWidth) * _zoneWidth, int(cellY / _zoneHeight) * _zoneHeight);
            var zoneId:int = zonePoint.x * 10000 + zonePoint.y;
            var zone:Object = {
                    point: zonePoint,
                    id: zoneId
                };
            return zone;
        }

        public static function ShowInfoEnemy(param1:IMapRoomCell, param2:Boolean = false):void {
            _mc.ShowInfoEnemy(param1 as MapRoomCell, param2);
        }

        public static function HideInfoMine():void {
            _mc.HideInfoMine();
        }

        public function set bookmarkData(param1:Object):void {
            _bookmarkData = param1;
        }

        public function set mapWidth(param1:int):void {
            _mapWidth = param1;
        }

        public function set mapHeight(param1:int):void {
            _mapHeight = param1;
        }

        public function get worldID():String {
            return _worldID;
        }

        public function set worldID(param1:String):void {
            if (_viewOnly && _worldID != param1) {
                ClearAreas();
            }
            _worldID = param1;
        }

        public function get isOpen():Boolean {
            return _open;
        }

        public function get flingerInRange():Boolean {
            return _flingerInRange;
        }

        public function get viewOnly():Boolean {
            return _viewOnly;
        }

        public function get playerOwnedCells():Vector.<IMapRoomCell> {
            return null;
        }

        public function get allianceDataById():Dictionary {
            return null;
        }

        public function Setup():void {
            _Setup(GLOBAL._mapHome, this.worldID, _inviteBaseID, this.viewOnly);
        }

        public function ReadyToShow():Boolean {
            return true;
        }

        public function ShowDelayed(param1:Boolean = false):void {
            if (GLOBAL.mode === GLOBAL.e_BASE_MODE.BUILD) {
                GLOBAL.m_mapRoomFunctional = true;
            }
            if (param1 || _reposition || (!BASE.isMainYard || GLOBAL._bMap && GLOBAL._bMap._canFunction || GLOBAL.mode != GLOBAL.e_BASE_MODE.BUILD) && (GLOBAL.mode == GLOBAL.e_BASE_MODE.HELP || !_open)) {
                SOUNDS.Play("click1");
                _open = true;
                _reposition = false;
                if (_mc != null) {
                    ClosePopup();
                }
                var currentCell:IMapRoomCell = GLOBAL._currentCell;
                var center:Point = currentCell ? new Point(currentCell.cellX, currentCell.cellY) : _homePoint;
                _mc = OpenViewport(center, currentCell != null);
                _mc.Setup();
                BASE.Cleanup();
                GLOBAL._layerUI.addChild(_mc);
                UI2.SetupHUD();
                _mc.Update();
                if (currentCell) {
                    if (_showEnemyWait) {
                        _mc.ShowInfoEnemy(currentCell as MapRoomCell, true);
                        _showEnemyWait = false;
                    }
                    else if (_showAttackWait) {
                        _mc.ShowAttack(currentCell as MapRoomCell);
                        _showAttackWait = false;
                    }
                }
                if (_empiredestroyed) {
                    GLOBAL.Message(KEYS.Get("empiredestroyed_newbase"));
                    _empiredestroyed = false;
                }
                var windowed:Boolean = GLOBAL._ROOT.stage.displayState == StageDisplayState.NORMAL;
                if (Chat._bymChat) {
                    if (windowed) {
                        Chat._bymChat.show();
                    }
                    else {
                        Chat._bymChat.hide();
                    }
                }
                if (UI_BOTTOM._missions) {
                    UI_BOTTOM._missions.visible = windowed;
                }
            }
            Tutorial.ShowIfNeeded();
        }

        private static function OpenViewport(center:Point, refreshCenter:Boolean):MapRoomPopup {
            if (!PreparationMatches(center.x, center.y)) {
                DiscardPreparation();
                PrefetchCellArea(center.x, center.y, refreshCenter);
                return new MapRoomPopup(center);
            }

            var popup:MapRoomPopup = TakePreparation();
            var expired:Boolean = PreparationExpired(getTimer());
            if (expired) {
                ClearAreas();
            }
            PrefetchCellArea(center.x, center.y, refreshCenter);
            popup.ActivatePrepared(expired);
            return popup;
        }

        public function Hide():void {
            if (_open) {
                SOUNDS.Play("close");
                ClosePopup();
            }
            _open = false;
        }

        public function BookmarksClear():void {
            MapRoom._bookmarkData = {};
            MapRoom._bookmarks = [];
            MapRoom.BookmarksSave();
        }

        public function FindCell(param1:int, param2:int):IMapRoomCell {
            return GetCell(param1, param2) as IMapRoomCell;
        }

        public function LoadCell(cellX:int, cellY:int, force:Boolean = false):void {
            if (BASE._needCurrentCell) {
                // A yard switch starts its own read before the next fast tick.
                DiscardPreparation();
            }
            GetCell(cellX, cellY, force);
        }

        public function CalculateCellId(param1:int, param2:int):int {
            return param2 * _mapWidth + param1 + 1;
        }

        public function Tick():void {
            if (_open && _mc && Boolean(_mc.parent)) {
                _mc.Tick();
            }
            if (_open && (!_mc || _mc && !_mc.parent) && BASE._saveCounterA == BASE._saveCounterB) {
                PLEASEWAIT.Hide();
                if (_mc) {
                    ClosePopup();
                }
                _mc = new MapRoomPopup();
                _mc.Setup();
                BASE.Cleanup();
                GLOBAL._layerWindows.addChild(_mc);
                _mc.Update();
            }
        }

        public function TickFast():void {
            if (_open) {
                return;
            }
            var now:int = getTimer();
            var frameInterval:int = now - _lastPreparationFrame;
            _lastPreparationFrame = now;
            if (!CanPrepare()) {
                DiscardPreparation();
                _prepareAfter = now + PREPARATION_START_DELAY_MS;
                return;
            }

            var current:IMapRoomCell = GLOBAL._currentCell;
            var x:int = current ? current.cellX : GLOBAL._mapHome.x;
            var y:int = current ? current.cellY : GLOBAL._mapHome.y;
            var width:int = GLOBAL._ROOT.stage.stageWidth;
            var height:int = GLOBAL.GetGameHeight();
            if (_lastStageWidth != width || _lastStageHeight != height) {
                _lastStageWidth = width;
                _lastStageHeight = height;
                _prepareAfter = now + PREPARATION_START_DELAY_MS;
            }
            if (_preparedPopup && !PreparationMatches(x, y)) {
                ClearAreas();
            }
            if (now < _prepareAfter || frameInterval > 50 || GLOBAL._showMapWaiting || BASE._saving ||
                    BASE._saveCounterA != BASE._saveCounterB || GLOBAL.Timestamp() - GLOBAL._afktimer.Get() > 60) {
                return;
            }
            if (_preparedPopup && !_preparedPopup.prepared && now - _preparationStarted >= PREPARATION_LIFETIME_MS) {
                ClearAreas();
            }
            if (!_preparedPopup) {
                _preparedPlayer = GLOBAL.player;
                _preparedYard = BASE._loadedBaseID;
                _preparedHome = GLOBAL._mapHome.clone();
                _preparationStarted = now;
                _preparedDataAt = now;
                PrefetchCellArea(x, y);
                _preparedPopup = new MapRoomPopup(new Point(x, y), true);
            }
            else if (_preparedPopup.needsPreparation && now - _preparationStarted < PREPARATION_LIFETIME_MS) {
                _preparedPopup.PrepareTiles(now + PREPARATION_FRAME_BUDGET_MS);
                if (!_preparedPopup.needsPreparation) {
                    _preparedDataAt = _preparationStarted;
                }
            }
            else if (now - _preparedDataAt >= PREPARATION_REFRESH_MS) {
                _preparationStarted = now;
                _preparedPopup.RefreshPreparation(now);
            }
        }

        private static function CanPrepare():Boolean {
            return GAME._firstLoadComplete && UI_BOTTOM._mc && GLOBAL._flags && GLOBAL._mapHome &&
                MapRoomManager.instance.isInMapRoom2 && GLOBAL._flags.maproom2 == 1 && GLOBAL._flags.discordOldEnough &&
                GLOBAL.mode == GLOBAL.e_BASE_MODE.BUILD && !_viewOnly && !BASE.isInfernoMainYardOrOutpost &&
                !BASE._loading && !GLOBAL._catchup && !BASE._needCurrentCell && !WMATTACK._inProgress &&
                !MONSTERBAITER._attacking && (!BASE.isMainYard || GLOBAL._bMap && GLOBAL._bMap._canFunction);
        }

        private static function PreparationMatches(x:int, y:int):Boolean {
            return _preparedPopup && !_viewOnly && _preparedPlayer === GLOBAL.player && _preparedYard == BASE._loadedBaseID &&
                _preparedHome.equals(GLOBAL._mapHome) && _preparedPopup.MatchesPreparation(x, y);
        }

        private static function PreparationExpired(now:int):Boolean {
            return now - _preparedDataAt >= PREPARATION_LIFETIME_MS;
        }

        public static function get hasPreparedOpening():Boolean {
            if (!_preparedPopup || !_preparedPopup.prepared || PreparationExpired(getTimer())) {
                return false;
            }
            var current:IMapRoomCell = GLOBAL._currentCell;
            var center:Point = current ? new Point(current.cellX, current.cellY) : (_homePoint || GLOBAL._mapHome);
            return center && PreparationMatches(center.x, center.y);
        }

        public function ResizeHandler():void {
            if (!_viewOnly) {
                MapRoomManager.instance.Hide();
            }
            else {
                HideFromViewOnly();
            }
            MapRoomManager.instance.ShowDelayed(true);
        }
    }
}
