package com.monsters.maproom_advanced {
    import com.monsters.alliances.AllyInfo;
    import com.monsters.display.ImageCache;
    import com.monsters.enums.EnumYardType;
    import com.monsters.maproom_manager.MapRoomManager;
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.display.Loader;
    import flash.display.MovieClip;
    import flash.display.Stage;
    import flash.display.StageDisplayState;
    import flash.events.Event;
    import flash.events.IOErrorEvent;
    import flash.events.MouseEvent;
    import flash.geom.Matrix;
    import flash.geom.Point;
    import flash.geom.Rectangle;
    import flash.net.URLRequest;
    import flash.utils.getTimer;

    internal class MapRoomPopup extends MapRoomPopup_CLIP {

        private var _windowBounds:Rectangle;

        private var _gridOrigin:Point;

        private var _panOffset:Point = new Point();

        private var _hexCenter:Point;

        private var _recycleBounds:Rectangle;

        private var _cellContainer:MovieClip;

        private var _cells:Array;
        private var _openingTiles:Boolean = true;
        private var _appliedFirstArea:Boolean;
        private var _preparing:Boolean;
        private var _pendingPositions:Array;
        private var _positionIndex:int;
        private var _preparedContents:Array;
        private var _preparedViewport:Rectangle;
        private var _inputStage:Stage;
        private var _refreshSince:int = -1;
        private var _preparedWidth:int;
        private var _preparedHeight:int;

        private var _mouseClickPoint:Point;

        private var _containerClickPoint:Point;

        private var _containerStartPoint:Point;

        private var _tempMovePoint:Point;

        private var _panBounds:Rectangle;

        private var _sortArray:Array;

        private var _cellCountX:int;

        private var _cellCountY:int;

        private var _cellLookup:Object;

        private var _bubble:bubblepopup3;

        private var _cellWidth:int = 150;

        private var _cellHeight:int = 75;

        private var _popupBookmarkAdd:PopupNewBookmark;

        private var _popupRelocateMe:PopupRelocateMe;

        public var _popupInfoMine:PopupInfoMine;

        private var _popupInfoEnemy:PopupInfoEnemy;

        private var _popupMonsters:PopupMonstersA;

        private var _popupInfoViewOnly:PopupInfoViewOnly;

        private var _popupBuff:bubblepopupBuff;

        private var _popupBookmarkMenu:Array;

        private var _menuShown:Boolean = false;

        private var _fullScreen:Boolean = false;

        private var _fallbackHomeCell:MapRoomCell;

        private var _popupAttackA:PopupAttackA;

        public var _dragged:Boolean;

        private var _popupMonstersB:PopupMonstersB;

        private var _lastBuffCount:Number = -1;

        private var _onHomeClick:Function;

        private var _onViewOnlyBookmarkClick:Function;

        private static const CLASSIC_STAGE_WIDTH:int = 1024;

        private static const CLASSIC_STAGE_HEIGHT:int = 768;

        private static const LARGE_WINDOW_RATIO:Number = 0.80;

        private static const SPARE_COLUMNS:int = 4;

        private static const SPARE_ROWS:int = 6;

        private static const COLUMN_STEP_RATIO:Number = 0.75;

        private static const CELL_KEY_STRIDE:int = 10000;

        /**
         * Works out where the map window goes for a stage size. Up to the classic 1024x768 stage this is
         * exactly the original layout (a fixed 720x480 window, or the stage less a margin in fullscreen);
         * on larger stages each side grows to LARGE_WINDOW_RATIO of the stage, never below the original.
         *
         * @param {int} stageWidth - Stage width in pixels
         * @param {int} stageHeight - Game area height in pixels
         * @param {Boolean} fullScreen - Whether the map is in its fullscreen layout
         * @param {Point} center - Screen centre to centre an enlarged window on
         * @returns {Rectangle} Bounds of the whole map window, sidebar included
         */
        internal static function GetWindowBounds(stageWidth:int, stageHeight:int, fullScreen:Boolean, center:Point):Rectangle {
            var classicWidth:int = Math.min(stageWidth, CLASSIC_STAGE_WIDTH);
            var classicHeight:int = Math.min(stageHeight, CLASSIC_STAGE_HEIGHT);

            var bounds:Rectangle = fullScreen
                ? new Rectangle((760 - classicWidth) / 2, (720 - classicHeight) / 2 + 20, classicWidth - 20, classicHeight - 40)
                : new Rectangle(20, 20, 720, 480);

            if (stageWidth > CLASSIC_STAGE_WIDTH || stageHeight > CLASSIC_STAGE_HEIGHT) {
                bounds.width = Math.max(bounds.width, Math.round(stageWidth * LARGE_WINDOW_RATIO));
                bounds.height = Math.max(bounds.height, Math.round(stageHeight * LARGE_WINDOW_RATIO));
                bounds.x = Math.round(center.x - bounds.width / 2);
                bounds.y = Math.round(center.y - bounds.height / 2);
            }

            return bounds;
        }

        /**
         * Positions the frames, terrain mask and sidebar controls for a map window.
         *
         * @param {Rectangle} bounds - Window bounds from GetWindowBounds
         */
        private function ApplyWindowBounds(bounds:Rectangle):void {
            var sidebarWidth:int = this._fullScreen ? 175 : 170;
            var i:int;
            this._windowBounds = bounds;
            this.mcFrame2.x = bounds.x;
            this.mcFrame2.y = bounds.y;
            this.mcFrame.x = this.mcFrame2.x + sidebarWidth;
            this.mcFrame.y = this.mcFrame2.y;
            this.mcFrame.width = Math.max(1, bounds.width - sidebarWidth);
            this.mcFrame.height = Math.max(1, bounds.height);
            this.mcMask.x = this.mcFrame.x;
            this.mcMask.y = this.mcFrame.y;
            this.mcMask.mcMask.width = this.mcFrame.width;
            this.mcMask.mcMask.height = this.mcFrame.height;
            this.mcBuffHolder.x = this.mcMask.x + this.mcMask.mcMask.width - 70;
            this.mcBuffHolder.y = this.mcMask.y + (this._fullScreen ? 28 : 30);
            this.mcInfo.x = this.mcFrame2.x + 20;
            this.mcInfo.y = this.mcFrame2.y + 270;
            this.bHome.x = this.mcFrame2.x + 20;
            this.bHome.y = this.mcFrame2.y + 200;
            this.bJump.x = this.mcFrame2.x + 80;
            this.bJump.y = this.bHome.y;
            this.bBookmarks.x = this.bHome.x;
            this.bBookmarks.y = this.mcFrame2.y + 235;
            for (i = 1; i <= 4; i++) {
                this["mcR" + i].x = this.mcFrame2.x + 20;
                this["mcR" + i].y = this.mcFrame2.y + 18 + (i - 1) * 36;
            }
            this.mcOutposts.x = this.mcFrame2.x + 20;
            this.mcOutposts.y = this.mcFrame2.y + 162;
        }

        public function MapRoomPopup(center:Point = null, preparing:Boolean = false) {
            super();
            this._preparing = preparing;
            if (preparing) {
                this._preparedContents = [];
            }
            POPUPSETTINGS.FitBackdrop(this);
            this._fullScreen = GLOBAL.isFullScreen;
            this._preparedWidth = GLOBAL._ROOT.stage.stageWidth;
            this._preparedHeight = GLOBAL.GetGameHeight();
            this.ApplyWindowBounds(GetWindowBounds(this._preparedWidth, this._preparedHeight, this._fullScreen, GLOBAL._SCREENCENTER));
            mcFrame.Setup(true, true, true, 0, 0);
            mcFrame2.Setup(false);
            mcInfo.visible = false;
            mcMask.mcMask.mouseEnabled = false;
            this._bubble = new bubblepopup3();
            this._popupInfoMine = new PopupInfoMine();
            this._popupInfoEnemy = new PopupInfoEnemy();
            this._popupMonsters = new PopupMonstersA();
            this._popupMonstersB = new PopupMonstersB();
            this._popupAttackA = new PopupAttackA();
            this._popupAttackA.x = 380;
            this._popupAttackA.y = 260;
            this._popupBookmarkAdd = new PopupNewBookmark();
            this._popupBookmarkAdd.x = 380;
            this._popupBookmarkAdd.y = 260;
            this._popupRelocateMe = new PopupRelocateMe();
            this._popupBookmarkMenu = new Array();
            this._popupBookmarkMenu.x = 380;
            this._popupBookmarkMenu.y = 260;
            this._popupBookmarkAdd.mcFrame.Setup(true, this.HideBookmarkAddPopup);
            this._popupInfoViewOnly = new PopupInfoViewOnly();
            if (!MapRoom._viewOnly) {
                this.bHome.SetupKey("btn_home");
                this._onHomeClick = function(param1:MouseEvent):void {
                    HideBookmarkMenu();
                    MapRoom.JumpTo(GLOBAL._mapHome);
                };
                this.bHome.addEventListener(MouseEvent.CLICK, this._onHomeClick);
                this.bHome.buttonMode = true;
                this.bJump.SetupKey("btn_jump");
                this.bJump.addEventListener(MouseEvent.CLICK, this.JumpPopupShow);
                this.bJump.buttonMode = true;
                this.bBookmarks.SetupKey("btn_bookmarks");
                this.bBookmarks.addEventListener(MouseEvent.CLICK, this.ShowBookmarkMenu);
                this.bBookmarks.buttonMode = true;
                this.UpdateResourceDisplay();
            }
            else {
                this.bBookmarks.SetupKey("btn_home");
                this._onViewOnlyBookmarkClick = function(param1:MouseEvent):void {
                    MapRoom.JumpTo(MapRoom._inviteLocation);
                };
                this.bBookmarks.addEventListener(MouseEvent.CLICK, this._onViewOnlyBookmarkClick);
                this.bBookmarks.buttonMode = true;
                this.bBookmarks.Enabled = true;
                this.bHome.visible = false;
                this.bJump.visible = false;
                this.HideResourceDisplay();
            }
            mcInfo.labelOwner.htmlText = "<b>" + KEYS.Get("label_owner") + "</b>";
            if (Boolean(GLOBAL._flags.viximo) || Boolean(GLOBAL._flags.kongregate)) {
                mcInfo.labelAlliance.htmlText = "<b>" + KEYS.Get("label_type") + "</b>";
            }
            else {
                mcInfo.labelAlliance.htmlText = "<b>" + KEYS.Get("label_alliance") + "</b>";
            }
            mcInfo.labelStatus.htmlText = "<b>" + KEYS.Get("label_status") + "</b>";
            mcInfo.labelLocation.htmlText = "<b>" + KEYS.Get("label_location") + "</b>";
            this._fallbackHomeCell = new MapRoomCell();
            this._fallbackHomeCell.StopTimelines();
            this._fallbackHomeCell.X = GLOBAL._mapHome.x;
            this._fallbackHomeCell.Y = GLOBAL._mapHome.y;
            var hex:Rectangle = this._fallbackHomeCell.mc.mcHit.getBounds(this._fallbackHomeCell);
            this._hexCenter = new Point(hex.x + hex.width / 2, hex.y + hex.height / 2);
            this._cellContainer = new MovieClip();
            this._cellLookup = {};
            this.ResetGridOrigin(center || MapRoom._homePoint);
            this.LayoutCells(true);
            this._cellContainer.addEventListener(MouseEvent.MOUSE_DOWN, this.ContainerClick);
            if (!preparing) {
                this.ListenForDragRelease();
            }
            this.mcMask.mcBG.addChild(this._cellContainer);
            if (preparing) {
                this._preparedViewport = this.GetCellViewport();
            }
        }

        internal function MatchesPreparation(x:int, y:int):Boolean {
            return this._gridOrigin.x == x && this._gridOrigin.y == y &&
                this._preparedWidth == GLOBAL._ROOT.stage.stageWidth &&
                this._preparedHeight == GLOBAL.GetGameHeight() && this._fullScreen == GLOBAL.isFullScreen;
        }

        internal function get prepared():Boolean {
            return this._preparing && !this._pendingPositions;
        }

        internal function get needsPreparation():Boolean {
            return this._pendingPositions != null || this._refreshSince >= 0;
        }

        internal function PrepareTiles(deadline:int):void {
            if (!this._pendingPositions) {
                this.RefreshPreparedTiles(deadline);
                return;
            }
            while (this._positionIndex < this._pendingPositions.length && getTimer() < deadline) {
                var position:Object = this._pendingPositions[this._positionIndex];
                var data:Object = MapRoom.ReadCell(position.worldX, position.worldY);
                if (!data) {
                    return;
                }
                var cell:MapRoomCell = this.PlaceCell(position);
                cell.Setup(data, true);
                this._cellContainer.addChild(cell);
                cell.alpha = 1;
                cell.cacheAsBitmap = true;
                cell.CullToBounds(this._preparedViewport);
                this._preparedContents.push(data);
                ++this._positionIndex;
            }
            if (this._positionIndex == this._pendingPositions.length) {
                this.FinishGrid();
                this.Update();
            }
        }

        internal function RefreshPreparation(since:int):void {
            this._refreshSince = since;
            this._positionIndex = 0;
            for each (var cell:MapRoomCell in this._cells) {
                MapRoom.PrefetchCellArea(cell.X, cell.Y, true);
            }
        }

        private function RefreshPreparedTiles(deadline:int):void {
            while (this._positionIndex < this._cells.length && getTimer() < deadline) {
                var cell:MapRoomCell = this._cells[this._positionIndex];
                var data:Object = MapRoom.ReadCell(cell.X, cell.Y, this._refreshSince);
                if (!data) {
                    return;
                }
                // Allied cells also depend on the separately refreshed alliance data.
                if (data.aid || data.mine || JSON.stringify(data) != JSON.stringify(this._preparedContents[this._positionIndex])) {
                    cell.Setup(data, true);
                }
                this._preparedContents[this._positionIndex++] = data;
            }
            if (this._positionIndex == this._cells.length) {
                this._refreshSince = -1;
                this.Update();
            }
        }

        internal function ActivatePrepared(expired:Boolean):void {
            if (this._pendingPositions) {
                while (this._positionIndex < this._pendingPositions.length) {
                    this.PlaceCell(this._pendingPositions[this._positionIndex++]);
                }
                this.FinishGrid();
            }
            this._preparing = false;
            this._refreshSince = -1;
            this._preparedContents = null;
            this._preparedViewport = null;
            this.ListenForDragRelease();
            if (expired) {
                this._openingTiles = true;
                for each (var cell:MapRoomCell in this._cells) {
                    cell._updated = false;
                    cell._dataAge = 0;
                    cell.alpha = 0;
                    cell.cacheAsBitmap = false;
                    MapRoom.PrefetchCellArea(cell.X, cell.Y);
                }
                this._fallbackHomeCell._updated = false;
                this._fallbackHomeCell._dataAge = 0;
            }
            else {
                var now:int = GLOBAL.Timestamp();
                for each (cell in this._cells) {
                    cell.ActivatePrepared(now);
                }
                this._fallbackHomeCell.ActivatePrepared(now);
            }
            var home:MapRoomCell = this.GetCell(GLOBAL._mapHome.x, GLOBAL._mapHome.y);
            if (home && home._updated) {
                MapRoom._homeCell = home;
            }
            else if (this._fallbackHomeCell._updated) {
                MapRoom._homeCell = this._fallbackHomeCell;
            }
            this.UpdateResourceDisplay();
        }

        private function ListenForDragRelease():void {
            this._inputStage = GLOBAL._ROOT.stage;
            this._inputStage.addEventListener(MouseEvent.MOUSE_UP, this.ContainerRelease);
        }

        private function JumpPopupShow(param1:MouseEvent = null):void {
            var popupMC:MapRoomPopupJump = null;
            var Jump:Function = null;
            var JumpPopupHide:Function = null;
            var e:MouseEvent = param1;
            Jump = function(param1:MouseEvent = null):void {
                var _loc2_:String = JumpToCoordinate(popupMC.tX.text, popupMC.tY.text);
                if (_loc2_) {
                    GLOBAL.Message(_loc2_);
                }
                else {
                    JumpPopupHide();
                }
            };
            JumpPopupHide = function(param1:MouseEvent = null):void {
                GLOBAL.BlockerRemove();
                popupMC.bJump.removeEventListener(MouseEvent.CLICK, Jump);
                popupMC.mcFrame = null;
                popupMC.parent.removeChild(popupMC);
                popupMC = null;
            };
            this.HideBookmarkMenu();
            popupMC = new MapRoomPopupJump();
            popupMC.tMessage.htmlText = KEYS.Get("label_jumptolocation");
            popupMC.tX.htmlText = "";
            popupMC.tY.htmlText = "";
            popupMC.bJump.SetupKey("btn_jump");
            popupMC.bJump.addEventListener(MouseEvent.CLICK, Jump);
            popupMC.x = 450;
            popupMC.y = 250;
            popupMC.mcFrame.Setup(true, JumpPopupHide);
            GLOBAL.BlockerAdd(this);
            this.addChild(popupMC);
        }

        private function HideResourceDisplay():void {
            var _loc1_:int = 1;
            while (_loc1_ < 5) {
                this["mcR" + _loc1_].visible = false;
                _loc1_++;
            }
            mcOutposts.visible = false;
        }

        private function UpdateResourceDisplay():void {
            var _loc2_:int = 0;
            var _loc1_:int = 1;
            while (_loc1_ < 5) {
                this["mcR" + _loc1_].tR.htmlText = GLOBAL.FormatNumber(GLOBAL._resources["r" + _loc1_].Get());
                _loc2_ = int(100 / GLOBAL._resources["r" + _loc1_ + "max"] * GLOBAL._resources["r" + _loc1_].Get());
                if (_loc2_ > 90) {
                    _loc2_ = 90;
                }
                this["mcR" + _loc1_].mcBar.width = _loc2_;
                _loc1_++;
            }
            mcOutposts.tR.htmlText = GLOBAL._mapOutpost.length + " " + KEYS.Get("newmap_outposts");
        }

        public function ShowInfo(param1:MapRoomCell):void {
            if (!param1._updated) {
                return;
            }
            var _loc2_:int = int(mcInfo.mcProfilePic.mcImage.numChildren);
            while (_loc2_--) {
                mcInfo.mcProfilePic.mcImage.removeChildAt(_loc2_);
            }
            _loc2_ = int(mcInfo.mcAlliancePic.mcImage.numChildren);
            while (_loc2_--) {
                mcInfo.mcAlliancePic.mcImage.removeChildAt(_loc2_);
            }
            mcInfo.mcAlliancePic.visible = false;
            if (!GLOBAL._flags.viximo) {
                if (param1._base > 1 && Boolean(param1._pic_square)) {
                    this.ProfilePicVix(param1._pic_square);
                    if (Boolean(param1._alliance) && Boolean(param1._alliance.image)) {
                        this.AlliancePic(AllyInfo._picURLs.sizeM, param1._alliance);
                        mcInfo.mcAlliancePic.visible = true;
                    }
                }
            }
            else if (param1._base > 1 && Boolean(param1._facebookID)) {
                this.ProfilePic(param1._facebookID);
                if (Boolean(param1._alliance) && Boolean(param1._alliance.image)) {
                    this.AlliancePic(AllyInfo._picURLs.sizeM, param1._alliance);
                    mcInfo.mcAlliancePic.visible = true;
                }
            }
            if (param1._base == 1 && Boolean(param1._name)) {
                this.TribePic(param1._name);
            }
            if (param1._water) {
                mcInfo.tAlliance.htmlText = "";
                mcInfo.tStatus.htmlText = KEYS.Get("status_water");
                mcInfo.tOwner.htmlText = "";
                mcInfo.tUserId.visible = false;
            }
            else {
                if (param1._alliance) {
                    if (param1._base == 0) {
                        mcInfo.tAlliance.htmlText = "";
                    }
                    if (param1._base == 1) {
                        mcInfo.tAlliance.htmlText = KEYS.Get("newmap_wm");
                    }
                    if (param1._base == 2 && Boolean(param1._mine)) {
                        mcInfo.tAlliance.htmlText = param1._alliance.name;
                    }
                    if (param1._base == 2 && !param1._mine) {
                        mcInfo.tAlliance.htmlText = param1._alliance.name;
                    }
                    if (param1._base == 3 && Boolean(param1._mine)) {
                        mcInfo.tAlliance.htmlText = param1._alliance.name;
                    }
                    if (param1._base == 3 && !param1._mine) {
                        mcInfo.tAlliance.htmlText = param1._alliance.name;
                    }
                }
                else {
                    if (param1._base == 0) {
                        mcInfo.tAlliance.htmlText = "";
                    }
                    if (param1._base == 1) {
                        mcInfo.tAlliance.htmlText = KEYS.Get("newmap_wm");
                    }
                    if (param1._base == 2 && Boolean(param1._mine)) {
                        mcInfo.tAlliance.htmlText = KEYS.Get("newmap_my");
                    }
                    if (param1._base == 2 && !param1._mine) {
                        mcInfo.tAlliance.htmlText = KEYS.Get("newmap_ey");
                    }
                    if (param1._base == 3 && Boolean(param1._mine)) {
                        mcInfo.tAlliance.htmlText = KEYS.Get("newmap_outposts");
                    }
                    if (param1._base == 3 && !param1._mine) {
                        mcInfo.tAlliance.htmlText = KEYS.Get("newmap_eo");
                    }
                }
                if (param1._damage) {
                    mcInfo.tStatus.htmlText = "<font color=\"#FF0000\">" + KEYS.Get("newmap_inf_damaged", {"v1": int(param1._damage)}) + "</font>";
                }
                if (!param1._damage) {
                    mcInfo.tStatus.htmlText = "Fine";
                }
                if (!param1._damage && param1._base < 1) {
                    mcInfo.tStatus.htmlText = KEYS.Get("newmap_re");
                }
                mcInfo.tOwner.htmlText = param1._name;
                mcInfo.tUserId.text = KEYS.Get("label_userid", {"v1": param1._userID});
                mcInfo.tUserId.visible = true;
            }
            mcInfo.tLocation.htmlText = param1.X + " x " + param1.Y;
            mcInfo.visible = true;
        }

        private function ProfilePic(param1:Number):void {
            var profilePic:Loader = null;
            var onImageLoad:Function = null;
            var LoadImageError:Function = null;
            var fbid:Number = param1;
            onImageLoad = function(param1:Event):void {
                profilePic.width = profilePic.height = 50;
                mcInfo.mcProfilePic.mcImage.addChild(profilePic);
                profilePic.contentLoaderInfo.removeEventListener(IOErrorEvent.IO_ERROR, LoadImageError, false);
                profilePic.contentLoaderInfo.removeEventListener(Event.COMPLETE, onImageLoad);
            };
            LoadImageError = function(param1:IOErrorEvent):void {
                profilePic.contentLoaderInfo.removeEventListener(IOErrorEvent.IO_ERROR, LoadImageError, false);
                profilePic.contentLoaderInfo.removeEventListener(Event.COMPLETE, onImageLoad);
            };
            profilePic = new Loader();
            profilePic.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, LoadImageError, false, 0, true);
            profilePic.contentLoaderInfo.addEventListener(Event.COMPLETE, onImageLoad);
            profilePic.load(new URLRequest("http://graph.facebook.com/" + fbid + "/picture"));
        }

        private function ProfilePicVix(param1:String):void {
            var profilePic:Loader = null;
            var onImageLoad:Function = null;
            var LoadImageError:Function = null;
            var imgURL:String = param1;
            onImageLoad = function(param1:Event):void {
                profilePic.width = profilePic.height = 50;
                mcInfo.mcProfilePic.mcImage.addChild(profilePic);
                profilePic.contentLoaderInfo.removeEventListener(IOErrorEvent.IO_ERROR, LoadImageError, false);
                profilePic.contentLoaderInfo.removeEventListener(Event.COMPLETE, onImageLoad);
            };
            LoadImageError = function(param1:IOErrorEvent):void {
                profilePic.contentLoaderInfo.removeEventListener(IOErrorEvent.IO_ERROR, LoadImageError, false);
                profilePic.contentLoaderInfo.removeEventListener(Event.COMPLETE, onImageLoad);
            };
            profilePic = new Loader();
            profilePic.contentLoaderInfo.addEventListener(IOErrorEvent.IO_ERROR, LoadImageError, false, 0, true);
            profilePic.contentLoaderInfo.addEventListener(Event.COMPLETE, onImageLoad);
            profilePic.load(new URLRequest(imgURL));
        }

        private function TribePic(param1:String):void {
            var imageComplete:Function = null;
            var tribe:String = param1;
            imageComplete = function(param1:String, param2:BitmapData):void {
                var _loc3_:Bitmap = new Bitmap(param2);
                mcInfo.mcProfilePic.mcImage.addChild(_loc3_);
            };
            switch (tribe) {
                case "Dreadnought":
                case "Dreadnaut":
                    ImageCache.GetImageWithCallBack("monsters/tribe_dreadnaut_50.v2.jpg", imageComplete);
                    break;
                case "Kozu":
                    ImageCache.GetImageWithCallBack("monsters/tribe_kozu_50.v2.jpg", imageComplete);
                    break;
                case "Legionnaire":
                    ImageCache.GetImageWithCallBack("monsters/tribe_legionnaire_50.v2.jpg", imageComplete);
                    break;
                case "Abunakki":
                    ImageCache.GetImageWithCallBack("monsters/tribe_abunakki_50.v2.jpg", imageComplete);
            }
        }

        private function AlliancePic(param1:String, param2:AllyInfo):void {
            param2.AlliancePic(param1, mcInfo.mcAlliancePic.mcImage, mcInfo.mcAlliancePic.mcBG, true);
        }

        public function Hide(param1:MouseEvent = null):void {
            GLOBAL._attackerCellsInRange = new Vector.<CellData>(0, true);
            if (BASE._loadedFriendlyBaseID) {
                BASE.yardType = BASE._loadedYardType;
                BASE.LoadBase(null, 0, BASE._loadedFriendlyBaseID, GLOBAL.e_BASE_MODE.BUILD, false, BASE._loadedYardType);
            }
            else {
                BASE.yardType = EnumYardType.MAIN_YARD;
                BASE.LoadBase(null, 0, GLOBAL._homeBaseID, GLOBAL.e_BASE_MODE.BUILD, false, EnumYardType.MAIN_YARD);
            }
        }

        public function Cleanup():void {
            removeEventListener(Event.ENTER_FRAME, this.ResizeWindow);
            removeEventListener(Event.ENTER_FRAME, this.ApplyAreaUpdate);
            if (this._inputStage) {
                this._inputStage.removeEventListener(MouseEvent.MOUSE_UP, this.ContainerRelease);
                this._inputStage = null;
            }
            var i:int = 0;
            this.HideBookmarkMenu();

            this._bubble = null;
            if (this._popupInfoMine) {
                this._popupInfoMine.Cleanup();
                this._popupInfoMine = null;
            }
            if (this._popupInfoEnemy) {
                this._popupInfoEnemy.Cleanup();
                this._popupInfoEnemy = null;
            }
            if (this._popupMonsters) {
                this._popupMonsters.Cleanup();
                this._popupMonsters = null;
            }
            if (this._popupMonstersB) {
                this._popupMonstersB.Cleanup();
                this._popupMonstersB = null;
            }
            if (this._popupAttackA) {
                this._popupAttackA.Cleanup();
                this._popupAttackA = null;
            }
            if (this._popupBookmarkAdd) {
                this._popupBookmarkAdd.mcFrame = null;
                this._popupBookmarkAdd = null;
            }
            if (this._popupRelocateMe) {
                this._popupRelocateMe.Cleanup();
                this._popupRelocateMe = null;
            }
            this._popupBookmarkMenu = null;
            if (this._popupInfoViewOnly) {
                this._popupInfoViewOnly.Cleanup();
                this._popupInfoViewOnly = null;
            }
            if (this._popupBuff) {
                if (this._popupBuff.parent) {
                    this._popupBuff.parent.removeChild(this._popupBuff);
                }
                this._popupBuff.Cleanup();
                this._popupBuff = null;
            }
            if (mcFrame) {
                mcFrame.Clear();
                mcFrame = null;
            }
            if (mcFrame2) {
                mcFrame2.Clear();
                mcFrame2 = null;
            }
            if (this._cellContainer) {
                while (this._cellContainer.numChildren > 0) {
                    this._cellContainer.removeChildAt(0);
                }
                this._cellContainer.removeEventListener(MouseEvent.MOUSE_DOWN, this.ContainerClick);
                this._cellContainer.removeEventListener(MouseEvent.MOUSE_MOVE, this.ContainerMove);
                if (this._cellContainer.parent) {
                    this._cellContainer.parent.removeChild(this._cellContainer);
                }
                this._cellContainer = null;
            }
            if (this._cells) {
                i = int(this._cells.length - 1);
                while (i >= 0) {
                    this._cells[i].Cleanup();
                    delete this._cells[i];
                    i--;
                }
                this._cells = [];
            }
            this._cellLookup = null;
            this._pendingPositions = null;
            this._preparedContents = null;
            this._preparedViewport = null;
            this._sortArray = [];
            if (this._fallbackHomeCell) {
                this._fallbackHomeCell.Cleanup();
                this._fallbackHomeCell = null;
            }
            this._tempMovePoint = null;
            this._lastBuffCount = -1;
            if (this._onHomeClick != null) {
                this.bHome.removeEventListener(MouseEvent.CLICK, this._onHomeClick);
                this.bJump.removeEventListener(MouseEvent.CLICK, this.JumpPopupShow);
                this.bBookmarks.removeEventListener(MouseEvent.CLICK, this.ShowBookmarkMenu);
                this._onHomeClick = null;
            }
            if (this._onViewOnlyBookmarkClick != null) {
                this.bBookmarks.removeEventListener(MouseEvent.CLICK, this._onViewOnlyBookmarkClick);
                this._onViewOnlyBookmarkClick = null;
            }
        }

        public function Setup():void {
            var _loc2_:int = 0;
            var _loc3_:int = 0;
            var _loc4_:int = 0;
            var _loc5_:int = 0;
            var _loc6_:String = null;
            var _loc1_:int = MapRoom.BookmarkDataGet("mbms");
            if (_loc1_ > 0) {
                _loc2_ = 0;
                while (_loc2_ < _loc1_) {
                    _loc3_ = MapRoom.BookmarkDataGet("mbm" + _loc2_);
                    _loc4_ = int(_loc3_ / 10000);
                    _loc5_ = _loc3_ - _loc4_ * 10000;
                    _loc6_ = MapRoom.BookmarkDataGetStr("mbmn" + _loc2_);
                    MapRoom._currentPosition = new Point(_loc4_, _loc5_);
                    MapRoom.AddBookmark(_loc6_, false);
                    _loc2_++;
                }
            }
            else {
                MapRoomManager.instance.BookmarksClear();
            }
            if (MapRoom._bookmarks.length > 0 || MapRoom._viewOnly) {
                this.bBookmarks.Enabled = true;
            }
            else {
                this.bBookmarks.Enabled = false;
            }
        }

        public function JumpTo(param1:Point):void {
            this.ResetGridOrigin(param1);
            this.LayoutCells(true);
            this.Update();
        }

        /**
         * Points the grid at a world cell and clears any panning, so the next LayoutCells
         * centres that cell in the map window.
         *
         * @param {Point} worldCell - World coordinates of the cell to centre
         */
        private function ResetGridOrigin(worldCell:Point):void {
            this._gridOrigin = worldCell.clone();
            this._panOffset.x = 0;
            this._panOffset.y = 0;
        }

        /**
         * Fits the cell pool to the visible terrain. Centres _gridOrigin in the map window (plus any
         * pan offset), recalculates the recycle bounds and rebuilds the pool when its size changes.
         * Measures in mcBG's space because the terrain layer carries its own authored scale. The
         * column count stays even so recycled columns keep their vertical stagger.
         *
         * @param {Boolean} forceRebuild - Rebuild even when the pool size is unchanged, e.g. after a jump
         * @returns {Boolean} Whether the pool was rebuilt
         */
        private function LayoutCells(forceRebuild:Boolean):Boolean {
            var viewport:Rectangle = this.mcMask.mcMask.getBounds(this.mcMask.mcBG);

            var columnStep:Number = this._cellWidth * COLUMN_STEP_RATIO;
            var columns:int = 2 * Math.ceil(viewport.width / (2 * columnStep)) + SPARE_COLUMNS;
            var rows:int = Math.ceil(viewport.height / this._cellHeight) + SPARE_ROWS;

            var gridCenterX:Number = viewport.x + viewport.width / 2 - this._hexCenter.x;
            var gridCenterY:Number = viewport.y + viewport.height / 2 - this._hexCenter.y;

            var poolWidth:Number = columns * columnStep;
            var poolHeight:Number = rows * this._cellHeight;

            this._panBounds = null;
            this._cellContainer.x = gridCenterX + this._panOffset.x;

            this._cellContainer.y = gridCenterY + this._panOffset.y;
            this._recycleBounds = new Rectangle(gridCenterX - poolWidth / 2, gridCenterY - poolHeight / 2, poolWidth, poolHeight);

            if (!forceRebuild && columns == this._cellCountX && rows == this._cellCountY)
                return false;

            this._cellCountX = columns;
            this._cellCountY = rows;
            this.RebuildCellPool(columnStep);
            return true;
        }

        /**
         * Fills the recycle bounds with one cell per hex. Cells already at the right world position
         * are kept, missing ones are created and the rest are cleaned up. Covers the same half-open
         * bounds Update() recycles against, so no cell wraps straight after being placed.
         *
         * @param {Number} columnStep - Horizontal distance between hex columns
         */
        private function RebuildCellPool(columnStep:Number):void {
            var previous:Object = this._cellLookup;
            var prefetch:Boolean = !this._cells && (MapRoom._open || this._preparing);
            var positions:Array = [];
            var originX:int = int(this._gridOrigin.x);
            var originY:int = int(this._gridOrigin.y);

            var firstColumn:int = Math.ceil((this._recycleBounds.left - this._cellContainer.x) / columnStep);
            var firstRow:int;

            var column:int;
            var row:int;

            var worldX:int;
            var worldY:int;

            var stagger:Number;
            for (column = firstColumn; column < firstColumn + this._cellCountX; column++) {
                worldX = Wrap(originX + column, MapRoom._mapWidth);
                stagger = ((worldX & 1) - (originX & 1)) * this._cellHeight / 2;
                firstRow = Math.ceil((this._recycleBounds.top - this._cellContainer.y - stagger) / this._cellHeight);
                for (row = firstRow; row < firstRow + this._cellCountY; row++) {
                    worldY = Wrap(originY + row, MapRoom._mapHeight);
                    positions.push({worldX:worldX, worldY:worldY, x:column * columnStep, y:row * this._cellHeight + stagger});
                    if (prefetch) {
                        MapRoom.PrefetchCellArea(worldX, worldY);
                    }
                }
            }

            this._cellLookup = {};
            this._cells = [];
            if (this._preparing) {
                this._pendingPositions = positions;
                this._positionIndex = 0;
                return;
            }
            var cell:MapRoomCell;
            for each (var position:Object in positions) {
                var key:int = CellKey(position.worldX, position.worldY);
                cell = previous[key];
                if (cell) {
                    delete previous[key];
                }
                this.PlaceCell(position, cell);
            }

            for each (cell in previous) {
                this._cellContainer.removeChild(cell);
                cell.Cleanup();
            }
            this.FinishGrid();
        }

        private function PlaceCell(position:Object, cell:MapRoomCell = null):MapRoomCell {
            cell ||= this.CreateCell(position.worldX, position.worldY);
            cell.x = position.x;
            cell.y = position.y;
            cell.depth = cell.y * 1000 + cell.x;
            this._cells.push(cell);
            this._cellLookup[CellKey(position.worldX, position.worldY)] = cell;
            return cell;
        }

        private function FinishGrid():void {
            this._pendingPositions = null;
            this._sortArray = this._cells.concat();
            this.SortCellsByDepth();
        }

        /**
         * Creates a blank, not-yet-loaded cell for a world position.
         *
         * @param {int} worldX - World column
         * @param {int} worldY - World row
         * @returns {MapRoomCell} The new cell
         */
        private function CreateCell(worldX:int, worldY:int):MapRoomCell {
            var cell:MapRoomCell = new MapRoomCell();
            cell.X = worldX;
            cell.Y = worldY;
            // Keep the hit area available while the first real tiles are loading.
            cell.alpha = this._openingTiles ? 0 : 1;
            cell.cacheAsBitmap = !this._openingTiles;
            cell.mc.gotoAndStop(1);
            cell.mc.mcPlayer.visible = false;
            return cell;
        }

        /**
         * Wraps a world coordinate onto the map, which repeats in both directions.
         *
         * @param {int} value - Coordinate, possibly off either edge
         * @param {int} size - Map width or height
         * @returns {int} Coordinate in [0, size)
         */
        private static function Wrap(value:int, size:int):int {
            var wrapped:int = value % size;
            return wrapped < 0 ? wrapped + size : wrapped;
        }

        /**
         * Packs a cell's world position into its _cellLookup key.
         *
         * @param {int} worldX - World column
         * @param {int} worldY - World row
         * @returns {int} Lookup key
         */
        private static function CellKey(worldX:int, worldY:int):int {
            return worldX * CELL_KEY_STRIDE + worldY;
        }

        /**
         * Re-orders the cell container's children by depth, so hexes lower on screen draw over those above.
         */
        private function SortCellsByDepth():void {
            var i:int;
            this._sortArray.sortOn("depth", Array.NUMERIC);

            for (i = 0; i < this._sortArray.length; i++) {
                var cell:MapRoomCell = this._sortArray[i];
                if (!cell.parent) {
                    this._cellContainer.addChildAt(cell, i);
                }
                else if (this._cellContainer.getChildIndex(cell) != i) {
                    this._cellContainer.setChildIndex(cell, i);
                }
            }
        }

        private function ContainerClick(param1:MouseEvent):void {
            this._dragged = false;
            this._containerClickPoint = new Point(this._cellContainer.x, this._cellContainer.y);
            this._mouseClickPoint = new Point(mouseX, mouseY);
            this._containerStartPoint = new Point(this._cellContainer.x, this._cellContainer.y);
            this._cellContainer.addEventListener(MouseEvent.MOUSE_MOVE, this.ContainerMove);
        }

        private function ContainerMove(param1:MouseEvent = null):void {
            var newX:int = int(this._containerClickPoint.x - this._mouseClickPoint.x + this.mouseX);
            var newY:int = int(this._containerClickPoint.y - this._mouseClickPoint.y + this.mouseY);
            var wasDragged:Boolean = this._dragged;
            var cameraMoved:Boolean = this._cellContainer.x != newX || this._cellContainer.y != newY;

            if (cameraMoved) {
                this._cellContainer.x = newX;
                this._cellContainer.y = newY;
                _panOffset.x = _cellContainer.x - (_recycleBounds.x + _recycleBounds.width / 2);
                _panOffset.y = _cellContainer.y - (_recycleBounds.y + _recycleBounds.height / 2);
            }
            if (!this._tempMovePoint)
                this._tempMovePoint = new Point();

            this._tempMovePoint.x = this._cellContainer.x;
            this._tempMovePoint.y = this._cellContainer.y;
            if (Point.distance(this._containerStartPoint, this._tempMovePoint) > 10) {
                this._dragged = true;
                this.HideBubble();
            }
            if (wasDragged && this._dragged && this._panBounds &&
                    newX >= this._panBounds.left && newX <= this._panBounds.right &&
                    newY >= this._panBounds.top && newY <= this._panBounds.bottom &&
                    (!this._fullScreen || GLOBAL._ROOT.stage.displayState != StageDisplayState.NORMAL)) {
                this.UpdatePopups();
                if (cameraMoved) {
                    this.UpdateViewport();
                }
                else {
                    this.bBookmarks.Enabled = MapRoom._bookmarks.length > 0 || MapRoom._viewOnly;
                    this.DisplayBuffs();
                }
            }
            else {
                this.Update();
            }
        }

        private function ContainerRelease(param1:MouseEvent):void {
            if (this._cellContainer) {
                this._cellContainer.removeEventListener(MouseEvent.MOUSE_MOVE, this.ContainerMove);
            }
            this._dragged = false;
        }

        public function Tick():void {
            var _loc1_:MapRoomCell = null;
            this.UpdateResourceDisplay();
            for each (_loc1_ in this._cells) {
                _loc1_.Tick();
            }
            this.Update();
        }

        public function Check():void {
            var _loc1_:MapRoomCell = null;
            for each (_loc1_ in this._cells) {
                _loc1_.Check();
            }
        }

        internal function QueueAreaUpdate():void {
            // Paint the first zone promptly and group subsequent opening replies into one update per frame.
            if (!this._openingTiles || !this._appliedFirstArea) {
                this._appliedFirstArea = true;
                removeEventListener(Event.ENTER_FRAME, this.ApplyAreaUpdate);
                this.Update(true);
                return;
            }
            addEventListener(Event.ENTER_FRAME, this.ApplyAreaUpdate);
        }

        private function ApplyAreaUpdate(event:Event):void {
            removeEventListener(Event.ENTER_FRAME, this.ApplyAreaUpdate);
            this.Update(true);
        }

        public function Update(param1:Boolean = false):void {
            var cellMoved:Boolean = false;
            var anyCellMoved:Boolean = false;
            var cellData:Object = null;
            var cell:MapRoomCell = null;
            var flingerRange:Number = NaN;
            var oldCellKey:int;
            var cellsWithRange:Vector.<MapRoomCell> = null;
            var rangeCell:MapRoomCell = null;

            if (this._fullScreen && GLOBAL._ROOT.stage.displayState == StageDisplayState.NORMAL) {
                MapRoomManager.instance.ResizeHandler();
                this._fullScreen = false;
                return;
            }
            if ((!this._fallbackHomeCell._updated || param1) && this._fallbackHomeCell._dataAge <= 0) {
                cellData = MapRoom.GetCell(this._fallbackHomeCell.X, this._fallbackHomeCell.Y);
                if (cellData) {
                    this._fallbackHomeCell.Setup(cellData, this._preparing);
                    this._fallbackHomeCell.StopTimelines();
                }
            }
            var leftBound:Number = this._recycleBounds.left;
            var rightBound:Number = this._recycleBounds.right;
            var topBound:Number = this._recycleBounds.top;
            var bottomBound:Number = this._recycleBounds.bottom;
            var xWrapAmount:Number = this._recycleBounds.width;
            var yWrapAmount:Number = this._recycleBounds.height;
            var containerX:Number = this._cellContainer.x;
            var containerY:Number = this._cellContainer.y;
            var notDragged:Boolean = !this._dragged;
            var checkRange:Boolean = !MapRoom._viewOnly;
            var panLeft:Number = Number.NEGATIVE_INFINITY;
            var panRight:Number = Number.POSITIVE_INFINITY;
            var panTop:Number = Number.NEGATIVE_INFINITY;
            var panBottom:Number = Number.POSITIVE_INFINITY;

            if (checkRange)
                cellsWithRange = new Vector.<MapRoomCell>();

            for each (cell in this._cells) {
                cellMoved = false;
                oldCellKey = CellKey(cell.X, cell.Y);

                var xInView:Number = containerX + cell.x;
                var yInView:Number = containerY + cell.y;
                if (xInView < leftBound || xInView >= rightBound) {
                    var wrapsX:int = Math.floor((xInView - leftBound) / xWrapAmount);
                    cell.x -= wrapsX * xWrapAmount;
                    cell.X = Wrap(cell.X - wrapsX * this._cellCountX, MapRoom._mapWidth);
                    cellMoved = true;
                }
                if (yInView < topBound || yInView >= bottomBound) {
                    var wrapsY:int = Math.floor((yInView - topBound) / yWrapAmount);
                    cell.y -= wrapsY * yWrapAmount;
                    cell.Y = Wrap(cell.Y - wrapsY * this._cellCountY, MapRoom._mapHeight);
                    cellMoved = true;
                }
                if (cellMoved) {
                    anyCellMoved = true;
                    delete this._cellLookup[oldCellKey];
                    this._cellLookup[CellKey(cell.X, cell.Y)] = cell;
                    cell.depth = cell.y * 1000 + cell.x;
                    cell.Recycle(MapRoom.GetCell(cell.X, cell.Y));
                }
                if (!cellMoved && (!cell._updated || param1) && cell._dataAge <= 0) {
                    cellData = MapRoom.GetCell(cell.X, cell.Y);
                    if (cellData) {
                        cell.Setup(cellData);
                    }
                }
                panLeft = Math.max(panLeft, leftBound - cell.x);
                panRight = Math.min(panRight, rightBound - cell.x);
                panTop = Math.max(panTop, topBound - cell.y);
                panBottom = Math.min(panBottom, bottomBound - cell.y);

                cell._rangeAlpha = cell.mc.mcGlow.alpha;
                if (notDragged) {
                    cell._rangeAlpha = cell._over ? 0.5 : 0;
                    cell._inRange = false;
                }

                if (checkRange && cell._mine && cell._flingerRange.Get() > 0 && cell._base > 0) {
                    cellsWithRange.push(cell);
                }
            }

            this._panBounds = new Rectangle(panLeft, panTop, panRight - panLeft, panBottom - panTop);
            if (anyCellMoved) {
                this._sortArray = this._cells.concat();
                this.SortCellsByDepth();
            }
            this.UpdatePopups();

            // Process collected range cells
            if (checkRange) {
                // Optimistic highlighting: apply home base range immediately using local data
                // This shows highlighting before zone data loads from server
                if (GLOBAL._playerFlingerLevel.Get() > 0) {
                    flingerRange = BUILDING5.getFlingerRange(GLOBAL._playerFlingerLevel.Get(), true);
                    flingerRange = POWERUPS.Apply(POWERUPS.ALLIANCE_DECLAREWAR, [flingerRange]);

                    // Highlight the home cell itself (ApplyRangeHighlighting skips the origin)
                    var homeCell:MapRoomCell = this.GetCell(GLOBAL._mapHome.x, GLOBAL._mapHome.y);

                    if (homeCell) {
                        if (!homeCell._over)
                            homeCell._rangeAlpha = 0.5;
                        homeCell._inRange = true;
                    }

                    this.ApplyRangeHighlighting(GLOBAL._mapHome.x, GLOBAL._mapHome.y, flingerRange, true);
                }

                for each (rangeCell in cellsWithRange) {
                    // Skip home cell if already highlighted above
                    if (rangeCell.X == GLOBAL._mapHome.x && rangeCell.Y == GLOBAL._mapHome.y)
                        continue;

                    flingerRange = POWERUPS.Apply(POWERUPS.ALLIANCE_DECLAREWAR, [rangeCell._flingerRange.Get()]);
                    this.ShowRange(rangeCell, flingerRange, true);
                }
            }

            for each (cell in this._cells) {
                if (checkRange && (this._openingTiles || this._preparing)) {
                    cell.UpdateGlowFrame();
                }
                if (cell.mc.mcGlow.alpha != cell._rangeAlpha) {
                    cell.mc.mcGlow.alpha = cell._rangeAlpha;
                }
            }
            this.UpdateViewport();
        }

        /**
         * Refreshes the info and attack popups that track the selected cell, if they are open.
         */
        private function UpdatePopups():void {
            if (Boolean(this._popupInfoMine) && Boolean(this._popupInfoMine.parent)) {
                this._popupInfoMine.Update();
            }
            if (Boolean(this._popupAttackA) && Boolean(this._popupAttackA.parent)) {
                this._popupAttackA.Update();
            }
        }

        /**
         * Hides cells outside the visible terrain so Flash skips drawing them, then refreshes the
         * bookmark button and buff display. The viewport is padded by two stage pixels, converted
         * into the container's space.
         */
        private function GetCellViewport():Rectangle {
            var viewport:Rectangle = this.mcMask.mcMask.getBounds(this._cellContainer);
            var stageToContainer:Matrix = this._cellContainer.transform.concatenatedMatrix;
            stageToContainer.invert();
            viewport.inflate(2 * (Math.abs(stageToContainer.a) + Math.abs(stageToContainer.c)),
                    2 * (Math.abs(stageToContainer.b) + Math.abs(stageToContainer.d)));
            return viewport;
        }

        private function UpdateViewport():void {
            var cell:MapRoomCell;
            var waitingForTiles:Boolean = false;
            var viewport:Rectangle = this.GetCellViewport();
            for each (cell in this._cells) {
                if (this._openingTiles && cell.alpha == 0) {
                    if (!cell._updated || !cell._processed) {
                        waitingForTiles = true;
                        continue;
                    }
                    cell.alpha = 1;
                    cell.cacheAsBitmap = true;
                }
                cell.CullToBounds(viewport);
            }
            this._openingTiles = waitingForTiles;

            this.bBookmarks.Enabled = MapRoom._bookmarks.length > 0 || MapRoom._viewOnly;
            this.DisplayBuffs();
        }

        public function ShowBubble(param1:MapRoomCell):void {
        }

        public function HideBubble():void {
            if (this._bubble.parent) {
                this._bubble.parent.removeChild(this._bubble);
            }
        }

        public function ShowRange(param1:MapRoomCell, param2:int, defer:Boolean = false):void {
            if (!this._dragged) {
                if (param1._water == 0) {
                    if (!param1._over) {
                        if (defer) {
                            param1._rangeAlpha = 0.5;
                        }
                        else {
                            param1.mc.mcGlow.alpha = 0.5;
                        }
                    }
                    param1._inRange = true;
                    this.ApplyRangeHighlighting(param1.X, param1.Y, param2, defer);
                }
            }
        }

        /**
         * Applies range highlighting directly without allocating intermediate objects.
         * This is an optimized version that combines GetCellsInRange + highlighting into one pass.
         *
         * Cells within base flinger range get full highlight (alpha 0.5).
         * Cells in bonus range from Alliance Declare War powerup get dimmer highlight (alpha 0.35).
         */
        private function ApplyRangeHighlighting(startOffsetX:int, startOffsetY:int, range:int, defer:Boolean = false):void {
            var cell:MapRoomCell;
            var distance:int;
            var currentOffsetX:int;
            var currentOffsetY:int;
            var baseRange:int = range;

            if (POWERUPS.CheckPowers(POWERUPS.ALLIANCE_DECLAREWAR, "NORMAL")) {
                baseRange = range - 2;
            }

            var startAxialQ:int = startOffsetX;
            var startAxialR:int = startOffsetY - (startOffsetX - (startOffsetX & 1)) / 2;

            for (var deltaQ:int = -range; deltaQ <= range; deltaQ++) {
                for (var deltaR:int = Math.max(-range, -deltaQ - range); deltaR <= Math.min(range, -deltaQ + range); deltaR++) {
                    if (deltaQ == 0 && deltaR == 0)
                        continue;

                    var currentAxialQ:int = startAxialQ + deltaQ;
                    var currentAxialR:int = startAxialR + deltaR;

                    distance = Math.max(Math.abs(deltaQ), Math.abs(deltaR), Math.abs(-deltaQ - deltaR));

                    currentOffsetX = currentAxialQ;
                    currentOffsetY = currentAxialR + (currentAxialQ - (currentAxialQ & 1)) / 2;

                    cell = this.GetCell(currentOffsetX, currentOffsetY);

                    if (cell && !cell._water) {
                        if (!cell._over) {
                            var alpha:Number = distance <= baseRange ? 0.5 : Math.max(defer ? cell._rangeAlpha : cell.mc.mcGlow.alpha, 0.35);
                            if (defer) {
                                cell._rangeAlpha = alpha;
                            }
                            else {
                                cell.mc.mcGlow.alpha = alpha;
                            }
                        }
                        cell._inRange = true;
                    }
                }
            }
        }

        /* This function has been rewritten.
       *
       * @author: Mateo-os
       * 
       * @description: calculate neighbors by first converting the hexagonal grid coordinates 
       * from the offset 'odd-q' system to axial coordinates, making the calculations in that system 
       * and then converting it back. The conversion is done because not only is not expensive at all, 
       * but also it is very difficult to make distance and adjacency calculations in any offseted 
       * coordinate system.
       * 
       * @param hexX: the x coordinate of the cell
       * @param hexY: the y coordinate of the cell
       * @param range: the range of the cells to be calculated
       * @return: a vector of CellData objects containing the cells in range and their distance to the origin
      */
        public function GetCellsInRange(startOffsetX:int, startOffsetY:int, range:int):Vector.<CellData> {
            var cells:Vector.<CellData> = new Vector.<CellData>(3 * range * (range + 1), true);
            var cellIndex:int = 0;

            // We convert to axial coordinates for easier calculations
            var startAxialQ:int = startOffsetX;
            var startAxialR:int = startOffsetY - (startOffsetX - (startOffsetX & 1)) / 2;

            for (var deltaQ:int = -range; deltaQ <= range; deltaQ++) {
                for (var deltaR:int = Math.max(-range, -deltaQ - range); deltaR <= Math.min(range, -deltaQ + range); deltaR++) {
                    if (deltaQ == 0 && deltaR == 0)
                        continue; // Skip the origin

                    var currentAxialQ:int = startAxialQ + deltaQ;
                    var currentAxialR:int = startAxialR + deltaR;

                    // Measure the distance as the maximum absolute value between q, r and s.
                    var distance:int = Math.max(Math.abs(deltaQ), Math.abs(deltaR), Math.abs(-deltaQ - deltaR));

                    // Convert back to offsetted
                    var currentOffsetX:int = currentAxialQ;
                    var currentOffsetY:int = currentAxialR + (currentAxialQ - (currentAxialQ & 1)) / 2;

                    var cell:MapRoomCell = this.GetCell(currentOffsetX, currentOffsetY);

                    cells[cellIndex] = new CellData(cell, distance);
                    cellIndex += 1;
                }
            }
            return cells;
        }

        private function GetCell(hexX:int, hexY:int):MapRoomCell {
            if (hexX >= MapRoom._mapWidth) {
                hexX -= MapRoom._mapWidth;
            }
            else if (hexX < 0) {
                hexX = MapRoom._mapWidth + hexX;
            }
            if (hexY >= MapRoom._mapHeight) {
                hexY -= MapRoom._mapHeight;
            }
            else if (hexY < 0) {
                hexY = MapRoom._mapHeight + hexY;
            }

            var cell:MapRoomCell = this._cellLookup[CellKey(hexX, hexY)];

            if (cell)
                return cell;

            if (this._fallbackHomeCell.X == hexX && this._fallbackHomeCell.Y == hexY) {
                return this._fallbackHomeCell;
            }
            return null;
        }

        public function ShowInfoMine(param1:MapRoomCell):void {
            this.HideBookmarkMenu();
            if (!this._dragged) {
                SOUNDS.Play("click1");
                this.HideBubble();
                this._popupInfoMine.Setup(param1);
                GLOBAL.BlockerAdd(this);
                this.addChild(this._popupInfoMine);
            }
            this._dragged = false;
        }

        public function HideInfoMine():void {
            GLOBAL.BlockerRemove();
            if (this._popupInfoMine.parent) {
                this._popupInfoMine.parent.removeChild(this._popupInfoMine);
            }
            SOUNDS.Play("close");
        }

        public function ShowInfoEnemy(param1:MapRoomCell, param2:Boolean = false):void {
            this.HideBookmarkMenu();
            if (!this._dragged) {
                SOUNDS.Play("click1");
                this.HideBubble();
                this._popupInfoEnemy.Setup(param1, param2);
                GLOBAL.BlockerAdd(this);
                this.addChild(this._popupInfoEnemy);
            }
            this._dragged = false;
        }

        public function HideInfoEnemy():void {
            GLOBAL.BlockerRemove();
            if (this._popupInfoEnemy.parent) {
                this._popupInfoEnemy.parent.removeChild(this._popupInfoEnemy);
            }
            SOUNDS.Play("close");
        }

        public function ShowInfoViewOnly(param1:MapRoomCell, param2:Boolean = false):void {
            if (!this._dragged) {
                SOUNDS.Play("click1");
                this._popupInfoViewOnly.Setup(param1, param2);
                GLOBAL.BlockerAdd(this);
                this.addChild(this._popupInfoViewOnly);
            }
            this._dragged = false;
        }

        public function HideInfoViewOnly():void {
            GLOBAL.BlockerRemove();
            if (this._popupInfoViewOnly.parent) {
                this._popupInfoViewOnly.parent.removeChild(this._popupInfoViewOnly);
            }
            SOUNDS.Play("close");
        }

        public function ShowInfoDestroyed(param1:MapRoomCell):void {
            this.HideBookmarkMenu();
            if (!this._dragged) {
                SOUNDS.Play("click1");
                this.HideBubble();
                param1._destroyed = 1;
                this._popupInfoEnemy.Setup(param1);
                GLOBAL.BlockerAdd(this);
                this.addChild(this._popupInfoEnemy);
            }
            this._dragged = false;
        }

        public function HideTransferB():void {
        }

        public function ShowMonstersA(param1:MapRoomCell, param2:Boolean = false):void {
            SOUNDS.Play("click1");
            this.HideBookmarkMenu();
            this.HideInfoMine();
            this._popupMonsters.Setup(param1, param2);
            GLOBAL.BlockerAdd(this);
            this.addChild(this._popupMonsters);
        }

        public function HideMonstersA():void {
            if (this._popupMonsters.parent) {
                this._popupMonsters.parent.removeChild(this._popupMonsters);
            }
            GLOBAL.BlockerRemove();
            SOUNDS.Play("close");
        }

        public function ShowMonstersB(param1:Object, param2:MapRoomCell):void {
            SOUNDS.Play("click1");
            this.HideBookmarkMenu();
            this._popupMonstersB.Setup(param1, param2);
            GLOBAL.BlockerAdd(this);
            this.addChild(this._popupMonstersB);
        }

        public function HideMonstersB():void {
            GLOBAL.BlockerRemove();
            if (Boolean(this._popupMonstersB) && Boolean(this._popupMonstersB.parent)) {
                this._popupMonstersB.parent.removeChild(this._popupMonstersB);
            }
            SOUNDS.Play("close");
        }

        public function ShowAttack(param1:MapRoomCell):void {
            SOUNDS.Play("click1");
            this.HideBookmarkMenu();
            if (param1 && !param1._protected && !(param1._truce && param1._truce > GLOBAL.Timestamp())) {
                this._popupAttackA.Setup(param1);
                GLOBAL.BlockerAdd(this);
                this.addChild(this._popupAttackA);
            }
            else if (param1._protected) {
                GLOBAL.Message(KEYS.Get("newmap_dp"));
            }
            else if (Boolean(param1._truce) && param1._truce > GLOBAL.Timestamp()) {
                GLOBAL.Message(KEYS.Get("newmap_truce"));
            }
        }

        public function HideAttack():void {
            GLOBAL.BlockerRemove();
            if (this._popupAttackA.parent) {
                this._popupAttackA.parent.removeChild(this._popupAttackA);
            }
            SOUNDS.Play("close");
        }

        public function ShowBookmarkMenu(param1:MouseEvent):void {
            var length:int = 0;
            var newY:int = 0;
            var menuItem:MapRoomBookmark = null;
            var i:int = 0;
            var InBookmarkRemove:Function = null;
            var inBookmarkSelect:Function = null;
            var e:MouseEvent = param1;
            SOUNDS.Play("click1");
            if (!this._menuShown && MapRoom._bookmarks.length > 0) {
                length = int(MapRoom._bookmarks.length);
                newY = bBookmarks.y;
                i = 0;
                while (i < length) {
                    InBookmarkRemove = function(param1:MouseEvent):void {
                        BookmarkRemove(param1.target.index);
                        menuItem.bDelete.removeEventListener(MouseEvent.CLICK, InBookmarkRemove);
                    };
                    inBookmarkSelect = function(param1:MouseEvent):void {
                        BookmarkSelect(param1.target.index);
                        menuItem.mcBG.removeEventListener(MouseEvent.CLICK, inBookmarkSelect);
                    };
                    menuItem = new MapRoomBookmark();
                    menuItem.mcBG.index = i;
                    menuItem.x = bBookmarks.x + 115;
                    menuItem.y = newY;
                    newY += menuItem.height;
                    menuItem.tName.mouseEnabled = false;
                    menuItem.bDelete.index = i;
                    menuItem.bDelete.addEventListener(MouseEvent.CLICK, InBookmarkRemove);
                    menuItem.bDelete.buttonMode = true;
                    menuItem.mcBG.addEventListener(MouseEvent.CLICK, inBookmarkSelect);
                    menuItem.tName.htmlText = MapRoom._bookmarks[i].name;
                    menuItem.visible = true;
                    this._popupBookmarkMenu[i] = menuItem;
                    this.addChild(this._popupBookmarkMenu[i]);
                    i++;
                }
                this._menuShown = true;
            }
            else {
                this.HideBookmarkMenu();
            }
        }

        public function HideBookmarkMenu():void {
            var _loc1_:int = 0;
            if (this._menuShown) {
                _loc1_ = 0;
                while (_loc1_ < this._popupBookmarkMenu.length) {
                    if (this._popupBookmarkMenu[_loc1_].parent) {
                        this._popupBookmarkMenu[_loc1_].parent.removeChild(this._popupBookmarkMenu[_loc1_]);
                    }
                    _loc1_++;
                }
                this._menuShown = false;
                SOUNDS.Play("close");
            }
        }

        public function JumpToCoordinate(param1:String, param2:String):String {
            var _loc5_:int = 0;
            var _loc6_:int = 0;
            var _loc3_:Number = Number(param1);
            var _loc4_:Number = Number(param2);
            if (!isNaN(_loc3_) && !isNaN(_loc4_)) {
                _loc5_ = int(_loc3_);
                _loc6_ = int(_loc4_);
                if (_loc5_ >= 0 && _loc5_ < MapRoom._mapWidth && _loc6_ >= 0 && _loc6_ <= MapRoom._mapHeight) {
                    MapRoom._homePoint = new Point(_loc5_, _loc6_);
                    MapRoom.JumpTo(MapRoom._homePoint);
                    return "";
                }
                return KEYS.Get("map_coordinateoffmap");
            }
            return KEYS.Get("map_notanumber");
        }

        public function BookmarkSelect(param1:int):void {
            this.HideBookmarkMenu();
            if (MapRoom._bookmarks.length > param1) {
                MapRoom.JumpTo(MapRoom._bookmarks[param1].location);
            }
        }

        public function BookmarkRemove(param1:int):void {
            var _loc2_:int = 0;
            var _loc3_:int = 0;
            MapRoom._bookmarks.splice(param1, 1);
            if (this._popupBookmarkMenu[param1].parent) {
                this._popupBookmarkMenu[param1].parent.removeChild(this._popupBookmarkMenu[param1]);
            }
            this._popupBookmarkMenu.splice(param1, 1);
            if (MapRoom._bookmarks.length > 0) {
                _loc2_ = int(MapRoom._bookmarks.length);
                _loc3_ = param1;
                while (_loc3_ < _loc2_) {
                    --this._popupBookmarkMenu[_loc3_].mcBG.index;
                    this._popupBookmarkMenu[_loc3_].y -= this._popupBookmarkMenu[_loc3_].height;
                    MapRoom.BookmarkDataSet("mbm" + _loc3_, MapRoom._bookmarks[_loc3_].location.x * 10000 + MapRoom._bookmarks[_loc3_].location.y, false);
                    MapRoom.BookmarkDataSetStr("mbmn" + _loc3_, MapRoom._bookmarks[_loc3_].name, false);
                    _loc3_++;
                }
                MapRoom.BookmarkDataSet("mbms", _loc2_, false);
                MapRoom.BookmarkDataSet("mbm" + _loc2_, 0, false);
                MapRoom.BookmarkDataSetStr("mbmn" + _loc2_, "", false);
                MapRoom.BookmarksSave();
            }
            else {
                MapRoomManager.instance.BookmarksClear();
                this._menuShown = false;
            }
        }

        public function ShowBookmarkAddPopup(param1:MapRoomCell):void {
            SOUNDS.Play("click1");
            MapRoom._currentPosition = new Point(param1.X, param1.Y);
            this._popupBookmarkAdd.tName.htmlText = KEYS.Get("map_yardowner", {"v1": param1._name});
            this._popupBookmarkAdd.tMessage.htmlText = KEYS.Get("newmap_bm_add");
            this._popupBookmarkAdd.bSave.SetupKey("btn_save");
            this._popupBookmarkAdd.bSave.addEventListener(MouseEvent.CLICK, this.HideBookmarkAddPopupWithAdd);
            GLOBAL.BlockerAdd(this);
            this.addChild(this._popupBookmarkAdd);
        }

        public function ShowRelocateMePopup(param1:MapRoomCell):void {
            SOUNDS.Play("click1");
            this._popupRelocateMe.Setup(param1);
            GLOBAL.BlockerAdd(this);
            this.addChild(this._popupRelocateMe);
        }

        public function HideBookmarkAddPopup(param1:MouseEvent = null):void {
            if (this._popupBookmarkAdd.parent) {
                this._popupBookmarkAdd.parent.removeChild(this._popupBookmarkAdd);
            }
            GLOBAL.BlockerRemove();
        }

        public function HideBookmarkAddPopupWithAdd(param1:MouseEvent):void {
            GLOBAL.BlockerRemove();
            var _loc2_:Object = MapRoom.AddBookmark(this._popupBookmarkAdd.tName.text);
            if (_loc2_.hide && this._popupBookmarkAdd && Boolean(this._popupBookmarkAdd.parent)) {
                this._popupBookmarkAdd.parent.removeChild(this._popupBookmarkAdd);
            }
            if (_loc2_.message != "SUCCESS") {
                GLOBAL.Message(_loc2_.message);
            }
            SOUNDS.Play("close");
        }

        public function DisplayBuffs():void {
            var _loc3_:int = 0;
            var _loc4_:int = 0;
            var _loc5_:int = 0;
            var _loc6_:int = 0;
            var _loc7_:int = 0;
            var _loc8_:int = 0;
            var _loc9_:int = 0;
            var _loc10_:int = 0;
            var _loc11_:Object = null;
            var _loc12_:String = null;
            var _loc13_:MovieClip = null;
            var powerup:Number = POWERUPS.CheckPowers(null, "NORMAL");

            if (powerup == this._lastBuffCount)
                return;

            this._lastBuffCount = powerup;

            var _loc2_:int = this.mcBuffHolder.numChildren;
            while (_loc2_--) {
                this.mcBuffHolder.getChildAt(_loc2_).removeEventListener(MouseEvent.ROLL_OVER, this.BuffShow);
                this.mcBuffHolder.getChildAt(_loc2_).removeEventListener(MouseEvent.ROLL_OUT, this.BuffHide);
                this.mcBuffHolder.removeChildAt(_loc2_);
            }
            if (powerup > 0) {
                _loc3_ = 3;
                _loc4_ = 2;
                _loc5_ = -1 * (32 + 4);
                _loc6_ = 32 + 4;
                _loc7_ = 0;
                _loc8_ = 0;
                _loc9_ = 0;
                _loc10_ = 0;
                _loc11_ = POWERUPS.GetPowerups("NORMAL");
                for (_loc12_ in _loc11_) {
                    if (POWERUPS._expireRealTime) {
                        if (_loc11_[_loc12_].endtime.Get() < GLOBAL.Timestamp()) {
                            this.BuffHide(null);
                            continue;
                        }
                    }
                    (_loc13_ = new ui_buffIcon_CLIP()).gotoAndStop(_loc12_);
                    _loc13_.name = _loc12_;
                    _loc13_.x = _loc9_ * _loc5_;
                    _loc13_.y = _loc10_ * _loc6_;
                    _loc9_++;
                    if (_loc9_ >= _loc3_) {
                        _loc9_ = 0;
                        _loc10_++;
                    }
                    _loc13_.addEventListener(MouseEvent.ROLL_OVER, this.BuffShow);
                    _loc13_.addEventListener(MouseEvent.ROLL_OUT, this.BuffHide);
                    this.mcBuffHolder.addChild(_loc13_);
                }
            }
            else {
                this.BuffHide(null);
            }
        }

        public function BuffShow(param1:MouseEvent):void {
            var _loc7_:bubblepopupBuff = null;
            var _loc2_:MovieClip = param1.currentTarget as MovieClip;
            var _loc3_:String = "";
            var _loc4_:* = "";
            var _loc5_:* = _loc2_.name + "_desc";
            var _loc6_:String = "buff_duration";
            _loc3_ = KEYS.Get(_loc5_);
            _loc4_ = "<b>" + KEYS.Get(_loc6_) + "</b>";
            if (POWERUPS._expireRealTime) {
                if (POWERUPS.Timeleft(_loc2_.name) > 0) {
                    _loc4_ += GLOBAL.ToTime(POWERUPS.Timeleft(_loc2_.name), true);
                }
                else {
                    _loc4_ = "";
                }
            }
            else if (POWERUPS.Timeleft(_loc2_.name) > 0) {
                _loc4_ += GLOBAL.ToTime(POWERUPS.Timeleft(_loc2_.name), true);
            }
            else {
                _loc4_ = "";
            }
            if (!this._popupBuff) {
                _loc7_ = new bubblepopupBuff();
                this._popupBuff = addChild(_loc7_) as bubblepopupBuff;
                _loc7_.Setup(_loc2_.x + _loc2_.width / 2, _loc2_.y + _loc2_.height + 4, _loc3_, _loc4_);
                _loc7_.x = this.mcBuffHolder.x + (_loc2_.x + _loc2_.width / 2);
                if (_loc7_.x >= this.mcBuffHolder.x) {
                    _loc7_.x = this.mcBuffHolder.x + (_loc2_.x + _loc2_.width / 2) - 60;
                    _loc7_.mcArrow.x = 60;
                }
                _loc7_.y = this.mcBuffHolder.y + (_loc2_.y + _loc2_.height + 4);
            }
            else {
                bubblepopupBuff(this._popupBuff).Update(_loc3_, _loc4_);
            }
        }

        public function BuffHide(param1:MouseEvent):void {
            if (this._popupBuff) {
                removeChild(this._popupBuff);
                bubblepopupBuff(this._popupBuff).Cleanup();
                this._popupBuff = null;
            }
        }

        public function BuffOff(param1:MouseEvent):void {
            POWERUPS._testToggleOffPowers = true;
            var _loc2_:MovieClip = param1.currentTarget as MovieClip;
            POWERUPS.Remove(_loc2_.name);
            this.BuffHide(null);
        }

        public function Help():void {
            Tutorial.ForceShowAll();
        }

        public function FullScreen():void {
            if (GLOBAL.isFullScreen) {
                this._fullScreen = true;
            }
            else {
                this._fullScreen = false;
            }
            MapRoomManager.instance.ResizeHandler();
        }

        public function Resize():void {
            POPUPSETTINGS.FitBackdrop(this);
            if (GLOBAL.isFullScreen != this._fullScreen) {
                MapRoomManager.instance.ResizeHandler();
            }
            else if (this._cellContainer) {
                addEventListener(Event.ENTER_FRAME, this.ResizeWindow);
            }
        }

        /**
         * Re-lays out the open map after the Flash window changes size. Runs a frame after Resize()
         * so the stage size has settled, and does nothing if the map window would not change.
         *
         * @param {Event} event - ENTER_FRAME event
         */
        private function ResizeWindow(event:Event):void {
            removeEventListener(Event.ENTER_FRAME, this.ResizeWindow);
            var bounds:Rectangle = GetWindowBounds(GLOBAL._ROOT.stage.stageWidth, GLOBAL.GetGameHeight(), this._fullScreen, GLOBAL._SCREENCENTER);

            if (this._windowBounds.equals(bounds))
                return;

            this.ContainerRelease(null);
            this.HideBookmarkMenu();
            this.BuffHide(null);
            this.ApplyWindowBounds(bounds);
            this.mcFrame.Setup(true, true, true, 0, 0);
            this.mcFrame2.resize();

            if (this.LayoutCells(false)) {
                this.Update();
            }
            else {
                this.UpdateViewport();
            }
        }
    }
}
