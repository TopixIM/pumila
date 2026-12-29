
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:init-fn 'app.client/main!) (:reload-fn 'app.client/reload!) (:target :browser)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.schema/UiOp
    :http $ {} (:init-fn 'app.wasi.http/handle-request) (:mode :native) (:reload-fn 'app.wasi.http/reload!)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
    :server $ {} (:init-fn 'app.server/main!) (:reload-fn 'app.server/reload!) (:target :native)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.schema/UiOp
    :wasi-host $ {} (:init-fn 'app.wasi-host/main!) (:reload-fn 'app.wasi-host/reload!) (:target :native)
      :modules $ []
    :web $ {} (:init-fn 'app.wasi.web/main!) (:mode :js) (:reload-fn 'app.wasi.web/reload!)
      :feature-policy $ {} $ :dynamic :error
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'app.wasi.web-types/WebOp
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*states $ %{} 'CodeEntry
          :code $ quote $ defref *states
            {} $ :states $ {}
              :cursor $ []
          :schema $ quote $ Ref (Map Tag respo.schema/StateValue)
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store None
          :schema $ quote $ Ref
            Option $ Map Tag schema/DataValue
        'DocumentHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DocumentHost
            .querySelector $ Fn app.client/DocumentHost String $ -> (JsNullish JsObject)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'connect! $ %{} 'CodeEntry
          :code $ quote $ defn connect! ()
            let
                location $ js-ffi.browser/location-snapshot
                query $ js-ffi.shared/search-params-create $ :search location
                host $ .unwrap-or (js-ffi.shared/search-params-get query |host) (:hostname location)
                port $ .unwrap-or (js-ffi.shared/search-params-get query |port)
                  str $ decode-map-as
                    .unwrap-or (get config/site :port) 0
                    , 'Number
              ws-edn.client/ws-connect-typed!
                if config/dev? (str |ws:// host |: port) (str |wss:// host |/ws)
                ws-edn.client/ClientConfig :retry-base-ms None :retry-max-ms None :retry-jitter None :heartbeat-timeout-ms None :class-mapper $ {}
                ws-edn.client/ClientCallbacks :on-open (Some on-ws-open) :on-close (Some on-ws-close) :on-error None :on-data $ Some on-ws-data
          :schema $ quote $ Fn (-> ws-edn.client/WsClient) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op)
            when
              and config/dev? $ match op
                (app.schema/LocalOp action)
                  match action
                    (:states _ _) false
                    _ true
                _ true
              js/console.log |Dispatch op
            match op
              (app.schema/LocalOp action)
                match action
                  (:states cursor state)
                    do
                      reset! *states $ update-states @*states cursor state
                      render-app!
                  (:effect/connect) (connect!)
              (app.schema/RemoteOp action)
                ws-send! $ schema/remote-op-to-wire-frame action
            , &unit
          :schema $ quote $ Fn schema/UiOp (-> Unit) (:features :io :js-ffi :state)
        'dispatch-from-view! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch-from-view! (op) (dispatch! op)
          :schema $ quote $ Fn schema/UiOp (-> Unit) (:features :io :js-ffi :state)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            if config/dev? $ calcit.js/load-console-formatter!
            render-app!
            connect!
            on-page-touch $ fn ()
              if (.none? @*store) (connect!)
              , &unit
            println "|App started!"
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ defn mount-target ()
            .query-selector (js-cast js/document 'respo.dom/DomDocument) |.app
          :schema $ quote $ Fn
            -> $ JsNullish respo.dom/DomElement
            :features :js-ffi
        'on-server-data $ %{} 'CodeEntry
          :code $ quote $ defn on-server-data (changes)
            when config/dev? $ js/console.log |Changes changes
            reset! *store $ app.schema/apply-server-patch @*store changes
            render-app!
            , &unit
          :schema $ quote $ Fn (List recollect.edn-diff/TwigChange) (-> Unit) (:features :io :js-ffi :state)
        'on-ws-close $ %{} 'CodeEntry
          :code $ quote $ defn on-ws-close (event) (reset! *store None) (render-app!) (js/console.error "|Lost connection!") &unit
          :schema $ quote $ Fn js-ffi.browser/EventHost (-> Unit) (:features :io :js-ffi :state)
        'on-ws-data $ %{} 'CodeEntry
          :code $ quote $ defn on-ws-data (message)
            match (app.schema/decode-patch-message message)
              (:ok changes) (on-server-data changes)
              (:err detail) (js/console.error "|Invalid server patch:" detail)
            , &unit
          :schema $ quote $ Fn EdnValue (-> Unit) (:features :io :js-ffi :state)
        'on-ws-open $ %{} 'CodeEntry
          :code $ quote $ defn on-ws-open (event) (simulate-login!)
          :schema $ quote $ Fn js-ffi.browser/EventHost (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            let
                show-hud! $ js-cast hud! $ Fn String String (-> Unit) (:features :js-ffi)
              if
                or
                  .some? $ js-nullish->option client-errors
                  .some? $ js-nullish->option server-errors
                show-hud! |error $ str client-errors &newline server-errors
                do (show-hud! |inactive |) (clear-cache!) (render-app!) (println "|Code updated.")
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            render-with! (mount-target)
              fn () $ comp-container
                app.schema/as-style $ .unwrap-or (get @*states :states) ({})
                , @*store
              , dispatch-from-view!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'simulate-login! $ %{} 'CodeEntry
          :code $ quote $ defn simulate-login! ()
            let
                storage-key $ match (get config/site :storage-key)
                  (:some k) (decode-map-as k 'String)
                  (:none) (raise "|Missing storage-key")
                raw $ js/localStorage.getItem storage-key
              if (js-present? raw)
                do (println "|Found storage.")
                  match
                    edn:parse $ js-ffi.contract/expect-string |app.client/simulate-login! raw
                    (:ok parsed)
                      dispatch! $ app.schema/RemoteOp :user/log-in $ schema/decode-credentials (schema/edn->data-value parsed)
                    (:err err)
                      raise $ str "|Invalid stored credentials: " err
                println "|Found no storage."
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'ssr? $ %{} 'CodeEntry
          :code $ quote $ defn ssr? ()
            js-present? $ .querySelector (js-cast js/document 'app.client/DocumentHost) |meta.respo-ssr
          :schema $ quote $ Fn (-> Bool) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.client $ :require
          respo.core :refer $ render-with! clear-cache! realize-ssr!
          respo.cursor :refer $ update-states
          app.comp.container :refer $ comp-container
          app.schema :as schema
          app.config :as config
          ws-edn.client :refer $ ws-send!
          cumulo-util.core :refer $ on-page-touch
          |bottom-tip :default hud!
          |./calcit.build-errors :default client-errors
          |../js-out/calcit.build-errors :default server-errors
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'comp-container $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-container (states maybe-store)
            match maybe-store
              (:none)
                div ({}) (comp-offline)
              (:some store)
                let
                    router $ .unwrap-or (app.schema/lookup-field store :router) ({})
                    router-data $ .unwrap-or (app.schema/lookup-field router :data) ({})
                    route-name $ decode-map-as (app.schema/read-field router :name) 'Tag
                    body $ if
                      decode-map-as (app.schema/read-field store :logged-in?) 'Bool
                      match route-name
                        :home $ comp-dashboard (>> states :dashboard) router-data
                        :emotions $ comp-emotions-manager router-data
                        :edit-emotion $ comp-emotion-form (>> states :form) (app.schema/edit-route-data router)
                        :history $ comp-history (>> states :history)
                          decode-map-as (app.schema/read-field router-data :moods)
                            Map String $ Map Tag app.schema/DataValue
                          decode-map-as (app.schema/read-field router-data :emotions)
                            Map String $ Map Tag app.schema/DataValue
                        :profile $ comp-profile (app.schema/read-field store :user) router-data
                        _ $ comp-unknown-route router
                      comp-login states
                  div
                    {} $ :style $ merge ui/global ui/fullscreen ui/column
                    comp-navigation
                      decode-map-as (app.schema/read-field store :logged-in?) 'Bool
                      decode-map-as
                        .unwrap-or (app.schema/lookup-field store :count) 0
                        , 'Number
                    , body
                      if dev?
                        Some $ comp-inspect |Store store $ {} (:bottom 20) (:left 0) (:max-width |100%)
                        , None
                      comp-messages
                        app.schema/as-string-map $ .unwrap-or
                          app.schema/lookup-path store $ [] :session :messages
                          {}
                        {}
                        fn (info d!)
                          fn-type $ Fn (Map Tag schema/DataValue)
                            Fn schema/UiOp $ -> Unit
                            -> Unit
                          d! $ app.schema/RemoteOp :session/remove-message $ decode-map-as (app.schema/read-field info :id) 'String
                          , &unit
          :schema $ quote $ Fn (Map Tag schema/DataValue)
            Option $ Map Tag schema/DataValue
            -> respo.schema/Component
            :features :io :state
        'comp-offline $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-offline ()
            div
              {} $ :style $ merge ui/global ui/fullscreen ui/column-dispersive
                {} $ :background-color :white
              div $ {} $ :style
                {} $ :height 0
              div $ {} $ :style
                {}
                  :background-image $ str "|url("
                    decode-map-as
                      .unwrap-or (get config/site :icon) ||
                      , 'String
                    , "|)"
                  :width 86
                  :height 86
                  :background-size :contain
              div
                {}
                  :style $ {} (:cursor :pointer) (:line-height |32px)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/UiOp $ -> Unit
                      -> Unit
                    d! $ app.schema/LocalOp :effect/connect
                    , &unit
                <> "|No connection..." $ {} (:font-family ui/font-fancy) (:font-size 24)
          :schema $ quote $ Fn (-> respo.schema/Component)
        'comp-status-color $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} $ :style
              let
                  size 24
                {} (:width size) (:height size) (:position :absolute) (:bottom 60) (:left 8) (:background-color color) (:border-radius |50%) (:opacity 0.6) (:pointer-events :none)
          :schema $ quote $ Fn schema/DataValue (-> respo.schema/Component)
        'comp-unknown-route $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-unknown-route (router)
            <> $ format-cirru-edn router
          :schema $ quote $ Fn schema/DataValue (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.container $ :require
          hsl.core :refer $ hsl
          respo-ui.core :as ui
          respo.core :refer $ defcomp <> >> div span button
          respo.comp.inspect :refer $ comp-inspect
          respo.comp.space :refer $ =<
          app.comp.navigation :refer $ comp-navigation
          app.comp.profile :refer $ comp-profile
          app.comp.login :refer $ comp-login
          respo-message.comp.messages :refer $ comp-messages
          cumulo-reel.comp.reel :refer $ comp-reel
          app.config :refer $ dev?
          app.schema :as schema
          app.config :as config
          app.comp.dashboard :refer $ comp-dashboard
          app.comp.emotions :refer $ comp-emotions-manager
          app.comp.history :refer $ comp-history
          app.comp.emotion-form :refer $ comp-emotion-form
    'app.comp.dashboard $ %{} 'FileEntry
      :defs $ {} $ 'comp-dashboard
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-dashboard (states router-data)
            let
                cursor $ decode-map-as
                  match (get states :cursor)
                    (:some c) c
                    (:none) (raise "|Missing cursor")
                  List respo.schema/CoordKey
                state $ .unwrap-or
                  app.schema/as-map-option $ get states :data
                  assert-type
                    {} (:show-editor? false) (:emotion-id None) (:draft |)
                    Map Tag app.schema/DataValue
                emotions $ .unwrap-or (app.schema/lookup-field router-data :emotions) ({})
                moods $ .unwrap-or (app.schema/lookup-field router-data :moods) ({})
              div
                {} $ :style $ {} (:padding "|8px 16px")
                comp-title "|What do you feel now?"
                space-y 16
                list-> ({})
                  -> (app.schema/as-map emotions) (.to-list)
                    .sort-by $ fn (pair)
                      let[] (_ emotion) pair $ negate $ app.schema/as-score (app.schema/read-field emotion :score)
                    .map $ fn (pair)
                      let[] (k emotion) pair $ [] k $ comp-emotion emotion
                        Some $ fn (e d!)
                          d! $ app.schema/LocalOp :states cursor $ -> state (assoc :show-editor? true)
                            assoc :emotion-id $ app.schema/read-field emotion :id
                          , &unit
                space-y 0
                div
                  {} $ :style ui/row-parted
                  span $ {}
                  a
                    {}
                      :style $ merge ui/link
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn app.schema/UiOp $ -> Unit
                          -> Unit
                        d! $ app.schema/RemoteOp :router/change $ decode-map-as
                          {} $ :name :emotions
                          Map Tag app.schema/DataValue
                        , &unit
                    comp-i :settings 16 $ hsl 200 80 80
                space-y 16
                div ({})
                  a
                    {} (:style ui/link)
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn app.schema/UiOp $ -> Unit
                          -> Unit
                        d! $ app.schema/RemoteOp :router/change $ decode-map-as
                          {} $ :name :history
                          Map Tag app.schema/DataValue
                        , &unit
                    <> "|View history"
                div ({})
                  list-> ({})
                    -> (app.schema/as-map moods) (.to-list)
                      .sort-by $ fn (pair)
                        let[] (_ mood) pair $ negate $ decode-map-as (app.schema/read-field mood :time) 'Number
                      .map $ fn (pair)
                        let[] (k mood) pair $ let
                            emotion-id $ app.schema/lookup-field mood :emotion-id
                          [] k $ div
                            {} $ :style ui/row
                            comp-emotion
                              .unwrap-or
                                .and-then emotion-id $ fn (id)
                                  get (app.schema/as-map emotions) id
                                {}
                              Some $ fn (e d!) &unit
                            div
                              {} $ :style $ merge ui/expand
                                {} (:white-space :nowrap) (:text-overflow :ellipsis) (:overflow :hidden)
                              <> $ decode-map-as (app.schema/read-field mood :text) 'String
                comp-modal
                  {}
                    :style $ {} (:width 400) (:max-width |86%)
                    :render $ fn (on-close)
                      fn-type $ Fn
                        Fn $ -> Unit
                        -> respo.schema/Element
                      div
                        {} $ :style $ {} (:min-width 240) (:padding 20)
                        div
                          {} $ :style ui/row-middle
                          <> "|In mood"
                          space-x 8
                          comp-emotion
                            .unwrap-or
                              .and-then (app.schema/lookup-field state :emotion-id)
                                fn (id)
                                  get (app.schema/as-map emotions) id
                              {}
                            Some $ fn (e d!) &unit
                        div ({})
                          textarea $ {}
                            :style $ merge ui/textarea $ {} (:width |100%) (:min-height 160)
                            :value $ decode-map-as (app.schema/read-field state :draft) 'String
                            :placeholder "|Some notes..."
                            :on-input $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn app.schema/UiOp $ -> Unit
                                -> Unit
                              d! $ app.schema/LocalOp :states cursor $ assoc state :draft (respo.core/event-value e)
                              , &unit
                        space-y 8
                        div
                          {} $ :style ui/row-parted
                          span $ {}
                          button $ {} (:style ui/button) (:inner-text |Submit)
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn app.schema/UiOp $ -> Unit
                                -> Unit
                              d! $ app.schema/RemoteOp :mood/create-one $ decode-map-as
                                {}
                                  :text $ app.schema/read-field state :draft
                                  :emotion-id $ app.schema/read-field state :emotion-id
                                Map Tag app.schema/DataValue
                              d! $ app.schema/LocalOp :states cursor $ -> state (assoc :show-editor? false) (assoc :draft ||)
                              , &unit
                  decode-map-as (app.schema/read-field state :show-editor?) 'Bool
                  fn (d!)
                    fn-type $ Fn
                      Fn app.schema/UiOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/LocalOp :states cursor $ assoc state :show-editor? false
                    , &unit
          :schema $ quote $ Fn respo.schema/States app.schema/DataValue (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.dashboard $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo.comp.space :refer $ space-x space-y
          respo.core :refer $ defcomp <> list-> span div input a button textarea pre
          app.config :as config
          app.comp.emotions :refer $ comp-emotion
          app.comp.kit :refer $ comp-title
          feather.core :refer $ comp-i
          respo-alerts.core :refer $ comp-modal
    'app.comp.emotion-form $ %{} 'FileEntry
      :defs $ {}
        'comp-color-picker $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-color-picker (on-pick)
            keyed-> ({})
              -> default-colors $ map $ fn (color)
                keyed-element color $ div $ {}
                  :style $ let
                      size 24
                    {} (:background-color color) (:height size) (:width size) (:border-radius |6px) (:display :inline-block) (:margin "|0 8px 8px 0") (:cursor :pointer)
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/LocalOp $ -> Unit
                      -> Unit
                    d! $ on-pick color
                    , &unit
          :schema $ quote $ Fn
            Fn String $ -> schema/LocalOp
            -> respo.schema/Component
        'comp-emotion-form $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-emotion-form (states data)
            let
                cursor $ decode-map-as
                  match (get states :cursor)
                    (:some c) c
                    (:none) (raise "|Missing cursor")
                  List respo.schema/CoordKey
                form $ .unwrap-or
                  app.schema/as-map-option $ get states :data
                  match data
                    (Map m) (app.schema/as-style m)
                    _ schema/emotion
                editing? $ .some? $ app.schema/lookup-field form :id
                delete-plugin $ use-confirm-with (>> states :delete)
                  {} $ :text "|Sure to delete?"
                  fn (c s) (app.schema/LocalOp :states c s)
              div
                {} $ :style $ {} (:padding "|8px 16px")
                div ({}) (comp-title "|Emotion details")
                space-y 16
                comp-field |Name $ input $ {} (:style ui/input)
                  :value $ decode-map-as (app.schema/read-field form :text) 'String
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/UiOp $ -> Unit
                      -> Unit
                    d! $ app.schema/LocalOp :states cursor $ assoc form :text (respo.core/event-value e)
                    , &unit
                comp-field |Score $ input $ {} (:style ui/input)
                  :value $ match
                    decode-map-as (app.schema/read-field form :score) app.schema/ScoreInput
                    (Number score) (str score)
                    (String draft) draft
                  :type |number
                  :on-input $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/UiOp $ -> Unit
                      -> Unit
                    d! $ app.schema/LocalOp :states cursor $ assoc form :score (respo.core/event-value e)
                    , &unit
                comp-field |Color $ div
                  {} $ :style ui/column
                  input $ {}
                    :style $ merge ui/input $ {} (:font-family ui/font-code)
                    :value $ decode-map-as (app.schema/read-field form :color) 'String
                    :on-input $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp $ -> Unit
                        -> Unit
                      d! $ app.schema/LocalOp :states cursor $ assoc form :color (respo.core/event-value e)
                      , &unit
                  space-y 8
                  comp-color-picker $ fn (color)
                    app.schema/LocalOp :states cursor $ assoc form :color color
                space-y 16
                div
                  {} $ :style ui/row-parted
                  span $ {}
                  span ({})
                    if editing?
                      Some $ button $ {}
                        :style $ merge ui/button $ {} (:color :white)
                          :background-color $ hsl 10 50 70
                          :border $ hsl 10 50 60
                        :inner-text |Delete
                        :on-click $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/UiOp (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :state
                          .show delete-plugin
                            fn (op)
                              fn-type $ Fn schema/UiOp (-> Unit) (:features :io :state)
                              d! op
                              , &unit
                            fn ()
                              fn-type $ Fn (-> Unit) (:features :io :state)
                              d! $ app.schema/RemoteOp :router/change $ decode-map-as
                                {} $ :name :emotions
                                Map Tag app.schema/DataValue
                              d! $ app.schema/RemoteOp :emotion/remove-one $ decode-map-as (app.schema/read-field form :id) 'String
                              , &unit
                      , None
                    if editing?
                      Some $ space-x 8
                      , None
                    button $ {} (:style ui/button)
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/UiOp $ -> Unit
                          -> Unit
                        d! $ app.schema/RemoteOp :emotion/create-one $ decode-map-as form (Map Tag app.schema/DataValue)
                        d! $ app.schema/LocalOp :states cursor None
                        d! $ app.schema/RemoteOp :router/change $ decode-map-as
                          {} $ :name :emotions
                          Map Tag app.schema/DataValue
                        , &unit
                      :inner-text $ if editing? |Save |Create
                .render delete-plugin
          :schema $ quote $ Fn respo.schema/States schema/DataValue (-> respo.schema/Component) (:features :io :state)
        'default-colors $ %{} 'CodeEntry
          :code $ quote $ def default-colors
            [] |#ff9e96 |#e7e5e5 |#baf9c2 |#c6ded2 |#5facf6 |#c390e8 |#ffdd57 |#f79800 |#cf0027
          :schema $ quote $ List String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.emotion-form $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo.comp.space :refer $ space-x space-y
          respo.core :refer $ defcomp <> >> keyed-> keyed-element span div button input
          app.config :as config
          app.schema :as schema
          app.comp.kit :refer $ comp-field comp-title
          respo-alerts.core :refer $ use-confirm-with
    'app.comp.emotions $ %{} 'FileEntry
      :defs $ {}
        'comp-emotion $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-emotion (emotion on-click!)
            let
                bg $ match (app.schema/lookup-field emotion :color)
                  (:some c) (decode-map-as c 'String)
                  (:none) |transparent
                style $ merge ui/center $ {} (:background-color bg) (:display :inline-flex) (:padding "|0 16px") (:line-height |24px) (:height |24px) (:margin "|0 8px 8px 0") (:border-radius |8px) (:color :white)
                child $ match (app.schema/lookup-field emotion :text)
                  (:none)
                    span $ {}
                  (:some value)
                    <> $ decode-map-as value 'String
              match on-click!
                (:some handler)
                  div
                    {} (:style style) (:on-click handler)
                    , child
                (:none)
                  div
                    {} $ :style style
                    , child
          :schema $ quote $ Fn app.schema/DataValue
            Option $ Fn respo.schema/RespoEvent
              Fn app.schema/UiOp $ -> Unit
              -> Unit
            -> respo.schema/Component
        'comp-emotions-manager $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-emotions-manager (emotions)
            div
              {} $ :style $ {} (:padding "|8px 16px")
              div
                {} $ :style ui/row-middle
                <> |Emotions $ {} (:font-family ui/font-fancy) (:font-size 24)
                space-x 8
                a
                  {}
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn app.schema/UiOp $ -> Unit
                        -> Unit
                      d! $ app.schema/RemoteOp :router/change $ decode-map-as
                        {} (:name :edit-emotion) (:data None)
                        Map Tag app.schema/DataValue
                      , &unit
                    :style $ {} $ :font-size 16
                  comp-i :plus 16 $ hsl 200 80 80
              space-y 16
              div ({})
                list-> ({})
                  -> (app.schema/as-map emotions) (.to-list)
                    .map $ fn (pair)
                      let[] (k emotion) pair $ [] k $ comp-emotion emotion
                        Some $ fn (e d!)
                          d! $ app.schema/RemoteOp :router/change $ decode-map-as
                            {} (:name :edit-emotion)
                              :data $ app.schema/read-field emotion :id
                            Map Tag app.schema/DataValue
                          , &unit
              space-y 32
          :schema $ quote $ Fn app.schema/DataValue (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.emotions $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo.comp.space :refer $ space-x space-y
          respo.core :refer $ defcomp <> list-> span div button a
          app.config :as config
          feather.core :refer $ comp-i
    'app.comp.history $ %{} 'FileEntry
      :defs $ {}
        'DayjsHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DayjsHost
            .format $ Fn app.comp.history/DayjsHost String $ -> String
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'comp-history $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-history (states moods emotions)
            div
              {} $ :style $ merge ui/flex ui/column
                {} $ :overflow :auto
              div
                {} $ :style $ {} (:margin "|8px 0") (:padding "|8px 16px")
                comp-title |History
              keyed->
                {} $ :style $ merge ui/flex
                  {} (:width |100%) (:padding "|8px 16px")
                -> moods map-entries
                  .sort-by $ fn (entry)
                    negate $ decode-map-as
                      app.schema/read-field (:value entry) :time
                      , Number
                  .map $ fn (entry)
                    let
                        mood $ :value entry
                      keyed-component (:key entry)
                        comp-record
                          >>
                            decode-map-as states $ Map app.schema/DataValue app.schema/DataValue
                            decode-map-as (app.schema/read-field mood :id) String
                          , mood emotions
          :schema $ quote $ Fn T
            Map String $ Map Tag app.schema/DataValue
            Map String $ Map Tag app.schema/DataValue
            -> respo.schema/Component
            :generics T
            :features :io :state
        'comp-record $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-record (states mood emotions)
            let
                states $ decode-map-as states $ Map app.schema/DataValue app.schema/DataValue
                remove-plugin $ use-confirm-with (>> states :remove)
                  {} $ :text "|Sure to delete?"
                  fn (c s) (app.schema/LocalOp :states c s)
                call-dayjs $ js-cast dayjs $ Fn Number (-> app.comp.history/DayjsHost) (:features :js-ffi)
              div
                {} (:class-name |)
                  :style $ merge ui/column $ {}
                    :border-bottom $ str "|1px solid " $ hsl 0 0 90
                    :padding "|8px 0"
                div
                  {} $ :style ui/row-parted
                  div
                    {} $ :style ui/row-middle
                    comp-emotion
                      .unwrap-or
                        .and-then (app.schema/lookup-field mood :emotion-id)
                          fn (id)
                            get emotions $ decode-map-as id String
                        {}
                      , None
                    comp-hint $ .format
                      call-dayjs $ decode-map-as (app.schema/read-field mood :time) 'Number
                      , "|MM-DD HH:mm"
                  span
                    {} $ :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn app.schema/UiOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      .show remove-plugin
                        fn (op)
                          fn-type $ Fn app.schema/UiOp (-> Unit) (:features :io :state)
                          d! op
                          , &unit
                        fn ()
                          fn-type $ Fn (-> Unit) (:features :io :state)
                          d! $ app.schema/RemoteOp :mood/remove-one $ decode-map-as (app.schema/read-field mood :id) 'String
                          , &unit
                    comp-i :x 14 $ hsl 0 0 80
                div $ {}
                  :inner-text $ decode-map-as (app.schema/read-field mood :text) 'String
                  :style $ merge ui/flex $ {} (:word-break :break-all)
          :schema $ quote $ Fn T (Map Tag app.schema/DataValue)
            Map String $ Map Tag app.schema/DataValue
            -> respo.schema/Component
            :generics T
            :features :io :js-ffi :state
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.history $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo.comp.space :refer $ =<
          respo.core :refer $ defcomp >> <> keyed-> keyed-component span div a
          app.config :as config
          app.comp.kit :refer $ comp-title
          app.comp.emotions :refer $ comp-emotion
          |dayjs :default dayjs
          app.comp.kit :refer $ comp-hint
          feather.core :refer $ comp-icon comp-i
          respo-alerts.core :refer $ use-confirm-with
    'app.comp.kit $ %{} 'FileEntry
      :defs $ {}
        'comp-field $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-field (label child)
            div
              {} $ :style $ merge ui/row
                {} $ :margin-bottom 16
              div
                {} $ :style $ {} (:width 64)
                <> label
              , child
          :schema $ quote $ Fn String respo.schema/NodeValue (-> respo.schema/Component)
        'comp-hint $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-hint (text)
            <> text $ {} $ :color (hsl 0 0 80)
          :schema $ quote $ Fn String (-> respo.schema/Component)
        'comp-title $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-title (text)
            <> text $ {} (:font-family ui/font-fancy) (:font-size 24)
              :color $ hsl 0 0 60
          :schema $ quote $ Fn String (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.kit $ :require
          respo-ui.core :refer $ hsl
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> <> span div button
          respo.comp.space :refer $ =<
          app.config :as config
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'comp-login $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-login (states)
            let
                cursor $ decode-map-as (app.schema/read-field states :cursor) (List respo.schema/CoordKey)
                state $ decode-map-as
                  .unwrap-or (app.schema/lookup-field states :data) initial-state
                  Map Tag String
                username $ .unwrap-or (get state :username) |
                password $ .unwrap-or (get state :password) |
              div
                {} $ :style $ merge ui/flex ui/center
                div ({})
                  div
                    {} $ :style $ {}
                    div ({})
                      input $ {} (:placeholder |Username) (:value username) (:style ui/input)
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/UiOp $ -> Unit
                            -> Unit
                          d! $ app.schema/LocalOp :states cursor $ assoc state :username (respo.core/event-value e)
                          , &unit
                    space-y 8
                    div ({})
                      input $ {} (:placeholder |Password) (:value password) (:style ui/input)
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/UiOp $ -> Unit
                            -> Unit
                          d! $ app.schema/LocalOp :states cursor $ assoc state :password (respo.core/event-value e)
                          , &unit
                  space-y 8
                  div
                    {} $ :style $ {} (:text-align :right)
                    span $ {} (:inner-text "|Sign up")
                      :style $ merge ui/link
                      :on-click $ on-submit username password true
                    space-x 8
                    span $ {} (:inner-text "|Log in")
                      :style $ merge ui/link
                      :on-click $ on-submit username password false
          :schema $ quote $ Fn (Map Tag schema/DataValue) (-> respo.schema/Component)
        'initial-state $ %{} 'CodeEntry
          :code $ quote $ def initial-state
            {} (:username |) (:password |)
          :schema $ quote $ Map Tag String
        'on-submit $ %{} 'CodeEntry
          :code $ quote $ defn on-submit (username password signup?)
            fn (e dispatch!)
              dispatch! $ if signup?
                app.schema/RemoteOp :user/sign-up $ app.schema/Credentials :username username :password password
                app.schema/RemoteOp :user/log-in $ app.schema/Credentials :username username :password password
              let
                  storage-key $ match (get config/site :storage-key)
                    (:some k) (decode-map-as k 'String)
                    (:none) (raise "|Missing storage-key")
                js/localStorage.setItem storage-key $ format-cirru-edn $ [] username password
              , &unit
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn schema/UiOp $ -> Unit
              -> Unit
              :features :js-ffi
            :features :js-ffi
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.login $ :require
          respo.core :refer $ defcomp <> div input button span
          respo.comp.space :refer $ space-x space-y
          respo.comp.inspect :refer $ comp-inspect
          respo-ui.core :as ui
          app.schema :as schema
          app.config :as config
    'app.comp.navigation $ %{} 'FileEntry
      :defs $ {} $ 'comp-navigation
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-navigation (logged-in? count-members)
            div
              {} $ :style $ merge ui/row-center
                {} (:height 48) (:justify-content :space-between) (:padding "|0 16px") (:font-size 16)
                  :border-bottom $ str "|1px solid " $ hsl 0 0 0
                  :font-family ui/font-fancy
              div
                {}
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/UiOp $ -> Unit
                      -> Unit
                    d! $ app.schema/RemoteOp :router/change $ decode-map-as
                      {} $ :name :home
                      Map Tag app.schema/DataValue
                    , &unit
                  :style $ {} $ :cursor :pointer
                <> $ decode-map-as (app.schema/read-field config/site :title) 'String
              div
                {}
                  :style $ {} $ :cursor |pointer
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn app.schema/UiOp $ -> Unit
                      -> Unit
                    d! $ app.schema/RemoteOp :router/change $ decode-map-as
                      {} $ :name :profile
                      Map Tag app.schema/DataValue
                    , &unit
                <> $ if logged-in? |Me |Guest
                space-x 8
                <> $ str count-members
          :schema $ quote $ Fn Bool Number (-> respo.schema/Component)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.navigation $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo.comp.space :refer $ space-x
          respo.core :refer $ defcomp <> span div
          app.config :as config
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {} $ 'comp-profile
        %{} 'CodeEntry
          :code $ quote $ defcomp comp-profile (user members)
            div
              {} $ :style $ merge ui/flex
                {} $ :padding 16
              div
                {} $ :style $ {} (:font-family ui/font-fancy) (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ decode-map-as (app.schema/read-field user :name) 'String
              space-y 16
              div
                {} $ :style ui/row
                <> |Members:
                space-x 8
                list->
                  {} $ :style ui/row
                  ->
                    decode-map-as members $ Map app.schema/DataValue app.schema/DataValue
                    .to-list
                    .map $ fn (pair)
                      let[] (k username) pair $ [] k $ div
                        {} $ :style $ {} (:padding "|0 8px")
                          :border $ str "|1px solid " $ hsl 0 0 80
                          :border-radius |16px
                          :margin "|0 4px"
                        match username
                          (Option _)
                            span $ {}
                          _ $ <> $ decode-map-as username 'String
              space-y 48
              div ({})
                button
                  {}
                    :style $ merge ui/button
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp $ -> Unit
                        -> Unit
                        :features :js-ffi
                      js-ffi.browser/location-replace! $ str
                        :origin $ js-ffi.browser/location-snapshot
                        , |?time= $ js-ffi.shared/now-ms
                      , &unit
                  <> |Refresh
                space-x 16
                button
                  {}
                    :style $ merge ui/button $ {} (:color :red) (:border-color :red)
                    :on-click $ fn (e dispatch!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/UiOp $ -> Unit
                        -> Unit
                        :features :js-ffi
                      dispatch! $ app.schema/RemoteOp :user/log-out
                      let
                          storage-key $ match (get config/site :storage-key)
                            (:some k) (decode-map-as k 'String)
                            (:none) (raise "|Missing storage-key")
                        js-ffi.browser/storage-remove! storage-key
                      , &unit
                  <> "|Log out"
          :schema $ quote $ Fn schema/DataValue schema/DataValue (-> respo.schema/Component) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.profile $ :require
          respo-ui.core :refer $ hsl
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> <> span div button
          respo.comp.space :refer $ space-x space-y
          app.config :as config
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'dev? $ %{} 'CodeEntry
          :code $ quote $ def dev?
            = |dev $ -> (get-env |mode) (.unwrap-or |release)
          :schema $ quote Bool
        'site $ %{} 'CodeEntry
          :code $ quote $ def site
            {} (:port 11011) (:title |Pumila) (:icon |http://cdn-tc.tiye.me/logo/pumila.png) (:storage-key |pumila) (:storage-file |storage.cirru) (:theme |#6EBAEE)
          :schema $ quote $ Map Tag app.schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.config
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ConnectionOp $ %{} 'CodeEntry
          :code $ quote $ defenum ConnectionOp (:session/connect) (:session/disconnect)
          :schema $ quote EnumDef
        'Credentials $ %{} 'CodeEntry
          :code $ quote $ defstruct Credentials (:username String) (:password String)
          :schema $ quote StructDef
        'DataValue $ %{} 'CodeEntry
          :code $ quote $ defunion DataValue Bool Number String Tag (Option app.schema/DataValue) (List app.schema/DataValue) (Map app.schema/DataValue app.schema/DataValue)
          :schema $ quote UnionDef
        'LocalOp $ %{} 'CodeEntry
          :code $ quote $ defenum LocalOp
            :states (List respo.schema/CoordKey) app.schema/DataValue
            :effect/connect
          :schema $ quote EnumDef
        'RemoteOp $ %{} 'CodeEntry
          :code $ quote $ defenum RemoteOp (:session/remove-message String) (:user/log-in app.schema/Credentials) (:user/sign-up app.schema/Credentials) (:user/log-out)
            :router/change $ Map Tag app.schema/DataValue
            :emotion/create-one $ Map Tag app.schema/DataValue
            :emotion/remove-one String
            :mood/create-one $ Map Tag app.schema/DataValue
            :mood/remove-one String
          :schema $ quote EnumDef
        'RemoteWireOp $ %{} 'CodeEntry
          :code $ quote $ defenum RemoteWireOp
            :session/remove-message $ Map Tag String
            :user/log-in $ List String
            :user/sign-up $ List String
            :user/log-out
            :router/change $ Map Tag app.schema/DataValue
            :emotion/create-one $ Map Tag app.schema/DataValue
            :emotion/remove-one String
            :mood/create-one $ Map Tag app.schema/DataValue
            :mood/remove-one String
          :schema $ quote EnumDef
        'ScoreInput $ %{} 'CodeEntry
          :code $ quote $ defunion ScoreInput Number String
          :schema $ quote UnionDef
        'ServerOp $ %{} 'CodeEntry
          :code $ quote $ defunion ServerOp app.schema/RemoteOp app.schema/ConnectionOp
          :schema $ quote UnionDef
        'UiOp $ %{} 'CodeEntry
          :code $ quote $ defunion UiOp app.schema/LocalOp app.schema/RemoteOp
          :schema $ quote UnionDef
        'apply-server-patch $ %{} 'CodeEntry
          :code $ quote $ defn apply-server-patch (store changes)
            let
                previous $ match store
                  (:some s) (data-value->twig-val s)
                  (:none) (edn-diff/TwigVal :nil)
              match (edn-diff/try-patch-twig-val previous changes)
                (:err err)
                  raise $ str "|Patch failed: " $ edn-diff/twig-patch-error-message err
                (:ok next-twig)
                  match next-twig
                    (:nil) None
                    _ $ Some $ twig-val->tag-map next-twig
          :schema $ quote $ Fn
            Option $ Map Tag DataValue
            List edn-diff/TwigChange
            -> $ Option $ Map Tag DataValue
        'as-map $ %{} 'CodeEntry
          :code $ quote $ defn as-map (value)
            decode-map-as value $ Map app.schema/DataValue app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ Map DataValue DataValue
            :generics Input
        'as-map-option $ %{} 'CodeEntry
          :code $ quote $ defn as-map-option (value)
            let
                v $ decode-map-as value 'app.schema/DataValue
              match v
                (Option inner)
                  .map inner $ fn (item)
                    decode-map-as item $ Map Tag app.schema/DataValue
                _ $ Some $ decode-map-as v (Map Tag app.schema/DataValue)
          :schema $ quote $ Fn Input
            -> $ Option $ Map Tag DataValue
            :generics Input
        'as-score $ %{} 'CodeEntry
          :code $ quote $ defn as-score (value)
            match (try-decode-map-as value app.schema/ScoreInput)
              (:ok input)
                match input
                  (Number score) score
                  (String text)
                    match (parse-float text)
                      (:ok score) score
                      (:err message)
                        raise $ str "|Invalid emotion score: " message
              (:err _) (raise "|Emotion score must be Number or numeric String")
          :schema $ quote $ Fn T (-> Number) (:generics T)
          :tests $ []
            %{} 'TestEntry (:name |legacy-score-boundary)
              :code $ quote $ do
                assert= 0 $ as-score 0
                assert= 12.5 $ as-score |12.5
            %{} 'TestEntry (:expect-trap "|Invalid emotion score: ") (:name |legacy-score-boundary-empty-traps)
              :code $ quote $ as-score |
            %{} 'TestEntry (:expect-trap "|Invalid emotion score: not-a-score") (:name |legacy-score-boundary-invalid-traps)
              :code $ quote $ as-score |not-a-score
        'as-string-map $ %{} 'CodeEntry
          :code $ quote $ defn as-string-map (value)
            decode-map-as value $ Map String app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ Map String DataValue
            :generics Input
        'as-style $ %{} 'CodeEntry
          :code $ quote $ defn as-style (value)
            decode-map-as value $ Map Tag app.schema/DataValue
          :schema $ quote $ Fn Input
            -> $ Map Tag DataValue
            :generics Input
        'assoc-path $ %{} 'CodeEntry
          :code $ quote $ defn assoc-path (m path value)
            update-path m path $ fn (_) value
          :schema $ quote $ Fn DataValue (List DataValue) DataValue (-> DataValue)
        'data-value->twig-key $ %{} 'CodeEntry
          :code $ quote $ defn data-value->twig-key (k)
            match k
              (Tag t)
                edn-diff/TwigKey :tag $ to-string t
              (String s) (edn-diff/TwigKey :string s)
              (Number n) (edn-diff/TwigKey :number n)
              _ $ edn-diff/TwigKey :string $ format-cirru-edn k
          :schema $ quote $ Fn DataValue (-> edn-diff/TwigKey)
        'data-value->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn data-value->twig-val (v)
            match v
              (Bool b) (edn-diff/TwigVal :bool b)
              (Number n) (edn-diff/TwigVal :number n)
              (String s) (edn-diff/TwigVal :string s)
              (Tag t)
                edn-diff/TwigVal :tag $ to-string t
              (Option opt)
                match opt
                  (:none) (edn-diff/TwigVal :nil)
                  (:some inner)
                    let
                        converted $ data-value->twig-val inner
                      , converted
              (List items)
                edn-diff/TwigVal :list $ map items data-value->twig-val
              (Map m)
                edn-diff/TwigVal :map $ map (.to-list m)
                  fn (pair)
                    fn-type $ Fn (Tuple DataValue DataValue) (-> edn-diff/TwigEntry)
                    let[] (k val) pair $ edn-diff/TwigEntry :key (data-value->twig-key k) :val $ data-value->twig-val val
          :schema $ quote $ Fn DataValue (-> edn-diff/TwigVal)
        'database $ %{} 'CodeEntry
          :code $ quote $ def database
            {}
              :sessions $ do session $ {}
              :users $ do user $ {}
          :schema $ quote $ Map Tag DataValue
        'decode-credentials $ %{} 'CodeEntry
          :code $ quote $ defn decode-credentials (raw)
            let
                items $ decode-map-as raw $ List app.schema/DataValue
              match (.get items 0)
                (:some raw-u)
                  match (.get items 1)
                    (:some raw-p)
                      Credentials :username (decode-map-as raw-u 'String) :password $ decode-map-as raw-p 'String
                    (:none) (raise "|Expected 2-element credentials list")
                (:none) (raise "|Expected 2-element credentials list")
          :schema $ quote $ Fn Input (-> Credentials) (:generics Input)
        'decode-patch-message $ %{} 'CodeEntry
          :code $ quote $ defn decode-patch-message (message)
            match message
              (:list items)
                if
                  &= 2 $ .len items
                  match (.get items 0)
                    (:some head)
                      match head
                        (:tag kind)
                          if (= kind |patch)
                            match (.get items 1)
                              (:some payload)
                                match payload
                                  (:list raw-changes) (edn-diff/edn->twig-changes raw-changes)
                                  _ $ Result :err "|Expected patch changes list"
                              (:none) (Result :err "|Expected patch changes list")
                            Result :err "|Expected :patch message"
                        _ $ Result :err "|Expected :patch tag"
                    (:none) (Result :err "|Expected 2-element patch frame")
                  Result :err "|Expected 2-element patch frame"
              _ $ Result :err "|Expected list frame"
          :schema $ quote $ Fn EdnValue
            -> $ Result (List edn-diff/TwigChange) String
        'decode-server-op $ %{} 'CodeEntry
          :code $ quote $ defn decode-server-op (message)
            match message
              (:session/connect) (app.schema/ConnectionOp :session/connect)
              (:session/disconnect) (app.schema/ConnectionOp :session/disconnect)
              (:session/remove-message value)
                app.schema/RemoteOp :session/remove-message $ decode-map-as
                  read-field
                    decode-map-as value $ Map Tag app.schema/DataValue
                    , :id
                  , 'String
              (:user/log-in value)
                app.schema/RemoteOp :user/log-in $ decode-credentials value
              (:user/sign-up value)
                app.schema/RemoteOp :user/sign-up $ decode-credentials value
              (:user/log-out _) (app.schema/RemoteOp :user/log-out)
              (:router/change value)
                app.schema/RemoteOp :router/change $ decode-map-as value $ Map Tag app.schema/DataValue
              (:emotion/create-one value)
                app.schema/RemoteOp :emotion/create-one $ decode-map-as value $ Map Tag app.schema/DataValue
              (:emotion/remove-one value)
                app.schema/RemoteOp :emotion/remove-one $ decode-map-as value 'String
              (:mood/create-one value)
                app.schema/RemoteOp :mood/create-one $ decode-map-as value $ Map Tag app.schema/DataValue
              (:mood/remove-one value)
                app.schema/RemoteOp :mood/remove-one $ decode-map-as value 'String
              _ $ raise "|Unknown Pumila wire operation"
          :schema $ quote $ Fn Input (-> ServerOp) (:generics Input) (:open :decode)
        'edit-route-data $ %{} 'CodeEntry
          :code $ quote $ defn edit-route-data (router)
            match (lookup-field router :data)
              (:none) emotion
              (:some raw)
                decode-map-as raw $ Map Tag app.schema/DataValue
          :schema $ quote $ Fn DataValue
            -> $ Map Tag DataValue
        'edn->data-value $ %{} 'CodeEntry
          :code $ quote $ defn edn->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:symbol s) s
              (:list items) (map items edn->data-value)
              (:set items)
                map (.to-list items) edn->data-value
              (:map entries)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    let[] (k val) pair $ assoc acc (edn->data-value k) (edn->data-value val)
          :schema $ quote $ Fn EdnValue (-> DataValue)
        'edn->tag-map $ %{} 'CodeEntry
          :code $ quote $ defn edn->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl (.to-list entries) init $ fn (acc pair)
                    let[] (k val) pair $ match k
                      (:tag t)
                        assoc acc (to-tag t) (edn->data-value val)
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :schema $ quote $ Fn EdnValue
            -> $ Map Tag DataValue
        'edn-op-head-name $ %{} 'CodeEntry
          :code $ quote $ defn edn-op-head-name (head)
            match head
              (:tag kind) (Some kind)
              (:symbol kind) (Some kind)
              _ None
          :schema $ quote $ Fn EdnValue
            -> $ Option String
        'emotion $ %{} 'CodeEntry
          :code $ quote $ def emotion
            {} (:id None) (:text |) (:score 0)
              :color $ hsl 0 0 90
          :schema $ quote $ Map Tag DataValue
        'lookup-field $ %{} 'CodeEntry
          :code $ quote $ defn lookup-field (value field)
            match value
              (Map m)
                match (get m field)
                  (:none) None
                  (:some item)
                    match item
                      (Option inner) inner
                      _ $ Some item
              _ None
          :schema $ quote $ Fn DataValue Tag
            -> $ Option DataValue
        'lookup-path $ %{} 'CodeEntry
          :doc "|Retain the legacy wire Option for edit routes and distinguish missing data from a malformed path."
          :code $ quote $ defn lookup-path (value path)
            foldl path (Some value)
              fn (acc key)
                fn-type $ Fn (Option DataValue) DataValue $ -> (Option DataValue)
                match acc
                  (:none) None
                  (:some current)
                    match current
                      (Map m)
                        match (get m key)
                          (:none) None
                          (:some item)
                            match item
                              (Option inner) inner
                              _ $ Some item
                      _ None
          :schema $ quote $ Fn DataValue (List DataValue)
            -> $ Option DataValue
        'mood $ %{} 'CodeEntry
          :code $ quote $ def mood
            {} (:id None) (:emotion-id None) (:text |) (:time None)
          :schema $ quote $ Map Tag DataValue
        'normalize-wire-op-text $ %{} 'CodeEntry
          :code $ quote $ defn normalize-wire-op-text (raw)
            match (wss-wire/normalize-wire-op-text raw)
              (:ok normalized) normalized
              (:err _) (trim raw)
          :schema $ quote $ Fn String (-> String)
        'notification $ %{} 'CodeEntry
          :code $ quote $ def notification
            {} (:id None) (:kind None) (:text None)
          :schema $ quote $ Map Tag DataValue
        'parse-patch-frame $ %{} 'CodeEntry
          :code $ quote $ defn parse-patch-frame (text)
            match (edn:parse text)
              (:ok edn) (decode-patch-message edn)
              (:err detail) (Result :err detail)
          :schema $ quote $ Fn String
            -> $ Result (List edn-diff/TwigChange) String
        'parse-server-op $ %{} 'CodeEntry
          :code $ quote $ defn parse-server-op (text)
            match
              edn:parse $ normalize-wire-op-text text
              (:err detail)
                raise $ str "|Invalid wire op: " detail
              (:ok edn)
                match edn
                  (:list items)
                    match (.get items 0)
                      (:none) (raise "|Expected non-empty operation list")
                      (:some head)
                        match (edn-op-head-name head)
                          (:some kind)
                            let
                                payload $ match (.get items 1)
                                  (:some raw-payload) (edn->data-value raw-payload)
                                  (:none) None
                              match kind
                                |session/connect $ app.schema/ConnectionOp :session/connect
                                |session/disconnect $ app.schema/ConnectionOp :session/disconnect
                                |session/remove-message $ app.schema/RemoteOp :session/remove-message $ decode-map-as
                                  read-field (as-style payload) :id
                                  , 'String
                                |user/log-in $ app.schema/RemoteOp :user/log-in $ decode-credentials payload
                                |user/sign-up $ app.schema/RemoteOp :user/sign-up $ decode-credentials payload
                                |user/log-out $ app.schema/RemoteOp :user/log-out
                                |router/change $ app.schema/RemoteOp :router/change $ as-style payload
                                |emotion/create-one $ app.schema/RemoteOp :emotion/create-one $ as-style payload
                                |emotion/remove-one $ app.schema/RemoteOp :emotion/remove-one $ decode-map-as payload 'String
                                |mood/create-one $ app.schema/RemoteOp :mood/create-one $ as-style payload
                                |mood/remove-one $ app.schema/RemoteOp :mood/remove-one $ decode-map-as payload 'String
                                _ $ raise $ str "|Unknown Pumila wire operation: " kind
                          _ $ raise "|Expected operation tag"
                  _ $ raise "|Expected an operation list"
          :schema $ quote $ Fn String (-> ServerOp)
          :tests $ [] $ %{} 'TestEntry (:name |wire-frame-and-nominal-roundtrip)
            :code $ quote $ let
                creds $ app.schema/Credentials :username |alice :password |secret
                login-op $ app.schema/RemoteOp :user/log-in creds
                signup-op $ app.schema/RemoteOp :user/sign-up creds
                logout-op $ app.schema/RemoteOp :user/log-out
                dismiss-op $ app.schema/RemoteOp :session/remove-message |msg-1
              assert= login-op $ app.schema/parse-server-op $ format-cirru-edn (app.schema/remote-op-to-wire-frame login-op)
              assert= login-op $ app.schema/parse-server-op $ format-cirru-edn (app.schema/remote-op-to-wire login-op)
              assert= signup-op $ app.schema/parse-server-op $ format-cirru-edn (app.schema/remote-op-to-wire-frame signup-op)
              assert= signup-op $ app.schema/parse-server-op $ format-cirru-edn (app.schema/remote-op-to-wire signup-op)
              assert= logout-op $ app.schema/parse-server-op $ format-cirru-edn (app.schema/remote-op-to-wire-frame logout-op)
              assert= logout-op $ app.schema/parse-server-op $ format-cirru-edn (app.schema/remote-op-to-wire logout-op)
              assert= logout-op $ app.schema/parse-server-op "|%:: 'RemoteWireOp 'user/log-out &unit"
              assert= dismiss-op $ app.schema/parse-server-op $ format-cirru-edn (app.schema/remote-op-to-wire-frame dismiss-op)
              assert= dismiss-op $ app.schema/parse-server-op $ format-cirru-edn (app.schema/remote-op-to-wire dismiss-op)
        'read-field $ %{} 'CodeEntry
          :code $ quote $ defn read-field (value field)
            match (lookup-field value field)
              (:some v) v
              (:none)
                raise $ str "|Missing field: " field
          :schema $ quote $ Fn DataValue Tag (-> DataValue)
        'remote-op-to-wire $ %{} 'CodeEntry
          :code $ quote $ defn remote-op-to-wire (op)
            match op
              (:session/remove-message id)
                RemoteWireOp :session/remove-message $ {} $ :id id
              (:user/log-in credentials)
                RemoteWireOp :user/log-in $ [] (:username credentials) (:password credentials)
              (:user/sign-up credentials)
                RemoteWireOp :user/sign-up $ [] (:username credentials) (:password credentials)
              (:user/log-out) (RemoteWireOp :user/log-out)
              (:router/change value) (RemoteWireOp :router/change value)
              (:emotion/create-one value) (RemoteWireOp :emotion/create-one value)
              (:emotion/remove-one value) (RemoteWireOp :emotion/remove-one value)
              (:mood/create-one value) (RemoteWireOp :mood/create-one value)
              (:mood/remove-one value) (RemoteWireOp :mood/remove-one value)
          :schema $ quote $ Fn RemoteOp (-> RemoteWireOp)
        'remote-op-to-wire-frame $ %{} 'CodeEntry
          :code $ quote $ defn remote-op-to-wire-frame (op)
            let
                empty-wire $ assert-type ([]) (List DataValue)
              match op
                (:session/remove-message id)
                  -> empty-wire (conj :session/remove-message)
                    conj $ {} $ :id id
                (:user/log-in credentials)
                  -> empty-wire (conj :user/log-in)
                    conj $ [] (:username credentials) (:password credentials)
                (:user/sign-up credentials)
                  -> empty-wire (conj :user/sign-up)
                    conj $ [] (:username credentials) (:password credentials)
                (:user/log-out) (conj empty-wire :user/log-out)
                (:router/change value)
                  -> empty-wire (conj :router/change) (conj value)
                (:emotion/create-one value)
                  -> empty-wire (conj :emotion/create-one) (conj value)
                (:emotion/remove-one value)
                  -> empty-wire (conj :emotion/remove-one) (conj value)
                (:mood/create-one value)
                  -> empty-wire (conj :mood/create-one) (conj value)
                (:mood/remove-one value)
                  -> empty-wire (conj :mood/remove-one) (conj value)
          :schema $ quote $ Fn RemoteOp
            -> $ List DataValue
        'router $ %{} 'CodeEntry
          :code $ quote $ def router
            {} (:name None) (:title None)
              :data $ {}
              :router None
          :schema $ quote $ Map Tag DataValue
        'session $ %{} 'CodeEntry
          :code $ quote $ def session
            {} (:user-id None) (:id None) (:nickname None)
              :router $ do router $ {} (:name :home) (:data None) (:router None)
              :messages $ {}
          :schema $ quote $ Map Tag DataValue
        'twig-key->data-value $ %{} 'CodeEntry
          :code $ quote $ defn twig-key->data-value (k)
            match k
              (:tag t) (to-tag t)
              (:string s) s
              (:number n) n
          :schema $ quote $ Fn edn-diff/TwigKey (-> DataValue)
        'twig-val->data-value $ %{} 'CodeEntry
          :code $ quote $ defn twig-val->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:list items) (map items twig-val->data-value)
              (:map entries)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl entries init $ fn (acc entry)
                    assoc acc
                      twig-key->data-value $ :key entry
                      twig-val->data-value $ :val entry
          :schema $ quote $ Fn edn-diff/TwigVal (-> DataValue)
        'twig-val->tag-map $ %{} 'CodeEntry
          :code $ quote $ defn twig-val->tag-map (v)
            match v
              (:map entries)
                let
                    init $ assert-type ({}) (Map Tag DataValue)
                  foldl entries init $ fn (acc entry)
                    match (:key entry)
                      (:tag t)
                        assoc acc (to-tag t)
                          twig-val->data-value $ :val entry
                      _ acc
              _ $ assert-type ({}) (Map Tag DataValue)
          :schema $ quote $ Fn edn-diff/TwigVal
            -> $ Map Tag DataValue
        'update-path $ %{} 'CodeEntry
          :code $ quote $ defn update-path (m path f)
            match (destruct-list path)
              (:none)
                f $ Some m
              (:some k rest-path)
                let
                    cur $ match m
                      (Map inner) (get inner k)
                      _ None
                    next-val $ if (empty? rest-path) (f cur)
                      let
                          child $ .unwrap-or cur $ assert-type ({}) (Map DataValue DataValue)
                        update-path child rest-path f
                  match m
                    (Map inner) (assoc inner k next-val)
                    _ $ assoc
                      assert-type ({}) (Map DataValue DataValue)
                      , k next-val
          :schema $ quote $ Fn DataValue (List DataValue)
            Fn (Option DataValue) (-> DataValue)
            -> DataValue
        'user $ %{} 'CodeEntry
          :code $ quote $ def user
            {} (:name None) (:id None) (:nickname None) (:avatar None) (:password None)
              :moods $ do mood $ {}
              :emotions $ do emotion $ {}
          :schema $ quote $ Map Tag DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.schema $ :require
          respo.util.format :refer $ hsl
          recollect.edn-diff :as edn-diff
          wss.wire :as wss-wire
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry
          :code $ quote $ defref *client-caches ({})
          :schema $ quote $ Ref (Map Number recollect.edn-diff/TwigVal)
        '*initial-db $ %{} 'CodeEntry
          :code $ quote $ defref *initial-db
            if
              path-exists? $ dbg storage-file
              do (println "|Found local EDN data")
                merge schema/database $ parse-database $ read-file storage-file
              do (println "|Found no data") schema/database
          :schema $ quote $ Ref (Map Tag schema/DataValue)
        '*reader-reel $ %{} 'CodeEntry
          :code $ quote $ defref *reader-reel @*reel
          :schema $ quote $ Ref
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
        '*reel $ %{} 'CodeEntry
          :code $ quote $ defref *reel
            cumulo-reel.core/ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :schema $ quote $ Ref
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
        'as-change-list $ %{} 'CodeEntry
          :code $ quote $ defn as-change-list (value)
            match (recollect.edn-diff/edn->twig-changes value)
              (:ok changes) changes
              (:err detail)
                raise $ str "|Invalid twig changes: " detail
          :schema $ quote $ Fn (List EdnValue)
            -> $ List recollect.edn-diff/TwigChange
          :tests $ [] $ %{} 'TestEntry (:name |wire-patch-roundtrip)
            :code $ quote $ let
                before $ assert-type
                  {} (:count 1)
                    :nested $ {} $ :text |before
                  Map Tag schema/DataValue
                after $ assert-type
                  {} (:count 2)
                    :nested $ {} $ :text |after
                    :extra |kept
                  Map Tag schema/DataValue
                before-twig $ app.schema/data-value->twig-val before
                after-twig $ app.schema/data-value->twig-val after
                initial-wire $ .unwrap $ diff-client-twig None before-twig
                wire $ .unwrap $ diff-client-twig (Some before-twig) after-twig
              match
                .unwrap $ edn:parse initial-wire
                (:list items)
                  match
                    .unwrap $ .get items 1
                    (:list raw)
                      assert= (Some before)
                        app.schema/apply-server-patch None $ as-change-list raw
                    _ $ raise "|Expected initial patch changes list"
                _ $ raise "|Expected initial patch wire message"
              match
                .unwrap $ edn:parse wire
                (:list items)
                  match
                    .unwrap $ .get items 1
                    (:list raw)
                      assert= (Some after)
                        app.schema/apply-server-patch (Some before) (as-change-list raw)
                    _ $ raise "|Expected patch changes list"
                _ $ raise "|Expected patch wire message"
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op sid)
            let
                op-id $ to-string $ generate-id!
                op-time $ calcit.std.date/get-timestamp $ get-time!
              if config/dev? $ println |Dispatch!
                match op
                  (app.schema/ConnectionOp event) (nth event 0)
                  (app.schema/RemoteOp action) (nth action 0)
                , sid
              reset! *reel $ reel-reducer @*reel updater op sid op-id op-time config/dev?
              , &unit
          :schema $ quote $ Fn schema/ServerOp Number (-> Unit) (:features :io :state)
        'get-backup-path! $ %{} 'CodeEntry
          :code $ quote $ defn get-backup-path! ()
            let
                now $ calcit.std.date/extract-time $ get-time!
              join-path $ [] calcit-dirname |backups
                str $ .unwrap-or (get now :month) 0
                str
                  .unwrap-or (get now :day) 0
                  , |-snapshot.cirru
          :schema $ quote $ Fn (-> String)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            let
                p? $ get-env |port
                port $ .fold p?
                  fn () $ .unwrap-or
                    decode-map-as (get config/site :port) (Option Number)
                    , 11011
                  fn (raw)
                    (parse-float raw) .unwrap-or $ .unwrap-or
                      decode-map-as (get config/site :port) (Option Number)
                      , 11011
              run-server! port
              println $ str "|Server started on port:" port
            ; "|init it before doing multi-threading"
            identity @*reader-reel
            set-interval 200 $ fn () (render-loop!) &unit
            set-interval 600000 $ fn () (persist-db!) &unit
            on-control-c on-exit!
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-exit! $ %{} 'CodeEntry
          :code $ quote $ defn on-exit! () (persist-db!) (; println "|exit code is...") (quit! 0)
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'parse-database $ %{} 'CodeEntry
          :code $ quote $ defn parse-database (content)
            match (edn:parse content)
              (:ok edn) (schema/edn->tag-map edn)
              (:err detail)
                raise $ str "|Failed to parse database: " detail
          :schema $ quote $ Fn String
            -> $ Map Tag schema/DataValue
        'persist-db! $ %{} 'CodeEntry
          :code $ quote $ defn persist-db! ()
            let
                file-content $ format-cirru-edn $ assoc (:db @*reel) :sessions ({})
                storage-path storage-file
                backup-path $ get-backup-path!
              check-write-file! storage-path file-content
              check-write-file! backup-path file-content
          :schema $ quote $ Fn (-> Bool) (:features :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () (println "|Code updated..")
            if (not config/dev?) (raise "|reloading only happens in dev mode")
            reset! *reader-reel @*reel
            sync-clients! @*reader-reel
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              sync-clients! @*reader-reel
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'run-server! $ %{} 'CodeEntry
          :code $ quote $ defn run-server! (port)
            wss-serve! (&{} :port port)
              fn (data)
                match data
                  (:connect sid)
                    do
                      dispatch! (app.schema/ConnectionOp :session/connect) sid
                      println "|New client."
                  (:message sid msg)
                    dispatch! (schema/parse-server-op msg) sid
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (app.schema/ConnectionOp :session/disconnect) sid
                  _ $ println "|unknown data:" data
                , &unit
          :schema $ quote $ Fn Number (-> FfiTask) (:features :io :state)
        'storage-file $ %{} 'CodeEntry
          :code $ quote $ def storage-file
            let
                filename $ decode-map-as
                  .unwrap-or (get config/site :storage-file) |storage.cirru
                  , 'String
              if (empty? calcit-dirname) (str calcit-dirname filename) (str calcit-dirname |/ filename)
          :schema $ quote String
        'sync-clients! $ %{} 'CodeEntry
          :code $ quote $ defn sync-clients! (reel)
            wss-each! $ fn (sid)
              let
                  db $ :db reel
                  reel-length $ .len $ :records reel
                  session $ .unwrap-or
                    schema/lookup-path db $ [] :sessions sid
                    , schema/session
                  new-store $ twig-container db session reel-length
                  next-twig $ schema/data-value->twig-val new-store
                  frame? $ diff-client-twig (get @*client-caches sid) next-twig
                match frame?
                  (:some frame)
                    do (wss-send! sid frame) (swap! *client-caches assoc sid next-twig)
                  (:none) &unit
              , &unit
          :schema $ quote $ Fn
            cumulo-reel.core/ReelState $ Map Tag schema/DataValue
            -> Unit
            :features :io :state
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.server $ :require (app.schema :as schema)
          app.updater :refer $ updater
          cumulo-reel.core :refer $ reel-reducer refresh-reel
          app.config :as config
          app.twig.container :refer $ twig-container
          wss.core :refer $ wss-serve! wss-send! wss-each!
          app.$meta :refer $ calcit-dirname
          calcit.std.fs :refer $ path-exists? check-write-file!
          calcit.std.time :refer $ set-interval
          calcit.std.date :refer $ Date get-time!
          calcit.std.path :refer $ join-path
          recollect.edn-diff :refer $ diff-client-twig
    'app.style $ %{} 'FileEntry
      :defs $ {}
        'LinkField $ %{} 'CodeEntry
          :code $ quote $ defunion LinkField Tag String
          :schema $ quote UnionDef
        'link $ %{} 'CodeEntry
          :code $ quote $ def link
            {} (:text-decoration :underline) (:cursor :pointer)
              :color $ hsl 240 80 80
              :font-family ui/font-fancy
          :schema $ quote $ Map Tag LinkField
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.style $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'twig-container $ %{} 'CodeEntry
          :code $ quote $ defn twig-container (db session reel-length)
            let
                logged-in? $ .some? $ app.schema/lookup-field session :user-id
                router $ .unwrap-or (app.schema/lookup-field session :router) ({})
                base-data $ {} (:logged-in? logged-in?) (:session session) (:reel-length reel-length)
              app.schema/as-style $ merge base-data $ app.schema/as-style
                if logged-in?
                  let
                      user $ .unwrap-or
                        app.schema/lookup-path db $ [] :users $ app.schema/read-field session :user-id
                        {}
                      route-name $ decode-map-as
                        .unwrap-or (app.schema/lookup-field router :name) :unknown
                        , 'Tag
                    {}
                      :user $ twig-user $ app.schema/as-map user
                      :router $ match route-name
                        :home $ assoc (app.schema/as-style router) :data $ {}
                          :emotions $ app.schema/read-field user :emotions
                          :moods $ assert-type
                            ->
                              app.schema/as-map $ app.schema/read-field user :moods
                              .to-list
                              .sort-by $ fn (pair)
                                let[] (_ mood) pair $ negate $ decode-map-as (app.schema/read-field mood :time) 'Number
                              take 8
                              foldl
                                app.schema/as-map $ {}
                                fn (acc pair)
                                  let[] (k v) pair $ .assoc acc k v
                            , app.schema/DataValue
                        :history $ assoc (app.schema/as-style router) :data $ {}
                          :emotions $ app.schema/read-field user :emotions
                          :moods $ app.schema/read-field user :moods
                        :emotions $ assoc (app.schema/as-style router) :data $ app.schema/read-field user :emotions
                        :edit-emotion $ if
                          .none? $ app.schema/lookup-field router :data
                          assoc (app.schema/as-style router) :data None
                          assoc (app.schema/as-style router) :data $ app.schema/lookup-path user $ [] :emotions (app.schema/read-field router :data)
                        :profile $ assoc (app.schema/as-style router) :data $ twig-members
                          decode-map-as (app.schema/read-field db :sessions) (Map Number app.schema/DataValue)
                          decode-map-as (app.schema/read-field db :users) (Map String app.schema/DataValue)
                        _ $ assoc (app.schema/as-style router) :data $ {}
                      :count $ .len $ decode-map-as (app.schema/read-field db :sessions) (Map Number app.schema/DataValue)
                      :color $ rand-hex-color!
                  {}
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) app.schema/DataValue Number
            -> $ Map Tag app.schema/DataValue
            :features :io
        'twig-members $ %{} 'CodeEntry
          :code $ quote $ defn twig-members (sessions users)
            -> sessions $ filter-map-kv $ fn (k session)
              match
                .and-then (app.schema/lookup-field session :user-id)
                  fn (id)
                    app.schema/lookup-path users $ [] id :name
                (:some name) (MapEntryDecision :keep k name)
                (:none) (MapEntryDecision :keep k None)
          :schema $ quote $ Fn (Map Number app.schema/DataValue) (Map String app.schema/DataValue)
            -> $ Map Number app.schema/DataValue
          :tests $ [] $ %{} 'TestEntry (:name |number-session-keys-with-guest)
            :code $ quote $ assert=
              {} (1 |Alice) (2 None)
              twig-members
                {}
                  1 $ {} $ :user-id |u
                  2 $ {} $ :user-id None
                {} $ |u $ {} (:name |Alice)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.container $ :require
          app.twig.user :refer $ twig-user
          calcit.std.rand :refer $ rand-hex-color!
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry
          :code $ quote $ defn twig-user (user)
            filter-map-kv user $ fn (key value)
              if
                or (&= key :password) (&= key :moods) (&= key :archived-moods)
                MapEntryDecision :drop
                MapEntryDecision :keep key value
          :schema $ quote $ Fn (Map Key Field)
            -> $ Map Key Field
            :generics Key Field
          :tests $ [] $ %{} 'TestEntry (:name |project-user-fields)
            :code $ quote $ let
                user $ {} (:name |demo) (|custom |kept) (:password |fixture) (:moods |fixture) (:archived-moods |fixture)
              assert=
                {} (:name |demo) (|custom |kept)
                twig-user user
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.user
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (app.schema/ConnectionOp event)
                match event
                  (:session/connect) (session/connect db sid)
                  (:session/disconnect) (session/disconnect db sid)
              (app.schema/RemoteOp action)
                let
                    with-user $ fn (apply!)
                      fn-type $ Fn
                        Fn String $ -> $ Map Tag schema/DataValue
                        -> $ Map Tag schema/DataValue
                      match
                        app.schema/lookup-path db $ [] :sessions sid :user-id
                        (:some raw-id)
                          match (try-decode-map-as raw-id String)
                            (:ok id)
                              if
                                .some? $ app.schema/lookup-path db $ [] :users id
                                apply! id
                                , db
                            (:err _) db
                        (:none) db
                  match action
                    (:session/remove-message id) (session/remove-message db id sid)
                    (:user/log-in op-data) (user/log-in db op-data sid op-id)
                    (:user/sign-up op-data) (user/sign-up db op-data sid op-id)
                    (:user/log-out) (user/log-out db sid)
                    (:router/change op-data) (router/change db op-data sid)
                    (:emotion/create-one op-data)
                      with-user $ fn (user-id) (emotion/create-one db op-data user-id op-id op-time)
                    (:emotion/remove-one op-data)
                      with-user $ fn (user-id) (emotion/remove-one db op-data user-id)
                    (:mood/create-one op-data)
                      with-user $ fn (user-id) (mood/create-one db op-data user-id op-id op-time)
                    (:mood/remove-one op-data)
                      with-user $ fn (user-id) (mood/remove-one db op-data user-id)
          :schema $ quote $ Fn (Map Tag schema/DataValue) schema/ServerOp Number String Number
            -> $ Map Tag schema/DataValue
          :tests $ []
            %{} 'TestEntry (:name |checked-create-metadata-and-open-fields)
              :code $ quote $ let
                  db $ .unwrap $ app.schema/as-map-option
                    {} (:extra |root-kept)
                      :sessions $ {} $ 1
                        {} $ :user-id |u
                      :users $ {} $ |u
                        {}
                          :emotions $ {}
                          :moods $ {}
                  emotion-op $ app.schema/decode-server-op $ app.schema/RemoteWireOp :emotion/create-one
                    {} (:score |3) (:text |new) (:extra |entry-kept)
                  mood-op $ app.schema/decode-server-op $ app.schema/RemoteWireOp :mood/create-one
                    {} (:text |mood) (:extra |mood-kept)
                  created $ updater db emotion-op 1 |e 100
                  logged $ updater db mood-op 1 |m 200
                assert= (Some 3)
                  app.schema/lookup-path created $ [] :users |u :emotions |e :score
                assert= (Some |entry-kept)
                  app.schema/lookup-path created $ [] :users |u :emotions |e :extra
                assert= (Some |root-kept) (get created :extra)
                assert=
                  Some $ merge app.schema/mood $ {} (:id |m) (:time 200) (:text |mood) (:extra |mood-kept)
                  app.schema/lookup-path logged $ [] :users |u :moods |m
            %{} 'TestEntry (:name |legacy-credentials-wire)
              :code $ quote $ let
                  credentials $ app.schema/Credentials :username |fixture-user :password |fixture-password
                  sign-up $ app.schema/remote-op-to-wire $ app.schema/RemoteOp :user/sign-up credentials
                  log-in $ app.schema/remote-op-to-wire $ app.schema/RemoteOp :user/log-in credentials
                  connect $ app.schema/ConnectionOp :session/connect
                  first-session $ updater app.schema/database connect 1 |connect-1 0
                  registered $ updater first-session (app.schema/decode-server-op sign-up) 1 |fixture-id 1
                  second-session $ updater registered connect 2 |connect-2 2
                  logged-in $ updater second-session (app.schema/decode-server-op log-in) 2 |login 3
                assert=
                  app.schema/RemoteWireOp :user/sign-up $ [] |fixture-user |fixture-password
                  , sign-up
                assert=
                  app.schema/RemoteWireOp :user/log-in $ [] |fixture-user |fixture-password
                  , log-in
                assert= (Some |fixture-id)
                  app.schema/lookup-path logged-in $ [] :sessions 2 :user-id
            %{} 'TestEntry (:name |legacy-dismiss-message-wire)
              :code $ quote $ let
                  db $ .unwrap $ app.schema/as-map-option
                    {} $ :sessions $ {}
                      1 $ {} $ :messages
                        {} (|dismissed |old) (|kept |other)
                  op $ app.schema/parse-server-op "|[] :session/remove-message $ {} (:id |dismissed) (:index 0) (:time 100)"
                  updated $ updater db op 1 |dismiss 101
                assert=
                  app.schema/RemoteWireOp :session/remove-message $ {} $ :id |dismissed
                  app.schema/remote-op-to-wire $ app.schema/RemoteOp :session/remove-message |dismissed
                assert=
                  Some $ {} $ |kept |other
                  app.schema/lookup-path updated $ [] :sessions 1 :messages
            %{} 'TestEntry (:name |guest-entry-writes-leave-store-untouched)
              :code $ quote $ let
                  db $ updater app.schema/database (app.schema/ConnectionOp :session/connect) 42 |connect 0
                assert= db $ updater db
                  app.schema/RemoteOp :emotion/create-one $ {} (:text |guest-fixture) (:score 1)
                  , 42 |create 1
                assert= db $ updater db (app.schema/RemoteOp :emotion/remove-one |unknown) 42 |remove 2
                assert= db $ updater db
                  app.schema/RemoteOp :mood/create-one $ {} (:text |guest-fixture) (:score 1)
                  , 42 |create 3
                assert= db $ updater db (app.schema/RemoteOp :mood/remove-one |unknown) 42 |remove 4
            %{} 'TestEntry (:name |create-emotion-with-nil-id)
              :code $ quote $ let
                  db $ .unwrap $ app.schema/as-map-option
                    {}
                      :sessions $ {} $ 1
                        {} $ :user-id |u
                      :users $ {} $ |u
                        {}
                          :emotions $ {}
                          :moods $ {}
                  op $ app.schema/RemoteOp :emotion/create-one $ {} (:id None) (:score |3) (:text |sample)
                  updated $ updater db op 1 |new 100
                assert= (Some |sample)
                  app.schema/lookup-path updated $ [] :users |u :emotions |new :text
              :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater $ :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.schema :as schema)
          respo-message.updater :refer $ update-messages
          app.updater.emotion :as emotion
          app.updater.mood :as mood
    'app.updater.emotion $ %{} 'FileEntry
      :defs $ {}
        'create-one $ %{} 'CodeEntry
          :code $ quote $ defn create-one (db op-data user-id op-id op-time)
            app.schema/as-style $ app.schema/update-path db ([] :users user-id :emotions)
              fn (emotions-option)
                fn-type $ Fn (Option schema/DataValue)
                  -> $ Map schema/DataValue schema/DataValue
                let
                    emotions $ app.schema/as-map $ .unwrap-or emotions-option ({})
                  match (app.schema/lookup-field op-data :id)
                    (:some id)
                      update emotions id $ fn (emotion-option)
                        let
                            emotion $ merge
                              .unwrap-or (app.schema/as-map-option emotion-option) (app.schema/as-style schema/emotion)
                              app.schema/as-style op-data
                          assoc emotion :score $ app.schema/as-score $ app.schema/read-field emotion :score
                    (:none)
                      assoc emotions op-id $ let
                          emotion $ merge (app.schema/as-style schema/emotion) (app.schema/as-style op-data)
                            {} $ :id op-id
                        assoc emotion :score $ app.schema/as-score $ app.schema/read-field emotion :score
          :schema $ quote $ Fn (Map Tag schema/DataValue) (Map Tag schema/DataValue) String String Number
            -> $ Map Tag schema/DataValue
          :tests $ [] $ %{} 'TestEntry (:name |legacy-score-partial-edit)
            :code $ quote $ let
                db $ .unwrap $ app.schema/as-map-option
                  {} (:extra |root-kept)
                    :sessions $ {} $ 1
                      {} $ :user-id |u
                    :users $ {} $ |u
                      {} $ :emotions $ {}
                        |e $ {} (:id |e) (:score |2.5) (:text |old) (:extra |entry-kept)
                edited $ create-one db
                  {} (:id |e) (:text |updated)
                  , |u |op 100
                created $ create-one db
                  {} (:score |3) (:text |new)
                  , |u |new 100
              assert=
                app.schema/assoc-path db ([] :users |u :emotions |e)
                  {} (:id |e) (:score 2.5) (:text |updated) (:extra |entry-kept)
                , edited
              assert= (Some 3)
                app.schema/lookup-path created $ [] :users |u :emotions |new :score
              assert= |root-kept $ .unwrap $ get created :extra
        'remove-one $ %{} 'CodeEntry
          :code $ quote $ defn remove-one (db id user-id)
            app.schema/as-style $ app.schema/update-path db ([] :users user-id :emotions)
              fn (emotions-option)
                fn-type $ Fn (Option schema/DataValue)
                  -> $ Map schema/DataValue schema/DataValue
                dissoc
                  app.schema/as-map $ .unwrap-or emotions-option $ {}
                  , id
          :schema $ quote $ Fn (Map Tag schema/DataValue) String String
            -> $ Map Tag schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.emotion $ :require (app.schema :as schema)
    'app.updater.mood $ %{} 'FileEntry
      :defs $ {}
        'create-one $ %{} 'CodeEntry
          :code $ quote $ defn create-one (db op-data user-id op-id op-time)
            app.schema/as-style $ app.schema/assoc-path db ([] :users user-id :moods op-id)
              app.schema/as-style $ merge (app.schema/as-style schema/mood) (app.schema/as-style op-data)
                {} (:id op-id) (:time op-time)
          :schema $ quote $ Fn (Map Tag schema/DataValue) (Map Tag schema/DataValue) String String Number
            -> $ Map Tag schema/DataValue
        'remove-one $ %{} 'CodeEntry
          :code $ quote $ defn remove-one (db id user-id)
            app.schema/as-style $ app.schema/update-path db ([] :users user-id :moods)
              fn (moods-option)
                fn-type $ Fn (Option schema/DataValue)
                  -> $ Map schema/DataValue schema/DataValue
                dissoc
                  app.schema/as-map $ .unwrap-or moods-option $ {}
                  , id
          :schema $ quote $ Fn (Map Tag schema/DataValue) String String
            -> $ Map Tag schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.mood $ :require (app.schema :as schema)
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry
          :code $ quote $ defn change (db op-data sid)
            app.schema/as-style $ app.schema/assoc-path db ([] :sessions sid :router) op-data
          :schema $ quote $ Fn (Map Tag app.schema/DataValue) (Map Tag app.schema/DataValue) Number
            -> $ Map Tag app.schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.router
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'connect $ %{} 'CodeEntry
          :code $ quote $ defn connect (db sid)
            app.schema/as-style $ app.schema/assoc-path db ([] :sessions sid)
              app.schema/as-style $ merge schema/session $ {} (:id sid)
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number
            -> $ Map Tag schema/DataValue
        'disconnect $ %{} 'CodeEntry
          :code $ quote $ defn disconnect (db sid)
            update db :sessions $ fn (sessions)
              dissoc (app.schema/as-map sessions) sid
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number
            -> $ Map Tag schema/DataValue
        'remove-message $ %{} 'CodeEntry
          :code $ quote $ defn remove-message (db id sid)
            app.schema/as-style $ app.schema/update-path db ([] :sessions sid :messages)
              fn (messages-option)
                fn-type $ Fn (Option schema/DataValue)
                  -> $ Map schema/DataValue schema/DataValue
                dissoc
                  app.schema/as-map $ .unwrap-or messages-option $ {}
                  , id
          :schema $ quote $ Fn (Map Tag schema/DataValue) String Number
            -> $ Map Tag schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.session $ :require (app.schema :as schema)
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'log-in $ %{} 'CodeEntry
          :code $ quote $ defn log-in (db credentials sid op-id)
            let
                username $ :username credentials
                password $ :password credentials
                maybe-user $ find
                  map
                    map-entries $ decode-map-as (app.schema/read-field db :users) (Map String app.schema/DataValue)
                    fn (entry) (:value entry)
                  fn (user)
                    match
                      try-decode-map-as (app.schema/read-field user :name) String
                      (:ok name) (= username name)
                      (:err _) false
              app.schema/as-style $ app.schema/update-path db ([] :sessions sid)
                fn (session-option)
                  fn-type $ Fn (Option schema/DataValue)
                    -> $ Map Tag schema/DataValue
                  let
                      session $ schema/as-style $ .unwrap-or session-option schema/session
                    match maybe-user
                      (:some user)
                        if
                          match
                            try-decode-map-as (app.schema/read-field user :password) String
                            (:ok digest)
                              = (md5 password) digest
                            (:err _) false
                          assoc session :user-id $ app.schema/read-field user :id
                          assoc session :messages $ assoc
                            schema/as-string-map $ app.schema/read-field session :messages
                            , op-id $ {} (:id op-id)
                              :text $ str "|Wrong password for " username
                      (:none)
                        assoc session :messages $ assoc
                          schema/as-string-map $ app.schema/read-field session :messages
                          , op-id $ {} (:id op-id)
                            :text $ str "|No user named: " username
          :schema $ quote $ Fn (Map Tag schema/DataValue) schema/Credentials Number String
            -> $ Map Tag schema/DataValue
        'log-out $ %{} 'CodeEntry
          :code $ quote $ defn log-out (db sid)
            app.schema/as-style $ app.schema/assoc-path db ([] :sessions sid :user-id) None
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number
            -> $ Map Tag schema/DataValue
        'reset-mark $ %{} 'CodeEntry
          :code $ quote $ defn reset-mark (db op-data sid op-id op-time)
            match
              app.schema/lookup-path db $ [] :sessions sid :user-id
              (:some user-id)
                app.schema/as-map $ app.schema/assoc-path db ([] :users user-id :history-mark) op-time
              (:none) db
          :schema $ quote $ Fn (Map schema/DataValue schema/DataValue) schema/DataValue schema/DataValue schema/DataValue schema/DataValue
            -> $ Map schema/DataValue schema/DataValue
        'sign-up $ %{} 'CodeEntry
          :code $ quote $ defn sign-up (db credentials sid op-id)
            let
                username $ :username credentials
                password $ :password credentials
                maybe-user $ find
                  map
                    map-entries $ decode-map-as (app.schema/read-field db :users) (Map String app.schema/DataValue)
                    fn (entry) (:value entry)
                  fn (user)
                    match
                      try-decode-map-as (app.schema/read-field user :name) String
                      (:ok name) (= username name)
                      (:err _) false
              match maybe-user
                (:some _user)
                  app.schema/as-style $ app.schema/update-path db ([] :sessions sid :messages)
                    fn (messages-option)
                      fn-type $ Fn (Option schema/DataValue)
                        -> $ Map schema/DataValue schema/DataValue
                      assoc
                        app.schema/as-map $ .unwrap-or messages-option $ {}
                        , op-id $ {} (:id op-id)
                          :text $ str "|Name is taken: " username
                (:none)
                  app.schema/as-style $ -> db
                    app.schema/assoc-path ([] :sessions sid :user-id) op-id
                    app.schema/assoc-path ([] :users op-id)
                      app.schema/as-style $ merge schema/user $ {} (:id op-id) (:name username) (:nickname username)
                        :password $ md5 password
                        :avatar None
          :schema $ quote $ Fn (Map Tag schema/DataValue) schema/Credentials Number String
            -> $ Map Tag schema/DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.user $ :require
          calcit.std.hash :refer $ md5
          app.schema :as schema
    'app.util.dom $ %{} 'FileEntry
      :defs $ {}
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.util.dom
    'app.wasi-host $ %{} 'FileEntry
      :defs $ {}
        '*ctrl-c-task $ %{} 'CodeEntry (:doc "|Signal listener task handle")
          :code $ quote $ defref *ctrl-c-task
            assert-type None $ Option FfiTask
          :schema $ quote $ Ref (Option FfiTask)
        '*host-task $ %{} 'CodeEntry (:doc "|Running WASI realtime host task handle")
          :code $ quote $ defref *host-task
            assert-type None $ Option FfiTask
          :schema $ quote $ Ref (Option FfiTask)
        'env-port $ %{} 'CodeEntry
          :doc "|Read TCP listen port from PORT or port environment variable"
          :code $ quote $ defn env-port (default-port)
            match (get-env |PORT)
              (:some raw)
                .unwrap-or (parse-float raw) default-port
              (:none)
                match (get-env |port)
                  (:some raw)
                    .unwrap-or (parse-float raw) default-port
                  (:none) default-port
          :schema $ quote $ Fn Number (-> Number) (:features :io)
        'env-str $ %{} 'CodeEntry (:doc "|Read environment variable string with fallback")
          :code $ quote $ defn env-str (name default-val)
            .unwrap-or (get-env name) default-val
          :schema $ quote $ Fn String String (-> String) (:features :io)
        'main! $ %{} 'CodeEntry
          :doc "|Start Pumila WASI realtime component server via calcit-wss"
          :code $ quote $ defn main! ()
            let
                component-path $ env-str |PUMILA_COMPONENT |.calcit/wasi-out/program.wasm
                storage-path $ env-str |PUMILA_STORAGE |storage.cirru
                host $ env-str |HOST |127.0.0.1
                port $ env-port 11011
                cfg $ RealtimeHostConfig :component-path component-path :storage-path (Some storage-path) :host host :port port :max-memory-bytes 16777216
                task $ wss-serve-realtime-component! cfg $ fn (event)
                  match event
                    (:listening ws-url health-url) (println "|Pumila WASI host listening on" ws-url health-url |storage: storage-path)
                    (:snapshot-saved count) (println "|Pumila snapshot saved:" count)
                    (:error msg)
                      do
                        match (deref *ctrl-c-task)
                          (:some ct) (.cancel-with! ct :host-error)
                          (:none) &unit
                        raise msg
                ctrl-task $ on-ctrl-c! on-exit!
              reset! *host-task $ Some task
              reset! *ctrl-c-task $ Some ctrl-task
              , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'on-exit! $ %{} 'CodeEntry (:doc "|Gracefully cancel WASI host on Ctrl-C")
          :code $ quote $ defn on-exit! ()
            match (deref *host-task)
              (:some t) (.cancel-with! t :ctrl-c)
              (:none) &unit
            match (deref *ctrl-c-task)
              (:some ct) (.cancel-with! ct :ctrl-c)
              (:none) &unit
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc "|Reload hook stub")
          :code $ quote $ defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry
        :doc "|Pure Calcit host launcher for Pumila calcit:realtime@0.1.0 WASI component via wss.wasi"
        :code $ quote $ ns app.wasi-host
          :require
            calcit.std.process :refer $ on-ctrl-c!
            wss.wasi :refer $ wss-serve-realtime-component! RealtimeHostConfig
    'app.wasi-model $ %{} 'FileEntry
      :defs $ {}
        'ApplyOutcome $ %{} 'CodeEntry
          :doc "|Result of applying one operation to PumilaDb, flagging persistence dirty bit"
          :code $ quote $ defstruct ApplyOutcome (:db app.wasi-model/PumilaDb) (:dirty Bool)
          :schema $ quote StructDef
        'EmotionDraft $ %{} 'CodeEntry
          :doc "|Wire payload for creating or updating an emotion"
          :code $ quote $ defstruct EmotionDraft
            :id $ Option String
            :text $ Option String
            :score $ Option Number
            :color $ Option String
          :schema $ quote StructDef
        'EmotionRecord $ %{} 'CodeEntry (:doc "|Closed emotion entity stored in PumilaDb")
          :code $ quote $ defstruct EmotionRecord (:id String) (:text String) (:score Number) (:color String)
          :schema $ quote StructDef
        'MoodDraft $ %{} 'CodeEntry (:doc "|Wire payload for logging a mood entry")
          :code $ quote $ defstruct MoodDraft
            :emotion-id $ Option String
            :text String
          :schema $ quote StructDef
        'MoodRecord $ %{} 'CodeEntry (:doc "|Closed mood log entity stored in PumilaDb")
          :code $ quote $ defstruct MoodRecord (:id String)
            :emotion-id $ Option String
            :text String
            :time Number
          :schema $ quote StructDef
        'PumilaDb $ %{} 'CodeEntry (:doc "|Closed root application database state")
          :code $ quote $ defstruct PumilaDb
            :sessions $ Map Number cumulo-reel.realtime/SessionRecord
            :users $ Map String app.wasi-model/UserRecord
          :schema $ quote StructDef
        'UserRecord $ %{} 'CodeEntry (:doc "|Persisted user account record")
          :code $ quote $ defstruct UserRecord (:id String) (:name String) (:nickname String)
            :avatar $ Option String
            :password String
            :emotions $ Map String app.wasi-model/EmotionRecord
            :moods $ Map String app.wasi-model/MoodRecord
          :schema $ quote StructDef
        'WireOp $ %{} 'CodeEntry
          :doc "|Closed client wire operation matching ws-edn protocol"
          :code $ quote $ defenum WireOp (:session/remove-message String) (:user/log-in String String) (:user/sign-up String String) (:user/log-out) (:router/change cumulo-reel.realtime/RouterState) (:emotion/create-one app.wasi-model/EmotionDraft) (:emotion/remove-one String) (:mood/create-one app.wasi-model/MoodDraft) (:mood/remove-one String)
          :schema $ quote EnumDef
        'apply-connect $ %{} 'CodeEntry (:doc "|Register a new session in PumilaDb")
          :code $ quote $ defn apply-connect (db sid)
            let
                sess $ cr/empty-session sid
                next-sessions $ assoc (:sessions db) sid sess
              ApplyOutcome :db (assoc db :sessions next-sessions) :dirty false
          :schema $ quote $ Fn PumilaDb Number (-> ApplyOutcome)
        'apply-disconnect $ %{} 'CodeEntry (:doc "|Remove a closed session from PumilaDb")
          :code $ quote $ defn apply-disconnect (db sid)
            ApplyOutcome :db
              assoc db :sessions $ dissoc (:sessions db) sid
              , :dirty false
          :schema $ quote $ Fn PumilaDb Number (-> ApplyOutcome)
        'apply-emotion-create $ %{} 'CodeEntry
          :doc "|Create or update an emotion for authenticated user"
          :code $ quote $ defn apply-emotion-create (db draft sid op-id)
            match (lookup-authed-user db sid)
              (:none) (ApplyOutcome :db db :dirty false)
              (:some user)
                let
                    eid $ .unwrap-or (:id draft) op-id
                    prev? $ &map:get (:emotions user) eid
                    base $ .unwrap-or prev? $ EmotionRecord :id eid :text | :score 0 :color "|hsl(0,0%,90%,1)"
                    next-text $ .unwrap-or (:text draft) (:text base)
                    next-score $ .unwrap-or (:score draft) (:score base)
                    next-color $ .unwrap-or (:color draft) (:color base)
                    next-emotion $ EmotionRecord :id eid :text next-text :score next-score :color next-color
                    next-user $ assoc user :emotions $ assoc (:emotions user) eid next-emotion
                    next-users $ assoc (:users db) (:id user) next-user
                  ApplyOutcome :db (assoc db :users next-users) :dirty true
          :schema $ quote $ Fn PumilaDb EmotionDraft Number String (-> ApplyOutcome)
        'apply-emotion-remove $ %{} 'CodeEntry (:doc "|Remove an emotion by id for authenticated user")
          :code $ quote $ defn apply-emotion-remove (db eid sid)
            match (lookup-authed-user db sid)
              (:none) (ApplyOutcome :db db :dirty false)
              (:some user)
                let
                    next-user $ assoc user :emotions $ dissoc (:emotions user) eid
                    next-users $ assoc (:users db) (:id user) next-user
                  ApplyOutcome :db (assoc db :users next-users) :dirty true
          :schema $ quote $ Fn PumilaDb String Number (-> ApplyOutcome)
        'apply-mood-create $ %{} 'CodeEntry (:doc "|Log a mood entry for authenticated user")
          :code $ quote $ defn apply-mood-create (db draft sid op-id op-time)
            match (lookup-authed-user db sid)
              (:none) (ApplyOutcome :db db :dirty false)
              (:some user)
                let
                    mood $ MoodRecord :id op-id :emotion-id (:emotion-id draft) :text (:text draft) :time op-time
                    next-user $ assoc user :moods $ assoc (:moods user) op-id mood
                    next-users $ assoc (:users db) (:id user) next-user
                  ApplyOutcome :db (assoc db :users next-users) :dirty true
          :schema $ quote $ Fn PumilaDb MoodDraft Number String Number (-> ApplyOutcome)
        'apply-mood-remove $ %{} 'CodeEntry
          :doc "|Remove a mood entry by id for authenticated user"
          :code $ quote $ defn apply-mood-remove (db mid sid)
            match (lookup-authed-user db sid)
              (:none) (ApplyOutcome :db db :dirty false)
              (:some user)
                let
                    next-user $ assoc user :moods $ dissoc (:moods user) mid
                    next-users $ assoc (:users db) (:id user) next-user
                  ApplyOutcome :db (assoc db :users next-users) :dirty true
          :schema $ quote $ Fn PumilaDb String Number (-> ApplyOutcome)
        'apply-session-remove-message $ %{} 'CodeEntry (:doc "|Dismiss a feedback message from session")
          :code $ quote $ defn apply-session-remove-message (db msg-id sid)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                next-sess $ assoc sess :messages $ dissoc (:messages sess) msg-id
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :schema $ quote $ Fn PumilaDb String Number (-> ApplyOutcome)
        'apply-user-log-in $ %{} 'CodeEntry
          :doc "|Authenticate session against stored user and calcit.std.pure/md5 digest"
          :code $ quote $ defn apply-user-log-in (db username password sid op-id)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                found $ find-user-by-name (:users db) username
                next-sess $ match found
                  (:some user)
                    if
                      &= (std-pure/md5 password) (:password user)
                      assoc sess :user-id $ Some $ :id user
                      let
                          msg $ cr/MessageRecord :id op-id :text $ &str:concat "|Wrong password for " username
                        assoc sess :messages $ assoc (:messages sess) op-id msg
                  (:none)
                    let
                        msg $ cr/MessageRecord :id op-id :text $ &str:concat "|No user named: " username
                      assoc sess :messages $ assoc (:messages sess) op-id msg
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :schema $ quote $ Fn PumilaDb String String Number String (-> ApplyOutcome)
        'apply-user-log-out $ %{} 'CodeEntry (:doc "|Clear authenticated user on session")
          :code $ quote $ defn apply-user-log-out (db sid)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                next-sess $ assoc sess :user-id None
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :schema $ quote $ Fn PumilaDb Number (-> ApplyOutcome)
        'apply-user-sign-up $ %{} 'CodeEntry
          :doc "|Register a new user with calcit.std.pure/md5 digest or emit duplicate-name message"
          :code $ quote $ defn apply-user-sign-up (db username password sid op-id)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  cr/empty-session sid
                found $ find-user-by-name (:users db) username
              match found
                (:some _)
                  let
                      msg $ cr/MessageRecord :id op-id :text $ &str:concat "|Name is taken: " username
                      next-sess $ assoc sess :messages $ assoc (:messages sess) op-id msg
                    ApplyOutcome :db
                      assoc db :sessions $ assoc (:sessions db) sid next-sess
                      , :dirty false
                (:none)
                  let
                      user $ UserRecord :id op-id :name username :nickname username :avatar None :password (std-pure/md5 password) :emotions ({}) :moods $ {}
                      next-sess $ assoc sess :user-id $ Some op-id
                      next-sessions $ assoc (:sessions db) sid next-sess
                      next-users $ assoc (:users db) op-id user
                    ApplyOutcome :db (PumilaDb :sessions next-sessions :users next-users) :dirty true
          :schema $ quote $ Fn PumilaDb String String Number String (-> ApplyOutcome)
        'apply-wire-op $ %{} 'CodeEntry
          :doc "|Apply closed WireOp to PumilaDb returning ApplyOutcome"
          :code $ quote $ defn apply-wire-op (db op sid op-id op-time)
            match op
              (:session/remove-message id) (apply-session-remove-message db id sid)
              (:user/log-in username password) (apply-user-log-in db username password sid op-id)
              (:user/sign-up username password) (apply-user-sign-up db username password sid op-id)
              (:user/log-out) (apply-user-log-out db sid)
              (:router/change router)
                let
                    sess $ .unwrap-or
                      &map:get (:sessions db) sid
                      cr/empty-session sid
                    next-sess $ assoc sess :router router
                  ApplyOutcome :db
                    assoc db :sessions $ assoc (:sessions db) sid next-sess
                    , :dirty false
              (:emotion/create-one draft) (apply-emotion-create db draft sid op-id)
              (:emotion/remove-one eid) (apply-emotion-remove db eid sid)
              (:mood/create-one draft) (apply-mood-create db draft sid op-id op-time)
              (:mood/remove-one mid) (apply-mood-remove db mid sid)
          :schema $ quote $ Fn PumilaDb WireOp Number String Number (-> ApplyOutcome)
        'apply-wire-op-db $ %{} 'CodeEntry
          :doc "|Pure PumilaDb reducer adapter compatible with cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defn apply-wire-op-db (db op sid op-id op-time)
            :db $ apply-wire-op db op sid op-id op-time
          :schema $ quote $ Fn PumilaDb WireOp Number String Number (-> PumilaDb)
        'empty-db $ %{} 'CodeEntry (:doc "|Construct empty PumilaDb")
          :code $ quote $ defn empty-db ()
            PumilaDb :sessions ({}) :users $ {}
          :schema $ quote $ Fn (-> PumilaDb)
        'find-user-by-name $ %{} 'CodeEntry (:doc "|Find UserRecord matching username")
          :code $ quote $ defn find-user-by-name (users username)
            &map:fold-kv users None $ fn (acc _k user)
              match acc
                (:some _) acc
                (:none)
                  if
                    &= (:name user) username
                    Some user
                    , None
          :schema $ quote $ Fn (Map String UserRecord) String
            -> $ Option UserRecord
        'fmt-db-snapshot $ %{} 'CodeEntry
          :doc "|Format PumilaDb users into storage.cirru compatible Cirru EDN"
          :code $ quote $ defn fmt-db-snapshot (db)
            let
                user-entries $ &map:fold-kv (:users db) ([])
                  fn (acc uid u)
                    append acc $ &str:concat "|(" $ &str:concat (cirru/fmt-str uid)
                      &str:concat "| " $ &str:concat (fmt-user-record u) "|)"
                users-body $ if
                  &= (&list:count user-entries) 0
                  , "|({})" $ &str:concat "|({} "
                    &str:concat (cirru/join-spaces user-entries) "|)"
              &str:concat "|{} (:sessions ({})) (:users " $ &str:concat users-body "|)\n"
          :schema $ quote $ Fn PumilaDb (-> String)
        'fmt-emotion $ %{} 'CodeEntry (:doc "|Format EmotionRecord as plain {} Cirru EDN map")
          :code $ quote $ defn fmt-emotion (e)
            cirru/cat $ [] "|({} (:id "
              cirru/fmt-str $ :id e
              , "|) (:text "
                cirru/fmt-str $ :text e
                , "|) (:score "
                  cirru/fmt-num $ :score e
                  , "|) (:color "
                    cirru/fmt-str $ :color e
                    , "|))"
          :schema $ quote $ Fn EmotionRecord (-> String)
        'fmt-emotion-map $ %{} 'CodeEntry
          :doc "|Format Map String EmotionRecord as plain {} Cirru EDN map"
          :code $ quote $ defn fmt-emotion-map (m)
            let
                entries $ &map:fold-kv m ([])
                  fn (acc k e)
                    append acc $ &str:concat "|(" $ &str:concat (cirru/fmt-str k)
                      &str:concat "| " $ &str:concat (fmt-emotion e) "|)"
              if
                &= (&list:count entries) 0
                , "|({})" $ &str:concat "|({} " $ &str:concat (cirru/join-spaces entries) "|)"
          :schema $ quote $ Fn (Map String EmotionRecord) (-> String)
        'fmt-mood $ %{} 'CodeEntry (:doc "|Format MoodRecord as plain {} Cirru EDN map")
          :code $ quote $ defn fmt-mood (m)
            cirru/cat $ [] "|({} (:id "
              cirru/fmt-str $ :id m
              , "|) (:emotion-id "
                cirru/fmt-opt-str $ :emotion-id m
                , "|) (:text "
                  cirru/fmt-str $ :text m
                  , "|) (:time "
                    cirru/fmt-num $ :time m
                    , "|))"
          :schema $ quote $ Fn MoodRecord (-> String)
        'fmt-mood-map $ %{} 'CodeEntry
          :doc "|Format Map String MoodRecord as plain {} Cirru EDN map"
          :code $ quote $ defn fmt-mood-map (m)
            let
                entries $ &map:fold-kv m ([])
                  fn (acc k mood)
                    append acc $ &str:concat "|(" $ &str:concat (cirru/fmt-str k)
                      &str:concat "| " $ &str:concat (fmt-mood mood) "|)"
              if
                &= (&list:count entries) 0
                , "|({})" $ &str:concat "|({} " $ &str:concat (cirru/join-spaces entries) "|)"
          :schema $ quote $ Fn (Map String MoodRecord) (-> String)
        'fmt-user-record $ %{} 'CodeEntry
          :doc "|Format UserRecord as plain {} Cirru EDN map for persistence"
          :code $ quote $ defn fmt-user-record (u)
            cirru/cat $ [] "|({} (:id "
              cirru/fmt-str $ :id u
              , "|) (:name "
                cirru/fmt-str $ :name u
                , "|) (:nickname "
                  cirru/fmt-str $ :nickname u
                  , "|) (:avatar "
                    cirru/fmt-opt-str $ :avatar u
                    , "|) (:password "
                      cirru/fmt-str $ :password u
                      , "|) (:emotions "
                        fmt-emotion-map $ :emotions u
                        , "|) (:moods "
                          fmt-mood-map $ :moods u
                          , "|))"
          :schema $ quote $ Fn UserRecord (-> String)
        'insert-top-mood $ %{} 'CodeEntry
          :doc "|Insert MoodRecord into descending time-sorted list bounded to 8 elements"
          :code $ quote $ defn insert-top-mood (sorted m idx acc inserted?)
            let
                len $ &list:count sorted
              if (&>= idx len)
                let
                    tail-acc $ if inserted? acc $ append acc m
                  if
                    &> (&list:count tail-acc) 8
                    &list:slice tail-acc 0 8
                    , tail-acc
                let
                    cur $ &list:nth sorted idx
                  if
                    and (not inserted?)
                      &> (:time m) (:time cur)
                    recur sorted m (&+ idx 1)
                      append (append acc m) cur
                      , true
                    recur sorted m (&+ idx 1) (append acc cur) inserted?
          :schema $ quote $ Fn (List MoodRecord) MoodRecord Number (List MoodRecord) Bool
            -> $ List MoodRecord
        'lookup-authed-user $ %{} 'CodeEntry
          :doc "|Look up authenticated UserRecord for session sid"
          :code $ quote $ defn lookup-authed-user (db sid)
            match
              &map:get (:sessions db) sid
              (:none) None
              (:some sess)
                match (:user-id sess)
                  (:none) None
                  (:some uid)
                    &map:get (:users db) uid
          :schema $ quote $ Fn PumilaDb Number
            -> $ Option UserRecord
        'parse-credentials-pair $ %{} 'CodeEntry
          :doc "|Decode [username password] pair from EdnDoc index"
          :code $ quote $ defn parse-credentials-pair (doc idx)
            match (cirru/as-vec doc idx)
              (:err msg) (Result :err msg)
              (:ok xs)
                if
                  &< (&list:count xs) 2
                  Result :err "|Credentials list requires username and password"
                  match
                    cirru/as-string doc $ &list:nth xs 0
                    (:err msg) (Result :err msg)
                    (:ok u)
                      match
                        cirru/as-string doc $ &list:nth xs 1
                        (:err msg) (Result :err msg)
                        (:ok p)
                          Result :ok $ cr/CredentialsPair :username u :password p
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result cr/CredentialsPair String
        'parse-db-snapshot $ %{} 'CodeEntry
          :doc "|Parse storage.cirru Cirru EDN text into closed PumilaDb (empty text -> fresh db)"
          :code $ quote $ defn parse-db-snapshot (raw)
            if
              &= (trim raw) |
              Result :ok $ empty-db
              match (cirru/parse-cirru-edn-doc raw)
                (:err msg) (Result :err msg)
                (:ok doc)
                  match
                    cirru/map-get-tag doc (:root doc) |users
                    (:none)
                      Result :ok $ empty-db
                    (:some users-idx)
                      match (cirru/map-pairs doc users-idx)
                        (:err msg) (Result :err msg)
                        (:ok pairs)
                          match
                            parse-users-loop doc pairs 0 (&list:count pairs) ({})
                            (:err msg) (Result :err msg)
                            (:ok users)
                              Result :ok $ PumilaDb :sessions ({}) :users users
          :schema $ quote $ Fn String
            -> $ Result PumilaDb String
        'parse-emotion-draft $ %{} 'CodeEntry (:doc "|Decode EmotionDraft from ws-edn map payload")
          :code $ quote $ defn parse-emotion-draft (doc idx)
            let
                id? $ match (cirru/map-get-tag doc idx |id)
                  (:none) (Result :ok None)
                  (:some i) (cirru/as-opt-string doc i)
                text? $ match (cirru/map-get-tag doc idx |text)
                  (:none) (Result :ok None)
                  (:some i) (cirru/as-opt-string doc i)
                color? $ match (cirru/map-get-tag doc idx |color)
                  (:none) (Result :ok None)
                  (:some i) (cirru/as-opt-string doc i)
                score? $ match (cirru/map-get-tag doc idx |score)
                  (:none) (Result :ok None)
                  (:some i) (parse-score-opt doc i)
              match id?
                (:err msg) (Result :err msg)
                (:ok eid)
                  match text?
                    (:err msg) (Result :err msg)
                    (:ok txt)
                      match color?
                        (:err msg) (Result :err msg)
                        (:ok col)
                          match score?
                            (:err msg) (Result :err msg)
                            (:ok sc)
                              Result :ok $ EmotionDraft :id eid :text txt :score sc :color col
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result EmotionDraft String
        'parse-emotion-record $ %{} 'CodeEntry
          :doc "|Decode persisted EmotionRecord from storage.cirru"
          :code $ quote $ defn parse-emotion-record (doc fallback-id idx)
            let
                id $ match (cirru/map-get-tag doc idx |id)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) (Some fallback-id)
                  (:none) (Some fallback-id)
                text $ match (cirru/map-get-tag doc idx |text)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) (Some |)
                  (:none) (Some |)
                color $ match (cirru/map-get-tag doc idx |color)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) (Some "|hsl(0,0%,90%,1)")
                  (:none) (Some "|hsl(0,0%,90%,1)")
                score? $ match (cirru/map-get-tag doc idx |score)
                  (:some i) (parse-score-opt doc i)
                  (:none)
                    Result :ok $ Some 0
              match score?
                (:err msg) (Result :err msg)
                (:ok sc?)
                  Result :ok $ EmotionRecord :id (.unwrap-or id fallback-id) :text (.unwrap-or text |) :score (.unwrap-or sc? 0) :color $ .unwrap-or color "|hsl(0,0%,90%,1)"
          :schema $ quote $ Fn cirru/EdnDoc String Number
            -> $ Result EmotionRecord String
        'parse-emotions-map $ %{} 'CodeEntry
          :doc "|Decode Map String EmotionRecord from storage.cirru"
          :code $ quote $ defn parse-emotions-map (doc pairs idx total acc)
            if (&>= idx total) (Result :ok acc)
              let
                  pair $ &list:nth pairs idx
                match
                  cirru/as-string doc $ :key pair
                  (:err msg) (Result :err msg)
                  (:ok eid)
                    match
                      parse-emotion-record doc eid $ :val pair
                      (:err msg) (Result :err msg)
                      (:ok rec)
                        recur doc pairs (&+ idx 1) total $ assoc acc eid rec
          :schema $ quote $ Fn cirru/EdnDoc (List cirru/EdnMapPair) Number Number (Map String EmotionRecord)
            -> $ Result (Map String EmotionRecord) String
        'parse-mood-record $ %{} 'CodeEntry (:doc "|Decode persisted MoodRecord from storage.cirru")
          :code $ quote $ defn parse-mood-record (doc fallback-id idx)
            let
                id $ match (cirru/map-get-tag doc idx |id)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) (Some fallback-id)
                  (:none) (Some fallback-id)
                eid? $ match (cirru/map-get-tag doc idx |emotion-id)
                  (:some i) (cirru/as-opt-string doc i)
                  (:none) (Result :ok None)
                text $ match (cirru/map-get-tag doc idx |text)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) (Some |)
                  (:none) (Some |)
                time $ match (cirru/map-get-tag doc idx |time)
                  (:some i)
                    match (cirru/as-number doc i)
                      (:ok t) t
                      (:err _) 0
                  (:none) 0
              match eid?
                (:err msg) (Result :err msg)
                (:ok eid)
                  Result :ok $ MoodRecord :id (.unwrap-or id fallback-id) :emotion-id eid :text (.unwrap-or text |) :time time
          :schema $ quote $ Fn cirru/EdnDoc String Number
            -> $ Result MoodRecord String
        'parse-moods-map $ %{} 'CodeEntry (:doc "|Decode Map String MoodRecord from storage.cirru")
          :code $ quote $ defn parse-moods-map (doc pairs idx total acc)
            if (&>= idx total) (Result :ok acc)
              let
                  pair $ &list:nth pairs idx
                match
                  cirru/as-string doc $ :key pair
                  (:err msg) (Result :err msg)
                  (:ok mid)
                    match
                      parse-mood-record doc mid $ :val pair
                      (:err msg) (Result :err msg)
                      (:ok rec)
                        recur doc pairs (&+ idx 1) total $ assoc acc mid rec
          :schema $ quote $ Fn cirru/EdnDoc (List cirru/EdnMapPair) Number Number (Map String MoodRecord)
            -> $ Result (Map String MoodRecord) String
        'parse-reel-op $ %{} 'CodeEntry
          :doc "|Parse ws-edn Cirru EDN string into cumulo-reel.core/ReelOp WireOp"
          :code $ quote $ defn parse-reel-op (wire-edn)
            match (cirru/parse-cirru-edn-doc wire-edn)
              (:err msg) (Result :err msg)
              (:ok doc)
                match
                  cirru/as-tuple doc $ :root doc
                  (:err msg) (Result :err msg)
                  (:ok items)
                    if
                      &< (&list:count items) 1
                      Result :err "|Wire operation tuple requires tag"
                      match
                        cirru/as-tag doc $ &list:nth items 0
                        (:err msg) (Result :err msg)
                        (:ok tag)
                          cond
                              &= tag |reel/reset
                              Result :ok $ cumulo-reel.core/ReelOp :reset
                            (&= tag |reel/merge)
                              Result :ok $ cumulo-reel.core/ReelOp :merge
                            true $ match (parse-wire-op-doc doc items tag)
                              (:err msg) (Result :err msg)
                              (:ok op)
                                Result :ok $ cumulo-reel.core/ReelOp :domain op
          :schema $ quote $ Fn String
            -> $ Result (cumulo-reel.core/ReelOp WireOp) String
        'parse-router-state $ %{} 'CodeEntry (:doc "|Decode RouterState from ws-edn map payload")
          :code $ quote $ defn parse-router-state (doc idx)
            let
                rname $ match (cirru/map-get-tag doc idx |name)
                  (:none) :home
                  (:some ni)
                    match (cirru/node-at doc ni)
                      (:tag t) (route-str->tag t)
                      _ :home
                rdata? $ match (cirru/map-get-tag doc idx |data)
                  (:none) (Result :ok None)
                  (:some di)
                    match (cirru/node-at doc di)
                      (:nil) (Result :ok None)
                      (:string s)
                        Result :ok $ Some s
                      _ $ Result :ok None
                rtitle? $ match (cirru/map-get-tag doc idx |title)
                  (:none) (Result :ok None)
                  (:some ti) (cirru/as-opt-string doc ti)
              match rdata?
                (:err msg) (Result :err msg)
                (:ok rd)
                  match rtitle?
                    (:err msg) (Result :err msg)
                    (:ok rt)
                      Result :ok $ cr/RouterState :name rname :data rd :title rt
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result cr/RouterState String
        'parse-score-opt $ %{} 'CodeEntry
          :doc "|Decode emotion score from Number, numeric String, or nil"
          :code $ quote $ defn parse-score-opt (doc idx)
            match (cirru/node-at doc idx)
              (:nil) (Result :ok None)
              (:number n)
                Result :ok $ Some n
              (:string s)
                if (&= s |) (Result :ok None)
                  match (parse-float s)
                    (:ok n)
                      Result :ok $ Some n
                    (:err msg) (Result :err msg)
              _ $ Result :err "|Emotion score must be Number or numeric String"
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result (Option Number) String
        'parse-user-record $ %{} 'CodeEntry (:doc "|Decode persisted UserRecord from storage.cirru")
          :code $ quote $ defn parse-user-record (doc fallback-id idx)
            let
                uid $ match (cirru/map-get-tag doc idx |id)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) (Some fallback-id)
                  (:none) (Some fallback-id)
                name? $ match (cirru/map-get-tag doc idx |name)
                  (:some i) (cirru/as-string doc i)
                  (:none) (Result :err "|User missing :name")
                nick $ match (cirru/map-get-tag doc idx |nickname)
                  (:some i)
                    .unwrap-or (cirru/as-opt-string doc i) (Some |)
                  (:none) None
                avatar? $ match (cirru/map-get-tag doc idx |avatar)
                  (:some i) (cirru/as-opt-string doc i)
                  (:none) (Result :ok None)
                pwd? $ match (cirru/map-get-tag doc idx |password)
                  (:some i) (cirru/as-string doc i)
                  (:none) (Result :err "|User missing :password")
                emotions? $ match (cirru/map-get-tag doc idx |emotions)
                  (:none)
                    Result :ok $ {}
                  (:some ei)
                    match (cirru/map-pairs doc ei)
                      (:err msg) (Result :err msg)
                      (:ok pairs)
                        parse-emotions-map doc pairs 0 (&list:count pairs) ({})
                moods? $ match (cirru/map-get-tag doc idx |moods)
                  (:none)
                    Result :ok $ {}
                  (:some mi)
                    match (cirru/map-pairs doc mi)
                      (:err msg) (Result :err msg)
                      (:ok pairs)
                        parse-moods-map doc pairs 0 (&list:count pairs) ({})
              match name?
                (:err msg) (Result :err msg)
                (:ok uname)
                  match pwd?
                    (:err msg) (Result :err msg)
                    (:ok pwd)
                      match avatar?
                        (:err msg) (Result :err msg)
                        (:ok av)
                          match emotions?
                            (:err msg) (Result :err msg)
                            (:ok ems)
                              match moods?
                                (:err msg) (Result :err msg)
                                (:ok mds)
                                  Result :ok $ UserRecord :id (.unwrap-or uid fallback-id) :name uname :nickname (.unwrap-or nick uname) :avatar av :password pwd :emotions ems :moods mds
          :schema $ quote $ Fn cirru/EdnDoc String Number
            -> $ Result UserRecord String
        'parse-users-loop $ %{} 'CodeEntry
          :doc "|Decode Map String UserRecord entries from storage.cirru"
          :code $ quote $ defn parse-users-loop (doc pairs idx total acc)
            if (&>= idx total) (Result :ok acc)
              let
                  pair $ &list:nth pairs idx
                match
                  cirru/as-string doc $ :key pair
                  (:err msg) (Result :err msg)
                  (:ok uid)
                    match
                      parse-user-record doc uid $ :val pair
                      (:err msg) (Result :err msg)
                      (:ok u)
                        recur doc pairs (&+ idx 1) total $ assoc acc uid u
          :schema $ quote $ Fn cirru/EdnDoc (List cirru/EdnMapPair) Number Number (Map String UserRecord)
            -> $ Result (Map String UserRecord) String
        'parse-wire-op $ %{} 'CodeEntry
          :doc "|Parse ws-edn Cirru EDN string into closed WireOp"
          :code $ quote $ defn parse-wire-op (wire-edn)
            match (cirru/parse-cirru-edn-doc wire-edn)
              (:err msg) (Result :err msg)
              (:ok doc)
                match
                  cirru/as-tuple doc $ :root doc
                  (:err msg) (Result :err msg)
                  (:ok items)
                    if
                      &< (&list:count items) 2
                      Result :err "|Wire operation tuple requires tag and payload"
                      match
                        cirru/as-tag doc $ &list:nth items 0
                        (:err msg) (Result :err msg)
                        (:ok tag) (parse-wire-op-doc doc items tag)
          :schema $ quote $ Fn String
            -> $ Result WireOp String
        'parse-wire-op-doc $ %{} 'CodeEntry (:doc "|Decode parsed wire tuple into closed WireOp")
          :code $ quote $ defn parse-wire-op-doc (doc items tag)
            if
              &< (&list:count items) 2
              cond
                  &= tag |user/log-out
                  Result :ok $ WireOp :user/log-out
                true $ Result :err "|Wire operation tuple requires tag and payload"
              let
                  payload-idx $ &list:nth items 1
                cond
                    &= tag |user/log-in
                    match (parse-credentials-pair doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok creds)
                        Result :ok $ WireOp :user/log-in (:username creds) (:password creds)
                  (&= tag |user/sign-up)
                    match (parse-credentials-pair doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok creds)
                        Result :ok $ WireOp :user/sign-up (:username creds) (:password creds)
                  (&= tag |user/log-out)
                    Result :ok $ WireOp :user/log-out
                  (&= tag |router/change)
                    match (parse-router-state doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok r)
                        Result :ok $ WireOp :router/change r
                  (&= tag |emotion/create-one)
                    match (parse-emotion-draft doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok draft)
                        Result :ok $ WireOp :emotion/create-one draft
                  (&= tag |emotion/remove-one)
                    match (cirru/as-string doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok eid)
                        Result :ok $ WireOp :emotion/remove-one eid
                  (&= tag |mood/create-one)
                    let
                        eid? $ match (cirru/map-get-tag doc payload-idx |emotion-id)
                          (:none) (Result :ok None)
                          (:some i) (cirru/as-opt-string doc i)
                        txt? $ match (cirru/map-get-tag doc payload-idx |text)
                          (:none) (Result :ok |)
                          (:some i)
                            match (cirru/as-opt-string doc i)
                              (:err msg) (Result :err msg)
                              (:ok opt)
                                Result :ok $ .unwrap-or opt |
                      match eid?
                        (:err msg) (Result :err msg)
                        (:ok eid)
                          match txt?
                            (:err msg) (Result :err msg)
                            (:ok txt)
                              Result :ok $ WireOp :mood/create-one $ MoodDraft :emotion-id eid :text txt
                  (&= tag |mood/remove-one)
                    match (cirru/as-string doc payload-idx)
                      (:err msg) (Result :err msg)
                      (:ok mid)
                        Result :ok $ WireOp :mood/remove-one mid
                  (&= tag |session/remove-message)
                    match (cirru/node-at doc payload-idx)
                      (:string s)
                        Result :ok $ WireOp :session/remove-message s
                      (:map _)
                        match (cirru/map-get-tag doc payload-idx |id)
                          (:none) (Result :err "|session/remove-message missing :id")
                          (:some i)
                            match (cirru/as-string doc i)
                              (:err msg) (Result :err msg)
                              (:ok mid)
                                Result :ok $ WireOp :session/remove-message mid
                      _ $ Result :err "|Expected string or map with :id for :session/remove-message"
                  true $ Result :err $ &str:concat "|Unknown Pumila wire operation: " tag
          :schema $ quote $ Fn cirru/EdnDoc (List Number) String
            -> $ Result WireOp String
        'project-client-twig $ %{} 'CodeEntry
          :doc "|Project closed TwigVal view for a session matching app.twig.container/twig-container"
          :code $ quote $ defn project-client-twig (db sess reel-length now-ms)
            let
                user? $ match (:user-id sess)
                  (:none) None
                  (:some uid)
                    &map:get (:users db) uid
                logged-in? $ .some? user?
                sess-route-str $ route-tag->str $ :name (:router sess)
                base-entries $ []
                  edn-diff/twig-entry-tag |logged-in? $ edn-diff/TwigVal :bool logged-in?
                  edn-diff/twig-entry-tag |session $ cr/twig-session sess sess-route-str
                  edn-diff/twig-entry-tag |reel-length $ edn-diff/TwigVal :number reel-length
                all-entries $ match user?
                  (:none) base-entries
                  (:some user)
                    let
                        router $ :router sess
                        rname $ :name router
                        rdata $ cond
                            &= rname :home
                            edn-diff/TwigVal :map $ []
                              edn-diff/twig-entry-tag |emotions $ twig-emotion-map $ :emotions user
                              edn-diff/twig-entry-tag |moods $ twig-mood-map $ top-8-moods (:moods user)
                          (&= rname :history)
                            edn-diff/TwigVal :map $ []
                              edn-diff/twig-entry-tag |emotions $ twig-emotion-map $ :emotions user
                              edn-diff/twig-entry-tag |moods $ twig-mood-map $ :moods user
                          (&= rname :emotions)
                            twig-emotion-map $ :emotions user
                          (&= rname :edit-emotion)
                            match (:data router)
                              (:none) (edn-diff/TwigVal :nil)
                              (:some eid)
                                match
                                  &map:get (:emotions user) eid
                                  (:none) (edn-diff/TwigVal :nil)
                                  (:some e) (twig-emotion e)
                          (&= rname :profile)
                            cr/twig-profile-map $ project-members (:sessions db) (:users db)
                          true $ edn-diff/TwigVal :map $ []
                        rview $ edn-diff/TwigVal :map $ []
                          edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ route-tag->str rname
                          edn-diff/twig-entry-tag |title $ edn-diff/twig-opt-str $ :title router
                          edn-diff/twig-entry-tag |data rdata
                        color $ std-pure/hex-color-from-seed $ &+ now-ms (&* reel-length 65793)
                      concat base-entries $ []
                        edn-diff/twig-entry-tag |user $ twig-user-view user
                        edn-diff/twig-entry-tag |router rview
                        edn-diff/twig-entry-tag |count $ edn-diff/TwigVal :number $ &map:count (:sessions db)
                        edn-diff/twig-entry-tag |color $ edn-diff/TwigVal :string color
              edn-diff/TwigVal :map all-entries
          :schema $ quote $ Fn PumilaDb cr/SessionRecord Number Number (-> edn-diff/TwigVal)
          :tests $ [] $ %{} 'TestEntry (:name |compat-with-apply-server-patch)
            :code $ quote $ let
                db0 $ empty-db
                c1 $ apply-connect db0 1
                db1 $ :db c1
                signup-wire "|:: :user/sign-up $ [] |alice |123456"
                op1 $ .unwrap $ parse-wire-op signup-wire
                s1 $ apply-wire-op db1 op1 1 |u1 100
                db2 $ :db s1
                emo-wire "|:: :emotion/create-one $ {} (:text |Calm) (:score |8) (:color |#44aa88)"
                op2 $ .unwrap $ parse-wire-op emo-wire
                s2 $ apply-wire-op db2 op2 1 |e1 101
                db3 $ :db s2
                mood-wire "|:: :mood/create-one $ {} (:emotion-id |e1) (:text |Morning)"
                op3 $ .unwrap $ parse-wire-op mood-wire
                s3 $ apply-wire-op db3 op3 1 |m1 102
                db4 $ :db s3
                v1 $ project-client-twig db2
                  .unwrap $ &map:get (:sessions db2) 1
                  , 1 100
                v2 $ project-client-twig db4
                  .unwrap $ &map:get (:sessions db4) 1
                  , 3 102
                patch1 $ .unwrap $ edn-diff/diff-client-twig None v1
                patch2 $ .unwrap $ edn-diff/diff-client-twig (Some v1) v2
                changes1 $ .unwrap $ app.schema/parse-patch-frame patch1
                changes2 $ .unwrap $ app.schema/parse-patch-frame patch2
                store1 $ .unwrap $ app.schema/apply-server-patch None changes1
                store2 $ .unwrap $ app.schema/apply-server-patch (Some store1) changes2
                snap $ fmt-db-snapshot db4
                restored $ .unwrap $ parse-db-snapshot snap
              assert= (Some true) (get store2 :logged-in?)
              assert= (Some |alice)
                app.schema/lookup-path store2 $ [] :user :name
              assert= (Some 8)
                app.schema/lookup-path store2 $ [] :router :data :emotions |e1 :score
              assert= (Some |Morning)
                app.schema/lookup-path store2 $ [] :router :data :moods |m1 :text
              assert= (Some true)
                .map
                  &map:get (:users restored) |u1
                  fn (u)
                    = (:password u) (std-pure/md5 |123456)
            :tags $ #{} :unit
        'project-members $ %{} 'CodeEntry
          :doc "|Project connected sessions map sid -> Option username matching twig-members"
          :code $ quote $ defn project-members (sessions users)
            &map:fold-kv sessions ({})
              fn (acc sid sess)
                let
                    uname $ match (:user-id sess)
                      (:none) None
                      (:some uid)
                        match (&map:get users uid)
                          (:none) None
                          (:some u)
                            Some $ :name u
                  assoc acc sid uname
          :schema $ quote $ Fn (Map Number cr/SessionRecord) (Map String UserRecord)
            -> $ Map Number $ Option String
        'reel-op-mutates-users? $ %{} 'CodeEntry
          :doc "|Check whether applying ReelOp updates persisted :users state"
          :code $ quote $ defn reel-op-mutates-users? (db action sid)
            match action
              (:reset) false
              (:merge) false
              (:domain op)
                match op
                  (:user/sign-up username _pwd)
                    .none? $ find-user-by-name (:users db) username
                  (:emotion/create-one _)
                    .some? $ lookup-authed-user db sid
                  (:emotion/remove-one _)
                    .some? $ lookup-authed-user db sid
                  (:mood/create-one _)
                    .some? $ lookup-authed-user db sid
                  (:mood/remove-one _)
                    .some? $ lookup-authed-user db sid
                  _ false
          :schema $ quote $ Fn PumilaDb (cumulo-reel.core/ReelOp WireOp) Number (-> Bool)
        'route-str->tag $ %{} 'CodeEntry
          :doc "|Map known route tag names without runtime tag interning"
          :code $ quote $ defn route-str->tag (s)
            cond
                &= s |home
                , :home
              (&= s |history) :history
              (&= s |emotions) :emotions
              (&= s |edit-emotion) :edit-emotion
              (&= s |profile) :profile
              true :unknown
          :schema $ quote $ Fn String (-> Tag)
        'route-tag->str $ %{} 'CodeEntry (:doc "|Format known route Tag without reflection")
          :code $ quote $ defn route-tag->str (t)
            cond
                &= t :home
                , |home
              (&= t :history) |history
              (&= t :emotions) |emotions
              (&= t :edit-emotion) |edit-emotion
              (&= t :profile) |profile
              true |unknown
          :schema $ quote $ Fn Tag (-> String)
        'top-8-moods $ %{} 'CodeEntry
          :doc "|Select top 8 newest moods sorted descending by :time"
          :code $ quote $ defn top-8-moods (moods)
            let
                top-list $ &map:fold-kv moods ([])
                  fn (acc _id m)
                    insert-top-mood acc m 0 ([]) false
              foldl top-list ({})
                fn (acc m)
                  assoc acc (:id m) m
          :schema $ quote $ Fn (Map String MoodRecord)
            -> $ Map String MoodRecord
        'twig-emotion $ %{} 'CodeEntry (:doc "|Encode EmotionRecord into TwigVal")
          :code $ quote $ defn twig-emotion (e)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id e
              edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text e
              edn-diff/twig-entry-tag |score $ edn-diff/TwigVal :number $ :score e
              edn-diff/twig-entry-tag |color $ edn-diff/TwigVal :string $ :color e
          :schema $ quote $ Fn EmotionRecord (-> edn-diff/TwigVal)
        'twig-emotion-map $ %{} 'CodeEntry (:doc "|Encode Map String EmotionRecord into TwigVal")
          :code $ quote $ defn twig-emotion-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k e)
                append acc $ edn-diff/twig-entry-str k $ twig-emotion e
          :schema $ quote $ Fn (Map String EmotionRecord) (-> edn-diff/TwigVal)
        'twig-mood $ %{} 'CodeEntry (:doc "|Encode MoodRecord into TwigVal")
          :code $ quote $ defn twig-mood (m)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id m
              edn-diff/twig-entry-tag |emotion-id $ edn-diff/twig-opt-str $ :emotion-id m
              edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text m
              edn-diff/twig-entry-tag |time $ edn-diff/TwigVal :number $ :time m
          :schema $ quote $ Fn MoodRecord (-> edn-diff/TwigVal)
        'twig-mood-map $ %{} 'CodeEntry (:doc "|Encode Map String MoodRecord into TwigVal")
          :code $ quote $ defn twig-mood-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k mood)
                append acc $ edn-diff/twig-entry-str k $ twig-mood mood
          :schema $ quote $ Fn (Map String MoodRecord) (-> edn-diff/TwigVal)
        'twig-user-view $ %{} 'CodeEntry
          :doc "|Encode UserRecord public projection (excluding password and moods) into TwigVal"
          :code $ quote $ defn twig-user-view (u)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id u
              edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :string $ :name u
              edn-diff/twig-entry-tag |nickname $ edn-diff/TwigVal :string $ :nickname u
              edn-diff/twig-entry-tag |avatar $ edn-diff/twig-opt-str $ :avatar u
              edn-diff/twig-entry-tag |emotions $ twig-emotion-map $ :emotions u
          :schema $ quote $ Fn UserRecord (-> edn-diff/TwigVal)
      :ns $ %{} 'NsEntry
        :doc "|Closed-type domain model, ws-edn codec, and ecosystem-backed TwigVal projector for Pumila WASI"
        :code $ quote $ ns app.wasi-model
          :require (calcit.std.cirru-edn :as cirru) (calcit.std.pure :as std-pure) (cumulo-reel.realtime :as cr) (recollect.edn-diff :as edn-diff)
    'app.wasi.config $ %{} 'FileEntry
      :defs $ {}
        'AppConfig $ %{} 'CodeEntry
          :code $ quote $ defstruct AppConfig (:unionid-token String) (:jwt-secret Buffer) (:session-key Buffer) (:cookie-name String)
            :invite-code $ Option String
            :dev-mode Bool
          :schema $ quote StructDef
        'build-app-config $ %{} 'CodeEntry
          :code $ quote $ defn build-app-config (app-env unionid-tok jwt-sec session-key-raw invite-code)
            fn-type $ Fn (Option String) (Option String) (Option String) (Option String) (Option String)
              -> $ Result AppConfig String
            let
                dev? $ dev-env? app-env
              match (resolve-secret unionid-tok dev? |pumila-dev-unionid-token-2026 |UNIONID_AUTH_TOKEN)
                (:err msg) (Result :err msg)
                (:ok resolved-unid)
                  match (resolve-secret jwt-sec dev? |pumila-dev-jwt-hs256-secret-key-2026! |APP_JWT_SECRET)
                    (:err msg) (Result :err msg)
                    (:ok resolved-jwt-str)
                      let
                          jwt-buf $ .to-utf8-bytes resolved-jwt-str
                        if
                          < (.len jwt-buf) 32
                          Result :err "|APP_JWT_SECRET must be at least 32 UTF-8 bytes for HS256"
                          match
                            resolve-secret session-key-raw dev? |0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef |APP_SESSION_KEY
                            (:err msg) (Result :err msg)
                            (:ok resolved-session-raw)
                              match (parse-session-key resolved-session-raw)
                                (:err msg) (Result :err msg)
                                (:ok session-buf)
                                  Result :ok $ AppConfig :unionid-token resolved-unid :jwt-secret jwt-buf :session-key session-buf :cookie-name |pumila_session :invite-code (non-empty-opt invite-code) :dev-mode dev?
          :schema $ quote $ Fn (Option String) (Option String) (Option String) (Option String) (Option String)
            -> $ Result AppConfig String
          :tests $ [] $ %{} 'TestEntry (:name |config-fail-closed-and-key-formats)
            :code $ quote $ do
              assert= true $ .err? $ app.wasi.config/build-app-config None None None None None
              assert= true $ .err? $ app.wasi.config/build-app-config (Some |dev) None None (Some |short-key) None
              match
                app.wasi.config/build-app-config (Some |dev) None None None None
                (:err msg) (raise msg)
                (:ok cfg)
                  do
                    assert= true $ :dev-mode cfg
                    assert= |pumila_session $ :cookie-name cfg
                    assert= 32 $ .len $ :session-key cfg
                    assert= None $ :invite-code cfg
              match
                app.wasi.config/build-app-config (Some |prod) (Some |unid-tok) (Some |0123456789abcdef0123456789abcdef) (Some |0123456789abcdef0123456789abcdef) (Some |secret-invite)
                (:err msg) (raise msg)
                (:ok cfg)
                  do
                    assert= false $ :dev-mode cfg
                    assert= 32 $ .len $ :session-key cfg
                    assert= (Some |secret-invite) (:invite-code cfg)
            :tags $ #{} :pure
        'dev-env? $ %{} 'CodeEntry
          :code $ quote $ defn dev-env? (env-opt)
            fn-type $ Fn (Option String) (-> Bool)
            match env-opt
              (:none) false
              (:some raw)
                let
                    trimmed $ .trim raw "| "
                  or (= trimmed |dev)
                    or (= trimmed |development) (= trimmed |local)
          :schema $ quote $ Fn (Option String) (-> Bool)
        'load-app-config $ %{} 'CodeEntry
          :code $ quote $ defn load-app-config ()
            fn-type $ Fn
              -> $ Result AppConfig String
              :features :env :io
            let
                session-key-env $ match
                  non-empty-opt $ get-env |APP_SESSION_KEY
                  (:some v) (Some v)
                  (:none) (get-env |APP_COOKIE_KEY_HEX)
              build-app-config (get-env |APP_ENV) (get-env |UNIONID_AUTH_TOKEN) (get-env |APP_JWT_SECRET) session-key-env $ get-env |PUMILA_INVITE_CODE
          :schema $ quote $ Fn
            -> $ Result AppConfig String
            :features :env :io
        'non-empty-opt $ %{} 'CodeEntry
          :code $ quote $ defn non-empty-opt (opt)
            fn-type $ Fn (Option String)
              -> $ Option String
            match opt
              (:none) None
              (:some raw)
                let
                    trimmed $ .trim raw "| "
                  if (.empty? trimmed) None $ Some trimmed
          :schema $ quote $ Fn (Option String)
            -> $ Option String
        'parse-session-key $ %{} 'CodeEntry
          :code $ quote $ defn parse-session-key (raw)
            fn-type $ Fn String $ -> (Result Buffer String)
            if
              = (.len raw) 64
              match (hex->buffer raw)
                (:ok buf)
                  if
                    = (.len buf) 32
                    Result :ok buf
                    Result :err "|APP_SESSION_KEY decoded hex length must be 32 bytes"
                (:err _)
                  Result :err "|APP_SESSION_KEY (64 chars) is not valid hexadecimal"
              let
                  raw-buf $ .to-utf8-bytes raw
                if
                  = (.len raw-buf) 32
                  Result :ok raw-buf
                  Result :err "|APP_SESSION_KEY must be 64 hex characters or 32 UTF-8 bytes"
          :schema $ quote $ Fn String
            -> $ Result Buffer String
        'resolve-secret $ %{} 'CodeEntry
          :code $ quote $ defn resolve-secret (opt dev? dev-fallback env-name)
            fn-type $ Fn (Option String) Bool String String $ -> (Result String String)
            match (non-empty-opt opt)
              (:some val) (Result :ok val)
              (:none)
                if dev? (Result :ok dev-fallback)
                  Result :err $ str "|missing required secret environment variable " env-name "| (set APP_ENV=dev to allow local development defaults)"
          :schema $ quote $ Fn (Option String) Bool String String
            -> $ Result String String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.config $ :require
          calcit.web.auth :refer $ hex->buffer
    'app.wasi.db $ %{} 'FileEntry
      :defs $ {}
        'db-create-emotion $ %{} 'CodeEntry
          :code $ quote $ defn db-create-emotion (backend req-id owner name score color note now-ms)
            fn-type $ Fn UnidBackend String String String Number String String Number
              -> $ Result EmotionRecord UnidError
              :features :io
            let?
                eid $ next-id-from-table backend (str req-id |-next-eid) |emotions
              let
                  em $ EmotionRecord :id eid :owner-username owner :name name :score score :color color :note note :created-at-ms now-ms
                  q $ with-param
                    query-request (str req-id |-ins-em) "|insert emotions $row\nreturning"
                    , |row $ encode-emotion-row em
                let?
                    resp $ execute-backend backend q
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert emotions returned no rows"
                    (:some row)
                      match (decode-emotion-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved) (Result :ok saved)
          :schema $ quote $ Fn UnidBackend String String String Number String String Number
            -> $ Result EmotionRecord UnidError
            :features :io
        'db-create-mood $ %{} 'CodeEntry
          :code $ quote $ defn db-create-mood
            backend req-id owner emotion-id emotion-name emotion-color score note logged-at-ms
            fn-type $ Fn UnidBackend String String Number String String Number String Number
              -> $ Result MoodRecord UnidError
              :features :io
            let?
                mid $ next-id-from-table backend (str req-id |-next-mid) |moods
              let
                  m $ MoodRecord :id mid :owner-username owner :emotion-id emotion-id :emotion-name emotion-name :emotion-color emotion-color :score score :note note :logged-at-ms logged-at-ms
                  q $ with-param
                    query-request (str req-id |-ins-mood) "|insert moods $row\nreturning"
                    , |row $ encode-mood-row m
                let?
                    resp $ execute-backend backend q
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert moods returned no rows"
                    (:some row)
                      match (decode-mood-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved) (Result :ok saved)
          :schema $ quote $ Fn UnidBackend String String Number String String Number String Number
            -> $ Result MoodRecord UnidError
            :features :io
        'db-delete-emotion $ %{} 'CodeEntry
          :code $ quote $ defn db-delete-emotion (backend req-id id owner)
            fn-type $ Fn UnidBackend String Number String
              -> $ Result Bool UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-del-em) "|delete emotions\nfilter id == $id && owner_username == $owner\nreturning"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                Result :ok $ >
                  .len $ :rows resp
                  , 0
          :schema $ quote $ Fn UnidBackend String Number String
            -> $ Result Bool UnidError
            :features :io
        'db-delete-mood $ %{} 'CodeEntry
          :code $ quote $ defn db-delete-mood (backend req-id id owner)
            fn-type $ Fn UnidBackend String Number String
              -> $ Result Bool UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-del-mood) "|delete moods\nfilter id == $id && owner_username == $owner\nreturning"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                Result :ok $ >
                  .len $ :rows resp
                  , 0
          :schema $ quote $ Fn UnidBackend String Number String
            -> $ Result Bool UnidError
            :features :io
        'db-find-owner-emotion $ %{} 'CodeEntry
          :code $ quote $ defn db-find-owner-emotion (backend req-id id owner)
            fn-type $ Fn UnidBackend String Number String
              -> $ Result (Option EmotionRecord) UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-find-em) "|from emotions\nfilter id == $id && owner_username == $owner\ntake 1"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-emotion-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok em)
                        Result :ok $ Some em
          :schema $ quote $ Fn UnidBackend String Number String
            -> $ Result (Option EmotionRecord) UnidError
            :features :io
        'db-find-user-by-username $ %{} 'CodeEntry
          :code $ quote $ defn db-find-user-by-username (backend req-id username)
            fn-type $ Fn UnidBackend String String
              -> $ Result (Option AuthUserRecord) UnidError
              :features :io
            let
                q $ with-param
                  query-request (str req-id |-find-user) "|from users\nfilter username == $username\ntake 1"
                  , |username $ unid-text username
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-user-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok u)
                        Result :ok $ Some u
          :schema $ quote $ Fn UnidBackend String String
            -> $ Result (Option AuthUserRecord) UnidError
            :features :io
        'db-health $ %{} 'CodeEntry
          :code $ quote $ defn db-health (backend)
            fn-type $ Fn UnidBackend
              -> $ Result HealthStatus UnidError
              :features :io
            health-backend backend
          :schema $ quote $ Fn UnidBackend
            -> $ Result HealthStatus UnidError
            :features :io
        'db-insert-user-with-starters $ %{} 'CodeEntry
          :code $ quote $ defn db-insert-user-with-starters (backend req-id username nickname password-hash now-ms)
            fn-type $ Fn UnidBackend String String String String Number
              -> $ Result AuthUserRecord UnidError
              :features :io
            let?
                uid $ next-id-from-table backend (str req-id |-next-uid) |users
                eid0 $ next-id-from-table backend (str req-id |-next-eid) |emotions
              let
                  user $ AuthUserRecord :id uid :username username :nickname nickname :password-hash password-hash :created-at-ms now-ms
                  starters $ starter-emotions-for-user username eid0 now-ms
                  stmts $ [] "|insert many emotions $starters" "|insert users $user\nreturning"
                  params $ {}
                    |starters $ unid-list $ .map starters encode-emotion-row
                    |user $ encode-user-row user
                let?
                    resp $ execute-script backend (str req-id |-reg-seed) stmts params
                  match
                    .first $ :rows resp
                    (:none)
                      Result :err $ decode-err "|insert users returned no rows"
                    (:some row)
                      match (decode-user-row row)
                        (:err msg)
                          Result :err $ decode-err msg
                        (:ok saved-user) (Result :ok saved-user)
          :schema $ quote $ Fn UnidBackend String String String String Number
            -> $ Result AuthUserRecord UnidError
            :features :io
        'db-list-emotions $ %{} 'CodeEntry
          :code $ quote $ defn db-list-emotions (backend req-id owner)
            fn-type $ Fn UnidBackend String String
              -> $ Result (List EmotionRecord) UnidError
              :features :io
            let
                q $ with-param
                  query-request (str req-id |-list-em) "|from emotions\nfilter owner_username == $owner\nsort id"
                  , |owner $ unid-text owner
              match (execute-backend backend q)
                (:err err) (Result :err err)
                (:ok resp)
                  decode-emotion-rows-loop (:rows resp) 0
                    .len $ :rows resp
                    []
          :schema $ quote $ Fn UnidBackend String String
            -> $ Result (List EmotionRecord) UnidError
            :features :io
        'db-list-moods $ %{} 'CodeEntry
          :code $ quote $ defn db-list-moods (backend req-id owner)
            fn-type $ Fn UnidBackend String String
              -> $ Result (List MoodRecord) UnidError
              :features :io
            let
                q $ with-param
                  query-request (str req-id |-list-moods) "|from moods\nfilter owner_username == $owner\nsort -logged_at_ms"
                  , |owner $ unid-text owner
              match (execute-backend backend q)
                (:err err) (Result :err err)
                (:ok resp)
                  decode-mood-rows-loop (:rows resp) 0
                    .len $ :rows resp
                    []
          :schema $ quote $ Fn UnidBackend String String
            -> $ Result (List MoodRecord) UnidError
            :features :io
        'db-update-emotion $ %{} 'CodeEntry
          :code $ quote $ defn db-update-emotion (backend req-id id owner name score color note)
            fn-type $ Fn UnidBackend String Number String String Number String String
              -> $ Result (Option EmotionRecord) UnidError
              :features :io
            let
                q $ with-params
                  query-request (str req-id |-upd-em) "|update emotions\nfilter id == $id && owner_username == $owner\nset name = $name\nset score = $score\nset color = $color\nset note = $note\nreturning"
                  {}
                    |id $ unid-int id
                    |owner $ unid-text owner
                    |name $ unid-text name
                    |score $ unid-int score
                    |color $ unid-text color
                    |note $ unid-text note
              let?
                  resp $ execute-backend backend q
                match
                  .first $ :rows resp
                  (:none) (Result :ok None)
                  (:some row)
                    match (decode-emotion-row row)
                      (:err msg)
                        Result :err $ decode-err msg
                      (:ok em)
                        Result :ok $ Some em
          :schema $ quote $ Fn UnidBackend String Number String String Number String String
            -> $ Result (Option EmotionRecord) UnidError
            :features :io
        'decode-emotion-rows-loop $ %{} 'CodeEntry
          :code $ quote $ defn decode-emotion-rows-loop (rows idx n acc)
            fn-type $ Fn
              List $ Map String UnidValue
              , Number Number (List EmotionRecord)
                -> $ Result (List EmotionRecord) UnidError
            if (>= idx n) (Result :ok acc)
              match (.get rows idx)
                (:none) (Result :ok acc)
                (:some row)
                  match (decode-emotion-row row)
                    (:err msg)
                      Result :err $ decode-err msg
                    (:ok em)
                      recur rows (+ idx 1) n $ .append acc em
          :schema $ quote $ Fn
            List $ Map String UnidValue
            , Number Number (List EmotionRecord)
              -> $ Result (List EmotionRecord) UnidError
        'decode-err $ %{} 'CodeEntry
          :code $ quote $ defn decode-err (msg)
            fn-type $ Fn String $ -> UnidError
            unid-error |E_DECODE msg
          :schema $ quote $ Fn String (-> UnidError)
        'decode-mood-rows-loop $ %{} 'CodeEntry
          :code $ quote $ defn decode-mood-rows-loop (rows idx n acc)
            fn-type $ Fn
              List $ Map String UnidValue
              , Number Number (List MoodRecord)
                -> $ Result (List MoodRecord) UnidError
            if (>= idx n) (Result :ok acc)
              match (.get rows idx)
                (:none) (Result :ok acc)
                (:some row)
                  match (decode-mood-row row)
                    (:err msg)
                      Result :err $ decode-err msg
                    (:ok m)
                      recur rows (+ idx 1) n $ .append acc m
          :schema $ quote $ Fn
            List $ Map String UnidValue
            , Number Number (List MoodRecord)
              -> $ Result (List MoodRecord) UnidError
        'pumila-wasi-backend $ %{} 'CodeEntry
          :code $ quote $ defn pumila-wasi-backend (cfg)
            fn-type $ Fn AppConfig $ -> UnidBackend
            wasi-backend $ with-bearer-token (default-client-config) (:unionid-token cfg)
          :schema $ quote $ Fn AppConfig (-> UnidBackend)
        'unid-error->api-error $ %{} 'CodeEntry
          :code $ quote $ defn unid-error->api-error (err req-id)
            fn-type $ Fn UnidError String $ -> ApiError
            let
                code $ :code err
                msg $ :message err
                base $ cond
                    or (= code |E_UNIQUE) (= code |E_CONFLICT)
                    conflict-error msg
                  (or (= code |E_VALIDATION) (= code |E_SYNTAX))
                    bad-request msg
                  true $ bad-gateway $ str "|database error (" code "|): " msg
              with-error-request-id base req-id
          :schema $ quote $ Fn UnidError String (-> ApiError)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.db $ :require
          app.wasi.config :refer $ AppConfig
          app.wasi.domain :refer $ EmotionRecord MoodRecord conflict-error decode-emotion-row decode-mood-row decode-user-row encode-emotion-row encode-mood-row encode-user-row starter-emotions-for-user
          calcit.web.auth-routes :refer $ AuthUserRecord
          calcit.web.http :refer $ ApiError bad-gateway bad-request with-error-request-id
          unionid.client :refer $ UnidBackend execute-backend execute-script health-backend next-id-from-table wasi-backend
          unionid.protocol :refer $ HealthStatus UnidError query-request unid-error with-param with-params
          unionid.wasi :refer $ default-client-config with-bearer-token
          unionid.wire :refer $ UnidValue unid-int unid-list unid-text
    'app.wasi.domain $ %{} 'FileEntry
      :defs $ {}
        'AuthUser $ %{} 'CodeEntry
          :code $ quote $ defstruct AuthUser (:id Number) (:username String) (:nickname String)
          :schema $ quote StructDef
        'DailyStat $ %{} 'CodeEntry
          :code $ quote $ defstruct DailyStat (:date String) (:label String) (:count Number)
          :schema $ quote StructDef
        'EmotionRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct EmotionRecord (:id Number) (:owner-username String) (:name String) (:score Number) (:color String) (:note String) (:created-at-ms Number)
          :schema $ quote StructDef
        'EmotionStat $ %{} 'CodeEntry
          :code $ quote $ defstruct EmotionStat (:emotion-id Number) (:name String) (:color String) (:score Number) (:count Number) (:share Number)
          :schema $ quote StructDef
        'HealthInfo $ %{} 'CodeEntry
          :code $ quote $ defstruct HealthInfo (:ok Bool) (:service String) (:db-ok Bool) (:read-only Bool)
          :schema $ quote StructDef
        'MoodRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct MoodRecord (:id Number) (:owner-username String) (:emotion-id Number) (:emotion-name String) (:emotion-color String) (:score Number) (:note String) (:logged-at-ms Number)
          :schema $ quote StructDef
        'MoodStats $ %{} 'CodeEntry
          :code $ quote $ defstruct MoodStats (:total-count Number) (:total-emotions Number) (:avg-score Number) (:last-7d-count Number) (:last-30d-count Number)
            :by-emotion $ List EmotionStat
            :daily-counts $ List DailyStat
          :schema $ quote StructDef
        'build-daily-counts-loop $ %{} 'CodeEntry $ :code
          quote $ defn build-daily-counts-loop (today-day day-counts idx total-days acc)
            fn-type $ Fn Number (Map Number Number) Number Number (List DailyStat)
              -> $ List DailyStat
            if (>= idx total-days) acc $ let
                day-idx $ - today-day $ - (- total-days 1) idx
                cnt $ match (.get day-counts day-idx)
                  (:some c) c
                  (:none) 0
              recur today-day day-counts (+ idx 1) total-days $ .append acc $ make-daily-stat day-idx cnt
        'build-emotion-stats-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-emotion-stats-loop (emotions counts total-count idx n acc)
            fn-type $ Fn (List EmotionRecord) (Map Number Number) Number Number Number (List EmotionStat)
              -> $ List EmotionStat
            if (>= idx n) acc $ match (.get emotions idx)
              (:none) acc
              (:some em)
                let
                    cnt $ match
                      .get counts $ :id em
                      (:some c) c
                      (:none) 0
                    share $ if (<= total-count 0) 0 $ round
                      * (/ cnt total-count) 100
                    stat $ EmotionStat :emotion-id (:id em) :name (:name em) :color (:color em) :score (:score em) :count cnt :share share
                    next-acc $ insert-emotion-stat-loop acc stat 0 (.len acc) ([]) false
                  recur emotions counts total-count (+ idx 1) n next-acc
          :schema $ quote $ Fn (List EmotionRecord) (Map Number Number) Number Number Number (List EmotionStat)
            -> $ List EmotionStat
        'compute-mood-stats $ %{} 'CodeEntry
          :code $ quote $ defn compute-mood-stats (moods emotions now-ms)
            fn-type $ Fn (List MoodRecord) (List EmotionRecord) Number $ -> MoodStats
            let
                n $ .len moods
                cutoff-7d $ - now-ms $ * 7 86400000
                cutoff-30d $ - now-ms $ * 30 86400000
                today-day $ ms->cn-day-index now-ms
              tally-moods-loop moods emotions 0 n 0 0 0 cutoff-7d cutoff-30d today-day ({}) ({})
          :schema $ quote $ Fn (List MoodRecord) (List EmotionRecord) Number (-> MoodStats)
        'conflict-error $ %{} 'CodeEntry
          :code $ quote $ defn conflict-error (msg)
            fn-type $ Fn String $ -> ApiError
            ApiError :status (assert-type 409 UInt16) :code |conflict :message msg :request-id None
          :schema $ quote $ Fn String (-> ApiError)
        'daily-stat->json $ %{} 'CodeEntry $ :code
          quote $ defn daily-stat->json (ds)
            fn-type $ Fn DailyStat $ -> JsonValue
            JsonValue :object $ {}
              |date $ JsonValue :string $ :date ds
              |label $ JsonValue :string $ :label ds
              |count $ JsonValue :number $ :count ds
        'decode-emotion-row $ %{} 'CodeEntry
          :code $ quote $ defn decode-emotion-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result EmotionRecord String
            match (row-safe-int row |id)
              (:err msg) (Result :err msg)
              (:ok id)
                match (row-text row |owner_username)
                  (:err msg) (Result :err msg)
                  (:ok owner)
                    match (row-text row |name)
                      (:err msg) (Result :err msg)
                      (:ok name)
                        match (row-safe-int row |score)
                          (:err msg) (Result :err msg)
                          (:ok score)
                            match (row-text row |color)
                              (:err msg) (Result :err msg)
                              (:ok color)
                                match (row-text row |note)
                                  (:err msg) (Result :err msg)
                                  (:ok note)
                                    match (row-safe-int row |created_at_ms)
                                      (:err msg) (Result :err msg)
                                      (:ok created-at-ms)
                                        Result :ok $ EmotionRecord :id id :owner-username owner :name name :score score :color color :note note :created-at-ms created-at-ms
          :schema $ quote $ Fn (Map String UnidValue)
            -> $ Result EmotionRecord String
        'decode-mood-row $ %{} 'CodeEntry
          :code $ quote $ defn decode-mood-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result MoodRecord String
            match (row-safe-int row |id)
              (:err msg) (Result :err msg)
              (:ok id)
                match (row-text row |owner_username)
                  (:err msg) (Result :err msg)
                  (:ok owner)
                    match (row-safe-int row |emotion_id)
                      (:err msg) (Result :err msg)
                      (:ok emotion-id)
                        match (row-text row |emotion_name)
                          (:err msg) (Result :err msg)
                          (:ok emotion-name)
                            match (row-text row |emotion_color)
                              (:err msg) (Result :err msg)
                              (:ok emotion-color)
                                match (row-safe-int row |score)
                                  (:err msg) (Result :err msg)
                                  (:ok score)
                                    match (row-text row |note)
                                      (:err msg) (Result :err msg)
                                      (:ok note)
                                        match (row-safe-int row |logged_at_ms)
                                          (:err msg) (Result :err msg)
                                          (:ok logged-at-ms)
                                            Result :ok $ MoodRecord :id id :owner-username owner :emotion-id emotion-id :emotion-name emotion-name :emotion-color emotion-color :score score :note note :logged-at-ms logged-at-ms
          :schema $ quote $ Fn (Map String UnidValue)
            -> $ Result MoodRecord String
        'decode-user-row $ %{} 'CodeEntry
          :code $ quote $ defn decode-user-row (row)
            fn-type $ Fn (Map String UnidValue)
              -> $ Result AuthUserRecord String
            match (row-safe-int row |id)
              (:err msg) (Result :err msg)
              (:ok id)
                match (row-text row |username)
                  (:err msg) (Result :err msg)
                  (:ok username)
                    match (row-text row |nickname)
                      (:err msg) (Result :err msg)
                      (:ok nickname)
                        match (row-text row |password_hash)
                          (:err msg) (Result :err msg)
                          (:ok phc)
                            match (row-safe-int row |created_at_ms)
                              (:err msg) (Result :err msg)
                              (:ok created-at-ms)
                                Result :ok $ AuthUserRecord :id id :username username :nickname nickname :password-hash phc :created-at-ms created-at-ms
          :schema $ quote $ Fn (Map String UnidValue)
            -> $ Result AuthUserRecord String
        'emotion->json $ %{} 'CodeEntry
          :code $ quote $ defn emotion->json (em)
            fn-type $ Fn EmotionRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id em
              |name $ JsonValue :string $ :name em
              |score $ JsonValue :number $ :score em
              |color $ JsonValue :string $ :color em
              |note $ JsonValue :string $ :note em
              |created_at_ms $ JsonValue :number $ :created-at-ms em
          :schema $ quote $ Fn EmotionRecord (-> JsonValue)
        'emotion-stat->json $ %{} 'CodeEntry
          :code $ quote $ defn emotion-stat->json (st)
            fn-type $ Fn EmotionStat $ -> JsonValue
            JsonValue :object $ {}
              |emotion_id $ JsonValue :number $ :emotion-id st
              |name $ JsonValue :string $ :name st
              |color $ JsonValue :string $ :color st
              |score $ JsonValue :number $ :score st
              |count $ JsonValue :number $ :count st
              |share $ JsonValue :number $ :share st
          :schema $ quote $ Fn EmotionStat (-> JsonValue)
        'encode-emotion-row $ %{} 'CodeEntry
          :code $ quote $ defn encode-emotion-row (em)
            fn-type $ Fn EmotionRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id em
              |owner_username $ unid-text $ :owner-username em
              |name $ unid-text $ :name em
              |score $ unid-int $ :score em
              |color $ unid-text $ :color em
              |note $ unid-text $ :note em
              |created_at_ms $ unid-int $ :created-at-ms em
          :schema $ quote $ Fn EmotionRecord (-> UnidValue)
        'encode-mood-row $ %{} 'CodeEntry
          :code $ quote $ defn encode-mood-row (m)
            fn-type $ Fn MoodRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id m
              |owner_username $ unid-text $ :owner-username m
              |emotion_id $ unid-int $ :emotion-id m
              |emotion_name $ unid-text $ :emotion-name m
              |emotion_color $ unid-text $ :emotion-color m
              |score $ unid-int $ :score m
              |note $ unid-text $ :note m
              |logged_at_ms $ unid-int $ :logged-at-ms m
          :schema $ quote $ Fn MoodRecord (-> UnidValue)
        'encode-user-row $ %{} 'CodeEntry
          :code $ quote $ defn encode-user-row (u)
            fn-type $ Fn AuthUserRecord $ -> UnidValue
            unid-record $ {}
              |id $ unid-int $ :id u
              |username $ unid-text $ :username u
              |nickname $ unid-text $ :nickname u
              |password_hash $ unid-text $ :password-hash u
              |created_at_ms $ unid-int $ :created-at-ms u
          :schema $ quote $ Fn AuthUserRecord (-> UnidValue)
        'expect-json-object $ %{} 'CodeEntry
          :code $ quote $ defn expect-json-object (doc)
            fn-type $ Fn JsonValue $ ->
              Result (Map String JsonValue) String
            match doc
              (:object m) (Result :ok m)
              _ $ Result :err "|expected JSON object"
          :schema $ quote $ Fn JsonValue
            -> $ Result (Map String JsonValue) String
        'extract-api-error-message $ %{} 'CodeEntry
          :code $ quote $ defn extract-api-error-message (body status)
            fn-type $ Fn String Number $ -> String
            let
                fallback $ str "|HTTP " status
              match (json:parse body)
                (:err _) fallback
                (:ok doc)
                  match (expect-json-object doc)
                    (:err _) fallback
                    (:ok obj)
                      match (.get obj |error)
                        (:some err-jv)
                          match (expect-json-object err-jv)
                            (:err _) fallback
                            (:ok err-obj)
                              match (json-opt-string err-obj |message)
                                (:ok opt-msg) (.unwrap-or opt-msg fallback)
                                (:err _) fallback
                        (:none)
                          match (json-opt-string obj |message)
                            (:ok opt-msg) (.unwrap-or opt-msg fallback)
                            (:err _) fallback
          :schema $ quote $ Fn String Number (-> String)
        'insert-emotion-stat-loop $ %{} 'CodeEntry $ :code
          quote $ defn insert-emotion-stat-loop (sorted item idx n acc inserted?)
            fn-type $ Fn (List EmotionStat) EmotionStat Number Number (List EmotionStat) Bool $ -> (List EmotionStat)
            if (>= idx n)
              if inserted? acc $ .append acc item
              match (.get sorted idx)
                (:none)
                  if inserted? acc $ .append acc item
                (:some cur)
                  let
                      before? $ and (not inserted?)
                        or
                          > (:count item) (:count cur)
                          and
                            = (:count item) (:count cur)
                            < (:emotion-id item) (:emotion-id cur)
                    if before?
                      recur sorted item (+ idx 1) n
                        .append (.append acc item) cur
                        , true
                      recur sorted item (+ idx 1) n (.append acc cur) inserted?
        'json->auth-user $ %{} 'CodeEntry
          :code $ quote $ defn json->auth-user (doc)
            fn-type $ Fn JsonValue $ -> (Result AuthUser String)
            match (expect-json-object doc)
              (:err msg) (Result :err msg)
              (:ok obj)
                match (json-req-int obj |id)
                  (:err msg) (Result :err msg)
                  (:ok id)
                    match (json-req-string obj |username)
                      (:err msg) (Result :err msg)
                      (:ok username)
                        match (json-req-string obj |nickname)
                          (:err msg) (Result :err msg)
                          (:ok nickname)
                            Result :ok $ AuthUser :id id :username username :nickname nickname
          :schema $ quote $ Fn JsonValue
            -> $ Result AuthUser String
        'json->daily-stat $ %{} 'CodeEntry $ :code
          quote $ defn json->daily-stat (doc)
            fn-type $ Fn JsonValue $ -> (Result DailyStat String)
            match (expect-json-object doc)
              (:err msg) (Result :err msg)
              (:ok obj)
                match (json-req-string obj |date)
                  (:err msg) (Result :err msg)
                  (:ok date-s)
                    match (json-req-string obj |label)
                      (:err msg) (Result :err msg)
                      (:ok label-s)
                        match (json-req-int obj |count)
                          (:err msg) (Result :err msg)
                          (:ok cnt)
                            Result :ok $ DailyStat :date date-s :label label-s :count cnt
        'json->daily-stats-loop $ %{} 'CodeEntry $ :code
          quote $ defn json->daily-stats-loop (items idx n acc)
            fn-type $ Fn (List JsonValue) Number Number (List DailyStat)
              -> $ Result (List DailyStat) String
            if (>= idx n) (Result :ok acc)
              match (.get items idx)
                (:none) (Result :ok acc)
                (:some item)
                  match (json->daily-stat item)
                    (:err msg) (Result :err msg)
                    (:ok ds)
                      recur items (+ idx 1) n $ .append acc ds
        'json->emotion $ %{} 'CodeEntry
          :code $ quote $ defn json->emotion (doc)
            fn-type $ Fn JsonValue $ -> (Result EmotionRecord String)
            match (expect-json-object doc)
              (:err msg) (Result :err msg)
              (:ok obj)
                match (json-req-int obj |id)
                  (:err msg) (Result :err msg)
                  (:ok id)
                    match (json-req-string obj |name)
                      (:err msg) (Result :err msg)
                      (:ok name)
                        match (json-req-int obj |score)
                          (:err msg) (Result :err msg)
                          (:ok score)
                            match (json-req-string obj |color)
                              (:err msg) (Result :err msg)
                              (:ok color)
                                match (json-req-string obj |note)
                                  (:err msg) (Result :err msg)
                                  (:ok note)
                                    match (json-req-int obj |created_at_ms)
                                      (:err msg) (Result :err msg)
                                      (:ok created-at-ms)
                                        Result :ok $ EmotionRecord :id id :owner-username | :name name :score score :color color :note note :created-at-ms created-at-ms
          :schema $ quote $ Fn JsonValue
            -> $ Result EmotionRecord String
        'json->emotion-stat $ %{} 'CodeEntry
          :code $ quote $ defn json->emotion-stat (doc)
            fn-type $ Fn JsonValue $ -> (Result EmotionStat String)
            match (expect-json-object doc)
              (:err msg) (Result :err msg)
              (:ok obj)
                match (json-req-int obj |emotion_id)
                  (:err msg) (Result :err msg)
                  (:ok emotion-id)
                    match (json-req-string obj |name)
                      (:err msg) (Result :err msg)
                      (:ok name)
                        match (json-req-string obj |color)
                          (:err msg) (Result :err msg)
                          (:ok color)
                            match (json-req-int obj |score)
                              (:err msg) (Result :err msg)
                              (:ok score)
                                match (json-req-int obj |count)
                                  (:err msg) (Result :err msg)
                                  (:ok count)
                                    match (json-opt-int obj |share)
                                      (:err msg) (Result :err msg)
                                      (:ok share-opt)
                                        let
                                            share $ match share-opt
                                              (:some s) s
                                              (:none) 0
                                          Result :ok $ EmotionStat :emotion-id emotion-id :name name :color color :score score :count count :share share
          :schema $ quote $ Fn JsonValue
            -> $ Result EmotionStat String
        'json->emotion-stats-loop $ %{} 'CodeEntry
          :code $ quote $ defn json->emotion-stats-loop (items idx n acc)
            fn-type $ Fn (List JsonValue) Number Number (List EmotionStat)
              -> $ Result (List EmotionStat) String
            if (>= idx n) (Result :ok acc)
              match (.get items idx)
                (:none) (Result :ok acc)
                (:some item)
                  match (json->emotion-stat item)
                    (:err msg) (Result :err msg)
                    (:ok st)
                      recur items (+ idx 1) n $ .append acc st
          :schema $ quote $ Fn (List JsonValue) Number Number (List EmotionStat)
            -> $ Result (List EmotionStat) String
        'json->emotions-loop $ %{} 'CodeEntry
          :code $ quote $ defn json->emotions-loop (items idx n acc)
            fn-type $ Fn (List JsonValue) Number Number (List EmotionRecord)
              -> $ Result (List EmotionRecord) String
            if (>= idx n) (Result :ok acc)
              match (.get items idx)
                (:none) (Result :ok acc)
                (:some item)
                  match (json->emotion item)
                    (:err msg) (Result :err msg)
                    (:ok em)
                      recur items (+ idx 1) n $ .append acc em
          :schema $ quote $ Fn (List JsonValue) Number Number (List EmotionRecord)
            -> $ Result (List EmotionRecord) String
        'json->health-info $ %{} 'CodeEntry
          :code $ quote $ defn json->health-info (doc)
            fn-type $ Fn JsonValue $ -> (Result HealthInfo String)
            match (expect-json-object doc)
              (:err msg) (Result :err msg)
              (:ok obj)
                match (json-req-bool obj |ok)
                  (:err msg) (Result :err msg)
                  (:ok ok?)
                    match (json-req-string obj |service)
                      (:err msg) (Result :err msg)
                      (:ok svc)
                        match (json-req-object obj |db)
                          (:err msg) (Result :err msg)
                          (:ok db-obj)
                            match (json-req-bool db-obj |ok)
                              (:err msg) (Result :err msg)
                              (:ok db-ok)
                                match (json-req-bool db-obj |read_only)
                                  (:err msg) (Result :err msg)
                                  (:ok ro)
                                    Result :ok $ HealthInfo :ok ok? :service svc :db-ok db-ok :read-only ro
          :schema $ quote $ Fn JsonValue
            -> $ Result HealthInfo String
        'json->mood $ %{} 'CodeEntry
          :code $ quote $ defn json->mood (doc)
            fn-type $ Fn JsonValue $ -> (Result MoodRecord String)
            match (expect-json-object doc)
              (:err msg) (Result :err msg)
              (:ok obj)
                match (json-req-int obj |id)
                  (:err msg) (Result :err msg)
                  (:ok id)
                    match (json-req-int obj |emotion_id)
                      (:err msg) (Result :err msg)
                      (:ok emotion-id)
                        match (json-req-string obj |emotion_name)
                          (:err msg) (Result :err msg)
                          (:ok emotion-name)
                            match (json-req-string obj |emotion_color)
                              (:err msg) (Result :err msg)
                              (:ok emotion-color)
                                match (json-req-int obj |score)
                                  (:err msg) (Result :err msg)
                                  (:ok score)
                                    match (json-req-string obj |note)
                                      (:err msg) (Result :err msg)
                                      (:ok note)
                                        match (json-req-int obj |logged_at_ms)
                                          (:err msg) (Result :err msg)
                                          (:ok logged-at-ms)
                                            Result :ok $ MoodRecord :id id :owner-username | :emotion-id emotion-id :emotion-name emotion-name :emotion-color emotion-color :score score :note note :logged-at-ms logged-at-ms
          :schema $ quote $ Fn JsonValue
            -> $ Result MoodRecord String
        'json->moods-loop $ %{} 'CodeEntry
          :code $ quote $ defn json->moods-loop (items idx n acc)
            fn-type $ Fn (List JsonValue) Number Number (List MoodRecord)
              -> $ Result (List MoodRecord) String
            if (>= idx n) (Result :ok acc)
              match (.get items idx)
                (:none) (Result :ok acc)
                (:some item)
                  match (json->mood item)
                    (:err msg) (Result :err msg)
                    (:ok m)
                      recur items (+ idx 1) n $ .append acc m
          :schema $ quote $ Fn (List JsonValue) Number Number (List MoodRecord)
            -> $ Result (List MoodRecord) String
        'json->stats $ %{} 'CodeEntry
          :code $ quote $ defn json->stats (doc)
            fn-type $ Fn JsonValue $ -> (Result MoodStats String)
            match (expect-json-object doc)
              (:err msg) (Result :err msg)
              (:ok obj)
                match (json-req-int obj |total_count)
                  (:err msg) (Result :err msg)
                  (:ok total-count)
                    match (json-req-number obj |avg_score)
                      (:err msg) (Result :err msg)
                      (:ok avg-score)
                        match (json-req-int obj |last_7d_count)
                          (:err msg) (Result :err msg)
                          (:ok last-7d)
                            match (json-req-int obj |last_30d_count)
                              (:err msg) (Result :err msg)
                              (:ok last-30d)
                                match (json-req-array obj |by_emotion)
                                  (:err msg) (Result :err msg)
                                  (:ok arr)
                                    match
                                      json->emotion-stats-loop arr 0 (.len arr) ([])
                                      (:err msg) (Result :err msg)
                                      (:ok by-em)
                                        match (json-opt-int obj |total_emotions)
                                          (:err msg) (Result :err msg)
                                          (:ok te-opt)
                                            let
                                                total-emotions $ match te-opt
                                                  (:some v) v
                                                  (:none) (.len by-em)
                                                daily-res $ match (.get obj |daily_counts)
                                                  (:none)
                                                    Result :ok $ []
                                                  (:some _)
                                                    match (json-req-array obj |daily_counts)
                                                      (:err msg) (Result :err msg)
                                                      (:ok darr)
                                                        json->daily-stats-loop darr 0 (.len darr) ([])
                                              match daily-res
                                                (:err msg) (Result :err msg)
                                                (:ok daily-counts)
                                                  Result :ok $ MoodStats :total-count total-count :total-emotions total-emotions :avg-score avg-score :last-7d-count last-7d :last-30d-count last-30d :by-emotion by-em :daily-counts daily-counts
          :schema $ quote $ Fn JsonValue
            -> $ Result MoodStats String
        'json-opt-int $ %{} 'CodeEntry
          :code $ quote $ defn json-opt-int (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (Option Number) String
            match (.get obj k)
              (:none) (Result :ok None)
              (:some v)
                match v
                  (:null) (Result :ok None)
                  (:number n)
                    Result :ok $ Some n
                  _ $ Result :err $ str "|field " k "| must be a number"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result (Option Number) String
        'json-opt-string $ %{} 'CodeEntry
          :code $ quote $ defn json-opt-string (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (Option String) String
            match (.get obj k)
              (:none) (Result :ok None)
              (:some v)
                match v
                  (:null) (Result :ok None)
                  (:string s)
                    Result :ok $ Some s
                  _ $ Result :err $ str "|field " k "| must be a string"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result (Option String) String
        'json-req-array $ %{} 'CodeEntry
          :code $ quote $ defn json-req-array (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (List JsonValue) String
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:array items) (Result :ok items)
                  _ $ Result :err $ str "|field " k "| must be an array"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result (List JsonValue) String
        'json-req-bool $ %{} 'CodeEntry
          :code $ quote $ defn json-req-bool (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Bool String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:bool b) (Result :ok b)
                  _ $ Result :err $ str "|field " k "| must be a boolean"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result Bool String
        'json-req-int $ %{} 'CodeEntry
          :code $ quote $ defn json-req-int (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Number String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:number n) (Result :ok n)
                  _ $ Result :err $ str "|field " k "| must be an integer"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result Number String
        'json-req-number $ %{} 'CodeEntry
          :code $ quote $ defn json-req-number (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result Number String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:number n) (Result :ok n)
                  _ $ Result :err $ str "|field " k "| must be a number"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result Number String
        'json-req-object $ %{} 'CodeEntry
          :code $ quote $ defn json-req-object (obj k)
            fn-type $ Fn (Map String JsonValue) String $ ->
              Result (Map String JsonValue) String
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:object m) (Result :ok m)
                  _ $ Result :err $ str "|field " k "| must be an object"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result (Map String JsonValue) String
        'json-req-string $ %{} 'CodeEntry
          :code $ quote $ defn json-req-string (obj k)
            fn-type $ Fn (Map String JsonValue) String $ -> (Result String String)
            match (.get obj k)
              (:none)
                Result :err $ str "|missing required field " k
              (:some v)
                match v
                  (:string s) (Result :ok s)
                  _ $ Result :err $ str "|field " k "| must be a string"
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Result String String
        'make-daily-stat $ %{} 'CodeEntry $ :code
          quote $ defn make-daily-stat (days-since-epoch cnt)
            fn-type $ Fn Number Number $ -> DailyStat
            let
                z $ + days-since-epoch 719468
                era $ floor $ /
                  if (>= z 0) z $ - z 146096
                  , 146097
                doe $ - z $ * era 146097
                yoe $ floor $ /
                  -
                    +
                      - doe $ floor $ / doe 1460
                      floor $ / doe 36524
                    floor $ / doe 146096
                  , 365
                y $ + yoe $ * era 400
                doy $ - doe $ -
                  + (* 365 yoe)
                    floor $ / yoe 4
                  floor $ / yoe 100
                mp $ floor $ /
                  + (* 5 doy) 2
                  , 153
                d $ +
                  - doy $ floor $ /
                    + (* 153 mp) 2
                    , 5
                  , 1
                mo $ if (< mp 10) (+ mp 3) (- mp 9)
                yr $ if (<= mo 2) (+ y 1) y
                m-str $ pad2-int mo
                d-str $ pad2-int d
              DailyStat :date (str yr |- m-str |- d-str) :label (str m-str |- d-str) :count cnt
        'mood->json $ %{} 'CodeEntry
          :code $ quote $ defn mood->json (m)
            fn-type $ Fn MoodRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id m
              |emotion_id $ JsonValue :number $ :emotion-id m
              |emotion_name $ JsonValue :string $ :emotion-name m
              |emotion_color $ JsonValue :string $ :emotion-color m
              |score $ JsonValue :number $ :score m
              |note $ JsonValue :string $ :note m
              |logged_at_ms $ JsonValue :number $ :logged-at-ms m
          :schema $ quote $ Fn MoodRecord (-> JsonValue)
        'ms->cn-day-index $ %{} 'CodeEntry $ :code
          quote $ defn ms->cn-day-index (ms)
            fn-type $ Fn Number $ -> Number
            floor $ /
              + ms $ * 8 3600000
              , 86400000
        'pad2-int $ %{} 'CodeEntry $ :code
          quote $ defn pad2-int (n)
            fn-type $ Fn Number $ -> String
            if (< n 10) (str |0 n) (str n)
        'starter-emotions-for-user $ %{} 'CodeEntry
          :code $ quote $ defn starter-emotions-for-user (username base-id now-ms)
            fn-type $ Fn String Number Number $ -> (List EmotionRecord)
            []
              EmotionRecord :id base-id :owner-username username :name "|平静" :score 0 :color |#64748b :note "|平和稳定" :created-at-ms now-ms
              EmotionRecord :id (+ base-id 1) :owner-username username :name "|开心" :score 3 :color |#22c55e :note "|愉悦舒畅" :created-at-ms now-ms
              EmotionRecord :id (+ base-id 2) :owner-username username :name "|专注" :score 2 :color |#2563eb :note "|投入心流" :created-at-ms now-ms
              EmotionRecord :id (+ base-id 3) :owner-username username :name "|疲惫" :score -2 :color |#f59e0b :note "|需要休息" :created-at-ms now-ms
          :schema $ quote $ Fn String Number Number
            -> $ List EmotionRecord
        'stats->json $ %{} 'CodeEntry
          :code $ quote $ defn stats->json (st)
            fn-type $ Fn MoodStats $ -> JsonValue
            let
                by-em-json $ .map (:by-emotion st) emotion-stat->json
                daily-json $ .map (:daily-counts st) daily-stat->json
              JsonValue :object $ {}
                |total_count $ JsonValue :number $ :total-count st
                |total_emotions $ JsonValue :number $ :total-emotions st
                |avg_score $ JsonValue :number $ :avg-score st
                |last_7d_count $ JsonValue :number $ :last-7d-count st
                |last_30d_count $ JsonValue :number $ :last-30d-count st
                |by_emotion $ JsonValue :array by-em-json
                |daily_counts $ JsonValue :array daily-json
          :schema $ quote $ Fn MoodStats (-> JsonValue)
        'tally-moods-loop $ %{} 'CodeEntry
          :code $ quote $ defn tally-moods-loop
            moods emotions idx n sum-score c7 c30 cutoff-7d cutoff-30d today-day counts day-counts
            fn-type $ Fn (List MoodRecord) (List EmotionRecord) Number Number Number Number Number Number Number Number (Map Number Number) (Map Number Number) (-> MoodStats)
            if (>= idx n)
              let
                  avg $ if (= n 0) 0 $ /
                    round $ * (/ sum-score n) 100
                    , 100
                  by-em $ build-emotion-stats-loop emotions counts n 0 (.len emotions) ([])
                  daily $ build-daily-counts-loop today-day day-counts 0 14 $ []
                MoodStats :total-count n :total-emotions (.len emotions) :avg-score avg :last-7d-count c7 :last-30d-count c30 :by-emotion by-em :daily-counts daily
              match (.get moods idx)
                (:none)
                  recur moods emotions n n sum-score c7 c30 cutoff-7d cutoff-30d today-day counts day-counts
                (:some m)
                  let
                      em-id $ :emotion-id m
                      prev-cnt $ match (.get counts em-id)
                        (:some c) c
                        (:none) 0
                      next-counts $ .assoc counts em-id $ + prev-cnt 1
                      t $ :logged-at-ms m
                      d-idx $ ms->cn-day-index t
                      prev-day-cnt $ match (.get day-counts d-idx)
                        (:some c) c
                        (:none) 0
                      next-day-counts $ .assoc day-counts d-idx $ + prev-day-cnt 1
                      next-c7 $ if (>= t cutoff-7d) (+ c7 1) c7
                      next-c30 $ if (>= t cutoff-30d) (+ c30 1) c30
                    recur moods emotions (+ idx 1) n
                      + sum-score $ :score m
                      , next-c7 next-c30 cutoff-7d cutoff-30d today-day next-counts next-day-counts
          :schema $ quote $ Fn (List MoodRecord) (List EmotionRecord) Number Number Number Number Number Number Number Number (Map Number Number) (Map Number Number) (-> MoodStats)
        'validate-color $ %{} 'CodeEntry
          :code $ quote $ defn validate-color (raw)
            fn-type $ Fn String $ -> String
            let
                trimmed $ .trim raw "| "
              if (.empty? trimmed) |#64748b trimmed
          :schema $ quote $ Fn String (-> String)
        'validate-emotion-name $ %{} 'CodeEntry
          :code $ quote $ defn validate-emotion-name (raw)
            fn-type $ Fn String $ -> (Result String String)
            let
                trimmed $ .trim raw "| "
                n $ .len trimmed
              cond
                  = n 0
                  Result :err "|emotion name is required"
                (> n 40) (Result :err "|emotion name must be at most 40 characters")
                true $ Result :ok trimmed
          :schema $ quote $ Fn String
            -> $ Result String String
        'validate-score $ %{} 'CodeEntry
          :code $ quote $ defn validate-score (s)
            fn-type $ Fn Number $ -> (Result Number String)
            if
              or (< s -5) (> s 5)
              Result :err "|score must be between -5 and 5"
              Result :ok s
          :schema $ quote $ Fn Number
            -> $ Result Number String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.domain $ :require
          calcit.web.auth-routes :refer $ AuthUserRecord
          calcit.web.http :refer $ ApiError
          unionid.wire :refer $ UnidValue row-safe-int row-text unid-int unid-record unid-text
    'app.wasi.http $ %{} 'FileEntry
      :defs $ {}
        'app-middlewares $ %{} 'CodeEntry
          :code $ quote $ defn app-middlewares ()
            fn-type $ Fn
              -> $ List $ Fn WebContext
                Fn WebContext (-> HttpResponse) (:features :io)
                -> HttpResponse
                :features :io
              :features :io
            let
                cors-cfg $ CorsConfig :allowed-origins ([] |http://127.0.0.1:8080 |http://localhost:8080 |http://127.0.0.1:3000 |http://localhost:3000) :allowed-methods ([] |GET |POST |PUT |DELETE |OPTIONS) :allowed-headers ([] |Authorization |Content-Type |X-Request-Id) :exposed-headers ([] |X-Request-Id |ETag) :allow-credentials true :max-age-seconds 600
              [] (cors-middleware cors-cfg) security-headers-middleware
          :schema $ quote $ Fn
            -> $ List $ Fn WebContext
              Fn WebContext (-> HttpResponse) (:features :io)
              -> HttpResponse
              :features :io
            :features :io
        'app-routes $ %{} 'CodeEntry
          :code $ quote $ defn app-routes (cfg backend)
            fn-type $ Fn AppConfig UnidBackend $ -> (List Route)
            let
                auth-cfg $ default-auth-routes-config (:jwt-secret cfg) (:session-key cfg) (:cookie-name cfg)
                  not $ :dev-mode cfg
                  :invite-code cfg
                auth-routes $ make-auth-routes auth-cfg
                  fn (req-id username)
                    fn-type $ Fn String String
                      -> $ Result (Option AuthUserRecord) ApiError
                      :features :io
                    unid-res req-id $ db-find-user-by-username backend req-id username
                  fn (req-id username nickname phc now-ms)
                    fn-type $ Fn String String String String Number
                      -> $ Result AuthUserRecord ApiError
                      :features :io
                    unid-res req-id $ db-insert-user-with-starters backend req-id username nickname phc now-ms
                auth-mw $ bearer-or-cookie-auth-middleware (:jwt-secret cfg) (:session-key cfg) (:cookie-name cfg)
                public-routes $ []
                  Route :method (HttpMethod :get) :pattern |/health :handler $ make-health-handler backend
                  calcit.web.router/client-error-route
                authed-routes $ wrap-routes ([] auth-mw)
                  []
                    Route :method (HttpMethod :get) :pattern |/api/emotions :handler $ make-list-emotions-handler backend
                    Route :method (HttpMethod :post) :pattern |/api/emotions :handler $ make-create-emotion-handler backend
                    Route :method (HttpMethod :put) :pattern |/api/emotions/:id :handler $ make-update-emotion-handler backend
                    Route :method (HttpMethod :delete) :pattern |/api/emotions/:id :handler $ make-delete-emotion-handler backend
                    Route :method (HttpMethod :get) :pattern |/api/moods :handler $ make-list-moods-handler backend
                    Route :method (HttpMethod :post) :pattern |/api/moods :handler $ make-create-mood-handler backend
                    Route :method (HttpMethod :delete) :pattern |/api/moods/:id :handler $ make-delete-mood-handler backend
                    Route :method (HttpMethod :get) :pattern |/api/stats :handler $ make-stats-handler backend
                    Route :method (HttpMethod :get) :pattern |/api/events/stream :handler $ make-events-stream-handler backend
              .concat (.concat public-routes auth-routes) authed-routes
          :schema $ quote $ Fn AppConfig UnidBackend
            -> $ List Route
          :tests $ []
            %{} 'TestEntry (:name |argon2id-and-invite-code-gate)
              :code $ quote $ do
                match (calcit.web.auth/hash-password |super-secret-pass-2026)
                  (:err msg) (raise msg)
                  (:ok phc)
                    do
                      assert= (Result :ok true) (calcit.web.auth/verify-password |super-secret-pass-2026 phc)
                      assert= (Result :ok false) (calcit.web.auth/verify-password |wrong-password phc)
                let
                    cfg-no-invite $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None
                    cfg-with-invite $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |INVITE-2026)
                    alice-row $ {}
                      |id $ unionid.wire/unid-int 1
                      |username $ unionid.wire/unid-text |alice
                      |nickname $ unionid.wire/unid-text |Alice
                      |password_hash $ unionid.wire/unid-text |phc
                      |created_at_ms $ unionid.wire/unid-int 1700000000000
                    store $ -> (unionid.mock/empty-mock-store)
                      unionid.mock/with-mock-rows "|from users\naggregate { max_id = max id }" ([]) ([])
                      unionid.mock/with-mock-rows "|from emotions\naggregate { max_id = max id }" ([]) ([])
                      unionid.mock/with-mock-rows "|insert many emotions $starters\ninsert users $user\nreturning" ([]) ([] alice-row)
                    backend $ unionid.client/mock-backend store
                    reg-body $ .to-json $ JsonValue :object
                      {}
                        |username $ JsonValue :string |alice
                        |password $ JsonValue :string |password1234
                        |invite_code $ JsonValue :string |INVITE-2026
                        |nickname $ JsonValue :string |Alice
                    bad-invite-body $ .to-json $ JsonValue :object
                      {}
                        |username $ JsonValue :string |alice
                        |password $ JsonValue :string |password1234
                        |invite_code $ JsonValue :string |WRONG-CODE
                    mk-req $ fn (body-str)
                      fn-type $ Fn String $ -> HttpRequest
                      HttpRequest :method (HttpMethod :post) :path |/api/auth/register :headers
                        [] $ calcit.web.http/make-header |content-type |application/json
                        , :body $ HttpBody :text body-str
                    resp-closed $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-no-invite backend (mk-req reg-body)
                    resp-wrong $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-with-invite backend (mk-req bad-invite-body)
                    resp-ok $ .unwrap $ app.wasi.http/handle-request-with-backend cfg-with-invite backend (mk-req reg-body)
                  assert= (assert-type 403 UInt16) (:status resp-closed)
                  assert= (assert-type 403 UInt16) (:status resp-wrong)
                  assert= (assert-type 201 UInt16) (:status resp-ok)
              :tags $ #{} :io
            %{} 'TestEntry (:name |strict-two-user-data-isolation)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None (Some |PUMILA-KEY)
                  now-ms $ floor $ unix-time-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-a
                  p-bob $ calcit.web.auth/AuthPrincipal :subject |bob :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-b
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  tok-b $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-bob
                  alice-em-row $ {}
                    |id $ unionid.wire/unid-int 10
                    |owner_username $ unionid.wire/unid-text |alice
                    |name $ unionid.wire/unid-text |AliceSecret
                    |score $ unionid.wire/unid-int 4
                    |color $ unionid.wire/unid-text |#2563eb
                    |note $ unionid.wire/unid-text |private
                    |created_at_ms $ unionid.wire/unid-int now-ms
                  alice-mood-row $ {}
                    |id $ unionid.wire/unid-int 20
                    |owner_username $ unionid.wire/unid-text |alice
                    |emotion_id $ unionid.wire/unid-int 10
                    |emotion_name $ unionid.wire/unid-text |AliceSecret
                    |emotion_color $ unionid.wire/unid-text |#2563eb
                    |score $ unionid.wire/unid-int 4
                    |note $ unionid.wire/unid-text |alice-only
                    |logged_at_ms $ unionid.wire/unid-int now-ms
                  alice-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from emotions\nfilter owner_username == $owner\nsort id" ([]) ([] alice-em-row)
                    unionid.mock/with-mock-rows "|from moods\nfilter owner_username == $owner\nsort -logged_at_ms" ([]) ([] alice-mood-row)
                  bob-empty-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from emotions\nfilter owner_username == $owner\nsort id" ([]) ([])
                    unionid.mock/with-mock-rows "|from moods\nfilter owner_username == $owner\nsort -logged_at_ms" ([]) ([])
                    unionid.mock/with-mock-rows "|from emotions\nfilter id == $id && owner_username == $owner\ntake 1" ([]) ([])
                    unionid.mock/with-mock-rows "|update emotions\nfilter id == $id && owner_username == $owner\nset name = $name\nset score = $score\nset color = $color\nset note = $note\nreturning" ([]) ([])
                    unionid.mock/with-mock-rows "|delete emotions\nfilter id == $id && owner_username == $owner\nreturning" ([]) ([])
                    unionid.mock/with-mock-rows "|delete moods\nfilter id == $id && owner_username == $owner\nreturning" ([]) ([])
                  run-req! $ fn (store method path tok body-opt)
                    fn-type $ Fn unionid.mock/UnidMockStore HttpMethod String String (Option String) (-> HttpResponse) (:features :io)
                    let
                        hdrs $ [] (calcit.web.http/make-header |content-type |application/json)
                          calcit.web.http/make-header |authorization $ str "|Bearer " tok
                        body $ match body-opt
                          (:none) (HttpBody :empty)
                          (:some s) (HttpBody :text s)
                        req $ HttpRequest :method method :path path :headers hdrs :body body
                      .unwrap $ app.wasi.http/handle-request-with-backend cfg (unionid.client/mock-backend store) req
                  body-text $ fn (resp)
                    fn-type $ Fn HttpResponse $ -> String
                    match (:body resp)
                      (:text s) s
                      _ |
                  a-moods-resp $ run-req! alice-store (HttpMethod :get) |/api/moods tok-a None
                  a-stats-resp $ run-req! alice-store (HttpMethod :get) |/api/stats tok-a None
                  a-stats $ .unwrap $ app.wasi.domain/json->stats
                    .unwrap $ json:parse $ body-text a-stats-resp
                  b-emotions-resp $ run-req! bob-empty-store (HttpMethod :get) |/api/emotions tok-b None
                  b-emotions-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text b-emotions-resp
                  b-emotions-arr $ .unwrap $ app.wasi.domain/json-req-array b-emotions-obj |emotions
                  b-moods-resp $ run-req! bob-empty-store (HttpMethod :get) |/api/moods tok-b None
                  b-moods-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text b-moods-resp
                  b-moods-arr $ .unwrap $ app.wasi.domain/json-req-array b-moods-obj |moods
                  b-stats-resp $ run-req! bob-empty-store (HttpMethod :get) |/api/stats tok-b None
                  b-stats $ .unwrap $ app.wasi.domain/json->stats
                    .unwrap $ json:parse $ body-text b-stats-resp
                  b-put-a-em $ run-req! bob-empty-store (HttpMethod :put) |/api/emotions/10 tok-b $ Some
                    .to-json $ JsonValue :object $ {}
                      |name $ JsonValue :string |Hacked
                      |score $ JsonValue :number -5
                      |color $ JsonValue :string |#000000
                      |note $ JsonValue :string |nope
                  b-del-a-em $ run-req! bob-empty-store (HttpMethod :delete) |/api/emotions/10 tok-b None
                  b-post-a-mood $ run-req! bob-empty-store (HttpMethod :post) |/api/moods tok-b $ Some
                    .to-json $ JsonValue :object $ {}
                      |emotion_id $ JsonValue :number 10
                      |note $ JsonValue :string |cross-user
                  b-del-a-mood $ run-req! bob-empty-store (HttpMethod :delete) |/api/moods/20 tok-b None
                assert= (assert-type 200 UInt16) (:status a-moods-resp)
                assert= 1 $ :total-count a-stats
                assert= 4 $ :avg-score a-stats
                assert= 0 $ .len b-emotions-arr
                assert= 0 $ .len b-moods-arr
                assert= 0 $ :total-count b-stats
                assert= (assert-type 404 UInt16) (:status b-put-a-em)
                assert= (assert-type 404 UInt16) (:status b-del-a-em)
                assert= (assert-type 404 UInt16) (:status b-post-a-mood)
                assert= (assert-type 404 UInt16) (:status b-del-a-mood)
              :tags $ #{} :io
            %{} 'TestEntry (:name |qr-login-token-and-exchange)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None
                  now-ms $ floor $ unix-time-ms
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-qr
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  alice-row $ {}
                    |id $ unionid.wire/unid-int 1
                    |username $ unionid.wire/unid-text |alice
                    |nickname $ unionid.wire/unid-text |Alice
                    |password_hash $ unionid.wire/unid-text |phc
                    |created_at_ms $ unionid.wire/unid-int 1700000000000
                  store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from users\nfilter username == $username\ntake 1" ([]) ([] alice-row)
                  backend $ unionid.client/mock-backend store
                  body-text $ fn (resp)
                    fn-type $ Fn HttpResponse $ -> String
                    match (:body resp)
                      (:text s) s
                      _ |
                  find-set-cookie $ fn (hdrs)
                    fn-type $ Fn (List HttpHeader)
                      -> $ Option String
                    let
                        n $ .len hdrs
                      loop
                          i 0
                        if (>= i n) None $ let
                            h $ .unwrap $ .get hdrs i
                          if
                            or
                              = (:name h) |set-cookie
                              = (:name h) |Set-Cookie
                            Some $ :value h
                            recur $ + i 1
                  qr-req $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-token :headers
                    [] $ calcit.web.http/make-header |authorization $ str "|Bearer " tok-a
                    , :body $ HttpBody :empty
                  qr-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend qr-req
                  qr-obj $ .unwrap $ app.wasi.domain/expect-json-object
                    .unwrap $ json:parse $ body-text qr-resp
                  qr-tok $ .unwrap $ calcit.web.http/json-req-str qr-obj |token
                  ex-req $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-exchange :headers
                    [] $ calcit.web.http/make-header |content-type |application/json
                    , :body $ HttpBody :text
                      .to-json $ JsonValue :object $ {}
                        |token $ JsonValue :string qr-tok
                  ex-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend ex-req
                  set-cookie-val $ .unwrap $ find-set-cookie (:headers ex-resp)
                  cookie-pair $ .unwrap-or
                    .get (.split set-cookie-val |;) 0
                    , |
                  me-req $ HttpRequest :method (HttpMethod :get) :path |/api/auth/me :headers
                    [] $ calcit.web.http/make-header |cookie cookie-pair
                    , :body $ HttpBody :empty
                  me-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend me-req
                  bad-req $ HttpRequest :method (HttpMethod :post) :path |/api/auth/qr-exchange :headers
                    [] $ calcit.web.http/make-header |content-type |application/json
                    , :body $ HttpBody :text
                      .to-json $ JsonValue :object $ {}
                        |token $ JsonValue :string $ str qr-tok |X
                  bad-resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend bad-req
                assert= (assert-type 200 UInt16) (:status qr-resp)
                assert= (assert-type 200 UInt16) (:status ex-resp)
                assert= (assert-type 200 UInt16) (:status me-resp)
                assert= (assert-type 401 UInt16) (:status bad-resp)
              :tags $ #{} :io
            %{} 'TestEntry (:name |stats-analytics-and-isolation)
              :code $ quote $ let
                  cfg $ .unwrap $ app.wasi.config/build-app-config (Some |dev) None None None None
                  now-ms $ floor $ unix-time-ms
                  day-ms 86400000
                  p-alice $ calcit.web.auth/AuthPrincipal :subject |alice :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-stats-a
                  p-bob $ calcit.web.auth/AuthPrincipal :subject |bob :roles ([] |user) :issued-at-ms now-ms :expires-at-ms (+ now-ms 3600000) :session-id |sess-stats-b
                  tok-a $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-alice
                  tok-b $ .unwrap $ calcit.web.auth/sign-jwt-hs256 (:jwt-secret cfg) p-bob
                  mk-em $ fn (id name score color)
                    fn-type $ Fn Number String Number String $ -> (Map String unionid.wire/UnidValue)
                    {}
                      |id $ unionid.wire/unid-int id
                      |owner_username $ unionid.wire/unid-text |alice
                      |name $ unionid.wire/unid-text name
                      |score $ unionid.wire/unid-int score
                      |color $ unionid.wire/unid-text color
                      |note $ unionid.wire/unid-text |
                      |created_at_ms $ unionid.wire/unid-int now-ms
                  mk-mood $ fn (id eid ename ecolor score ts)
                    fn-type $ Fn Number Number String String Number Number $ -> (Map String unionid.wire/UnidValue)
                    {}
                      |id $ unionid.wire/unid-int id
                      |owner_username $ unionid.wire/unid-text |alice
                      |emotion_id $ unionid.wire/unid-int eid
                      |emotion_name $ unionid.wire/unid-text ename
                      |emotion_color $ unionid.wire/unid-text ecolor
                      |score $ unionid.wire/unid-int score
                      |note $ unionid.wire/unid-text |entry
                      |logged_at_ms $ unionid.wire/unid-int ts
                  alice-ems $ [] (mk-em 1 |Calm 2 |#16a34a) (mk-em 2 |Joy 5 |#2563eb) (mk-em 3 |Tired -2 |#9333ea)
                  alice-moods $ [] (mk-mood 101 2 |Joy |#2563eb 5 now-ms) (mk-mood 102 2 |Joy |#2563eb 5 now-ms)
                    mk-mood 103 2 |Joy |#2563eb 5 $ - now-ms $ * 2 day-ms
                    mk-mood 104 1 |Calm |#16a34a 2 $ - now-ms $ * 10 day-ms
                  alice-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from emotions\nfilter owner_username == $owner\nsort id" ([]) alice-ems
                    unionid.mock/with-mock-rows "|from moods\nfilter owner_username == $owner\nsort -logged_at_ms" ([]) alice-moods
                  bob-store $ -> (unionid.mock/empty-mock-store)
                    unionid.mock/with-mock-rows "|from emotions\nfilter owner_username == $owner\nsort id" ([]) ([])
                    unionid.mock/with-mock-rows "|from moods\nfilter owner_username == $owner\nsort -logged_at_ms" ([]) ([])
                  body-text $ fn (resp)
                    fn-type $ Fn HttpResponse $ -> String
                    match (:body resp)
                      (:text s) s
                      _ |
                  fetch-stats $ fn (backend tok)
                    fn-type $ Fn UnidBackend String (-> app.wasi.domain/MoodStats) (:features :io)
                    let
                        req $ HttpRequest :method (HttpMethod :get) :path |/api/stats :headers
                          [] $ calcit.web.http/make-header |authorization $ str "|Bearer " tok
                          , :body $ HttpBody :empty
                        resp $ .unwrap $ app.wasi.http/handle-request-with-backend cfg backend req
                      assert= (assert-type 200 UInt16) (:status resp)
                      .unwrap $ app.wasi.domain/json->stats $ .unwrap
                        json:parse $ body-text resp
                  a-stats $ fetch-stats (unionid.client/mock-backend alice-store) tok-a
                  b-stats $ fetch-stats (unionid.client/mock-backend bob-store) tok-b
                  a-by-em $ :by-emotion a-stats
                  a-daily $ :daily-counts a-stats
                  b-daily $ :daily-counts b-stats
                  top-em $ .unwrap $ .get a-by-em 0
                  second-em $ .unwrap $ .get a-by-em 1
                  third-em $ .unwrap $ .get a-by-em 2
                  today-bucket $ .unwrap $ .get a-daily 13
                  d2-bucket $ .unwrap $ .get a-daily 11
                  d10-bucket $ .unwrap $ .get a-daily 3
                  b-today $ .unwrap $ .get b-daily 13
                assert= 4 $ :total-count a-stats
                assert= 3 $ :total-emotions a-stats
                assert= 3 $ :last-7d-count a-stats
                assert= 4 $ :last-30d-count a-stats
                assert= 2 $ :emotion-id top-em
                assert= 3 $ :count top-em
                assert= 75 $ :share top-em
                assert= 1 $ :emotion-id second-em
                assert= 1 $ :count second-em
                assert= 25 $ :share second-em
                assert= 3 $ :emotion-id third-em
                assert= 0 $ :count third-em
                assert= 0 $ :share third-em
                assert= 14 $ .len a-daily
                assert= 2 $ :count today-bucket
                assert= 1 $ :count d2-bucket
                assert= 1 $ :count d10-bucket
                assert= 0 $ :total-count b-stats
                assert= 0 $ :total-emotions b-stats
                assert= 14 $ .len b-daily
                assert= 0 $ :count b-today
              :tags $ #{} :io
        'handle-request $ %{} 'CodeEntry
          :code $ quote $ defn handle-request (req)
            fn-type $ Fn HttpRequest
              -> $ Result HttpResponse String
              :features :env :io
            match (load-app-config)
              (:err msg)
                Result :ok $ error-response $ internal-error msg
              (:ok cfg)
                handle-request-with-backend cfg (pumila-wasi-backend cfg) req
          :schema $ quote $ Fn HttpRequest
            -> $ Result HttpResponse String
            :features :env :io
        'handle-request-with-backend $ %{} 'CodeEntry
          :code $ quote $ defn handle-request-with-backend (cfg backend req)
            fn-type $ Fn AppConfig UnidBackend HttpRequest
              -> $ Result HttpResponse String
              :features :io
            serve-http (app-middlewares) (app-routes cfg backend) req
          :schema $ quote $ Fn AppConfig UnidBackend HttpRequest
            -> $ Result HttpResponse String
            :features :io
        'make-create-emotion-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-create-emotion-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 32768
                  obj $ require-json-object doc
                  raw-name $ json-req-str obj |name
                  name $ or-bad-request $ validate-emotion-name raw-name
                  raw-score $ json-req-int obj |score
                  score $ or-bad-request $ validate-score raw-score
                  raw-color $ json-opt-str obj |color |#64748b
                  note $ json-opt-str obj |note |
                let
                    color $ validate-color raw-color
                  let?
                      saved $ unid-res (:request-id ctx)
                        db-create-emotion backend (:request-id ctx) (:subject principal) name score color note $ now-epoch-ms
                    Result :ok $ created-json $ JsonValue :object
                      {}
                        |ok $ JsonValue :bool true
                        |emotion $ emotion->json saved
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-create-mood-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-create-mood-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  doc $ read-json-body (:request ctx) 32768
                  obj $ require-json-object doc
                  eid $ json-req-int obj |emotion_id
                  note $ json-opt-str obj |note |
                  logged-at $ json-opt-int obj |logged_at_ms $ now-epoch-ms
                  em-opt $ unid-res (:request-id ctx)
                    db-find-owner-emotion backend (:request-id ctx) eid $ :subject principal
                  em $ or-not-found em-opt "|emotion not found"
                  saved $ unid-res (:request-id ctx)
                    db-create-mood backend (:request-id ctx) (:subject principal) (:id em) (:name em) (:color em) (:score em) note logged-at
                Result :ok $ created-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |mood $ mood->json saved
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-delete-emotion-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-delete-emotion-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  eid $ or-bad-request $ parse-route-id ctx
                  deleted? $ unid-res (:request-id ctx)
                    db-delete-emotion backend (:request-id ctx) eid $ :subject principal
                if deleted?
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |deleted_id $ JsonValue :number eid
                  Result :err $ not-found "|emotion not found"
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-delete-mood-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-delete-mood-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  mid $ or-bad-request $ parse-route-id ctx
                  deleted? $ unid-res (:request-id ctx)
                    db-delete-mood backend (:request-id ctx) mid $ :subject principal
                if deleted?
                  Result :ok $ ok-json $ JsonValue :object
                    {}
                      |ok $ JsonValue :bool true
                      |deleted_id $ JsonValue :number mid
                  Result :err $ not-found "|mood not found"
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-events-stream-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-events-stream-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let
                  req-id $ :request-id ctx
                  owner $ :subject principal
                  extra-headers $ [] (make-header |X-Request-Id req-id) (make-header |X-Content-Type-Options |nosniff) (make-header |X-Frame-Options |DENY)
                  write-err! $ fn (writer err)
                    fn-type $ Fn HttpStreamWriter UnidError
                      -> $ Result Unit String
                      :features :io
                    let
                        api-err $ unid-error->api-error err req-id
                        err-doc $ JsonValue :object $ {}
                          |ok $ JsonValue :bool false
                          |code $ JsonValue :string $ :code api-err
                          |message $ JsonValue :string $ :message api-err
                      sse-write-event! writer $ sse-named |error $ .to-json err-doc
                or-internal-error $ sse-stream-response! extra-headers $ fn (writer)
                  fn-type $ Fn HttpStreamWriter
                    -> $ Result Unit String
                    :features :io
                  let
                      connected-payload $ JsonValue :object $ {}
                        |ok $ JsonValue :bool true
                        |request_id $ JsonValue :string req-id
                        |username $ JsonValue :string owner
                      connected-ev $ sse-event
                        Some $ uuid-v7!
                        Some |connected
                        , None $ .to-json connected-payload
                    let?
                        _ $ sse-write-event! writer connected-ev
                      match (db-list-emotions backend req-id owner)
                        (:err err) (write-err! writer err)
                        (:ok ems)
                          match (db-list-moods backend req-id owner)
                            (:err err) (write-err! writer err)
                            (:ok ms)
                              let
                                  snap-doc $ JsonValue :object $ {}
                                    |ok $ JsonValue :bool true
                                    |username $ JsonValue :string owner
                                    |emotions $ JsonValue :array $ .map ems emotion->json
                                    |moods $ JsonValue :array $ .map ms mood->json
                                  snap-ev $ sse-event
                                    Some $ uuid-v7!
                                    Some |snapshot
                                    , None $ .to-json snap-doc
                                sse-write-event! writer snap-ev
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-health-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-health-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            result-handler $ fn (ctx)
              fn-type $ Fn WebContext
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  st $ unid-res (:request-id ctx) (db-health backend)
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool $ :ok st
                    |service $ JsonValue :string |pumila
                    |db $ JsonValue :object $ {}
                      |ok $ JsonValue :bool $ :ok st
                      |read_only $ JsonValue :bool $ :read-only st
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-list-emotions-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-list-emotions-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  ems $ unid-res (:request-id ctx)
                    db-list-emotions backend (:request-id ctx) (:subject principal)
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |emotions $ JsonValue :array $ .map ems emotion->json
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-list-moods-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-list-moods-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  ms $ unid-res (:request-id ctx)
                    db-list-moods backend (:request-id ctx) (:subject principal)
                Result :ok $ ok-json $ JsonValue :object
                  {}
                    |ok $ JsonValue :bool true
                    |moods $ JsonValue :array $ .map ms mood->json
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-stats-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-stats-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let
                  req-id $ :request-id ctx
                  owner $ :subject principal
                let?
                    ems $ unid-res req-id $ db-list-emotions backend req-id owner
                    ms $ unid-res req-id $ db-list-moods backend req-id owner
                  Result :ok $ ok-json $ stats->json
                    compute-mood-stats ms ems $ now-epoch-ms
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'make-update-emotion-handler $ %{} 'CodeEntry
          :code $ quote $ defn make-update-emotion-handler (backend)
            fn-type $ Fn UnidBackend $ ->
              Fn WebContext (-> HttpResponse) (:features :io)
            authed-handler $ fn (ctx principal)
              fn-type $ Fn WebContext AuthPrincipal
                -> $ Result HttpResponse ApiError
                :features :io
              let?
                  eid $ or-bad-request $ parse-route-id ctx
                  doc $ read-json-body (:request ctx) 32768
                  obj $ require-json-object doc
                  raw-name $ json-req-str obj |name
                  name $ or-bad-request $ validate-emotion-name raw-name
                  raw-score $ json-req-int obj |score
                  score $ or-bad-request $ validate-score raw-score
                  raw-color $ json-opt-str obj |color |#64748b
                  note $ json-opt-str obj |note |
                let
                    color $ validate-color raw-color
                  let?
                      em-opt $ unid-res (:request-id ctx)
                        db-update-emotion backend (:request-id ctx) eid (:subject principal) name score color note
                      saved $ or-not-found em-opt "|emotion not found"
                    Result :ok $ ok-json $ JsonValue :object
                      {}
                        |ok $ JsonValue :bool true
                        |emotion $ emotion->json saved
          :schema $ quote $ Fn UnidBackend
            -> $ Fn WebContext (-> HttpResponse) (:features :io)
        'now-epoch-ms $ %{} 'CodeEntry
          :code $ quote $ defn now-epoch-ms ()
            fn-type $ Fn (-> Number) (:features :io)
            floor $ unix-time-ms
          :schema $ quote $ Fn (-> Number) (:features :io)
        'parse-route-id $ %{} 'CodeEntry
          :code $ quote $ defn parse-route-id (ctx)
            fn-type $ Fn WebContext $ -> (Result Number String)
            match (route-param ctx |id)
              (:none) (Result :err "|missing ':id' route parameter")
              (:some raw-id)
                match (parse-strict-int raw-id)
                  (:err msg)
                    Result :err $ str "|invalid id: " msg
                  (:ok n)
                    if (< n 1) (Result :err "|id must be a positive integer") (Result :ok n)
          :schema $ quote $ Fn WebContext
            -> $ Result Number String
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            fn-type $ Fn $ -> Unit
            , &unit
          :schema $ quote $ Fn (-> Unit)
        'unid-res $ %{} 'CodeEntry
          :code $ quote $ defn unid-res (req-id res)
            map-err->api-error res $ fn (err)
              fn-type $ Fn UnidError $ -> ApiError
              unid-error->api-error err req-id
          :schema $ quote $ Fn String (Result T UnidError)
            -> $ Result T ApiError
            :generics T
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.http $ :require
          app.wasi.config :refer $ AppConfig load-app-config
          app.wasi.db :refer $ db-create-emotion db-create-mood db-delete-emotion db-delete-mood db-find-owner-emotion db-find-user-by-username db-health db-insert-user-with-starters db-list-emotions db-list-moods db-update-emotion pumila-wasi-backend unid-error->api-error
          app.wasi.domain :refer $ compute-mood-stats emotion->json mood->json stats->json validate-color validate-emotion-name validate-score
          calcit.std.uuid :refer $ uuid-v7!
          calcit.web.auth :refer $ AuthPrincipal
          calcit.web.auth-routes :refer $ AuthUserRecord default-auth-routes-config make-auth-routes
          calcit.web.http :refer $ ApiError created-json error-response internal-error json-opt-int json-opt-str json-req-int json-req-str make-header map-err->api-error not-found ok-json option-or-err or-bad-request or-internal-error or-not-found parse-strict-int read-json-body require-json-object
          calcit.web.router :refer $ CorsConfig Route WebContext authed-handler bearer-or-cookie-auth-middleware cors-middleware result-handler route-param security-headers-middleware serve-http wrap-routes
          calcit.web.sse :refer $ sse-event sse-named sse-stream-response! sse-write-event!
          unionid.client :refer $ UnidBackend
          unionid.protocol :refer $ UnidError
    'app.wasi.web $ %{} 'FileEntry
      :defs $ {}
        '*states $ %{} 'CodeEntry
          :code $ quote $ defref *states
            state-value $ {}
          :schema $ quote $ Ref StateValue
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store initial-store
          :schema $ quote $ Ref AppStore
        'bootstrap-session! $ %{} 'CodeEntry
          :code $ quote $ defn bootstrap-session! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            load-health!
            fetch-me! $ fn (res)
              fn-type $ Fn
                Result (Option AuthUser) String
                -> Unit
                :features :io :js-ffi :state
              match res
                (:err msg)
                  do
                    reset! *store $ -> @*store (assoc :bootstrapping? false)
                      assoc :error-msg $ Some msg
                    render-app!
                (:ok user-opt)
                  match user-opt
                    (:none)
                      do
                        reset! *store $ -> @*store (assoc :bootstrapping? false) (assoc :user None)
                        render-app!
                    (:some user) (on-authenticated! user None)
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op)
            fn-type $ Fn WebOp (-> Unit) (:features :io :js-ffi :state)
            match op
              (:states cursor next-state)
                do
                  reset! *states $ update-state-tree @*states cursor next-state
                  render-app!
              (:jump-history-emotion eid)
                do
                  reset! *states $ update-state-tree @*states ([] :history :filter-emotion-id)
                    state-value $ Some eid
                  reset! *store $ apply-draft-op @*store $ WebOp :set-tab (TabKind :history)
                  render-app!
              (:submit-auth) (handle-submit-auth!)
              (:logout) (handle-logout!)
              (:submit-mood) (handle-submit-mood!)
              (:delete-mood id) (handle-delete-mood! id)
              (:submit-emotion) (handle-submit-emotion!)
              (:delete-emotion id) (handle-delete-emotion! id)
              (:refresh-all) (load-user-data!)
              _ $ do
                reset! *store $ apply-draft-op @*store op
                render-app!
          :schema $ quote $ Fn WebOp (-> Unit) (:features :io :js-ffi :state)
        'handle-delete-emotion! $ %{} 'CodeEntry
          :code $ quote $ defn handle-delete-emotion! (id)
            fn-type $ Fn Number (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
            render-app!
            delete-emotion! id $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ -> @*store (assoc :busy? false)
                      assoc :notice-msg $ Some "|已删除标签"
                    load-user-data!
          :schema $ quote $ Fn Number (-> Unit) (:features :io :js-ffi :state)
        'handle-delete-mood! $ %{} 'CodeEntry
          :code $ quote $ defn handle-delete-mood! (id)
            fn-type $ Fn Number (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
            render-app!
            delete-mood! id $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ -> @*store (assoc :busy? false)
                      assoc :notice-msg $ Some "|已删除记录"
                    load-user-data!
          :schema $ quote $ Fn Number (-> Unit) (:features :io :js-ffi :state)
        'handle-logout! $ %{} 'CodeEntry
          :code $ quote $ defn handle-logout! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
            render-app!
            submit-logout! $ fn (res)
              fn-type $ Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok _)
                  do
                    reset! *store $ -> initial-store (assoc :bootstrapping? false)
                      assoc :notice-msg $ Some "|已退出登录"
                    render-app!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'handle-submit-auth! $ %{} 'CodeEntry
          :code $ quote $ defn handle-submit-auth! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                st @*store
              reset! *store $ -> st (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
              render-app!
              submit-auth! (:auth-mode st) (:username-draft st) (:password-draft st) (:invite-code-draft st) (:nickname-draft st)
                fn (res)
                  fn-type $ Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
                  match res
                    (:err msg) (set-error! msg)
                    (:ok user)
                      on-authenticated! user $ Some "|欢迎回来"
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'handle-submit-emotion! $ %{} 'CodeEntry
          :code $ quote $ defn handle-submit-emotion! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                st @*store
                name $ :tag-name-draft st
                score $ :tag-score-draft st
                color $ :tag-color-draft st
                note $ :tag-note-draft st
              reset! *store $ -> st (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
              render-app!
              match (:editing-emotion-id st)
                (:none)
                  create-emotion! name score color note $ fn (res)
                    fn-type $ Fn (Result EmotionRecord String) (-> Unit) (:features :io :js-ffi :state)
                    match res
                      (:err msg) (set-error! msg)
                      (:ok _)
                        do
                          reset! *store $ -> @*store (assoc :busy? false) (assoc :tag-name-draft |) (assoc :tag-score-draft 0) (assoc :tag-note-draft |)
                            assoc :notice-msg $ Some "|已创建情绪标签"
                          load-user-data!
                (:some eid)
                  update-emotion! eid name score color note $ fn (res)
                    fn-type $ Fn (Result EmotionRecord String) (-> Unit) (:features :io :js-ffi :state)
                    match res
                      (:err msg) (set-error! msg)
                      (:ok _)
                        do
                          reset! *store $ -> @*store (assoc :busy? false) (assoc :editing-emotion-id None) (assoc :tag-name-draft |) (assoc :tag-score-draft 0) (assoc :tag-note-draft |)
                            assoc :notice-msg $ Some "|已更新情绪标签"
                          load-user-data!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'handle-submit-mood! $ %{} 'CodeEntry
          :code $ quote $ defn handle-submit-mood! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                st @*store
              match (:selected-emotion-id st)
                (:none) (set-error! "|请先选择一个情绪标签")
                (:some eid)
                  do
                    reset! *store $ -> st (assoc :busy? true) (assoc :error-msg None) (assoc :notice-msg None)
                    render-app!
                    create-mood! eid (:mood-note-draft st)
                      fn (res)
                        fn-type $ Fn (Result MoodRecord String) (-> Unit) (:features :io :js-ffi :state)
                        match res
                          (:err msg) (set-error! msg)
                          (:ok _)
                            do
                              reset! *store $ -> @*store (assoc :busy? false) (assoc :mood-note-draft |)
                                assoc :notice-msg $ Some "|已记录此刻心情"
                              load-user-data!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'load-health! $ %{} 'CodeEntry
          :code $ quote $ defn load-health! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            fetch-health! $ fn (res)
              fn-type $ Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err _) &unit
                (:ok h)
                  do
                    reset! *store $ assoc @*store :health $ Some h
                    render-app!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'load-user-data! $ %{} 'CodeEntry
          :code $ quote $ defn load-user-data! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            fetch-emotions! $ fn (res)
              fn-type $ Fn
                Result (List EmotionRecord) String
                -> Unit
                :features :io :js-ffi :state
              match res
                (:err msg) (set-error! msg)
                (:ok ems)
                  let
                      st @*store
                      sel $ match (:selected-emotion-id st)
                        (:some s) (Some s)
                        (:none)
                          match (.first ems)
                            (:some first-em)
                              Some $ :id first-em
                            (:none) None
                    reset! *store $ -> @*store (assoc :emotions ems) (assoc :selected-emotion-id sel)
                    render-app!
            fetch-moods! $ fn (res)
              fn-type $ Fn
                Result (List MoodRecord) String
                -> Unit
                :features :io :js-ffi :state
              match res
                (:err msg) (set-error! msg)
                (:ok ms)
                  do
                    reset! *store $ assoc @*store :moods ms
                    render-app!
            fetch-stats! $ fn (res)
              fn-type $ Fn (Result MoodStats String) (-> Unit) (:features :io :js-ffi :state)
              match res
                (:err msg) (set-error! msg)
                (:ok st)
                  do
                    reset! *store $ assoc @*store :stats $ Some st
                    render-app!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            render-app!
            bootstrap-session!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ defn mount-target ()
            fn-type $ Fn (-> DomElement) (:features :js-ffi)
            match (query-selector |#app)
              (:some el) el
              (:none) (raise "|Missing mount target: #app")
          :schema $ quote $ Fn (-> DomElement) (:features :js-ffi)
        'on-authenticated! $ %{} 'CodeEntry
          :code $ quote $ defn on-authenticated! (user notice)
            fn-type $ Fn AuthUser (Option String) (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :bootstrapping? false) (assoc :busy? false)
              assoc :user $ Some user
              assoc :password-draft |
              assoc :invite-code-draft |
              assoc :error-msg None
              assoc :notice-msg notice
            render-app!
            load-user-data!
          :schema $ quote $ Fn AuthUser (Option String) (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            clear-cache!
            render-app!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
            let
                root-states $ bind-states-value-op @*states $ fn (cursor next-state) (WebOp :states cursor next-state)
              render-with! (mount-target)
                fn () $ comp-app root-states @*store
                , dispatch!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'set-error! $ %{} 'CodeEntry
          :code $ quote $ defn set-error! (msg)
            fn-type $ Fn String (-> Unit) (:features :io :js-ffi :state)
            reset! *store $ -> @*store (assoc :busy? false)
              assoc :error-msg $ Some msg
              assoc :notice-msg None
            render-app!
          :schema $ quote $ Fn String (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web $ :require
          app.wasi.domain :refer $ AuthUser EmotionRecord HealthInfo MoodRecord MoodStats
          app.wasi.web-api :refer $ create-emotion! create-mood! delete-emotion! delete-mood! fetch-emotions! fetch-health! fetch-me! fetch-moods! fetch-stats! submit-auth! submit-logout! update-emotion!
          app.wasi.web-types :refer $ AppStore TabKind WebOp apply-draft-op initial-store
          app.wasi.web-ui :refer $ comp-app
          respo.core :refer $ clear-cache! render-with!
          respo.dom :refer $ DomElement
          respo.ffi.browser :refer $ query-selector
          respo.cursor :refer $ update-state-tree
          respo.hooks :refer $ bind-states-value-op
          respo.schema :refer $ CoordKey StateValue state-value
    'app.wasi.web-api $ %{} 'FileEntry
      :defs $ {}
        'QrLoginWindowHost $ %{} 'CodeEntry
          :code $ quote $ deftrait QrLoginWindowHost
            .show-qr-login! $ Fn app.wasi.web-api/QrLoginWindowHost $ -> Unit
            .scan-qr-login! $ Fn app.wasi.web-api/QrLoginWindowHost $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:scan-qr-login! |__topixScanQrLogin) (:show-qr-login! |__topixShowQrLogin)
          :schema $ quote Trait
        'create-emotion! $ %{} 'CodeEntry
          :code $ quote $ defn create-emotion! (name score color note on-done!)
            fn-type $ Fn String Number String String
              Fn (Result EmotionRecord String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                payload $ JsonValue :object $ {}
                  |name $ JsonValue :string name
                  |score $ JsonValue :number score
                  |color $ JsonValue :string color
                  |note $ JsonValue :string note
              ajax/post-json! |/api/emotions payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |emotion)
                        (:none) (Result :err "|missing emotion in response")
                        (:some em-doc) (json->emotion em-doc)
          :schema $ quote $ Fn String Number String String
            Fn (Result EmotionRecord String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'create-mood! $ %{} 'CodeEntry
          :code $ quote $ defn create-mood! (emotion-id note on-done!)
            fn-type $ Fn Number String
              Fn (Result MoodRecord String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                payload $ JsonValue :object $ {}
                  |emotion_id $ JsonValue :number emotion-id
                  |note $ JsonValue :string note
              ajax/post-json! |/api/moods payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |mood)
                        (:none) (Result :err "|missing mood in response")
                        (:some m-doc) (json->mood m-doc)
          :schema $ quote $ Fn Number String
            Fn (Result MoodRecord String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'delete-emotion! $ %{} 'CodeEntry
          :code $ quote $ defn delete-emotion! (id on-done!)
            fn-type $ Fn Number
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/delete-json! (str |/api/emotions/ id)
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
          :schema $ quote $ Fn Number
            Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'delete-mood! $ %{} 'CodeEntry
          :code $ quote $ defn delete-mood! (id on-done!)
            fn-type $ Fn Number
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/delete-json! (str |/api/moods/ id)
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
          :schema $ quote $ Fn Number
            Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'fetch-emotions! $ %{} 'CodeEntry
          :code $ quote $ defn fetch-emotions! (on-done!)
            fn-type $ Fn
              Fn
                Result (List EmotionRecord) String
                -> Unit
                :features :io :js-ffi :state
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/emotions $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                      arr $ json-req-array obj |emotions
                    json->emotions-loop arr 0 (.len arr) ([])
          :schema $ quote $ Fn
            Fn
              Result (List EmotionRecord) String
              -> Unit
              :features :io :js-ffi :state
            -> Unit
            :features :io :js-ffi :state
        'fetch-health! $ %{} 'CodeEntry
          :code $ quote $ defn fetch-health! (on-done!)
            fn-type $ Fn
              Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/health $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc) (json->health-info doc)
          :schema $ quote $ Fn
            Fn (Result HealthInfo String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'fetch-me! $ %{} 'CodeEntry
          :code $ quote $ defn fetch-me! (on-done!)
            fn-type $ Fn
              Fn
                Result (Option AuthUser) String
                -> Unit
                :features :io :js-ffi :state
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/auth/me $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  if
                    = (:status err) 401
                    Result :ok None
                    Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                    match (.get obj |user)
                      (:none) (Result :err "|missing user in /api/auth/me")
                      (:some u-doc)
                        let?
                            u $ json->auth-user u-doc
                          Result :ok $ Some u
          :schema $ quote $ Fn
            Fn
              Result (Option AuthUser) String
              -> Unit
              :features :io :js-ffi :state
            -> Unit
            :features :io :js-ffi :state
        'fetch-moods! $ %{} 'CodeEntry
          :code $ quote $ defn fetch-moods! (on-done!)
            fn-type $ Fn
              Fn
                Result (List MoodRecord) String
                -> Unit
                :features :io :js-ffi :state
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/moods $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc)
                  let?
                      obj $ expect-json-object doc
                      arr $ json-req-array obj |moods
                    json->moods-loop arr 0 (.len arr) ([])
          :schema $ quote $ Fn
            Fn
              Result (List MoodRecord) String
              -> Unit
              :features :io :js-ffi :state
            -> Unit
            :features :io :js-ffi :state
        'fetch-stats! $ %{} 'CodeEntry
          :code $ quote $ defn fetch-stats! (on-done!)
            fn-type $ Fn
              Fn (Result MoodStats String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/get-json! |/api/stats $ fn (res)
              fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
              on-done! $ match res
                (:err err)
                  Result :err $ :message err
                (:ok doc) (json->stats doc)
          :schema $ quote $ Fn
            Fn (Result MoodStats String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'open-qr-login-modal! $ %{} 'CodeEntry $ :code
          quote $ defn open-qr-login-modal! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi)
            let
                w $ js-cast js/window QrLoginWindowHost
              w .show-qr-login!
        'open-qr-scan-modal! $ %{} 'CodeEntry $ :code
          quote $ defn open-qr-scan-modal! ()
            fn-type $ Fn (-> Unit) (:features :io :js-ffi)
            let
                w $ js-cast js/window QrLoginWindowHost
              w .scan-qr-login!
        'submit-auth! $ %{} 'CodeEntry
          :code $ quote $ defn submit-auth! (mode username password invite-code nickname on-done!)
            fn-type $ Fn AuthMode String String String String
              Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                url $ match mode
                  (:login) |/api/auth/login
                  (:register) |/api/auth/register
                payload $ match mode
                  (:login)
                    JsonValue :object $ {}
                      |username $ JsonValue :string username
                      |password $ JsonValue :string password
                  (:register)
                    JsonValue :object $ {}
                      |username $ JsonValue :string username
                      |password $ JsonValue :string password
                      |invite_code $ JsonValue :string invite-code
                      |nickname $ JsonValue :string nickname
              ajax/post-json! url payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |user)
                        (:none) (Result :err "|missing user in auth response")
                        (:some u-doc) (json->auth-user u-doc)
          :schema $ quote $ Fn AuthMode String String String String
            Fn (Result AuthUser String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'submit-logout! $ %{} 'CodeEntry
          :code $ quote $ defn submit-logout! (on-done!)
            fn-type $ Fn
              Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            ajax/post-json! |/api/auth/logout
              JsonValue :object $ {}
              fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok _) (Result :ok &unit)
          :schema $ quote $ Fn
            Fn (Result Unit String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'update-emotion! $ %{} 'CodeEntry
          :code $ quote $ defn update-emotion! (id name score color note on-done!)
            fn-type $ Fn Number String Number String String
              Fn (Result EmotionRecord String) (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            let
                payload $ JsonValue :object $ {}
                  |name $ JsonValue :string name
                  |score $ JsonValue :number score
                  |color $ JsonValue :string color
                  |note $ JsonValue :string note
              ajax/put-json! (str |/api/emotions/ id) payload $ fn (res)
                fn-type $ Fn (Result JsonValue ajax/AjaxError) (-> Unit) (:features :io :js-ffi :state)
                on-done! $ match res
                  (:err err)
                    Result :err $ :message err
                  (:ok doc)
                    let?
                        obj $ expect-json-object doc
                      match (.get obj |emotion)
                        (:none) (Result :err "|missing emotion in response")
                        (:some em-doc) (json->emotion em-doc)
          :schema $ quote $ Fn Number String Number String String
            Fn (Result EmotionRecord String) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-api $ :require (js-ffi.ajax :as ajax)
          app.wasi.domain :refer $ AuthUser EmotionRecord HealthInfo MoodRecord MoodStats expect-json-object json->auth-user json->emotion json->emotions-loop json->health-info json->mood json->moods-loop json->stats json-req-array
          app.wasi.web-types :refer $ AuthMode
    'app.wasi.web-types $ %{} 'FileEntry
      :defs $ {}
        'AppStore $ %{} 'CodeEntry
          :code $ quote $ defstruct AppStore (:bootstrapping? Bool) (:busy? Bool)
            :user $ Option AuthUser
            :health $ Option HealthInfo
            :auth-mode AuthMode
            :username-draft String
            :password-draft String
            :invite-code-draft String
            :nickname-draft String
            :active-tab TabKind
            :emotions $ List EmotionRecord
            :moods $ List MoodRecord
            :stats $ Option MoodStats
            :selected-emotion-id $ Option Number
            :mood-note-draft String
            :editing-emotion-id $ Option Number
            :tag-name-draft String
            :tag-score-draft Number
            :tag-color-draft String
            :tag-note-draft String
            :error-msg $ Option String
            :notice-msg $ Option String
          :schema $ quote StructDef
        'AuthMode $ %{} 'CodeEntry
          :code $ quote $ defenum AuthMode (:login) (:register)
          :schema $ quote EnumDef
        'TabKind $ %{} 'CodeEntry
          :code $ quote $ defenum TabKind (:log) (:history) (:tags) (:stats) (:account)
          :schema $ quote EnumDef
        'WebOp $ %{} 'CodeEntry
          :code $ quote $ defenum WebOp (:set-auth-mode AuthMode) (:set-username String) (:set-password String) (:set-invite-code String) (:set-nickname String) (:submit-auth) (:logout) (:set-tab TabKind) (:jump-history-emotion Number) (:select-emotion Number) (:set-mood-note String) (:submit-mood) (:delete-mood Number)
            :states (List CoordKey) StateValue
            :set-tag-name String
            :set-tag-score Number
            :set-tag-color String
            :set-tag-note String
            :start-edit-emotion EmotionRecord
            :cancel-edit-emotion
            :submit-emotion
            :delete-emotion Number
            :refresh-all
            :clear-banners
          :schema $ quote EnumDef
        'apply-draft-op $ %{} 'CodeEntry
          :code $ quote $ defn apply-draft-op (store op)
            fn-type $ Fn AppStore WebOp $ -> AppStore
            match op
              (:set-auth-mode mode)
                -> store (assoc :auth-mode mode) (assoc :error-msg None) (assoc :notice-msg None)
              (:set-username v) (assoc store :username-draft v)
              (:set-password v) (assoc store :password-draft v)
              (:set-invite-code v) (assoc store :invite-code-draft v)
              (:set-nickname v) (assoc store :nickname-draft v)
              (:set-tab tab)
                -> store (assoc :active-tab tab) (assoc :error-msg None)
              (:select-emotion eid)
                assoc store :selected-emotion-id $ Some eid
              (:set-mood-note v) (assoc store :mood-note-draft v)
              (:set-tag-name v) (assoc store :tag-name-draft v)
              (:set-tag-score s) (assoc store :tag-score-draft s)
              (:set-tag-color c) (assoc store :tag-color-draft c)
              (:set-tag-note v) (assoc store :tag-note-draft v)
              (:start-edit-emotion em)
                -> store
                  assoc :editing-emotion-id $ Some $ :id em
                  assoc :tag-name-draft $ :name em
                  assoc :tag-score-draft $ :score em
                  assoc :tag-color-draft $ :color em
                  assoc :tag-note-draft $ :note em
                  assoc :error-msg None
              (:cancel-edit-emotion)
                -> store (assoc :editing-emotion-id None) (assoc :tag-name-draft |) (assoc :tag-score-draft 0) (assoc :tag-color-draft |#2563eb) (assoc :tag-note-draft |)
              (:clear-banners)
                -> store (assoc :error-msg None) (assoc :notice-msg None)
              _ store
          :schema $ quote $ Fn AppStore WebOp (-> AppStore)
        'initial-store $ %{} 'CodeEntry
          :code $ quote $ def initial-store
            AppStore :bootstrapping? true :busy? false :user None :health None :auth-mode (AuthMode :login) :username-draft | :password-draft | :invite-code-draft | :nickname-draft | :active-tab (TabKind :log) :emotions ([]) :moods ([]) :stats None :selected-emotion-id None :mood-note-draft | :editing-emotion-id None :tag-name-draft | :tag-score-draft 0 :tag-color-draft |#2563eb :tag-note-draft | :error-msg None :notice-msg None
          :schema $ quote AppStore
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-types $ :require
          app.wasi.domain :refer $ AuthUser EmotionRecord HealthInfo MoodRecord MoodStats
          respo.schema :refer $ CoordKey StateValue
    'app.wasi.web-ui $ %{} 'FileEntry
      :defs $ {}
        'build-bar-rows-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-bar-rows-loop (items max-cnt show-zero? idx n acc)
            fn-type $ Fn (List EmotionStat) Number Bool Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx n) acc $ match (.get items idx)
              (:none) acc
              (:some st)
                if
                  and (not show-zero?)
                    = (:count st) 0
                  recur items max-cnt show-zero? (+ idx 1) n acc
                  let
                      pct $ if (<= max-cnt 0) 0 $ round
                        *
                          / (:count st) max-cnt
                          , 100
                      row $ keyed-element
                        str |bar- $ :emotion-id st
                        button
                          {} (:type |button) (:class-name |bar-row-btn) (:title "|点击跳转时间轴按此标签筛选")
                            :on-click $ on-op $ WebOp :jump-history-emotion (:emotion-id st)
                          div
                            {} $ :class-name |row-between
                            div
                              {} $ :class-name |row-wrap
                              span $ {} (:class-name |color-dot)
                                :style $ {} $ :background-color (:color st)
                              span $ {}
                                :inner-text $ :name st
                                :style $ {} (:font-weight |600) (:font-size |14px)
                              span $ {} (:class-name |score-badge)
                                :inner-text $ format-score $ :score st
                            span $ {} (:class-name |card-sub)
                              :inner-text $ str (:count st) "| 次 · " (:share st) |%
                          div
                            {} $ :class-name |bar-track
                            div $ {} (:class-name |bar-fill)
                              :style $ {}
                                :width $ str pct |%
                                :background-color $ :color st
                    recur items max-cnt show-zero? (+ idx 1) n $ .append acc row
          :schema $ quote $ Fn (List EmotionStat) Number Bool Number Number (List ChildPair)
            -> $ List ChildPair
        'build-emotion-tiles-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-emotion-tiles-loop (emotions sel-id idx n acc)
            fn-type $ Fn (List EmotionRecord) (Option Number) Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx n) acc $ match (.get emotions idx)
              (:none) acc
              (:some em)
                let
                    selected? $ match sel-id
                      (:some sid)
                        = sid $ :id em
                      (:none) false
                    cls $ if selected? "|emotion-tile emotion-tile-active" |emotion-tile
                    tile $ keyed-element
                      str |em-tile- $ :id em
                      button
                        {} (:class-name cls)
                          :on-click $ on-op $ WebOp :select-emotion (:id em)
                        div
                          {} $ :class-name |emotion-head
                          span $ {} (:class-name |color-dot)
                            :style $ {} $ :background-color (:color em)
                          span $ {} (:class-name |score-badge)
                            :inner-text $ format-score $ :score em
                        span $ {} (:class-name |emotion-name)
                          :inner-text $ :name em
                  recur emotions sel-id (+ idx 1) n $ .append acc tile
          :schema $ quote $ Fn (List EmotionRecord) (Option Number) Number Number (List ChildPair)
            -> $ List ChildPair
        'build-filter-chips-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-filter-chips-loop (emotions filter-slot idx n acc)
            fn-type $ Fn (List EmotionRecord)
              StateSlot $ Option Number
              , Number Number (List ChildPair)
                -> $ List ChildPair
            if (>= idx n) acc $ match (.get emotions idx)
              (:none) acc
              (:some em)
                let
                    active? $ match (.get filter-slot)
                      (:some aid)
                        = aid $ :id em
                      (:none) false
                    chip $ keyed-element
                      str |chip- $ :id em
                      button
                        {}
                          :class-name $ if active? "|chip chip-active" |chip
                          :on-click $ on-set-click filter-slot $ Some (:id em)
                        span $ {} (:class-name |color-dot)
                          :style $ {} $ :background-color (:color em)
                        <> $ :name em
                  recur emotions filter-slot (+ idx 1) n $ .append acc chip
          :schema $ quote $ Fn (List EmotionRecord)
            StateSlot $ Option Number
            , Number Number (List ChildPair)
              -> $ List ChildPair
        'build-mood-cards-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-mood-cards-loop (moods busy? show-delete? idx limit acc)
            fn-type $ Fn (List MoodRecord) Bool Bool Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx limit) acc $ match (.get moods idx)
              (:none) acc
              (:some m)
                let
                    card $ keyed-element
                      str |mood- $ :id m
                      div
                        {} $ :class-name |mood-card
                        div
                          {} $ :class-name |row-between
                          div
                            {} $ :class-name |row-wrap
                            span
                              {} $ :class-name |pill
                              span $ {} (:class-name |color-dot)
                                :style $ {} $ :background-color (:emotion-color m)
                              <> $ :emotion-name m
                            span $ {} (:class-name |score-badge)
                              :inner-text $ format-score $ :score m
                          div
                            {} $ :class-name |row-wrap
                            span $ {} (:class-name |mood-time)
                              :inner-text $ format-time-ms $ :logged-at-ms m
                            if show-delete?
                              button $ {} (:class-name "|btn btn-danger btn-sm") (:disabled busy?) (:inner-text "|删除")
                                :on-click $ on-op $ WebOp :delete-mood (:id m)
                              span $ {}
                        if
                          not $ .empty? $ :note m
                          div $ {} (:class-name |mood-note)
                            :inner-text $ :note m
                          span $ {}
                  recur moods busy? show-delete? (+ idx 1) limit $ .append acc card
          :schema $ quote $ Fn (List MoodRecord) Bool Bool Number Number (List ChildPair)
            -> $ List ChildPair
        'build-rhythm-cols-loop $ %{} 'CodeEntry $ :code
          quote $ defn build-rhythm-cols-loop (items max-cnt idx n acc)
            fn-type $ Fn (List DailyStat) Number Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx n) acc $ match (.get items idx)
              (:none) acc
              (:some ds)
                let
                    cnt $ :count ds
                    today? $ = idx $ - n 1
                    pct $ if (<= max-cnt 0) 0 $ round
                      * (/ cnt max-cnt) 100
                    bar-h $ if (<= cnt 0) |4px $ if (< pct 10) |10% (str pct |%)
                    day-label $ match
                      .get
                        .split (:label ds) |-
                        , 1
                      (:some d) d
                      (:none) (:label ds)
                    bar-class $ cond
                        <= cnt 0
                        , |rhythm-bar-empty
                      today? "|rhythm-bar rhythm-bar-today"
                      true |rhythm-bar
                    col $ keyed-element
                      str |day- $ :date ds
                      div
                        {}
                          :class-name $ if today? "|rhythm-col rhythm-col-today" |rhythm-col
                          :title $ str (:date ds) "| · " cnt "| 条记录"
                        span $ {} (:class-name |rhythm-count)
                          :inner-text $ if (> cnt 0) (str cnt) |
                        div
                          {} $ :class-name |rhythm-track
                          div $ {} (:class-name bar-class)
                            :style $ {} $ :height bar-h
                        span $ {} (:class-name |rhythm-date)
                          :inner-text $ if today? "|今" day-label
                  recur items max-cnt (+ idx 1) n $ .append acc col
        'build-score-chips-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-score-chips-loop (scores active-score idx n acc)
            fn-type $ Fn (List Number) Number Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx n) acc $ match (.get scores idx)
              (:none) acc
              (:some s)
                let
                    active? $ = s active-score
                    chip $ keyed-element (str |sc- s)
                      button $ {}
                        :class-name $ if active? "|chip chip-active" |chip
                        :inner-text $ format-score s
                        :on-click $ on-op $ WebOp :set-tag-score s
                  recur scores active-score (+ idx 1) n $ .append acc chip
          :schema $ quote $ Fn (List Number) Number Number Number (List ChildPair)
            -> $ List ChildPair
        'build-swatches-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-swatches-loop (colors active-color idx n acc)
            fn-type $ Fn (List String) String Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx n) acc $ match (.get colors idx)
              (:none) acc
              (:some c)
                let
                    active? $ = c active-color
                    click-op $ on-op $ WebOp :set-tag-color c
                    sw $ keyed-element (str |sw- idx)
                      button $ {}
                        :class-name $ if active? "|swatch swatch-active" |swatch
                        :style $ {} $ :background-color c
                        :title c
                        :on-click click-op
                  recur colors active-color (+ idx 1) n $ .append acc sw
          :schema $ quote $ Fn (List String) String Number Number (List ChildPair)
            -> $ List ChildPair
        'build-tag-rows-loop $ %{} 'CodeEntry
          :code $ quote $ defn build-tag-rows-loop (emotions busy? idx n acc)
            fn-type $ Fn (List EmotionRecord) Bool Number Number (List ChildPair)
              -> $ List ChildPair
            if (>= idx n) acc $ match (.get emotions idx)
              (:none) acc
              (:some em)
                let
                    row $ keyed-element
                      str |tag-row- $ :id em
                      div
                        {} $ :class-name |mood-card
                        div
                          {} $ :class-name |row-between
                          div
                            {} $ :class-name |row-wrap
                            span $ {} (:class-name |color-dot)
                              :style $ {} $ :background-color (:color em)
                            span $ {}
                              :inner-text $ :name em
                              :style $ {} (:font-weight |700) (:font-size |15px)
                            span $ {} (:class-name |score-badge)
                              :inner-text $ format-score $ :score em
                          div
                            {} $ :class-name |row-wrap
                            button $ {} (:class-name "|btn btn-sm") (:disabled busy?) (:inner-text "|编辑")
                              :on-click $ on-op $ WebOp :start-edit-emotion em
                            button $ {} (:class-name "|btn btn-danger btn-sm") (:disabled busy?) (:inner-text "|删除")
                              :on-click $ on-op $ WebOp :delete-emotion (:id em)
                        if
                          not $ .empty? $ :note em
                          div $ {} (:class-name |card-sub)
                            :inner-text $ :note em
                          span $ {}
                  recur emotions busy? (+ idx 1) n $ .append acc row
          :schema $ quote $ Fn (List EmotionRecord) Bool Number Number (List ChildPair)
            -> $ List ChildPair
        'color-palette $ %{} 'CodeEntry
          :code $ quote $ def color-palette
            [] |#64748b |#22c55e |#2563eb |#f59e0b |#ef4444 |#8b5cf6 |#ec4899 |#14b8a6
          :schema $ quote $ List String
        'comp-account-tab $ %{} 'CodeEntry
          :code $ quote $ defn comp-account-tab (store user)
            fn-type $ Fn AppStore AuthUser (-> Element) (:features :js-ffi)
            div
              {} $ :class-name |card
              div $ {} (:class-name |card-title) (:inner-text "|账号信息")
              div
                {} $ :class-name |field
                span $ {} (:class-name |card-sub) (:inner-text "|用户名")
                span $ {}
                  :inner-text $ :username user
                  :style $ {} (:font-weight |700) (:font-size |16px)
              div
                {} $ :class-name |field
                span $ {} (:class-name |card-sub) (:inner-text "|昵称")
                span $ {}
                  :inner-text $ :nickname user
                  :style $ {} (:font-weight |600) (:font-size |15px)
              div
                {} $ :class-name |row-wrap
                button $ {} (:class-name |btn)
                  :disabled $ :busy? store
                  :inner-text "|手机扫码登录"
                  :on-click $ fn (_e _d!)
                    fn-type $ Fn RespoEvent
                      Fn WebOp (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :js-ffi :state
                    open-qr-login-modal!
                button $ {} (:class-name |btn)
                  :disabled $ :busy? store
                  :inner-text "|刷新数据"
                  :on-click $ on-op $ WebOp :refresh-all
                button $ {} (:class-name "|btn btn-danger")
                  :disabled $ :busy? store
                  :inner-text "|退出登录"
                  :on-click $ on-op $ WebOp :logout
          :schema $ quote $ Fn AppStore AuthUser (-> Element)
        'comp-app $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-app (states store)
            let
                scroll $ use-window-scroll (>> states :window-scroll)
                  .with-sticky-threshold (scroll-options) 220
              div
                {} $ :class-name |app-shell
                .ui scroll
                comp-topbar store
                comp-banners store
                if (:bootstrapping? store)
                  div $ {} (:class-name "|card empty-state") (:inner-text "|正在恢复会话...")
                  match (:user store)
                    (:none) (comp-auth-panel store)
                    (:some user)
                      let
                          webmcp-hook $ use-pumila-webmcp store
                        div
                          {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |14px)
                          .ui webmcp-hook
                          match (:active-tab store)
                            (:log) (comp-log-tab store)
                            (:history)
                              comp-history-tab (>> states :history) store
                            (:tags) (comp-tags-tab store)
                            (:stats)
                              comp-stats-tab (>> states :stats) store
                            (:account) (comp-account-tab store user)
                          comp-mobile-tabbar store
                comp-back-top scroll $ Some $ ButtonOptions :kind None :type None :disabled None :on-click None :class-name (Some |pumila-back-top) :style None
          :schema $ quote $ Fn States AppStore (-> Component) (:features :io :js-ffi :state)
        'comp-auth-panel $ %{} 'CodeEntry
          :code $ quote $ defn comp-auth-panel (store)
            fn-type $ Fn AppStore (-> Element) (:features :js-ffi)
            let
                register? $ match (:auth-mode store)
                  (:register) true
                  (:login) false
              div
                {} $ :class-name |auth-wrap
                div
                  {} $ :class-name |card
                  div
                    {} $ :class-name |auth-hero
                    span $ {} $ :class-name |auth-logo
                  div $ {} (:class-name |card-title) (:inner-text "|Pumila · 个人情绪手账")
                  div $ {} (:class-name |card-sub) (:inner-text "|随时记下当下状态与时间戳 · 私密隔离 · 邀请码注册")
                  div
                    {} $ :class-name |segmented
                    button $ {}
                      :class-name $ if (not register?) "|seg-btn seg-btn-active" |seg-btn
                      :inner-text "|登录"
                      :on-click $ on-op $ WebOp :set-auth-mode (AuthMode :login)
                    button $ {}
                      :class-name $ if register? "|seg-btn seg-btn-active" |seg-btn
                      :inner-text "|邀请码注册"
                      :on-click $ on-op $ WebOp :set-auth-mode (AuthMode :register)
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|用户名")
                    input $ {} (:class-name |input) (:placeholder "|2~32位字符，不含空格")
                      :value $ :username-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-username $ read-event-value e
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|密码")
                    input $ {} (:class-name |input) (:type |password) (:placeholder "|至少 8 位密码")
                      :value $ :password-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-password $ read-event-value e
                  if register?
                    div
                      {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |12px)
                      div
                        {} $ :class-name |field
                        span $ {} (:class-name |field-label) (:inner-text "|邀请码")
                        input $ {} (:class-name |input) (:placeholder "|请输入邀请码")
                          :value $ :invite-code-draft store
                          :on-input $ fn (e d!)
                            fn-type $ Fn RespoEvent
                              Fn WebOp (-> Unit) (:features :io :state)
                              -> Unit
                              :features :io :js-ffi :state
                            d! $ WebOp :set-invite-code $ read-event-value e
                      div
                        {} $ :class-name |field
                        span $ {} (:class-name |field-label) (:inner-text "|昵称（可选）")
                        input $ {} (:class-name |input) (:placeholder "|展示昵称，默认同用户名")
                          :value $ :nickname-draft store
                          :on-input $ fn (e d!)
                            fn-type $ Fn RespoEvent
                              Fn WebOp (-> Unit) (:features :io :state)
                              -> Unit
                              :features :io :js-ffi :state
                            d! $ WebOp :set-nickname $ read-event-value e
                    span $ {}
                  button $ {} (:class-name "|btn btn-primary")
                    :disabled $ :busy? store
                    :inner-text $ if (:busy? store) "|提交中..." $ if register? "|使用邀请码注册" "|登录"
                    :on-click $ on-op $ WebOp :submit-auth
                  button $ {} (:class-name |btn)
                    :disabled $ :busy? store
                    :inner-text "|扫码登录"
                    :on-click $ fn (_e _d!)
                      fn-type $ Fn RespoEvent
                        Fn WebOp (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :js-ffi :state
                      open-qr-scan-modal!
          :schema $ quote $ Fn AppStore (-> Element) (:features :js-ffi)
        'comp-banners $ %{} 'CodeEntry
          :code $ quote $ defn comp-banners (store)
            fn-type $ Fn AppStore $ -> Element
            match (:error-msg store)
              (:some msg)
                div
                  {} $ :class-name "|banner banner-err"
                  span $ {} $ :inner-text msg
                  button $ {} (:class-name "|btn btn-sm") (:inner-text "|关闭")
                    :on-click $ on-op $ WebOp :clear-banners
              (:none)
                match (:notice-msg store)
                  (:some msg)
                    div
                      {} $ :class-name "|banner banner-ok"
                      span $ {} $ :inner-text msg
                      button $ {} (:class-name "|btn btn-sm") (:inner-text "|关闭")
                        :on-click $ on-op $ WebOp :clear-banners
                  (:none)
                    span $ {}
          :schema $ quote $ Fn AppStore (-> Element)
        'comp-history-tab $ %{} 'CodeEntry
          :code $ quote $ defn comp-history-tab (states store)
            fn-type $ Fn States AppStore (-> Element) (:features :js-ffi :state)
            let
                all-moods $ :moods store
                filter-slot $ use-state (>> states :filter-emotion-id) (Option Number) None
                filter-opt $ .get filter-slot
                shown $ match filter-opt
                  (:none) all-moods
                  (:some fid)
                    filter-moods-by-emotion-loop all-moods fid 0 (.len all-moods) ([])
                all-chip $ keyed-element |chip-all $ button
                  {}
                    :class-name $ if (.none? filter-opt) "|chip chip-active" |chip
                    :inner-text "|全部"
                    :on-click $ on-reset-click filter-slot
                chips $ build-filter-chips-loop (:emotions store) filter-slot 0
                  .len $ :emotions store
                  [] all-chip
              div
                {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |14px)
                div
                  {} $ :class-name |card
                  div
                    {} $ :class-name |row-between
                    div $ {} (:class-name |card-title) (:inner-text "|手账时间轴")
                    span $ {} (:class-name |card-sub)
                      :inner-text $ str "|共 " (.len shown) "| 条"
                  keyed->
                    {} $ :class-name |row-wrap
                    , chips
                if (.empty? shown)
                  div $ {} (:class-name "|card empty-state") (:inner-text "|暂无匹配的心情记录")
                  keyed->
                    {} $ :class-name |mood-list
                    build-mood-cards-loop shown (:busy? store) true 0 (.len shown) ([])
          :schema $ quote $ Fn States AppStore (-> Element) (:features :js-ffi :state)
        'comp-log-tab $ %{} 'CodeEntry
          :code $ quote $ defn comp-log-tab (store)
            fn-type $ Fn AppStore (-> Element) (:features :js-ffi)
            let
                emotions $ :emotions store
                moods $ :moods store
                latest-count $ if
                  > (.len moods) 5
                  , 5 $ .len moods
              div
                {} $ :class-name |split-desktop
                div
                  {} $ :class-name |card
                  div $ {} (:class-name |card-title) (:inner-text "|记一笔此刻")
                  div $ {} (:class-name |card-sub) (:inner-text "|选一个状态标签，随手记下当下的想法与时间戳")
                  if (.empty? emotions)
                    div $ {} (:class-name |empty-state) (:inner-text "|还没有情绪标签，请先前往「标签」创建")
                    keyed->
                      {} $ :class-name |emotion-grid
                      build-emotion-tiles-loop emotions (:selected-emotion-id store) 0 (.len emotions) ([])
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|手账随记（可选）")
                    textarea $ {} (:class-name |journal-textarea) (:placeholder "|写下此刻的想法、触发事件或状态变化...")
                      :value $ :mood-note-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-mood-note $ read-event-value e
                  button $ {} (:class-name "|btn btn-primary")
                    :disabled $ :busy? store
                    :inner-text $ if (:busy? store) "|保存中..." "|记录此刻"
                    :on-click $ on-op $ WebOp :submit-mood
                div
                  {} $ :class-name |card
                  div
                    {} $ :class-name |row-between
                    div $ {} (:class-name |card-title) (:inner-text "|最近手账")
                    button $ {} (:class-name "|btn btn-sm") (:inner-text "|查看全部")
                      :on-click $ on-op $ WebOp :set-tab (TabKind :history)
                  if (= latest-count 0)
                    div $ {} (:class-name |empty-state) (:inner-text "|还没有心情打卡记录")
                    keyed->
                      {} $ :class-name |mood-list
                      build-mood-cards-loop moods (:busy? store) false 0 latest-count $ []
          :schema $ quote $ Fn AppStore (-> Element) (:features :js-ffi)
        'comp-mobile-tabbar $ %{} 'CodeEntry
          :code $ quote $ defn comp-mobile-tabbar (store)
            fn-type $ Fn AppStore $ -> Element
            let
                tab $ :active-tab store
              div
                {} $ :class-name |mobile-tabbar
                button
                  {}
                    :class-name $ if
                      tab-eq? tab $ TabKind :log
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :log)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|✎")
                  span $ {} $ :inner-text "|手账"
                button
                  {}
                    :class-name $ if
                      tab-eq? tab $ TabKind :history
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :history)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|☰")
                  span $ {} $ :inner-text "|时间轴"
                button
                  {}
                    :class-name $ if
                      tab-eq? tab $ TabKind :tags
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :tags)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|◈")
                  span $ {} $ :inner-text "|标签"
                button
                  {}
                    :class-name $ if
                      tab-eq? tab $ TabKind :stats
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :stats)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|◔")
                  span $ {} $ :inner-text "|洞察"
                button
                  {}
                    :class-name $ if
                      tab-eq? tab $ TabKind :account
                      , "|tab-btn tab-btn-active" |tab-btn
                    :on-click $ on-op $ WebOp :set-tab (TabKind :account)
                  span $ {} (:class-name |tab-indicator) (:inner-text "|○")
                  span $ {} $ :inner-text "|我的"
          :schema $ quote $ Fn AppStore (-> Element)
        'comp-stats-tab $ %{} 'CodeEntry
          :code $ quote $ defn comp-stats-tab (states store)
            fn-type $ Fn States AppStore (-> Element) (:features :js-ffi :state)
            match (:stats store)
              (:none)
                div $ {} (:class-name "|card empty-state") (:inner-text "|正在统计中...")
              (:some st)
                let
                    by-em $ :by-emotion st
                    daily $ :daily-counts st
                    max-c $ max-stat-count-loop by-em 0 (.len by-em) 0
                    active-tags $ count-active-emotions-loop by-em 0 (.len by-em) 0
                    has-unused? $ < active-tags $ .len by-em
                    show-zero-toggle $ use-toggle (>> states :show-zero-tags) false
                    show-zero? $ or (.on? show-zero-toggle) (= active-tags 0)
                    max-daily $ max-daily-count-loop daily 0 (.len daily) 0
                    daily-summary $ sum-daily-active-loop daily 0 (.len daily) 0 0
                    active-days $ .unwrap-or (.get daily-summary 0) 0
                    daily-total $ .unwrap-or (.get daily-summary 1) 0
                    first-label $ match (.get daily 0)
                      (:some d) (:label d)
                      (:none) |
                    last-label $ match
                      .get daily $ - (.len daily) 1
                      (:some d) (:label d)
                      (:none) |
                  div
                    {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |16px)
                    div
                      {} $ :class-name |kpi-grid
                      div
                        {} $ :class-name |kpi-card
                        span $ {} (:class-name |kpi-label) (:inner-text "|总记录数")
                        span $ {} (:class-name |kpi-value)
                          :inner-text $ str $ :total-count st
                        span $ {} (:class-name |kpi-sub)
                          :inner-text $ str "|平均心境 " $ :avg-score st
                      div
                        {} $ :class-name |kpi-card
                        span $ {} (:class-name |kpi-label) (:inner-text "|近 7 天")
                        span $ {} (:class-name |kpi-value)
                          :inner-text $ str $ :last-7d-count st
                        span $ {} (:class-name |kpi-sub) (:inner-text "|本周节奏")
                      div
                        {} $ :class-name |kpi-card
                        span $ {} (:class-name |kpi-label) (:inner-text "|近 30 天")
                        span $ {} (:class-name |kpi-value)
                          :inner-text $ str $ :last-30d-count st
                        span $ {} (:class-name |kpi-sub) (:inner-text "|月度累计")
                      div
                        {} $ :class-name |kpi-card
                        span $ {} (:class-name |kpi-label) (:inner-text "|常用标签数")
                        span $ {} (:class-name |kpi-value)
                          :inner-text $ str active-tags
                        span $ {} (:class-name |kpi-sub)
                          :inner-text $ str "|共 " (:total-emotions st) "| 个标签"
                    div
                      {} $ :class-name |stats-grid
                      div
                        {} $ :class-name |card
                        div
                          {} $ :class-name |row-between
                          div ({})
                            div $ {} (:class-name |card-title) (:inner-text "|标签 / 情绪分布")
                            div $ {} (:class-name |card-sub) (:inner-text "|点击任意标签跳转到时间轴筛选")
                          if has-unused?
                            button $ {} (:type |button)
                              :class-name $ if (.on? show-zero-toggle) "|chip chip-active" |chip
                              :inner-text $ if (.on? show-zero-toggle) "|隐藏未使用" "|显示全部标签"
                              :on-click $ on-toggle-click show-zero-toggle
                            span $ {}
                        if (.empty? by-em)
                          div $ {} (:class-name |empty-state) (:inner-text "|暂无情绪分布数据")
                          keyed->
                            {} $ :class-name |bar-list
                            build-bar-rows-loop by-em max-c show-zero? 0 (.len by-em) ([])
                      div
                        {} $ :class-name |card
                        div
                          {} $ :class-name |row-between
                          div ({})
                            div $ {} (:class-name |card-title) (:inner-text "|近 14 天记录节律")
                            div $ {} (:class-name |card-sub)
                              :inner-text $ str "|活跃 " active-days "| / 14 天 · 共 " daily-total "| 条"
                          span $ {} (:class-name |pill)
                            :inner-text $ str first-label "| ~ " last-label
                        if (.empty? daily)
                          div $ {} (:class-name |empty-state) (:inner-text "|暂无近期节律数据")
                          div
                            {} $ :style $ {} (:display |flex) (:flex-direction |column) (:gap |10px)
                            keyed->
                              {} $ :class-name |rhythm-chart
                              build-rhythm-cols-loop daily max-daily 0 (.len daily) ([])
                            div
                              {} $ :class-name |rhythm-footer
                              span $ {} $ :inner-text "|悬停柱条查看具体日期与条数"
                              span $ {} $ :inner-text (str "|单日峰值 " max-daily "| 条")
          :schema $ quote $ Fn States AppStore (-> Element) (:features :js-ffi :state)
        'comp-tags-tab $ %{} 'CodeEntry
          :code $ quote $ defn comp-tags-tab (store)
            fn-type $ Fn AppStore (-> Element) (:features :js-ffi)
            let
                editing? $ .some? $ :editing-emotion-id store
              div
                {} $ :class-name |split-desktop
                div
                  {} $ :class-name |card
                  div $ {} (:class-name |card-title)
                    :inner-text $ if editing? "|编辑情绪标签" "|新建情绪标签"
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|名称")
                    input $ {} (:class-name |input) (:placeholder "|例如：平静、兴奋、焦虑")
                      :value $ :tag-name-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-tag-name $ read-event-value e
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|颜色")
                    keyed->
                      {} $ :class-name |swatch-row
                      build-swatches-loop color-palette (:tag-color-draft store) 0 (.len color-palette) ([])
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|分值 (-5 到 +5)")
                    keyed->
                      {} $ :class-name |row-wrap
                      build-score-chips-loop score-options (:tag-score-draft store) 0 (.len score-options) ([])
                  div
                    {} $ :class-name |field
                    span $ {} (:class-name |field-label) (:inner-text "|语义说明与特征（可选）")
                    input $ {} (:class-name |input) (:placeholder "|简短描述这种情绪")
                      :value $ :tag-note-draft store
                      :on-input $ fn (e d!)
                        fn-type $ Fn RespoEvent
                          Fn WebOp (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ WebOp :set-tag-note $ read-event-value e
                  div
                    {} $ :class-name |row-wrap
                    button $ {} (:class-name "|btn btn-primary")
                      :disabled $ :busy? store
                      :inner-text $ if editing? "|保存修改" "|添加标签"
                      :on-click $ on-op $ WebOp :submit-emotion
                    if editing?
                      button $ {} (:class-name |btn) (:inner-text "|取消编辑")
                        :on-click $ on-op $ WebOp :cancel-edit-emotion
                      span $ {}
                div
                  {} $ :class-name |card
                  div $ {} (:class-name |card-title) (:inner-text "|我的语义标签库")
                  if
                    .empty? $ :emotions store
                    div $ {} (:class-name |empty-state) (:inner-text "|暂无情绪标签")
                    keyed->
                      {} $ :class-name |mood-list
                      build-tag-rows-loop (:emotions store) (:busy? store) 0
                        .len $ :emotions store
                        []
          :schema $ quote $ Fn AppStore (-> Element) (:features :js-ffi)
        'comp-topbar $ %{} 'CodeEntry
          :code $ quote $ defn comp-topbar (store)
            fn-type $ Fn AppStore $ -> Element
            let
                tab $ :active-tab store
              div
                {} $ :class-name |topbar
                div
                  {} $ :class-name |brand
                  span $ {} $ :class-name |brand-logo
                  div ({})
                    div $ {} (:class-name |brand-title) (:inner-text |Pumila)
                    div $ {} (:class-name |brand-sub) (:inner-text "|随手情绪手账")
                match (:user store)
                  (:none)
                    span $ {}
                  (:some _)
                    div
                      {} $ :class-name |desktop-nav
                      button $ {}
                        :class-name $ if
                          tab-eq? tab $ TabKind :log
                          , "|nav-btn nav-btn-active" |nav-btn
                        :inner-text "|手账"
                        :on-click $ on-op $ WebOp :set-tab (TabKind :log)
                      button $ {}
                        :class-name $ if
                          tab-eq? tab $ TabKind :history
                          , "|nav-btn nav-btn-active" |nav-btn
                        :inner-text "|时间轴"
                        :on-click $ on-op $ WebOp :set-tab (TabKind :history)
                      button $ {}
                        :class-name $ if
                          tab-eq? tab $ TabKind :tags
                          , "|nav-btn nav-btn-active" |nav-btn
                        :inner-text "|标签"
                        :on-click $ on-op $ WebOp :set-tab (TabKind :tags)
                      button $ {}
                        :class-name $ if
                          tab-eq? tab $ TabKind :stats
                          , "|nav-btn nav-btn-active" |nav-btn
                        :inner-text "|统计"
                        :on-click $ on-op $ WebOp :set-tab (TabKind :stats)
                      button $ {}
                        :class-name $ if
                          tab-eq? tab $ TabKind :account
                          , "|nav-btn nav-btn-active" |nav-btn
                        :inner-text "|我的"
                        :on-click $ on-op $ WebOp :set-tab (TabKind :account)
          :schema $ quote $ Fn AppStore (-> Element)
        'count-active-emotions-loop $ %{} 'CodeEntry $ :code
          quote $ defn count-active-emotions-loop (items idx n acc)
            fn-type $ Fn (List EmotionStat) Number Number Number $ -> Number
            if (>= idx n) acc $ match (.get items idx)
              (:none) acc
              (:some item)
                recur items (+ idx 1) n $ if
                  > (:count item) 0
                  + acc 1
                  , acc
        'filter-moods-by-emotion-loop $ %{} 'CodeEntry
          :code $ quote $ defn filter-moods-by-emotion-loop (moods eid idx n acc)
            fn-type $ Fn (List MoodRecord) Number Number Number (List MoodRecord)
              -> $ List MoodRecord
            if (>= idx n) acc $ match (.get moods idx)
              (:none) acc
              (:some m)
                if
                  = (:emotion-id m) eid
                  recur moods eid (+ idx 1) n $ .append acc m
                  recur moods eid (+ idx 1) n acc
          :schema $ quote $ Fn (List MoodRecord) Number Number Number (List MoodRecord)
            -> $ List MoodRecord
        'format-score $ %{} 'CodeEntry
          :code $ quote $ defn format-score (s)
            fn-type $ Fn Number $ -> String
            if (> s 0) (str |+ s) (str s)
          :schema $ quote $ Fn Number (-> String)
        'format-time-ms $ %{} 'CodeEntry
          :code $ quote $ defn format-time-ms (ms)
            fn-type $ Fn Number $ -> String
            let
                total-min $ floor $ /
                  + ms $ * 8 3600000
                  , 60000
                days-since-epoch $ floor $ / total-min 1440
                min-of-day $ - total-min $ * days-since-epoch 1440
                hh $ floor $ / min-of-day 60
                mm $ - min-of-day $ * hh 60
                z $ + days-since-epoch 719468
                era $ floor $ /
                  if (>= z 0) z $ - z 146096
                  , 146097
                doe $ - z $ * era 146097
                yoe $ floor $ /
                  -
                    +
                      - doe $ floor $ / doe 1460
                      floor $ / doe 36524
                    floor $ / doe 146096
                  , 365
                y $ + yoe $ * era 400
                doy $ - doe $ -
                  + (* 365 yoe)
                    floor $ / yoe 4
                  floor $ / yoe 100
                mp $ floor $ /
                  + (* 5 doy) 2
                  , 153
                d $ +
                  - doy $ floor $ /
                    + (* 153 mp) 2
                    , 5
                  , 1
                mo $ if (< mp 10) (+ mp 3) (- mp 9)
                yr $ if (<= mo 2) (+ y 1) y
              str yr |- (pad2 mo) |- (pad2 d) "| " (pad2 hh) |: $ pad2 mm
          :schema $ quote $ Fn Number (-> String)
        'max-daily-count-loop $ %{} 'CodeEntry $ :code
          quote $ defn max-daily-count-loop (items idx n best)
            fn-type $ Fn (List DailyStat) Number Number Number $ -> Number
            if (>= idx n) best $ match (.get items idx)
              (:none) best
              (:some item)
                let
                    c $ :count item
                  recur items (+ idx 1) n $ if (> c best) c best
        'max-stat-count-loop $ %{} 'CodeEntry
          :code $ quote $ defn max-stat-count-loop (items idx n best)
            fn-type $ Fn (List EmotionStat) Number Number Number $ -> Number
            if (>= idx n) best $ match (.get items idx)
              (:none) best
              (:some item)
                let
                    c $ :count item
                  recur items (+ idx 1) n $ if (> c best) c best
          :schema $ quote $ Fn (List EmotionStat) Number Number Number (-> Number)
        'on-op $ %{} 'CodeEntry
          :code $ quote $ defn on-op (op)
            fn-type $ Fn WebOp $ ->
              Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
            fn (_e d!)
              fn-type $ Fn RespoEvent
                Fn WebOp (-> Unit) (:features :io :state)
                -> Unit
                :features :io :state
              d! op
          :schema $ quote $ Fn WebOp
            -> $ Fn RespoEvent
              Fn WebOp (-> Unit) (:features :io :state)
              -> Unit
              :features :io :state
        'pad2 $ %{} 'CodeEntry
          :code $ quote $ defn pad2 (n)
            fn-type $ Fn Number $ -> String
            if (< n 10) (str |0 n) (str n)
          :schema $ quote $ Fn Number (-> String)
        'read-event-value $ %{} 'CodeEntry
          :code $ quote $ defn read-event-value (e)
            fn-type $ Fn RespoEvent (-> String) (:features :js-ffi)
            let
                dom-ev $ :event e
              match
                js-nullish->option $ dom-ev :target
                (:none) |
                (:some target) (target :value)
          :schema $ quote $ Fn RespoEvent (-> String) (:features :js-ffi)
        'score-options $ %{} 'CodeEntry
          :code $ quote $ def score-options
            [] -5 -4 -3 -2 -1 0 1 2 3 4 5
          :schema $ quote $ List Number
        'sum-daily-active-loop $ %{} 'CodeEntry $ :code
          quote $ defn sum-daily-active-loop (items idx n active-days total)
            fn-type $ Fn (List DailyStat) Number Number Number Number $ -> (List Number)
            if (>= idx n) ([] active-days total)
              match (.get items idx)
                (:none) ([] active-days total)
                (:some item)
                  let
                      c $ :count item
                    recur items (+ idx 1) n
                      if (> c 0) (+ active-days 1) active-days
                      + total c
        'tab-eq? $ %{} 'CodeEntry
          :code $ quote $ defn tab-eq? (a b)
            fn-type $ Fn TabKind TabKind $ -> Bool
            = (tab-tag a) (tab-tag b)
          :schema $ quote $ Fn TabKind TabKind (-> Bool)
        'tab-tag $ %{} 'CodeEntry
          :code $ quote $ defn tab-tag (t)
            fn-type $ Fn TabKind $ -> String
            match t
              (:log) |log
              (:history) |history
              (:tags) |tags
              (:stats) |stats
              (:account) |account
          :schema $ quote $ Fn TabKind (-> String)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.web-ui $ :require
          app.wasi.domain :refer $ AuthUser DailyStat EmotionRecord EmotionStat MoodRecord MoodStats
          app.wasi.web-types :refer $ AppStore AuthMode TabKind WebOp
          respo.core :refer $ <> >> button defcomp div input keyed-> keyed-element span textarea
          respo.hooks :refer $ StateSlot on-reset-click on-set-click on-toggle-click scroll-options use-state use-toggle use-window-scroll
          respo.schema :refer $ ChildPair Component Element RespoEvent States
          respo-ui.comp :refer $ comp-back-top
          respo-ui.schema :refer $ ButtonOptions
          app.wasi.web-api :refer $ open-qr-login-modal! open-qr-scan-modal!
          app.wasi.webmcp :refer $ use-pumila-webmcp
    'app.wasi.webmcp $ %{} 'FileEntry
      :defs $ {}
        '*live-store $ %{} 'CodeEntry
          :code $ quote $ defref *live-store initial-store
          :schema $ quote $ Ref AppStore
        'PumilaWebMcpProvider $ %{} 'CodeEntry
          :code $ quote $ defstruct PumilaWebMcpProvider (:impls WebMcpProvider)
            :store-ref $ Ref AppStore
          :schema $ quote StructDef
          :tests $ [] $ %{} 'TestEntry (:name |provider-register-invoke-unregister)
            :code $ quote $ let
                em-calm $ EmotionRecord :id 1 :owner-username |alice :name |Calm :score 2 :color |#2563eb :note "|steady focus" :created-at-ms 1000
                em-focus $ EmotionRecord :id 2 :owner-username |alice :name |Focus :score 3 :color |#16a34a :note "|deep work" :created-at-ms 2000
                m1 $ MoodRecord :id 10 :owner-username |alice :emotion-id 1 :emotion-name |Calm :emotion-color |#2563eb :score 2 :note "|morning coffee walk" :logged-at-ms 10000
                m2 $ MoodRecord :id 11 :owner-username |alice :emotion-id 2 :emotion-name |Focus :emotion-color |#16a34a :score 3 :note "|shipped webmcp pilot" :logged-at-ms 20000
                m3 $ MoodRecord :id 12 :owner-username |alice :emotion-id 1 :emotion-name |Calm :emotion-color |#2563eb :score 2 :note "|evening reading" :logged-at-ms 30000
                sample-store $ -> initial-store
                  assoc :emotions $ [] em-calm em-focus
                  assoc :moods $ [] m1 m2 m3
                store-ref $ ref sample-store
                provider $ PumilaWebMcpProvider :store-ref store-ref
              register-provider! provider
              let
                  names $ registered-tool-names
                assert= (.includes? names |pumila_list_notes) true
                assert= (.includes? names |pumila_list_tags) true
                assert= (.includes? names |pumila_search_notes) true
              match
                invoke-local-tool! |pumila_list_notes $ {}
                (:ok payload)
                  match (json:parse payload)
                    (:ok doc)
                      match doc
                        (:object obj)
                          do
                            assert= (.get obj |count)
                              Some $ JsonValue :number 3
                            assert= (.includes? payload "|morning coffee walk") true
                            assert= (.includes? payload |Calm) true
                            assert= (.includes? payload |10000) true
                        _ $ raise "|expected JSON object for list_notes"
                    (:err msg) (raise msg)
                (:err msg) (raise msg)
              match
                invoke-local-tool! |pumila_list_notes $ {} $ |tag (JsonValue :string |Calm)
                (:ok payload)
                  match (json:parse payload)
                    (:ok doc)
                      match doc
                        (:object obj)
                          assert= (.get obj |count)
                            Some $ JsonValue :number 2
                        _ $ raise "|expected JSON object for filtered list_notes"
                    (:err msg) (raise msg)
                (:err msg) (raise msg)
              match
                invoke-local-tool! |pumila_list_notes $ {} $ |limit (JsonValue :number 1)
                (:ok payload)
                  match (json:parse payload)
                    (:ok doc)
                      match doc
                        (:object obj)
                          assert= (.get obj |count)
                            Some $ JsonValue :number 1
                        _ $ raise "|expected JSON object for limited list_notes"
                    (:err msg) (raise msg)
                (:err msg) (raise msg)
              assert=
                invoke-local-tool! |pumila_list_notes $ {} $ |limit (JsonValue :number -1)
                Result :err "|limit must be >= 0"
              match
                invoke-local-tool! |pumila_list_tags $ {}
                (:ok payload)
                  match (json:parse payload)
                    (:ok doc)
                      match doc
                        (:object obj)
                          do
                            assert= (.get obj |count)
                              Some $ JsonValue :number 2
                            assert= (.includes? payload |Calm) true
                            assert= (.includes? payload |Focus) true
                        _ $ raise "|expected JSON object for list_tags"
                    (:err msg) (raise msg)
                (:err msg) (raise msg)
              match
                invoke-local-tool! |pumila_search_notes $ {} $ |query (JsonValue :string |coffee)
                (:ok payload)
                  match (json:parse payload)
                    (:ok doc)
                      match doc
                        (:object obj)
                          do
                            assert= (.get obj |count)
                              Some $ JsonValue :number 1
                            assert= (.includes? payload "|morning coffee walk") true
                        _ $ raise "|expected JSON object for search_notes"
                    (:err msg) (raise msg)
                (:err msg) (raise msg)
              assert=
                invoke-local-tool! |pumila_search_notes $ {} $ |query (JsonValue :string "|   ")
                Result :err "|query must not be empty"
              reset! store-ref $ assoc sample-store :moods $ []
              match
                invoke-local-tool! |pumila_list_notes $ {}
                (:ok payload)
                  match (json:parse payload)
                    (:ok doc)
                      match doc
                        (:object obj)
                          assert= (.get obj |count)
                            Some $ JsonValue :number 0
                        _ $ raise "|expected JSON object for updated list_notes"
                    (:err msg) (raise msg)
                (:err msg) (raise msg)
              unregister-provider! provider
              assert=
                invoke-local-tool! |pumila_list_notes $ {}
                Result :err "|WebMCP tool not found: pumila_list_notes"
            :tags $ #{} :unit
        'PumilaWebMcpProvider-WebMcpProvider $ %{} 'CodeEntry
          :code $ quote $ defimpl PumilaWebMcpProvider WebMcpProvider
            .webmcp-tools $ fn (self)
              let
                  store-ref $ :store-ref self
                [] (make-list-notes-tool store-ref) (make-list-tags-tool store-ref) (make-search-notes-tool store-ref)
          :schema $ quote Impl
        'count-tag-usage $ %{} 'CodeEntry
          :code $ quote $ defn count-tag-usage (moods emotion-id)
            fn-type $ Fn (List MoodRecord) Number $ -> Number
            .len $ filter moods $ fn (m)
              = (:emotion-id m) emotion-id
          :schema $ quote $ Fn (List MoodRecord) Number (-> Number)
        'list-notes-from-store $ %{} 'CodeEntry
          :code $ quote $ defn list-notes-from-store (store args)
            fn-type $ Fn AppStore (Map String JsonValue)
              -> $ Result String String
            match (json-opt-string args |tag)
              (:err msg) (Result :err msg)
              (:ok maybe-tag)
                match (json-opt-int args |limit)
                  (:err msg) (Result :err msg)
                  (:ok maybe-limit)
                    let
                        filtered $ match maybe-tag
                          (:none) (:moods store)
                          (:some raw-tag)
                            let
                                trimmed $ .trim raw-tag "| "
                              if
                                = (.len trimmed) 0
                                :moods store
                                filter (:moods store)
                                  fn (m)
                                    = (:emotion-name m) trimmed
                      match maybe-limit
                        (:none)
                          Result :ok $ json:stringify $ JsonValue :object
                            {}
                              |count $ JsonValue :number $ .len filtered
                              |notes $ JsonValue :array $ .map filtered note-summary->json
                        (:some lim)
                          if (< lim 0) (Result :err "|limit must be >= 0")
                            let
                                limited $ take filtered lim
                              Result :ok $ json:stringify $ JsonValue :object
                                {}
                                  |count $ JsonValue :number $ .len limited
                                  |notes $ JsonValue :array $ .map limited note-summary->json
          :schema $ quote $ Fn AppStore (Map String JsonValue)
            -> $ Result String String
        'list-tags-from-store $ %{} 'CodeEntry
          :code $ quote $ defn list-tags-from-store (store)
            fn-type $ Fn AppStore $ -> (Result String String)
            let
                moods $ :moods store
                items $ .map (:emotions store)
                  fn (em)
                    JsonValue :object $ {}
                      |id $ JsonValue :number $ :id em
                      |name $ JsonValue :string $ :name em
                      |score $ JsonValue :number $ :score em
                      |color $ JsonValue :string $ :color em
                      |note $ JsonValue :string $ :note em
                      |count $ JsonValue :number $ count-tag-usage moods (:id em)
              Result :ok $ json:stringify $ JsonValue :object
                {}
                  |count $ JsonValue :number $ .len items
                  |tags $ JsonValue :array items
          :schema $ quote $ Fn AppStore
            -> $ Result String String
        'make-list-notes-tool $ %{} 'CodeEntry
          :code $ quote $ defn make-list-notes-tool (store-ref)
            fn-type $ Fn (Ref AppStore) (-> WebMcpTool)
            WebMcpTool :name |pumila_list_notes :description "|List currently loaded Pumila mood notes with optional tag and limit filters." :input-schema
              schema-object "|Optional filters for listing loaded Pumila notes"
                {}
                  |limit $ schema-int "|Maximum number of notes to return"
                  |tag $ schema-string "|Filter notes by exact tag name"
                []
              , :annotations (read-only-annotations) :handler $ fn (args)
                fn-type $ Fn (Map String JsonValue)
                  -> $ Result String String
                  :features :io :state
                list-notes-from-store @store-ref args
          :schema $ quote $ Fn (Ref AppStore) (-> WebMcpTool)
        'make-list-tags-tool $ %{} 'CodeEntry
          :code $ quote $ defn make-list-tags-tool (store-ref)
            fn-type $ Fn (Ref AppStore) (-> WebMcpTool)
            WebMcpTool :name |pumila_list_tags :description "|List available Pumila emotion tags and note counts from the current workspace." :input-schema
              schema-object "|No required parameters" ({}) ([])
              , :annotations (read-only-annotations) :handler $ fn (_args)
                fn-type $ Fn (Map String JsonValue)
                  -> $ Result String String
                  :features :io :state
                list-tags-from-store @store-ref
          :schema $ quote $ Fn (Ref AppStore) (-> WebMcpTool)
        'make-search-notes-tool $ %{} 'CodeEntry
          :code $ quote $ defn make-search-notes-tool (store-ref)
            fn-type $ Fn (Ref AppStore) (-> WebMcpTool)
            WebMcpTool :name |pumila_search_notes :description "|Search currently loaded Pumila notes by substring match in note content or tag name." :input-schema
              schema-object "|Search parameters for loaded Pumila notes"
                {}
                  |query $ schema-string "|Substring to match in note content or tag name"
                  |limit $ schema-int "|Maximum number of matching notes to return"
                [] |query
              , :annotations (read-only-annotations) :handler $ fn (args)
                fn-type $ Fn (Map String JsonValue)
                  -> $ Result String String
                  :features :io :state
                search-notes-from-store @store-ref args
          :schema $ quote $ Fn (Ref AppStore) (-> WebMcpTool)
        'note-summary->json $ %{} 'CodeEntry
          :code $ quote $ defn note-summary->json (m)
            fn-type $ Fn MoodRecord $ -> JsonValue
            JsonValue :object $ {}
              |id $ JsonValue :number $ :id m
              |content $ JsonValue :string $ :note m
              |tags $ JsonValue :array $ []
                JsonValue :string $ :emotion-name m
              |score $ JsonValue :number $ :score m
              |timestamp $ JsonValue :number $ :logged-at-ms m
          :schema $ quote $ Fn MoodRecord (-> JsonValue)
        'read-only-annotations $ %{} 'CodeEntry
          :code $ quote $ defn read-only-annotations ()
            fn-type $ Fn $ -> ToolAnnotations
            -> (default-annotations) (assoc :read-only-hint true) (assoc :idempotent-hint true)
          :schema $ quote $ Fn (-> ToolAnnotations)
        'search-notes-from-store $ %{} 'CodeEntry
          :code $ quote $ defn search-notes-from-store (store args)
            fn-type $ Fn AppStore (Map String JsonValue)
              -> $ Result String String
            match (json-req-string args |query)
              (:err msg) (Result :err msg)
              (:ok raw-query)
                let
                    q $ .trim raw-query "| "
                  if
                    = (.len q) 0
                    Result :err "|query must not be empty"
                    match (json-opt-int args |limit)
                      (:err msg) (Result :err msg)
                      (:ok maybe-limit)
                        let
                            matched $ filter (:moods store)
                              fn (m)
                                or
                                  .includes? (:note m) q
                                  .includes? (:emotion-name m) q
                          match maybe-limit
                            (:none)
                              Result :ok $ json:stringify $ JsonValue :object
                                {}
                                  |query $ JsonValue :string q
                                  |count $ JsonValue :number $ .len matched
                                  |notes $ JsonValue :array $ .map matched note-summary->json
                            (:some lim)
                              if (< lim 0) (Result :err "|limit must be >= 0")
                                let
                                    limited $ take matched lim
                                  Result :ok $ json:stringify $ JsonValue :object
                                    {}
                                      |query $ JsonValue :string q
                                      |count $ JsonValue :number $ .len limited
                                      |notes $ JsonValue :array $ .map limited note-summary->json
          :schema $ quote $ Fn AppStore (Map String JsonValue)
            -> $ Result String String
        'use-pumila-webmcp $ %{} 'CodeEntry
          :code $ quote $ defn use-pumila-webmcp (store)
            fn-type $ Fn AppStore (-> WebMcpHook) (:features :state)
            reset! *live-store store
            use-webmcp-tools |pumila-workspace $ .webmcp-tools $ PumilaWebMcpProvider :store-ref *live-store
          :schema $ quote $ Fn AppStore (-> WebMcpHook) (:features :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi.webmcp $ :require
          app.wasi.domain :refer $ EmotionRecord MoodRecord json-opt-int json-opt-string json-req-string
          app.wasi.web-types :refer $ AppStore initial-store
          respo-webmcp.core :refer $ WebMcpHook invoke-local-tool! register-provider! registered-tool-names unregister-provider! use-webmcp-tools
          respo-webmcp.schema :refer $ ToolAnnotations WebMcpProvider WebMcpTool default-annotations schema-int schema-object schema-string
