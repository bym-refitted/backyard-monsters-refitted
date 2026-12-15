package {

    import flash.events.Event;
    import flash.events.HTTPStatusEvent;
    import flash.events.IOErrorEvent;
    import flash.events.SecurityErrorEvent;
    import flash.net.URLLoader;
    import flash.net.URLRequest;
    import flash.net.URLRequestHeader;
    import flash.net.URLRequestMethod;
    import flash.net.URLVariables;

    public class URLLoaderApi {

        public static var _data:String = "";

        private var _status:int;

        private var _url:String;

        private var _req:URLLoader;

        private var _onComplete:Function;

        private var _onError:Function;

        private var _baseUrl:String;

        public function URLLoaderApi() {
            super();
        }

        /*
       * This function was created by the Refitted team to send data to the server in JSON format.
       * It provides a more expressive, structured way for parsing and handling data on the server.
       * 
       * @param {String} url - the URL to send data to.
       * @param {Object} data - the data to send in JSON format.
       * @param {String} method - the HTTP method to use (default is POST).
       * @param {Function} onComplete - a callback function to be called on successful completion of the request.
       * @param {Function} onFail - called with no arguments if the request fails or the response isn't JSON.
       * When omitted, the failure is shown as an orange error box.
       * @return {void}
       */
        public function invokeApiRequest(url:String, data:Object, method:String = "POST", onComplete:Function = null, onFail:Function = null):void {
            try {
                var request:URLRequest = new URLRequest(url);
                var loader:URLLoader = new URLLoader();
                var errMessage:String = "";

                request.method = method;
                request.contentType = "application/json";
                request.requestHeaders.push(new URLRequestHeader("Authorization", "Bearer " + LOGIN.token));

                if (data == null)
                    data = {};

                if (method != URLRequestMethod.GET)
                    request.data = JSON.stringify(data);

                // Send the request
                loader.load(request);

                // On success, decode JSON and invoke callback
                loader.addEventListener(Event.COMPLETE, function(e:Event):void {
                        var response:Object;
                        try {
                            response = JSON.parse(loader.data);
                        }
                        catch (parseError:Error) {
                            if (onFail != null) {
                                onFail();
                                return;
                            }
                            throw parseError;
                        }

                        if (onComplete != null)
                            onComplete(response);
                    });

                loader.addEventListener(IOErrorEvent.IO_ERROR, function(event:IOErrorEvent):void {
                        if (onFail != null) {
                            onFail();
                            return;
                        }
                        errMessage = "IOError error event occurred while making the request";
                        GLOBAL.ErrorMessage(errMessage, GLOBAL.ERROR_ORANGE_BOX_ONLY);
                    });

            }
            catch (error:Error) {
                if (onFail != null) {
                    onFail();
                    return;
                }
                errMessage = "Error occurred while making the request: " + error.message;
                GLOBAL.ErrorMessage(errMessage, GLOBAL.ERROR_ORANGE_BOX_ONLY);
            }
        }

        /*
       * This is the original networking function that was used to load data from the server by Kixeye,
       * with some additons such as Bearer tokens in the header for authentication added by the Refitted team.
       * 
       * The majority of the client uses this to access and load data from the server.
       * It uses key-value pairs to send data in application/x-www-form-urlencoded format
       * e.g. keyValuePairs: [["key1", "value1"], ["key2", "value2"]].
       * 
       * @param {String} baseUrl - the URL to load data from.
       * @param {Array} keyValuePairs - an array of key-value pairs to send in the request.
       * @param {Function} onComplete - a callback function to be called on successful completion of the request.
       * @param {Function} onFail - a callback function to be called on failure of the request.
       * @return {void}
       */
        public function load(baseUrl:String, keyValuePairs:Array = null, onComplete:Function = null, onFail:Function = null):void {
            var urlBuilder:URLRequest;
            var urlVariables:URLVariables;
            var authHeader:URLRequestHeader;
            var currentIndex:int = 0;
            var currentPair:Array = null;
            var token:* = LOGIN.token;
            this._onComplete = onComplete;
            this._onError = onFail;
            this._baseUrl = baseUrl;
            this._url = baseUrl;
            urlBuilder = new URLRequest(baseUrl);
            urlVariables = new URLVariables();
            if (keyValuePairs != null && keyValuePairs.length > 0) {
                currentIndex = 0;
                while (currentIndex < keyValuePairs.length) {
                    currentPair = keyValuePairs[currentIndex];
                    urlVariables[currentPair[0]] = currentPair[1];
                    _data += keyValuePairs[currentIndex][0] + "=" + keyValuePairs[currentIndex][1] + "&";
                    currentIndex++;
                }
            }
            if (token) {
                authHeader = new URLRequestHeader("Authorization", "Bearer " + token);
                urlBuilder.requestHeaders.push(authHeader);
            }
            urlBuilder.data = urlVariables;
            urlBuilder.method = URLRequestMethod.POST;
            this._req = new URLLoader(urlBuilder);
            this._req.addEventListener(Event.COMPLETE, this.fireComplete);
            this._req.addEventListener(IOErrorEvent.IO_ERROR, this.loadError);
            this._req.addEventListener(HTTPStatusEvent.HTTP_STATUS, this.setStatus);
            this._req.addEventListener(SecurityErrorEvent.SECURITY_ERROR, function(event:SecurityErrorEvent):* {
                    GLOBAL.initError = "Failed to connect to the server.";
                    GLOBAL.eventDispatcher.dispatchEvent(new Event("initError"));
                    return;
                });
        }

        private function setStatus(param1:HTTPStatusEvent):void {
            this._status = param1.status;
            switch (this._status) {
                case 404:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Not Found");
                    break;
                case 401:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Unauthorized");
                    break;
                case 403:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Forbidden");
                    break;
                case 405:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Method Not Allowed");
                    break;
                case 406:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Not Acceptable");
                    break;
                case 407:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Proxy Authentication Required");
                    break;
                case 408:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Request Timeout");
                    break;
                case 500:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Internal Server Error");
                    break;
                case 501:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Not Implemented");
                    break;
                case 502:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Bad Gateway");
                    break;
                case 503:
                    LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Service Unavailable");
                    break;
                default:
                    if (this._status > 400) {
                        LOGGER.Log("err", "URLLoaderApi HTTP status " + this._status + " Other status");
                    }
            }
        }

        /*
    * Handles IO error events from URLLoader requests.
    *
    * This function is triggered when the server responds with a non-2xx HTTP status code
    * (such as 400, 404, 500), or when a network error occurs. In ActionScript 3, even when
    * an HTTP error occurs, the server's response body (such as a JSON error message) is still
    * available in the URLLoader's `data` property.
    *
    * The function attempts to decode the response body as JSON. If the server sent a JSON error
    * object (e.g., `{ "error": "Invalid API version..." }`), it will be parsed and passed to
    * the success callback (`_onComplete`). This allows the main application code to handle
    * server-sent error messages in a unified way, regardless of HTTP status.
    *
    * If the response is not valid JSON or no data is present, the error callback (`_onError`)
    * is called instead.
    *
    * This approach ensures that server error messages are not lost, and can be displayed to
    * the user even when the HTTP status code indicates an error.
    *
    * @param {IOErrorEvent} param1 - The IO error event triggered by the URLLoader.
    */
        private function loadError(param1:IOErrorEvent):void {
            LOGGER.Log("err", "URLLoader Load Error " + this._url);
            var errorObj:Object = null;
            if (this._req && this._req.data) {
                try {
                    errorObj = JSON.parse(this._req.data);
                }
                catch (e:Error) {
                }
            }
            if (errorObj && this._onComplete != null) {
                this._onComplete(errorObj);
            }
            else if (this._onError != null) {
                this._onError(param1);
            }
        }

        public function Clear():void {
            this._req.removeEventListener(Event.COMPLETE, this.fireComplete);
            this._req.removeEventListener(IOErrorEvent.IO_ERROR, this.loadError);
            this._req.removeEventListener(HTTPStatusEvent.HTTP_STATUS, this.setStatus);
            this._req = null;
        }

        /**
         * The HTTP status of the last response, or 0 when none was received
         * (offline, DNS, TLS or a timeout).
         */
        public function get status():int {
            return this._status;
        }

        /**
         * The message to show a player when a request reached its onFail callback.
         * Server errors with a JSON body never get here (they are passed to onComplete), so this is
         * either an error status with no readable body, such as an nginx or Cloudflare error page,
         * or no response at all.
         *
         * @param {IOErrorEvent} event - The IO error passed to onFail.
         * @param {int} status - The request's HTTP status, from the `status` getter.
         * @return {String} A player-facing message naming the HTTP status or the Flash error, e.g. "Error #2032".
         */
        public static function requestFailedMessage(event:IOErrorEvent, status:int):String {
            if (status >= 400)
                return "The server is unavailable right now (HTTP " + status + "). Please try again in a few minutes.";

            var errorName:String = event && event.errorID ? "Error #" + event.errorID : "Connection error";
            return "Couldn't reach the server. Please check your internet connection and try again in a few minutes. (" + errorName + ")";
        }

        /**
         * Parses a response body. An error response that isn't JSON goes to onFail, the same as
         * loadError sends one, since AIR delivers some error responses (such as an empty 503 on Android)
         * through COMPLETE rather than IO_ERROR. Any other body that isn't JSON still throws, as it always has.
         *
         * @return {Object} The decoded body, or null when the response was handed to onFail instead.
         */
        private function decodeResponse():Object {
            try {
                return JSON.parse(this._req.data);
            }
            catch (parseError:Error) {
                if (this._status < 400 || this._onError == null)
                    throw parseError;

                LOGGER.Log("err", "URLLoaderApi non-JSON response, HTTP status " + this._status + " " + this._url);
                this._onError(new IOErrorEvent(IOErrorEvent.IO_ERROR, false, false, "HTTP " + this._status));
            }
            return null;
        }

        private function fireComplete(param1:Event):void {
            if (this._onComplete === null) {
                return;
            }
            // var decodedReqData:Object = JSON.parse(this._req.data);
            var decodedReqData:Object = this.decodeResponse();

            if (decodedReqData == null)
                return;

            if (Boolean(this._onComplete)) {
                if (decodedReqData) {
                    this._onComplete(decodedReqData);
                }
                else {
                    print("no jdata?!" + decodedReqData, true);
                }
            }
        }
    }
}
