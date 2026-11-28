package com.monsters.maproom_advanced {
    import com.monsters.alliances.AllyInfo;
    import com.monsters.display.ImageCache;
    import com.monsters.enums.EnumYardType;
    import com.monsters.maproom_manager.MapRoomManager;
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    import flash.display.Loader;
    import flash.display.MovieClip;
    import flash.display.StageDisplayState;
    import flash.events.Event;
    import flash.events.IOErrorEvent;
    import flash.events.MouseEvent;
    import flash.geom.Point;
    import flash.geom.Rectangle;
    import flash.net.URLRequest;

    internal class MapRoomPopup extends MapRoomPopup_CLIP {

        private var _recycleBounds:Rectangle;

        private var _cellContainer:MovieClip;

        private var _cells:Array;

        private var _mouseClickPoint:Point;

        private var _containerClickPoint:Point;

        private var _containerStartPoint:Point;

        private var _tempMovePoint:Point;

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

        public static var s_Instance:MapRoomPopup = null;

        private static const CLASSIC_STAGE_WIDTH:int = 1024;
        private static const CLASSIC_STAGE_HEIGHT:int = 768;
        private static const LARGE_WINDOW_RATIO:Number = 0.80;

        internal static function getWindowBounds(stageWidth:int, stageHeight:int, fullScreen:Boolean, center:Point):Rectangle {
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

        public function MapRoomPopup() {
            var i:int;
            this._sortArray = [];
            super();
            this._fullScreen = GLOBAL.isFullScreen;
            var bounds:Rectangle = getWindowBounds(GLOBAL._ROOT.stage.stageWidth, GLOBAL.GetGameHeight(), this._fullScreen, GLOBAL._SCREENCENTER);
            var sidebarWidth:int = this._fullScreen ? 175 : 170;
            mcFrame2.x = bounds.x;
            mcFrame2.y = bounds.y;
            mcFrame.x = mcFrame2.x + sidebarWidth;
            mcFrame.y = mcFrame2.y;
            mcFrame.width = Math.max(1, bounds.width - sidebarWidth);
            mcFrame.height = Math.max(1, bounds.height);
            mcMask.x = mcFrame.x;
            mcMask.y = mcFrame.y;
            mcMask.mcMask.width = mcFrame.width;
            mcMask.mcMask.height = mcFrame.height;
            mcBuffHolder.x = mcMask.x + mcMask.mcMask.width - 70;
            mcBuffHolder.y = mcMask.y + (this._fullScreen ? 28 : 30);
            mcInfo.x = mcFrame2.x + 20;
            mcInfo.y = mcFrame2.y + 270;
            mcInfo.visible = false;
            // (mcFrame as frame1).Setup(true,true,true,0,0);
            // (mcFrame2 as frame).Setup(false);
            mcFrame.Setup(true, true, true, 0, 0);
            mcFrame2.Setup(false);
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
                this.bHome.x = mcFrame2.x + 20;
                this.bHome.y = mcFrame2.y + 200;
                this.bJump.SetupKey("btn_jump");
                this.bJump.addEventListener(MouseEvent.CLICK, this.JumpPopupShow);
                this.bJump.buttonMode = true;
                this.bJump.x = mcFrame2.x + 80;
                this.bJump.y = mcFrame2.y + 200;
                this.bBookmarks.SetupKey("btn_bookmarks");
                this.bBookmarks.addEventListener(MouseEvent.CLICK, this.ShowBookmarkMenu);
                this.bBookmarks.buttonMode = true;
                this.bBookmarks.x = mcFrame2.x + 20;
                this.bBookmarks.y = mcFrame2.y + 235;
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
                this.bBookmarks.x = mcFrame2.x + 20;
                this.bBookmarks.y = mcFrame2.y + 235;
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
            this.GenerateCells(MapRoom._homePoint);
            this._sortArray.sortOn("depth", Array.NUMERIC);
            i = 0;
            while (i < this._sortArray.length) {
                if (this._cellContainer.getChildIndex(this._sortArray[i]) != i) {
                    this._cellContainer.setChildIndex(this._sortArray[i], i);
                }
                i++;
            }
            this._cellContainer.addEventListener(MouseEvent.MOUSE_DOWN, this.ContainerClick);
            GLOBAL._ROOT.stage.addEventListener(MouseEvent.MOUSE_UP, this.ContainerRelease);
            this.mcMask.mcBG.addChild(this._cellContainer);
        }

        public static function get instance():MapRoomPopup {
            return s_Instance = s_Instance || new MapRoomPopup();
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
                this["mcR" + _loc1_].x = mcFrame2.x + 20;
                this["mcR" + _loc1_].y = mcFrame2.y + 18 + (_loc1_ - 1) * 36;
                this["mcR" + _loc1_].tR.htmlText = GLOBAL.FormatNumber(GLOBAL._resources["r" + _loc1_].Get());
                _loc2_ = int(100 / GLOBAL._resources["r" + _loc1_ + "max"] * GLOBAL._resources["r" + _loc1_].Get());
                if (_loc2_ > 90) {
                    _loc2_ = 90;
                }
                this["mcR" + _loc1_].mcBar.width = _loc2_;
                _loc1_++;
            }
            mcOutposts.x = mcFrame2.x + 20;
            mcOutposts.y = mcFrame2.y + 162;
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
            SOUNDS.Play("close");
            this.Cleanup();
            MapRoomManager.instance.Hide();
        }

        public function CloseMapRoomAfterMigration():void {
            BASE.yardType = EnumYardType.MAIN_YARD;
            BASE.LoadBase(null, 0, GLOBAL._homeBaseID, GLOBAL.e_BASE_MODE.BUILD, false, EnumYardType.MAIN_YARD);
            this.Cleanup();
            MapRoomManager.instance.Hide();
        }

        public function Cleanup():void {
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
                GLOBAL._ROOT.stage.removeEventListener(MouseEvent.MOUSE_UP, this.ContainerRelease);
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
            this._sortArray = [];
            if (this._fallbackHomeCell) {
                this._fallbackHomeCell.Cleanup();
                this._fallbackHomeCell = null;
            }
            this._tempMovePoint = null;
            this._lastBuffCount = -1;
            if (!MapRoom._viewOnly) {
                if (this._onHomeClick != null) {
                    this.bHome.removeEventListener(MouseEvent.CLICK, this._onHomeClick);
                    this._onHomeClick = null;
                }
                this.bJump.removeEventListener(MouseEvent.CLICK, this.JumpPopupShow);
                this.bBookmarks.removeEventListener(MouseEvent.CLICK, this.ShowBookmarkMenu);
            }
            else {
                if (this._onViewOnlyBookmarkClick != null) {
                    this.bBookmarks.removeEventListener(MouseEvent.CLICK, this._onViewOnlyBookmarkClick);
                    this._onViewOnlyBookmarkClick = null;
                }
            }

            MapRoom.ClearCells();
            s_Instance = null;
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
            this.mcMask.mcBG.removeChild(this._cellContainer);
            this.GenerateCells(param1);
            this._sortArray.sortOn("depth", Array.NUMERIC);
            var _loc2_:int = 0;
            while (_loc2_ < this._sortArray.length) {
                if (this._cellContainer.getChildIndex(this._sortArray[_loc2_]) != _loc2_) {
                    this._cellContainer.setChildIndex(this._sortArray[_loc2_], _loc2_);
                }
                _loc2_++;
            }
            this._cellContainer.addEventListener(MouseEvent.MOUSE_DOWN, this.ContainerClick);
            GLOBAL._ROOT.stage.addEventListener(MouseEvent.MOUSE_UP, this.ContainerRelease);
            this.mcMask.mcBG.addChild(this._cellContainer);
            this.Update();
        }

        private function GenerateCells(target:Point):void {
            var cellIndex:int = 0;
            if (this._cellContainer) {
                while (this._cellContainer.numChildren > 0) {
                    this._cellContainer.removeChildAt(0);
                }
                this._cellContainer.removeEventListener(MouseEvent.MOUSE_DOWN, this.ContainerClick);
                this._cellContainer.removeEventListener(MouseEvent.MOUSE_MOVE, this.ContainerMove);
                GLOBAL._ROOT.stage.removeEventListener(MouseEvent.MOUSE_UP, this.ContainerRelease);
                if (this._cellContainer.parent) {
                    this._cellContainer.parent.removeChild(this._cellContainer);
                }
                this._cellContainer = null;
            }
            if (this._cells) {
                cellIndex = int(this._cells.length - 1);
                while (cellIndex >= 0) {
                    this._cells[cellIndex].Cleanup();
                    delete this._cells[cellIndex];
                    cellIndex--;
                }
            }
            this._cells = [];
            this._cellContainer = new MovieClip();
            this._sortArray = [];
            this._cellLookup = {};
            // The terrain layer has its own authored scale. Measure in the same space as the cells.
            var viewport:Rectangle = mcMask.mcMask.getBounds(mcMask.mcBG);
            var columnStep:Number = this._cellWidth * 0.75;
            // Two spare columns and three rows on each side cover staggered hexes and raised terrain.
            // Recycle an even number of columns so each hex keeps its vertical stagger.
            this._cellCountX = 2 * Math.ceil(viewport.width / (2 * columnStep)) + 4;
            this._cellCountY = Math.ceil(viewport.height / this._cellHeight) + 6;
            var middleColumn:int = int(this._cellCountX / 2);
            var middleRow:int = int(this._cellCountY / 2);
            for (var column:int = 0; column < this._cellCountX; column++) {
                var worldX:int = (target.x + column - middleColumn + MapRoom._mapWidth) % MapRoom._mapWidth;
                var stagger:Number = ((worldX & 1) - (int(target.x) & 1)) * this._cellHeight / 2;
                for (var row:int = 0; row < this._cellCountY; row++) {
                    var mapRoomCell:MapRoomCell = new MapRoomCell();
                    mapRoomCell.X = worldX;
                    mapRoomCell.Y = (target.y + row - middleRow + MapRoom._mapHeight) % MapRoom._mapHeight;
                    mapRoomCell.x = (column - middleColumn) * columnStep;
                    mapRoomCell.y = (row - middleRow) * this._cellHeight + stagger;
                    mapRoomCell.cacheAsBitmap = true;
                    mapRoomCell.mc.gotoAndStop(1);
                    mapRoomCell.mc.mcPlayer.visible = false;
                    if (column == middleColumn && row == middleRow) {
                        var hex:Rectangle = mapRoomCell.mc.mcHit.getBounds(mapRoomCell);
                        this._cellContainer.x = viewport.x + viewport.width / 2 - (hex.x + hex.width / 2);
                        this._cellContainer.y = viewport.y + viewport.height / 2 - (hex.y + hex.height / 2);
                    }
                    this._cells.push(mapRoomCell);
                    mapRoomCell.depth = mapRoomCell.y * 1000 + mapRoomCell.x;
                    this._sortArray.push(mapRoomCell);
                    this._cellContainer.addChild(mapRoomCell);
                    this._cellLookup[mapRoomCell.X * 10000 + mapRoomCell.Y] = mapRoomCell;
                }
            }
            var poolWidth:Number = this._cellCountX * columnStep;
            var poolHeight:Number = this._cellCountY * this._cellHeight;
            this._recycleBounds = new Rectangle(this._cellContainer.x - poolWidth / 2,
                this._cellContainer.y - poolHeight / 2, poolWidth, poolHeight);
            if (this._fallbackHomeCell) {
                this._fallbackHomeCell.Cleanup();
            }
            this._fallbackHomeCell = new MapRoomCell();
            this._fallbackHomeCell.StopTimelines();
            this._fallbackHomeCell.X = GLOBAL._mapHome.x;
            this._fallbackHomeCell.Y = GLOBAL._mapHome.y;
            this._cellContainer.addEventListener(MouseEvent.MOUSE_DOWN, this.ContainerClick);
            GLOBAL._ROOT.stage.addEventListener(MouseEvent.MOUSE_UP, this.ContainerRelease);
            this.mcMask.mcBG.addChild(this._cellContainer);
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

            if (this._cellContainer.x != newX || this._cellContainer.y != newY) {
                this._cellContainer.x = newX;
                this._cellContainer.y = newY;
            }
            if (!this._tempMovePoint)
                this._tempMovePoint = new Point();

            this._tempMovePoint.x = this._cellContainer.x;
            this._tempMovePoint.y = this._cellContainer.y;
            if (Point.distance(this._containerStartPoint, this._tempMovePoint) > 10) {
                this._dragged = true;
                this.HideBubble();
            }
            this.Update();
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

        public function Update(param1:Boolean = false):void {
            var cellMoved:Boolean = false;
            var anyCellMoved:Boolean = false;
            var cellData:Object = null;
            var cell:MapRoomCell = null;
            var i:int = 0;
            var homeCellVisible:Boolean = false;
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
                    this._fallbackHomeCell.Setup(cellData);
                    this._fallbackHomeCell.StopTimelines();
                }
            }
            this._sortArray = [];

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

            if (checkRange)
                cellsWithRange = new Vector.<MapRoomCell>();

            for each (cell in this._cells) {
                cellMoved = false;
                oldCellKey = cell.X * 10000 + cell.Y;

                var xInView:Number = containerX + cell.x;
                var yInView:Number = containerY + cell.y;
                if (xInView < leftBound || xInView >= rightBound) {
                    var wrapsX:int = Math.floor((xInView - leftBound) / xWrapAmount);
                    cell.x -= wrapsX * xWrapAmount;
                    cell.X = (cell.X - wrapsX * this._cellCountX) % MapRoom._mapWidth;
                    if (cell.X < 0)
                        cell.X += MapRoom._mapWidth;
                    cellMoved = true;
                }
                if (yInView < topBound || yInView >= bottomBound) {
                    var wrapsY:int = Math.floor((yInView - topBound) / yWrapAmount);
                    cell.y -= wrapsY * yWrapAmount;
                    cell.Y = (cell.Y - wrapsY * this._cellCountY) % MapRoom._mapHeight;
                    if (cell.Y < 0)
                        cell.Y += MapRoom._mapHeight;
                    cellMoved = true;
                }
                if (cellMoved) {
                    cell.mc.gotoAndStop(1);
                    cell.mc.y = 18;
                    cell.mc.mcPlayer.visible = false;
                    cell._updated = false;
                    cell._dataAge = 0;
                    cell._inRange = false;
                    cell.mc.mcGlow.gotoAndStop(1);
                    anyCellMoved = true;
                    delete this._cellLookup[oldCellKey];
                    this._cellLookup[cell.X * 10000 + cell.Y] = cell;
                }
                if ((!cell._updated || param1) && cell._dataAge <= 0) {
                    cellData = MapRoom.GetCell(cell.X, cell.Y);
                    if (cellData) {
                        cell.Setup(cellData);
                    }
                }
                cell.depth = cell.y * 1000 + cell.x;
                this._sortArray.push(cell);

                if (notDragged) {
                    cell.mc.mcGlow.alpha = cell._over ? 0.5 : 0;
                    cell._inRange = false;
                }

                if (checkRange && cell._mine && cell._flingerRange.Get() > 0 && cell._base > 0) {
                    cellsWithRange.push(cell);
                    if (cell.X == GLOBAL._mapHome.x && cell.Y == GLOBAL._mapHome.y) {
                        homeCellVisible = true;
                    }
                }
            }

            if (anyCellMoved) {
                this._sortArray.sortOn("depth", Array.NUMERIC);
                i = 0;
                while (i < this._sortArray.length) {
                    if (this._cellContainer.getChildIndex(this._sortArray[i]) != i) {
                        this._cellContainer.setChildIndex(this._sortArray[i], i);
                    }
                    i++;
                }
            }
            if (Boolean(this._popupInfoMine) && Boolean(this._popupInfoMine.parent)) {
                this._popupInfoMine.Update();
            }
            if (Boolean(this._popupAttackA) && Boolean(this._popupAttackA.parent)) {
                this._popupAttackA.Update();
            }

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
                            homeCell.mc.mcGlow.alpha = 0.5;
                        homeCell._inRange = true;
                    }

                    this.ApplyRangeHighlighting(GLOBAL._mapHome.x, GLOBAL._mapHome.y, flingerRange);
                }

                for each (rangeCell in cellsWithRange) {
                    // Skip home cell if already highlighted above
                    if (rangeCell.X == GLOBAL._mapHome.x && rangeCell.Y == GLOBAL._mapHome.y)
                        continue;

                    flingerRange = POWERUPS.Apply(POWERUPS.ALLIANCE_DECLAREWAR, [rangeCell._flingerRange.Get()]);
                    this.ShowRange(rangeCell, flingerRange);
                }
            }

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

        public function ShowRange(param1:MapRoomCell, param2:int):void {
            if (!this._dragged) {
                if (param1._water == 0) {
                    if (!param1._over) {
                        param1.mc.mcGlow.alpha = 0.5;
                    }
                    param1._inRange = true;
                    this.ApplyRangeHighlighting(param1.X, param1.Y, param2);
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
        private function ApplyRangeHighlighting(startOffsetX:int, startOffsetY:int, range:int):void {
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
                            cell.mc.mcGlow.alpha = distance <= baseRange ? 0.5 : Math.max(cell.mc.mcGlow.alpha, 0.35);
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

            var cell:MapRoomCell = this._cellLookup[hexX * 10000 + hexY];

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
            var _loc1_:Boolean = false;
            if (GLOBAL.isFullScreen) {
                if (this._fullScreen != true) {
                    _loc1_ = true;
                }
            }
            else if (this._fullScreen != false) {
                _loc1_ = true;
            }
            if (_loc1_) {
                MapRoomManager.instance.ResizeHandler();
            }
        }
    }
}
