
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:description |) (:init-fn 'app.client/main!) (:mode :js) (:reload-fn 'app.client/reload!) (:target :browser)
      :feature-policy $ {}
      :modules $ [] |respo.calcit/ |recollect/ |memof/ |respo-ui.calcit/ |ws-edn.calcit/ |cumulo-util.calcit/ |respo-message.calcit/ |cumulo-reel.calcit/ |respo-feather.calcit/ |alerts.calcit/ |js-ffi/
      :type-slots $ {} $ :dispatch-op 'app.schema/ViewDispatch
    :server $ {} (:description |) (:init-fn 'app.server/main!) (:mode :native) (:reload-fn 'app.server/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ [] |recollect/ |memof/ |cumulo-util.calcit/ |cumulo-reel.calcit/ |calcit.std/ |calcit-wss/ |respo.calcit/
      :type-slots $ {}
    :wasi-server $ {} (:description "|WASI component probe for pumila server core") (:init-fn 'app.wasi-server/main!) (:mode :native) (:reload-fn 'app.wasi-server/reload!) (:target :wasm)
      :feature-policy $ {}
      :modules $ [] |recollect/ |respo.calcit/ |calcit.std/ |cumulo-reel.calcit/
      :type-slots $ {} $ :dispatch-op 'app.schema/ViewDispatch
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*states $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *states
            {} $ :states $ {}
              :cursor $ []
          :examples $ []
          :schema $ quote $ Ref (Map Tag Dynamic)
        '*store $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *store None
          :examples $ []
          :schema $ quote $ Ref
            Option $ Map Tag Dynamic
        'DocumentHost $ %{} 'CodeEntry (:doc |)
          :code $ quote $ deftrait DocumentHost
            .querySelector $ Fn app.client/DocumentHost String $ -> (JsNullish JsObject)
          :examples $ []
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
        'connect! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect! ()
            let
                location $ js-ffi.browser/location-snapshot
                query $ js-ffi.shared/search-params-create $ :search location
                host $ .unwrap-or (js-ffi.shared/search-params-get query |host) (:hostname location)
                port $ .unwrap-or (js-ffi.shared/search-params-get query |port)
                  str $ .unwrap-or (get config/site :port) 0
              ws-edn.client/ws-connect-typed!
                if config/dev? (str |ws:// host |: port) (str |wss:// host |/ws)
                ws-edn.client/ClientConfig :retry-base-ms None :retry-max-ms None :retry-jitter None :heartbeat-timeout-ms None :class-mapper $ {}
                ws-edn.client/ClientCallbacks :on-open (Some on-ws-open) :on-close (Some on-ws-close) :on-error None :on-data $ Some on-ws-data
          :examples $ []
          :schema $ quote $ Fn (-> ws-edn.client/WsClient) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch! (op)
            when
              and config/dev? $ match op
                (app.schema/LocalOp action)
                  match action
                    (:states _ _) false
                    _ true
                _ true
              js/console.log |Dispatch $ .unwrap-or (nth op 0) :unknown
            match op
              (app.schema/LocalOp action)
                match action
                  (:states cursor state)
                    reset! *states $ schema/as-style $ update-states @*states cursor state
                  (:effect/connect) (connect!)
              (app.schema/RemoteOp action)
                ws-send! $ schema/remote-op-to-wire action
            , &unit
          :examples $ []
          :schema $ quote $ Fn schema/UiOp (-> Unit) (:features :io :js-ffi :state)
        'dispatch-from-view! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn dispatch-from-view! (op)
            if (enum? op)
              cond
                  = (enum-definition op) (Some app.schema/LocalOp)
                  dispatch! $ decode-map-as op 'app.schema/LocalOp
                (= (enum-definition op) (Some app.schema/RemoteOp))
                  dispatch! $ decode-map-as op 'app.schema/RemoteOp
                true $ match op
                  (:states cursor state)
                    dispatch! $ app.schema/LocalOp :states
                      decode-map-as cursor $ List respo.schema/CoordKey
                      , state
                  _ $ raise "|Unknown Pumila view operation"
              raise "|Unknown Pumila view operation"
          :examples $ []
          :schema $ quote $ Fn T (-> Unit) (:generics T) (:features :io :js-ffi :state) (:open :reflect)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            if config/dev? $ load-console-formatter!
            render-app!
            connect!
            add-watch! *store :changes $ fn (store prev) (render-app!)
            add-watch! *states :changes $ fn (states prev) (render-app!)
            on-page-touch $ fn ()
              if (.none? @*store) (connect!)
              , &unit
            println "|App started!"
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn mount-target ()
            .query-selector (js-cast js/document 'respo.dom/DomDocument) |.app
          :examples $ []
          :schema $ quote $ Fn
            -> $ JsNullish respo.dom/DomElement
            :features :js-ffi
        'on-server-data $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-server-data (changes)
            when config/dev? $ js/console.log |Changes changes
            reset! *store $ app.schema/apply-server-patch @*store changes
            , &unit
          :examples $ []
          :schema $ quote $ Fn (List recollect.schema/change-op) (-> Unit) (:features :js-ffi :state)
        'on-ws-close $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-ws-close (event) (reset! *store None) (js/console.error "|Lost connection!") &unit
          :examples $ []
          :schema $ quote $ Fn js-ffi.browser/EventHost (-> Unit) (:features :io :js-ffi :state)
        'on-ws-data $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-ws-data (message)
            match message $
              :patch changes
              on-server-data $ recollect.schema/decode-changes changes
          :examples $ []
          :schema $ quote $ Fn Dynamic (-> Unit) (:features :io :js-ffi :state)
        'on-ws-open $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-ws-open (event) (simulate-login!)
          :examples $ []
          :schema $ quote $ Fn js-ffi.browser/EventHost (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! ()
            if
              or
                .some? $ nil->option client-errors
                .some? $ nil->option server-errors
              hud! |error $ str client-errors &newline server-errors
              do (hud! |inactive nil) (remove-watch! *store :changes) (remove-watch! *states :changes) (clear-cache!) (render-app!)
                add-watch! *store :changes $ fn (store prev) (render-app!)
                add-watch! *states :changes $ fn (states prev) (render-app!)
                println "|Code updated."
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-app! ()
            render-with! (mount-target)
              fn () $ comp-container
                app.schema/as-style $ app.schema/read-field @*states :states
                , @*store
              , dispatch-from-view!
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'simulate-login! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn simulate-login! ()
            let
                raw $ js/localStorage.getItem $ decode-map-as
                  .unwrap $ get config/site :storage-key
                  , 'String
              if (js-present? raw)
                do (println "|Found storage.")
                  dispatch! $ app.schema/RemoteOp :user/log-in $ schema/decode-credentials
                    parse-cirru-edn $ js-ffi.contract/expect-string |app.client/simulate-login! raw
                println "|Found no storage."
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'ssr? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn ssr? ()
            js-present? $ .querySelector (js-cast js/document 'app.client/DocumentHost) |meta.respo-ssr
          :examples $ []
          :schema $ quote $ Fn (-> Bool) (:features :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.client
          :require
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
        'comp-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-container (states maybe-store)
            match maybe-store
              (:none) (comp-offline)
              (:some store)
                let
                    router $ .unwrap-or (app.schema/lookup-field store :router) ({})
                    router-data $ .unwrap-or (app.schema/lookup-field router :data) ({})
                  div
                    {} $ :style $ merge ui/global ui/fullscreen ui/column
                    comp-navigation
                      decode-map-as (app.schema/read-field store :logged-in?) 'Bool
                      decode-map-as
                        .unwrap-or (app.schema/lookup-field store :count) 0
                        , 'Number
                    if
                      decode-map-as (app.schema/read-field store :logged-in?) 'Bool
                      case (app.schema/read-field router :name)
                        :home $ comp-dashboard (>> states :dashboard) router-data
                        :emotions $ comp-emotions-manager router-data
                        :edit-emotion $ comp-emotion-form (>> states :form) (app.schema/edit-route-data router)
                        :history $ comp-history (>> states :history)
                          decode-map-as (app.schema/read-field router-data :moods)
                            Map String $ Map Tag Dynamic
                          decode-map-as (app.schema/read-field router-data :emotions)
                            Map String $ Map Tag Dynamic
                        :profile $ comp-profile (app.schema/read-field store :user) router-data
                        <> router
                      comp-login states
                    ; comp-status-color $ :color store
                    if dev?
                      Some $ comp-inspect |Store store $ {} (:bottom 20) (:left 0) (:max-width |100%)
                      , None
                    comp-messages
                      app.schema/as-string-map $ ->
                        get-in store $ [] :session :messages
                        .unwrap-or $ {}
                      {}
                      fn (info d!)
                        hint-fn $ Fn (Map Tag Dynamic)
                          Fn AnyEnum $ -> Unit
                          -> Unit
                        d! $ app.schema/RemoteOp :session/remove-message $ decode-map-as (app.schema/read-field info :id) 'String
                        , &unit
                    ; when dev? $ comp-reel (:reel-length store)
                      {} (:bottom 100) (:background-color :white)
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic)
            Option $ Map Tag Dynamic
            -> respo.schema/Component
            :features :io :state
        'comp-offline $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-offline ()
            div
              {} $ :style $ merge ui/global ui/fullscreen ui/column-dispersive
                {} $ :background-color :white
              div $ {} $ :style
                {} $ :height 0
              div $ {} $ :style
                {}
                  :background-image $ str "|url("
                    .unwrap-or (get config/site :icon) ||
                    , "|)"
                  :width 86
                  :height 86
                  :background-size :contain
              div
                {}
                  :style $ {} (:cursor :pointer) (:line-height |32px)
                  :on-click $ fn (e d!)
                    d! $ app.schema/LocalOp :effect/connect
                <> "|No connection..." $ {} (:font-family ui/font-fancy) (:font-size 24)
          :examples $ []
          :schema $ quote $ Fn (-> respo.schema/Component)
        'comp-status-color $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} $ :style
              let
                  size 24
                {} (:width size) (:height size) (:position :absolute) (:bottom 60) (:left 8) (:background-color color) (:border-radius |50%) (:opacity 0.6) (:pointer-events :none)
          :examples $ []
          :schema $ quote $ Fn Dynamic (-> respo.schema/Component)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.container
          :require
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
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-dashboard (states router-data)
            let
                cursor $ app.schema/read-field states :cursor
                state $ .unwrap-or (app.schema/lookup-field states :data)
                  {} (:show-editor? false) (:emotion-id nil) (:draft |)
                emotions $ .unwrap-or (app.schema/lookup-field router-data :emotions) ({})
                moods $ .unwrap-or (app.schema/lookup-field router-data :moods) ({})
              div
                {} $ :style $ {} (:padding "|8px 16px")
                comp-title "|What do you feel now?"
                space-y 16
                list-> ({})
                  -> (app.schema/as-map emotions) (.to-list)
                    .sort-by $ fn (pair)
                      negate $ app.schema/as-score $ app.schema/read-field
                        .unwrap $ last pair
                        , :score
                    .map-pair $ fn (k emotion)
                      [] k $ comp-emotion emotion $ Some
                        fn (e d!)
                          d! $ app.schema/LocalOp :states
                            decode-map-as cursor $ List respo.schema/CoordKey
                            merge (app.schema/as-style state)
                              {} (:show-editor? true)
                                :emotion-id $ app.schema/read-field emotion :id
                space-y 0
                div
                  {} $ :style ui/row-parted
                  span $ {}
                  a
                    {}
                      :style $ merge ui/link
                      :on-click $ fn (e d!)
                        d! $ app.schema/RemoteOp :router/change $ decode-map-as
                          {} $ :name :emotions
                          Map Tag Dynamic
                    comp-i :settings 16 $ hsl 200 80 80
                space-y 16
                div ({})
                  a
                    {} (:style ui/link)
                      :on-click $ fn (e d!)
                        d! $ app.schema/RemoteOp :router/change $ decode-map-as
                          {} $ :name :history
                          Map Tag Dynamic
                    <> "|View history"
                div ({})
                  list-> ({})
                    -> (app.schema/as-map moods) (.to-list)
                      .sort-by $ fn (pair)
                        negate $ decode-map-as
                          app.schema/read-field
                            .unwrap $ last pair
                            , :time
                          , 'Number
                      .map-pair $ fn (k mood)
                        [] k $ let
                            emotion-id $ app.schema/lookup-field mood :emotion-id
                          div
                            {} $ :style ui/row
                            comp-emotion
                              .unwrap-or
                                .and-then emotion-id $ fn (id) (get emotions id)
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
                      div
                        {} $ :style $ {} (:min-width 240) (:padding 20)
                        div
                          {} $ :style ui/row-middle
                          <> "|In mood"
                          space-x 8
                          comp-emotion
                            .unwrap-or
                              .and-then (app.schema/lookup-field state :emotion-id)
                                fn (id) (get emotions id)
                              {}
                            Some $ fn (e d!) &unit
                        div ({})
                          textarea $ {}
                            :style $ merge ui/textarea $ {} (:width |100%) (:min-height 160)
                            :value $ app.schema/read-field state :draft
                            :placeholder "|Some notes..."
                            :on-input $ fn (e d!)
                              d! $ app.schema/LocalOp :states
                                decode-map-as cursor $ List respo.schema/CoordKey
                                assoc state :draft $ respo.core/event-value e
                        space-y 8
                        div
                          {} $ :style ui/row-parted
                          span $ {}
                          button $ {} (:style ui/button) (:inner-text |Submit)
                            :on-click $ fn (e d!)
                              d! $ app.schema/RemoteOp :mood/create-one $ decode-map-as
                                {}
                                  :text $ app.schema/read-field state :draft
                                  :emotion-id $ app.schema/read-field state :emotion-id
                                Map Tag Dynamic
                              d! $ app.schema/LocalOp :states
                                decode-map-as cursor $ List respo.schema/CoordKey
                                -> state (assoc :show-editor? false) (assoc :draft ||)
                  decode-map-as (app.schema/read-field state :show-editor?) 'Bool
                  fn (d!)
                    d! $ app.schema/LocalOp :states
                      decode-map-as cursor $ List respo.schema/CoordKey
                      assoc state :show-editor? false
          :examples $ []
          :schema $ quote $ Fn Dynamic Dynamic (-> Dynamic)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.dashboard
          :require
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
        'comp-color-picker $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-color-picker (on-pick)
            keyed-> ({})
              -> default-colors $ map $ fn (color)
                keyed-element color $ div $ {}
                  :style $ let
                      size 24
                    {} (:background-color color) (:height size) (:width size) (:border-radius |6px) (:display :inline-block) (:margin "|0 8px 8px 0") (:cursor :pointer)
                  :on-click $ fn (e d!)
                    hint-fn $ Fn respo.schema/RespoEvent
                      Fn schema/LocalOp $ -> Unit
                      -> Unit
                    d! $ on-pick color
                    , &unit
          :examples $ []
          :schema $ quote $ Fn
            Fn String $ -> schema/LocalOp
            -> respo.schema/Component
        'comp-emotion-form $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-emotion-form (states data)
            let
                cursor $ app.schema/read-field states :cursor
                form $ .unwrap-or (app.schema/lookup-field states :data)
                  if (&= data false) schema/emotion $ .unwrap-or (nil->option data) schema/emotion
                editing? $ .some? $ app.schema/lookup-field form :id
                delete-plugin $ use-confirm (>> states :delete)
                  {} $ :text "|Sure to delete?"
              div
                {} $ :style $ {} (:padding "|8px 16px")
                div ({}) (comp-title "|Emotion details")
                space-y 16
                comp-field |Name $ input $ {} (:style ui/input)
                  :value $ app.schema/read-field form :text
                  :on-input $ fn (e d!)
                    d! $ app.schema/LocalOp :states
                      decode-map-as cursor $ List respo.schema/CoordKey
                      assoc form :text $ respo.core/event-value e
                comp-field |Score $ input $ {} (:style ui/input)
                  :value $ match
                    decode-map-as (app.schema/read-field form :score) app.schema/ScoreInput
                    (Number score) score
                    (String draft) draft
                  :type |number
                  :on-input $ fn (e d!)
                    d! $ app.schema/LocalOp :states
                      decode-map-as cursor $ List respo.schema/CoordKey
                      assoc form :score $ respo.core/event-value e
                comp-field |Color $ div
                  {} $ :style ui/column
                  input $ {}
                    :style $ merge ui/input $ {} (:font-family ui/font-code)
                    :value $ app.schema/read-field form :color
                    :on-input $ fn (e d!)
                      d! $ app.schema/LocalOp :states
                        decode-map-as cursor $ List respo.schema/CoordKey
                        assoc form :color $ respo.core/event-value e
                  space-y 8
                  comp-color-picker $ fn (color)
                    app.schema/LocalOp :states
                      decode-map-as cursor $ List respo.schema/CoordKey
                      assoc form :color color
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
                          .show delete-plugin
                            fn (op)
                              hint-fn $ Fn AnyEnum $ -> Unit
                              d! op
                              , &unit
                            fn ()
                              hint-fn $ Fn $ -> Unit
                              d! $ app.schema/RemoteOp :router/change $ decode-map-as
                                {} $ :name :emotions
                                Map Tag Dynamic
                              d! $ app.schema/RemoteOp :emotion/remove-one $ decode-map-as (app.schema/read-field form :id) 'String
                              , &unit
                      , None
                    if editing?
                      Some $ space-x 8
                      , None
                    button $ {} (:style ui/button)
                      :on-click $ fn (e d!)
                        d! $ app.schema/RemoteOp :emotion/create-one $ decode-map-as form (Map Tag Dynamic)
                        d! $ app.schema/LocalOp :states
                          decode-map-as cursor $ List respo.schema/CoordKey
                          , nil
                        d! $ app.schema/RemoteOp :router/change $ decode-map-as
                          {} $ :name :emotions
                          Map Tag Dynamic
                      :inner-text $ if editing? |Save |Create
                .render delete-plugin
          :examples $ []
          :schema $ quote $ Fn Dynamic Dynamic (-> respo.schema/Component) (:features :io :state)
        'default-colors $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def default-colors
            [] |#ff9e96 |#e7e5e5 |#baf9c2 |#c6ded2 |#5facf6 |#c390e8 |#ffdd57 |#f79800 |#cf0027
          :examples $ []
          :schema $ quote $ List String
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.emotion-form
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
            respo.comp.space :refer $ space-x space-y
            respo.core :refer $ defcomp <> >> keyed-> keyed-element span div button input
            app.config :as config
            app.schema :as schema
            respo-alerts.core :refer $ use-confirm
            app.comp.kit :refer $ comp-field comp-title
    'app.comp.emotions $ %{} 'FileEntry
      :defs $ {}
        'comp-emotion $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-emotion (emotion on-click!)
            div
              let
                  props $ app.schema/as-style $ {}
                    :style $ merge ui/center $ {}
                      :background-color $ .unwrap-or (app.schema/lookup-field emotion :color) :transparent
                      :display :inline-flex
                      :padding "|0 16px"
                      :line-height |24px
                      :height |24px
                      :margin "|0 8px 8px 0"
                      :border-radius |8px
                      :color :white
                match on-click!
                  (:some handler) (assoc props :on-click handler)
                  (:none) props
              let
                  text $ app.schema/lookup-field emotion :text
                match text
                  (:none)
                    span $ {} (:inner-text nil) (:style nil)
                  (:some value)
                    <> $ decode-map-as value 'String
          :examples $ []
          :schema $ quote $ Fn Dynamic
            Option $ Fn respo.schema/RespoEvent
              Fn app.schema/UiOp $ -> Unit
              -> Unit
            -> respo.schema/Component
        'comp-emotions-manager $ %{} 'CodeEntry (:doc |)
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
                      d! $ app.schema/RemoteOp :router/change $ decode-map-as
                        {} (:name :edit-emotion) (:data nil)
                        Map Tag Dynamic
                    :style $ {} $ :font-size 16
                  comp-i :plus 16 $ hsl 200 80 80
              space-y 16
              div ({})
                list-> ({})
                  -> (app.schema/as-map emotions) (.to-list)
                    .map-pair $ fn (k emotion)
                      [] k $ comp-emotion emotion $ Some
                        fn (e d!)
                          d! $ app.schema/RemoteOp :router/change $ decode-map-as
                            {} (:name :edit-emotion)
                              :data $ app.schema/read-field emotion :id
                            Map Tag Dynamic
              space-y 32
          :examples $ []
          :schema $ quote $ Fn Dynamic (-> respo.schema/Component)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.emotions
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
            respo.comp.space :refer $ space-x space-y
            respo.core :refer $ defcomp <> list-> span div button a
            app.config :as config
            feather.core :refer $ comp-i
    'app.comp.history $ %{} 'FileEntry
      :defs $ {}
        'comp-history $ %{} 'CodeEntry (:doc |)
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
                    hint-fn $ Fn
                      MapEntry String $ Map Tag Dynamic
                      -> Number
                    negate $ decode-map-as
                      app.schema/read-field (:value entry) :time
                      , Number
                  .map $ fn (entry)
                    hint-fn $ Fn
                      MapEntry String $ Map Tag Dynamic
                      -> respo.schema/ChildPair
                    let
                        mood $ :value entry
                      keyed-component (:key entry)
                        comp-record
                          >>
                            decode-map-as states $ Map Dynamic Dynamic
                            decode-map-as (app.schema/read-field mood :id) String
                          , mood emotions
          :examples $ []
          :schema $ quote $ Fn T
            Map String $ Map Tag Dynamic
            Map String $ Map Tag Dynamic
            -> respo.schema/Component
            :generics T
            :features :io :state
        'comp-record $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-record (states mood emotions)
            let
                states $ decode-map-as states $ Map Dynamic Dynamic
                remove-plugin $ use-confirm (>> states :remove)
                  {} $ :text "|Sure to delete?"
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
                    comp-hint $ js-ffi.contract/expect-string |app.comp.history/comp-record $ ->
                      dayjs $ app.schema/read-field mood :time
                      .!format "|MM-DD HH:mm"
                  span
                    {} $ :on-click $ fn (e d!)
                      .show remove-plugin
                        fn (op)
                          hint-fn $ Fn AnyEnum $ -> Unit
                          d! op
                          , &unit
                        fn ()
                          hint-fn $ Fn $ -> Unit
                          d! $ app.schema/RemoteOp :mood/remove-one $ decode-map-as (app.schema/read-field mood :id) 'String
                          , &unit
                    comp-i :x 14 $ hsl 0 0 80
                div $ {}
                  :inner-text $ app.schema/read-field mood :text
                  :style $ merge ui/flex $ {} (:word-break :break-all)
          :examples $ []
          :schema $ quote $ Fn T (Map Tag Dynamic)
            Map String $ Map Tag Dynamic
            -> respo.schema/Component
            :generics T
            :features :io :js-ffi :state
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.history
          :require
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
            respo-alerts.core :refer $ use-confirm
    'app.comp.kit $ %{} 'FileEntry
      :defs $ {}
        'comp-field $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-field (label child)
            div
              {} $ :style $ merge ui/row
                {} $ :margin-bottom 16
              div
                {} $ :style $ {} (:width 64)
                <> label
              , child
          :examples $ []
          :schema $ quote $ Fn String respo.schema/NodeValue (-> respo.schema/Component)
        'comp-hint $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-hint (text)
            <> text $ {} $ :color (hsl 0 0 80)
          :examples $ []
          :schema $ quote $ Fn String (-> respo.schema/Component)
        'comp-title $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-title (text)
            <> text $ {} (:font-family ui/font-fancy) (:font-size 24)
              :color $ hsl 0 0 60
          :examples $ []
          :schema $ quote $ Fn String (-> respo.schema/Component)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.kit
          :require
            respo-ui.core :refer $ hsl
            app.schema :as schema
            respo-ui.core :as ui
            respo.core :refer $ defcomp list-> <> span div button
            respo.comp.space :refer $ =<
            app.config :as config
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'comp-login $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-login (states)
            let
                cursor $ decode-map-as (app.schema/read-field states :cursor) (List respo.schema/CoordKey)
                state $ decode-map-as
                  .unwrap-or (app.schema/lookup-field states :data) initial-state
                  Map Tag String
                username $ .unwrap $ get state :username
                password $ .unwrap $ get state :password
              div
                {} $ :style $ merge ui/flex ui/center
                div ({})
                  div
                    {} $ :style $ {}
                    div ({})
                      input $ {} (:placeholder |Username) (:value username) (:style ui/input)
                        :on-input $ fn (e d!)
                          d! $ app.schema/LocalOp :states cursor $ assoc state :username (respo.core/event-value e)
                    space-y 8
                    div ({})
                      input $ {} (:placeholder |Password) (:value password) (:style ui/input)
                        :on-input $ fn (e d!)
                          d! $ app.schema/LocalOp :states cursor $ assoc state :password (respo.core/event-value e)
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
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) (-> respo.schema/Component)
        'initial-state $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def initial-state
            {} (:username |) (:password |)
          :examples $ []
          :schema $ quote $ Map Tag String
        'on-submit $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-submit (username password signup?)
            fn (e dispatch!)
              hint-fn $ Fn respo.schema/RespoEvent
                Fn schema/UiOp $ -> Unit
                -> Unit
                :features :js-ffi
              dispatch! $ if signup?
                app.schema/RemoteOp :user/sign-up $ app.schema/Credentials :username username :password password
                app.schema/RemoteOp :user/log-in $ app.schema/Credentials :username username :password password
              js/localStorage.setItem
                decode-map-as
                  .unwrap $ get config/site :storage-key
                  , 'String
                format-cirru-edn $ [] username password
              , &unit
          :examples $ []
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn schema/UiOp $ -> Unit
              -> Unit
              :features :js-ffi
            :features :js-ffi
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.login
          :require
            respo.core :refer $ defcomp <> div input button span
            respo.comp.space :refer $ space-x space-y
            respo.comp.inspect :refer $ comp-inspect
            respo-ui.core :as ui
            app.schema :as schema
            app.config :as config
    'app.comp.navigation $ %{} 'FileEntry
      :defs $ {} $ 'comp-navigation
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-navigation (logged-in? count-members)
            div
              {} $ :style $ merge ui/row-center
                {} (:height 48) (:justify-content :space-between) (:padding "|0 16px") (:font-size 16)
                  :border-bottom $ str "|1px solid " $ hsl 0 0 0
                  :font-family ui/font-fancy
              div
                {}
                  :on-click $ fn (e d!)
                    d! $ app.schema/RemoteOp :router/change $ decode-map-as
                      {} $ :name :home
                      Map Tag Dynamic
                  :style $ {} $ :cursor :pointer
                <> $ decode-map-as (app.schema/read-field config/site :title) 'String
              div
                {}
                  :style $ {} $ :cursor |pointer
                  :on-click $ fn (e d!)
                    d! $ app.schema/RemoteOp :router/change $ decode-map-as
                      {} $ :name :profile
                      Map Tag Dynamic
                <> $ if logged-in? |Me |Guest
                space-x 8
                <> $ str count-members
          :examples $ []
          :schema $ quote $ Fn Bool Number (-> respo.schema/Component)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.navigation
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
            respo.comp.space :refer $ space-x
            respo.core :refer $ defcomp <> span div
            app.config :as config
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {} $ 'comp-profile
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defcomp comp-profile (user members)
            div
              {} $ :style $ merge ui/flex
                {} $ :padding 16
              div
                {} $ :style $ {} (:font-family ui/font-fancy) (:font-size 32) (:font-weight 100)
                <> $ str "|Hello! " $ app.schema/read-field user :name
              space-y 16
              div
                {} $ :style ui/row
                <> |Members:
                space-x 8
                list->
                  {} $ :style ui/row
                  ->
                    decode-map-as members $ Map Dynamic Dynamic
                    .to-list
                    .map-pair $ fn (k username)
                      [] k $ div
                        {} $ :style $ {} (:padding "|0 8px")
                          :border $ str "|1px solid " $ hsl 0 0 80
                          :border-radius |16px
                          :margin "|0 4px"
                        if
                          .none? $ nil->option username
                          span $ {} (:inner-text nil) (:style nil)
                          <> $ decode-map-as username 'String
              space-y 48
              div ({})
                button
                  {}
                    :style $ merge ui/button
                    :on-click $ fn (e d!)
                      .replace js/location $ str js/location.origin |?time= $ .now js/Date
                  <> |Refresh
                space-x 16
                button
                  {}
                    :style $ merge ui/button $ {} (:color :red) (:border-color :red)
                    :on-click $ fn (e dispatch!)
                      dispatch! $ app.schema/RemoteOp :user/log-out
                      js/localStorage.removeItem $ decode-map-as
                        .unwrap $ get config/site :storage-key
                        , 'String
                  <> "|Log out"
          :examples $ []
          :schema $ quote $ Fn Dynamic Dynamic (-> Dynamic) (:features :js-ffi)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.comp.profile
          :require
            respo-ui.core :refer $ hsl
            app.schema :as schema
            respo-ui.core :as ui
            respo.core :refer $ defcomp list-> <> span div button
            respo.comp.space :refer $ space-x space-y
            app.config :as config
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'dev? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def dev?
            = |dev $ -> (get-env |mode) (.unwrap-or |release)
          :examples $ []
          :schema $ quote Bool
        'site $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def site
            {} (:port 11011) (:title |Pumila) (:icon |http://cdn-tc.tiye.me/logo/pumila.png) (:storage-key |pumila) (:storage-file |storage.cirru) (:theme |#6EBAEE)
          :examples $ []
          :schema $ quote Dynamic
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.config
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ConnectionOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum ConnectionOp (:session/connect) (:session/disconnect)
          :examples $ []
          :schema $ quote EnumDef
        'Credentials $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct Credentials (:username String) (:password String)
          :examples $ []
          :schema $ quote StructDef
        'LocalOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum LocalOp
            :states (List respo.schema/CoordKey) Dynamic
            :effect/connect
          :examples $ []
          :schema $ quote EnumDef
        'RemoteOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defenum RemoteOp (:session/remove-message String) (:user/log-in app.schema/Credentials) (:user/sign-up app.schema/Credentials) (:user/log-out)
            :router/change $ Map Tag Dynamic
            :emotion/create-one $ Map Tag Dynamic
            :emotion/remove-one String
            :mood/create-one $ Map Tag Dynamic
            :mood/remove-one String
          :examples $ []
          :schema $ quote EnumDef
        'ScoreInput $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion ScoreInput Number String
          :examples $ []
          :schema $ quote UnionDef
        'ServerOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion ServerOp app.schema/RemoteOp app.schema/ConnectionOp
          :examples $ []
          :schema $ quote UnionDef
        'UiOp $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion UiOp app.schema/LocalOp app.schema/RemoteOp
          :examples $ []
          :schema $ quote UnionDef
        'ViewDispatch $ %{} 'CodeEntry
          :doc "|Respo dispatch slot at the Alerts 0.14.2 boundary. App-owned operations are nominal; Alerts still emits anonymous :states."
          :code $ quote $ def ViewDispatch
            :: :states ([]) nil
          :examples $ []
          :schema $ quote AnyEnum
        'apply-server-patch $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn apply-server-patch (store changes)
            let
                patched $ match store
                  (:some previous) (recollect.patch/patch-twig previous changes)
                  (:none) (recollect.patch/patch-twig nil changes)
              if
                .none? $ nil->option patched
                , None $ Some $ decode-map-as patched (Map Tag Dynamic)
          :examples $ []
          :schema $ quote $ Fn
            Option $ Map Tag Dynamic
            List recollect.schema/change-op
            -> $ Option $ Map Tag Dynamic
        'as-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-map (value)
            decode-map-as value $ Map Dynamic Dynamic
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Dynamic Dynamic
            :generics Input
        'as-map-option $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-map-option (value)
            decode-map-as value $ Option $ Map Tag Dynamic
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Option $ Map Tag Dynamic
            :generics Input
        'as-score $ %{} 'CodeEntry (:doc |)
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
          :examples $ []
          :schema $ quote $ Fn T (-> Number) (:generics T)
          :tests $ [] $ %{} 'TestEntry (:name |legacy-score-boundary)
            :code $ quote $ do
              assert= 0 $ as-score 0
              assert= 12.5 $ as-score |12.5
              assert= true $ try
                do (as-score |) false
                fn (message) true
              assert= true $ try
                do (as-score |not-a-score) false
                fn (message) true
        'as-string-map $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-string-map (value)
            decode-map-as value $ Map String Dynamic
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map String Dynamic
            :generics Input
        'as-style $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-style (value)
            decode-map-as value $ Map Tag Dynamic
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Tag Dynamic
            :generics Input
        'database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def database
            {}
              :sessions $ do session $ {}
              :users $ do user $ {}
          :examples $ []
          :schema $ quote $ Map Tag Dynamic
        'decode-credentials $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-credentials (raw)
            let
                items $ decode-map-as raw $ List Dynamic
              Credentials :username
                decode-map-as
                  .unwrap $ nth items 0
                  , 'String
                , :password $ decode-map-as
                  .unwrap $ nth items 1
                  , 'String
          :examples $ []
          :schema $ quote $ Fn Input (-> Credentials) (:generics Input)
        'decode-server-op $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn decode-server-op (message)
            if (enum? message)
              match message
                (:session/connect) (app.schema/ConnectionOp :session/connect)
                (:session/disconnect) (app.schema/ConnectionOp :session/disconnect)
                (:session/remove-message value)
                  app.schema/RemoteOp :session/remove-message $ decode-map-as
                    read-field
                      decode-map-as value $ Map Tag Dynamic
                      , :id
                    , 'String
                (:user/log-in value)
                  app.schema/RemoteOp :user/log-in $ decode-credentials value
                (:user/sign-up value)
                  app.schema/RemoteOp :user/sign-up $ decode-credentials value
                (:user/log-out _) (app.schema/RemoteOp :user/log-out)
                (:router/change value)
                  app.schema/RemoteOp :router/change $ decode-map-as value $ Map Tag Dynamic
                (:emotion/create-one value)
                  app.schema/RemoteOp :emotion/create-one $ decode-map-as value $ Map Tag Dynamic
                (:emotion/remove-one value)
                  app.schema/RemoteOp :emotion/remove-one $ decode-map-as value 'String
                (:mood/create-one value)
                  app.schema/RemoteOp :mood/create-one $ decode-map-as value $ Map Tag Dynamic
                (:mood/remove-one value)
                  app.schema/RemoteOp :mood/remove-one $ decode-map-as value 'String
                _ $ raise "|Unknown Pumila wire operation"
              raise "|Expected an operation Enum"
          :examples $ []
          :schema $ quote $ Fn Input (-> ServerOp) (:generics Input) (:open :decode)
        'edit-route-data $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn edit-route-data (router)
            match (lookup-field router :data)
              (:none) emotion
              (:some raw)
                if (enum? raw)
                  match raw
                    (:some value)
                      decode-map-as value $ Map Tag Dynamic
                    (:none) emotion
                    _ $ raise "|Invalid edit-route data"
                  decode-map-as raw $ Map Tag Dynamic
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ Map Tag Dynamic
            :generics Input
            :open :decode
        'emotion $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def emotion
            {} (:id nil) (:text |) (:score 0)
              :color $ hsl 0 0 90
          :examples $ []
          :schema $ quote $ Map Tag Dynamic
        'lookup-field $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn lookup-field (value field)
            .and-then (get value field) nil->option
          :examples $ []
          :schema $ quote $ Fn Input Tag
            -> $ Option Dynamic
            :generics Input
        'lookup-path $ %{} 'CodeEntry
          :doc "|Retain the legacy wire Option for edit routes and distinguish missing data from a malformed path."
          :code $ quote $ defn lookup-path (value path)
            match (get-in value path)
              (:ok item) (Some item)
              (:err error)
                match error
                  (:missing) None
                  (:shape message) (raise message)
          :examples $ []
          :schema $ quote $ Fn Input (List Key)
            -> $ Option Dynamic
            :generics Input Key
        'mood $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def mood
            {} (:id nil) (:emotion-id nil) (:text |) (:time nil)
          :examples $ []
          :schema $ quote $ Map Tag Dynamic
        'notification $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def notification
            {} (:id nil) (:kind nil) (:text nil)
          :examples $ []
          :schema $ quote $ Map Tag Nil
        'read-field $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn read-field (value field)
            .unwrap $ lookup-field value field
          :examples $ []
          :schema $ quote $ Fn Input Tag (-> Dynamic) (:generics Input)
        'remote-op-to-wire $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remote-op-to-wire (op)
            match op
              (:session/remove-message id)
                :: :session/remove-message $ {} $ :id id
              (:user/log-in credentials)
                :: :user/log-in $ [] (:username credentials) (:password credentials)
              (:user/sign-up credentials)
                :: :user/sign-up $ [] (:username credentials) (:password credentials)
              (:user/log-out) (:: :user/log-out nil)
              (:router/change value) (:: :router/change value)
              (:emotion/create-one value) (:: :emotion/create-one value)
              (:emotion/remove-one value) (:: :emotion/remove-one value)
              (:mood/create-one value) (:: :mood/create-one value)
              (:mood/remove-one value) (:: :mood/remove-one value)
          :examples $ []
          :schema $ quote $ Fn RemoteOp (-> AnyEnum) (:open :reflect)
        'router $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def router
            {} (:name nil) (:title nil)
              :data $ {}
              :router nil
          :examples $ []
          :schema $ quote Dynamic
        'session $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def session
            {} (:user-id nil) (:id nil) (:nickname nil)
              :router $ do router $ {} (:name :home) (:data nil) (:router nil)
              :messages $ {}
          :examples $ []
          :schema $ quote $ Map Tag Dynamic
        'user $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def user
            {} (:name nil) (:id nil) (:nickname nil) (:avatar nil) (:password nil)
              :moods $ do mood $ {}
              :emotions $ do emotion $ {}
          :examples $ []
          :schema $ quote $ Map Tag Dynamic
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.schema
          :require $ respo.util.format :refer $ hsl
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *client-caches ({})
          :examples $ []
          :schema $ quote $ Ref
            Map Number $ Map Tag Dynamic
        '*initial-db $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *initial-db
            if
              path-exists? $ dbg storage-file
              do (println "|Found local EDN data")
                merge schema/database $ parse-database $ read-file storage-file
              do (println "|Found no data") schema/database
          :examples $ []
          :schema $ quote $ Ref (Map Tag Dynamic)
        '*reader-reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reader-reel @*reel
          :examples $ []
          :schema $ quote $ Ref
            cumulo-reel.core/ReelState $ Map Tag Dynamic
        '*reel $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defref *reel
            cumulo-reel.core/ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :examples $ []
          :schema $ quote $ Ref
            cumulo-reel.core/ReelState $ Map Tag Dynamic
        'as-change-list $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn as-change-list (value) (recollect.schema/decode-changes value)
          :examples $ []
          :schema $ quote $ Fn Input
            -> $ List recollect.schema/change-op
            :generics Input
          :tests $ [] $ %{} 'TestEntry (:name |wire-patch-roundtrip)
            :code $ quote $ let
                before $ {} (:count 1)
                  :nested $ {} $ :text |before
                after $ {} (:count 2)
                  :nested $ {} $ :text |after
                  :extra |kept
                changes $ as-change-list $ diff-twig before after
                  {} $ :key :id
                wire $ format-cirru-edn $ :: :patch changes
                initial $ as-change-list $ diff-twig nil before
                  {} $ :key :id
                initial-wire $ format-cirru-edn $ :: :patch initial
              match (parse-cirru-edn initial-wire)
                (:patch raw)
                  assert= (Some before)
                    app.schema/apply-server-patch None $ as-change-list raw
                _ $ raise "|Expected initial patch wire message"
              match (parse-cirru-edn wire)
                (:patch raw)
                  assert= (Some after)
                    app.schema/apply-server-patch (Some before) (as-change-list raw)
                _ $ raise "|Expected patch wire message"
        'dispatch! $ %{} 'CodeEntry (:doc |)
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
          :examples $ []
          :schema $ quote $ Fn schema/ServerOp Number (-> Unit) (:features :io :state)
        'get-backup-path! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-backup-path! ()
            let
                now $ calcit.std.date/extract-time $ get-time!
              join-path calcit-dirname |backups
                str $ app.schema/read-field now :month
                str (app.schema/read-field now :day) |-snapshot.cirru
          :examples $ []
          :schema $ quote $ Fn (-> String)
        'main! $ %{} 'CodeEntry (:doc |)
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
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-exit! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-exit! () (persist-db!) (; println "|exit code is...") (quit! 0)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'parse-database $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn parse-database (content)
            decode-map-as (parse-cirru-edn content) (Map Tag Dynamic)
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Map Tag Dynamic
        'persist-db! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn persist-db! ()
            let
                file-content $ format-cirru-edn $ assoc (:db @*reel) :sessions ({})
                storage-path storage-file
                backup-path $ get-backup-path!
              check-write-file! storage-path file-content
              check-write-file! backup-path file-content
          :examples $ []
          :schema $ quote $ Fn (-> Bool) (:features :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () (println "|Code updated..")
            if (not config/dev?) (raise "|reloading only happens in dev mode")
            clear-twig-caches!
            reset! *reader-reel @*reel
            sync-clients! @*reader-reel
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              sync-clients! @*reader-reel
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'run-server! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn run-server! (port)
            wss-serve! (&{} :port port)
              fn (data)
                match data
                  (:connect sid)
                    do
                      dispatch! (app.schema/ConnectionOp :session/connect) sid
                      println "|New client."
                  (:message sid msg)
                    let
                        op $ parse-cirru-edn msg
                      dispatch! (schema/decode-server-op op) sid
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (app.schema/ConnectionOp :session/disconnect) sid
                  _ $ println "|unknown data:" data
                , &unit
          :examples $ []
          :schema $ quote $ Fn Number (-> FfiTask) (:features :io :state)
        'storage-file $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def storage-file
            if (empty? calcit-dirname)
              str calcit-dirname $ .unwrap-or (get config/site :storage-file) |storage.cirru
              str calcit-dirname |/ $ .unwrap-or (get config/site :storage-file) |storage.cirru
          :examples $ []
          :schema $ quote String
        'sync-clients! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sync-clients! (reel)
            wss-each! $ fn (sid)
              let
                  db $ :db reel
                  reel-length $ .len $ :records reel
                  session $
                    get-in db $ [] :sessions sid
                    , .unwrap-or schema/session
                  new-store $ twig-container db session reel-length
                  changes $ match (get @*client-caches sid)
                    (:some old-store)
                      diff-twig old-store new-store $ {} $ :key :id
                    (:none)
                      diff-twig nil new-store $ {} $ :key :id
                ; when config/dev? $ println "|Changes for" sid |: changes reel-length
                if
                  not $ empty? changes
                  do
                    wss-send! sid $ format-cirru-edn $ :: :patch changes
                    swap! *client-caches assoc sid new-store
              , &unit
          :examples $ []
          :schema $ quote $ Fn
            cumulo-reel.core/ReelState $ Map Tag Dynamic
            -> Unit
            :features :state
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.server
          :require (app.schema :as schema)
            app.updater :refer $ updater
            cumulo-reel.core :refer $ reel-reducer refresh-reel
            app.config :as config
            app.twig.container :refer $ twig-container
            recollect.diff :refer $ diff-twig
            wss.core :refer $ wss-serve! wss-send! wss-each!
            recollect.twig :refer $ clear-twig-caches!
            app.$meta :refer $ calcit-dirname
            calcit.std.fs :refer $ path-exists? check-write-file!
            calcit.std.time :refer $ set-interval
            calcit.std.date :refer $ Date get-time!
            calcit.std.path :refer $ join-path
    'app.style $ %{} 'FileEntry
      :defs $ {}
        'LinkField $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion LinkField Tag String
          :examples $ []
          :schema $ quote UnionDef
        'link $ %{} 'CodeEntry (:doc |)
          :code $ quote $ def link
            {} (:text-decoration :underline) (:cursor :pointer)
              :color $ hsl 240 80 80
              :font-family ui/font-fancy
          :examples $ []
          :schema $ quote $ Map Tag LinkField
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.style
          :require
            respo-ui.core :refer $ hsl
            respo-ui.core :as ui
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'twig-container $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-container (db session reel-length)
            let
                logged-in? $ .some? $ app.schema/lookup-field session :user-id
                router $ .unwrap-or (app.schema/lookup-field session :router) ({})
                base-data $ {} (:logged-in? logged-in?) (:session session) (:reel-length reel-length)
              merge base-data $ app.schema/as-style $ if logged-in?
                let
                    user $ ->
                      get-in db $ [] :users $ app.schema/read-field session :user-id
                      .unwrap-or $ {}
                  {}
                    :user $ twig-user $ app.schema/as-map user
                    :router $ match
                      .unwrap-or (app.schema/lookup-field router :name) :unknown
                      :home $ assoc router :data $ {}
                        :emotions $ app.schema/read-field user :emotions
                        :moods $ ->
                          app.schema/as-map $ app.schema/read-field user :moods
                          .to-list
                          .sort-by $ fn (pair)
                            negate $ decode-map-as
                              app.schema/read-field
                                .unwrap $ last pair
                                , :time
                              , 'Number
                          take 8
                          .pairs-map
                      :history $ assoc router :data $ {}
                        :emotions $ app.schema/read-field user :emotions
                        :moods $ app.schema/read-field user :moods
                      :emotions $ assoc router :data $ app.schema/read-field user :emotions
                      :edit-emotion $ if
                        .none? $ app.schema/lookup-field router :data
                        assoc router :data nil
                        assoc router :data $ app.schema/lookup-path user $ [] :emotions (app.schema/read-field router :data)
                      :profile $ assoc router :data $ twig-members
                        decode-map-as (app.schema/read-field db :sessions) (Map Number Dynamic)
                        decode-map-as (app.schema/read-field db :users) (Map String Dynamic)
                      _ $ assoc router :data $ {}
                    :count $ .len $ decode-map-as (app.schema/read-field db :sessions) (Map Number Dynamic)
                    :color $ rand-hex-color!
                {}
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) Dynamic Number
            -> $ Map Tag Dynamic
        'twig-members $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-members (sessions users)
            -> sessions $ filter-map-kv $ fn (k session)
              match
                .and-then (app.schema/lookup-field session :user-id)
                  fn (id)
                    app.schema/lookup-path users $ [] id :name
                (:some name) (MapEntryDecision :keep k name)
                (:none) (MapEntryDecision :keep k nil)
          :examples $ []
          :schema $ quote $ Fn (Map Number Dynamic) (Map String Dynamic)
            -> $ Map Number Dynamic
          :tests $ [] $ %{} 'TestEntry (:name |number-session-keys-with-guest)
            :code $ quote $ assert=
              {} (1 |Alice) (2 nil)
              twig-members
                {}
                  1 $ {} $ :user-id |u
                  2 $ {} $ :user-id nil
                {} $ |u $ {} (:name |Alice)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.container
          :require
            app.twig.user :refer $ twig-user
            calcit.std.rand :refer $ rand-hex-color!
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn twig-user (user)
            filter-map-kv user $ fn (key value)
              if
                or (&= key :password) (&= key :moods) (&= key :archived-moods)
                MapEntryDecision :drop
                MapEntryDecision :keep key value
          :examples $ []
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
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.twig.user
          :require $ recollect.twig :refer $ deftwig
    'app.updater $ %{} 'FileEntry
      :defs $ {} $ 'updater
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (app.schema/ConnectionOp event)
                match event
                  (:session/connect) (session/connect db sid)
                  (:session/disconnect) (session/disconnect db sid)
              (app.schema/RemoteOp action)
                let
                    with-user $ fn (apply!)
                      hint-fn $ Fn
                        Fn String $ -> $ Map Tag Dynamic
                        -> $ Map Tag Dynamic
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
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) schema/ServerOp Number String Number
            -> $ Map Tag Dynamic
          :tests $ []
            %{} 'TestEntry (:name |checked-create-metadata-and-open-fields)
              :code $ quote $ let
                  db $ {} (:extra |root-kept)
                    :sessions $ {} $ 1
                      {} $ :user-id |u
                    :users $ {} $ |u
                      {}
                        :emotions $ {}
                        :moods $ {}
                  emotion-op $ app.schema/decode-server-op $ :: :emotion/create-one
                    {} (:score |3) (:text |new) (:extra |entry-kept)
                  mood-op $ app.schema/decode-server-op $ :: :mood/create-one
                    {} (:text |mood) (:extra |mood-kept)
                  created $ updater db emotion-op 1 |e 100
                  logged $ updater db mood-op 1 |m 200
                assert= (Result :ok 3)
                  get-in created $ [] :users |u :emotions |e :score
                assert= (Result :ok |entry-kept)
                  get-in created $ [] :users |u :emotions |e :extra
                assert= (Some |root-kept) (get created :extra)
                assert=
                  Result :ok $ merge app.schema/mood $ {} (:id |m) (:time 200) (:text |mood) (:extra |mood-kept)
                  get-in logged $ [] :users |u :moods |m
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
                  :: :user/sign-up $ [] |fixture-user |fixture-password
                  , sign-up
                assert=
                  :: :user/log-in $ [] |fixture-user |fixture-password
                  , log-in
                assert= (Result :ok |fixture-id)
                  get-in logged-in $ [] :sessions 2 :user-id
            %{} 'TestEntry (:name |legacy-dismiss-message-wire)
              :code $ quote $ let
                  db $ {} $ :sessions
                    {} $ 1 $ {}
                      :messages $ {} (|dismissed |old) (|kept |other)
                  wire $ :: :session/remove-message $ {} (:id |dismissed) (:index 0) (:time 100)
                  updated $ updater db (app.schema/decode-server-op wire) 1 |dismiss 101
                assert=
                  :: :session/remove-message $ {} $ :id |dismissed
                  app.schema/remote-op-to-wire $ app.schema/RemoteOp :session/remove-message |dismissed
                assert=
                  Result :ok $ {} $ |kept |other
                  get-in updated $ [] :sessions 1 :messages
            %{} 'TestEntry (:name |guest-entry-writes-leave-store-untouched)
              :code $ quote $ let
                  db $ updater app.schema/database (app.schema/ConnectionOp :session/connect) 42 |connect 0
                  draft $ {} (:text |guest-fixture) (:score 1)
                assert= db $ updater db (app.schema/RemoteOp :emotion/create-one draft) 42 |create 1
                assert= db $ updater db (app.schema/RemoteOp :emotion/remove-one |unknown) 42 |remove 2
                assert= db $ updater db (app.schema/RemoteOp :mood/create-one draft) 42 |create 3
                assert= db $ updater db (app.schema/RemoteOp :mood/remove-one |unknown) 42 |remove 4
            %{} 'TestEntry (:name |create-emotion-with-nil-id)
              :code $ quote $ let
                  db $ {}
                    :sessions $ {} $ 1
                      {} $ :user-id |u
                    :users $ {} $ |u
                      {}
                        :emotions $ {}
                        :moods $ {}
                  op $ app.schema/RemoteOp :emotion/create-one $ {} (:id nil) (:score |3) (:text |sample)
                  updated $ updater db op 1 |new 100
                assert= (Result :ok |sample)
                  get-in updated $ [] :users |u :emotions |new :text
              :tags $ #{} :unit
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater
          :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.schema :as schema)
            respo-message.updater :refer $ update-messages
            app.updater.emotion :as emotion
            app.updater.mood :as mood
    'app.updater.emotion $ %{} 'FileEntry
      :defs $ {}
        'create-one $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn create-one (db op-data user-id op-id op-time)
            update-in db ([] :users user-id :emotions)
              fn (emotions-option)
                let
                    emotions $ .unwrap-or emotions-option $ {}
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
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) (Map Tag Dynamic) String String Number
            -> $ Map Tag Dynamic
          :tests $ [] $ %{} 'TestEntry (:name |legacy-score-partial-edit)
            :code $ quote $ let
                db $ {} (:extra |root-kept)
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
                assoc-in db ([] :users |u :emotions |e)
                  {} (:id |e) (:score 2.5) (:text |updated) (:extra |entry-kept)
                , edited
              assert= (Result :ok 3)
                get-in created $ [] :users |u :emotions |new :score
              assert= |root-kept $ .unwrap $ get created :extra
        'remove-one $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-one (db id user-id)
            update-in db ([] :users user-id :emotions)
              fn (emotions-option)
                dissoc
                  .unwrap-or emotions-option $ {}
                  , id
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) String String
            -> $ Map Tag Dynamic
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.emotion
          :require $ app.schema :as schema
    'app.updater.mood $ %{} 'FileEntry
      :defs $ {}
        'create-one $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn create-one (db op-data user-id op-id op-time)
            assoc-in db ([] :users user-id :moods op-id)
              merge (app.schema/as-style schema/mood) (app.schema/as-style op-data)
                {} (:id op-id) (:time op-time)
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) (Map Tag Dynamic) String String Number
            -> $ Map Tag Dynamic
        'remove-one $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-one (db id user-id)
            update-in db ([] :users user-id :moods)
              fn (moods-option)
                dissoc
                  .unwrap-or moods-option $ {}
                  , id
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) String String
            -> $ Map Tag Dynamic
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.mood
          :require $ app.schema :as schema
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry (:doc |)
          :code $ quote $ defn change (db op-data sid)
            assoc-in db ([] :sessions sid :router) op-data
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) (Map Tag Dynamic) Number
            -> $ Map Tag Dynamic
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.router
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'connect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn connect (db sid)
            assoc-in db ([] :sessions sid)
              merge schema/session $ {} $ :id sid
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) Number
            -> $ Map Tag Dynamic
        'disconnect $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn disconnect (db sid)
            update db :sessions $ fn (session) (dissoc session sid)
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) Number
            -> $ Map Tag Dynamic
        'remove-message $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn remove-message (db id sid)
            update-in db ([] :sessions sid :messages)
              fn (messages-option)
                dissoc
                  .unwrap-or messages-option $ {}
                  , id
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) String Number
            -> $ Map Tag Dynamic
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.session
          :require $ app.schema :as schema
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'log-in $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-in (db credentials sid op-id)
            let
                username $ :username credentials
                password $ :password credentials
                maybe-user $ find
                  map
                    map-entries $ decode-map-as (app.schema/read-field db :users) (Map String Dynamic)
                    fn (entry) (:value entry)
                  fn (user)
                    match
                      try-decode-map-as (app.schema/read-field user :name) String
                      (:ok name) (= username name)
                      (:err _) false
              update-in db ([] :sessions sid)
                fn (session-option)
                  let
                      session $ .unwrap-or session-option schema/session
                    match maybe-user
                      (:some user)
                        if
                          match
                            try-decode-map-as (app.schema/read-field user :password) String
                            (:ok digest)
                              = (md5 password) digest
                            (:err _) false
                          assoc session :user-id $ app.schema/read-field user :id
                          assoc session :messages $ assoc (app.schema/read-field session :messages) op-id $ {} (:id op-id)
                            :text $ str "|Wrong password for " username
                      (:none)
                        assoc session :messages $ assoc (app.schema/read-field session :messages) op-id $ {} (:id op-id)
                          :text $ str "|No user named: " username
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) schema/Credentials Number String
            -> $ Map Tag Dynamic
        'log-out $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn log-out (db sid)
            assoc-in db ([] :sessions sid :user-id) nil
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) Number
            -> $ Map Tag Dynamic
        'reset-mark $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reset-mark (db op-data sid op-id op-time)
            let
                user-id $ get-in db $ [] :sessions sid :user-id
              assoc-in db ([] :users user-id :history-mark) op-time
          :examples $ []
          :schema $ quote $ Fn (Map Dynamic Dynamic) Dynamic Dynamic Dynamic Dynamic
            -> $ Map Dynamic Dynamic
        'sign-up $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn sign-up (db credentials sid op-id)
            let
                username $ :username credentials
                password $ :password credentials
                maybe-user $ find
                  map
                    map-entries $ decode-map-as (app.schema/read-field db :users) (Map String Dynamic)
                    fn (entry) (:value entry)
                  fn (user)
                    match
                      try-decode-map-as (app.schema/read-field user :name) String
                      (:ok name) (= username name)
                      (:err _) false
              match maybe-user
                (:some _user)
                  update-in db ([] :sessions sid :messages)
                    fn (messages-option)
                      assoc
                        .unwrap-or messages-option $ {}
                        , op-id $ {} (:id op-id)
                          :text $ str "|Name is taken: " username
                (:none)
                  -> db
                    assoc-in ([] :sessions sid :user-id) op-id
                    assoc-in ([] :users op-id)
                      merge schema/user $ {} (:id op-id) (:name username) (:nickname username)
                        :password $ md5 password
                        :avatar nil
          :examples $ []
          :schema $ quote $ Fn (Map Tag Dynamic) schema/Credentials Number String
            -> $ Map Tag Dynamic
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.updater.user
          :require
            calcit.std.hash :refer $ md5
            app.schema :as schema
    'app.util.dom $ %{} 'FileEntry
      :defs $ {}
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns app.util.dom
    'app.wasi-cirru $ %{} 'FileEntry
      :defs $ {}
        'AstNode $ %{} 'CodeEntry (:doc "|Indexed Cirru syntax node stored in flat arena")
          :code $ quote $ defenum AstNode (:leaf String)
            :list $ List Number
          :examples $ []
          :schema $ quote EnumDef
        'CirruLineFrame $ %{} 'CodeEntry
          :doc "|Active line/paren frame while parsing Cirru indentation and $"
          :code $ quote $ defstruct CirruLineFrame (:depth Number) (:is-dollar Bool)
            :items $ List Number
          :examples $ []
          :schema $ quote StructDef
        'CirruParseResult $ %{} 'CodeEntry
          :doc "|Parsed Cirru AST output storing root list indices and node arena"
          :code $ quote $ defstruct CirruParseResult
            :roots $ List Number
            :nodes $ List app.wasi-cirru/AstNode
          :examples $ []
          :schema $ quote StructDef
        'CirruParseState $ %{} 'CodeEntry (:doc "|Internal parser state for Cirru syntax arena")
          :code $ quote $ defstruct CirruParseState
            :nodes $ List app.wasi-cirru/AstNode
            :stack $ List app.wasi-cirru/CirruLineFrame
            :roots $ List Number
          :examples $ []
          :schema $ quote StructDef
        'CirruTok $ %{} 'CodeEntry (:doc "|Lexical token on a single Cirru line")
          :code $ quote $ defenum CirruTok (:open) (:close) (:dollar) (:atom String)
          :examples $ []
          :schema $ quote EnumDef
        'EdnBuildState $ %{} 'CodeEntry
          :doc "|Arena accumulator while lowering Cirru AST into EdnNode"
          :code $ quote $ defstruct EdnBuildState
            :nodes $ List app.wasi-cirru/EdnNode
          :examples $ []
          :schema $ quote StructDef
        'EdnDoc $ %{} 'CodeEntry (:doc "|Arena-backed parsed Cirru EDN document")
          :code $ quote $ defstruct EdnDoc (:root Number)
            :nodes $ List app.wasi-cirru/EdnNode
          :examples $ []
          :schema $ quote StructDef
        'EdnMapPair $ %{} 'CodeEntry
          :doc "|Key and value EdnNode indices inside an EdnDoc map"
          :code $ quote $ defstruct EdnMapPair (:key Number) (:val Number)
          :examples $ []
          :schema $ quote StructDef
        'EdnNode $ %{} 'CodeEntry
          :doc "|Non-recursive indexed Cirru EDN node referencing child arena indices"
          :code $ quote $ defenum EdnNode (:nil) (:bool Bool) (:number Number) (:tag String) (:string String)
            :vec $ List Number
            :map $ List Number
            :tuple $ List Number
            :set $ List Number
          :examples $ []
          :schema $ quote EnumDef
        'EdnStep $ %{} 'CodeEntry
          :doc "|Result step carrying built EdnNode index and updated EdnBuildState"
          :code $ quote $ defstruct EdnStep (:idx Number) (:st app.wasi-cirru/EdnBuildState)
          :examples $ []
          :schema $ quote StructDef
        'ScanTextStep $ %{} 'CodeEntry (:doc "|Scanned token text and next character cursor")
          :code $ quote $ defstruct ScanTextStep (:text String) (:next Number)
          :examples $ []
          :schema $ quote StructDef
        'add-cirru-node $ %{} 'CodeEntry
          :doc "|Append a AstNode and attach its index to parent frame or roots"
          :code $ quote $ defn add-cirru-node (st node)
            let
                idx $ &list:count $ :nodes st
                next-nodes $ append (:nodes st) node
                stack $ :stack st
                sn $ &list:count stack
              if (&= sn 0)
                -> st (assoc :nodes next-nodes)
                  assoc :roots $ append (:roots st) idx
                let
                    top $ &list:nth stack $ &- sn 1
                    rest-stack $ &list:slice stack 0 $ &- sn 1
                    next-top $ assoc top :items $ append (:items top) idx
                  -> st (assoc :nodes next-nodes)
                    assoc :stack $ append rest-stack next-top
          :examples $ []
          :schema $ quote $ Fn CirruParseState AstNode (-> CirruParseState)
        'add-edn-node $ %{} 'CodeEntry
          :doc "|Append an EdnNode to build state returning EdnStep"
          :code $ quote $ defn add-edn-node (st node)
            let
                idx $ &list:count $ :nodes st
                next-st $ assoc st :nodes $ append (:nodes st) node
              EdnStep :idx idx :st next-st
          :examples $ []
          :schema $ quote $ Fn EdnBuildState EdnNode (-> EdnStep)
        'apply-line-toks $ %{} 'CodeEntry
          :doc "|Feed tokens for one physical line into CirruParseState"
          :code $ quote $ defn apply-line-toks (st toks idx total depth paren-level)
            if (&>= idx total)
              if (&= paren-level 0) (Result :ok st) (Result :err "|Unclosed '(' in Cirru EDN line")
              let
                  tok $ &list:nth toks idx
                match tok
                  (:atom s)
                    recur
                      add-cirru-node st $ AstNode :leaf s
                      , toks (&+ idx 1) total depth paren-level
                  (:open)
                    let
                        frame $ CirruLineFrame :depth depth :is-dollar false :items $ []
                      recur
                        assoc st :stack $ append (:stack st) frame
                        , toks (&+ idx 1) total depth $ &+ paren-level 1
                  (:dollar)
                    let
                        frame $ CirruLineFrame :depth depth :is-dollar true :items $ []
                      recur
                        assoc st :stack $ append (:stack st) frame
                        , toks (&+ idx 1) total depth paren-level
                  (:close)
                    if (&<= paren-level 0) (Result :err "|Unexpected ')' in Cirru EDN line")
                      match (pop-paren-frame st depth)
                        (:ok next-st)
                          recur next-st toks (&+ idx 1) total depth $ &- paren-level 1
                        (:err msg) (Result :err msg)
          :examples $ []
          :schema $ quote $ Fn CirruParseState (List CirruTok) Number Number Number Number
            -> $ Result CirruParseState String
        'as-bool $ %{} 'CodeEntry (:doc "|Read Bool from EdnNode at idx")
          :code $ quote $ defn as-bool (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:bool v) (Result :ok v)
              _ $ Result :err "|Expected Bool in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result Bool String
        'as-number $ %{} 'CodeEntry (:doc "|Read Number from EdnNode at idx")
          :code $ quote $ defn as-number (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:number v) (Result :ok v)
              _ $ Result :err "|Expected Number in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result Number String
        'as-opt-string $ %{} 'CodeEntry
          :doc "|Read Option String from EdnNode (:nil or :string) at idx"
          :code $ quote $ defn as-opt-string (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:nil) (Result :ok None)
              (:string s)
                Result :ok $ Some s
              _ $ Result :err "|Expected String or nil in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (Option String) String
        'as-string $ %{} 'CodeEntry (:doc "|Read String from EdnNode at idx")
          :code $ quote $ defn as-string (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:string s) (Result :ok s)
              _ $ Result :err "|Expected String in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result String String
        'as-tag $ %{} 'CodeEntry
          :doc "|Read Tag string (without leading ':' or quote) from EdnNode at idx"
          :code $ quote $ defn as-tag (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:tag t) (Result :ok t)
              _ $ Result :err "|Expected Tag in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result String String
        'as-tuple $ %{} 'CodeEntry (:doc "|Read Tuple child indices from EdnNode at idx")
          :code $ quote $ defn as-tuple (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:tuple xs) (Result :ok xs)
              _ $ Result :err "|Expected :: Tuple in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List Number) String
        'as-vec $ %{} 'CodeEntry (:doc "|Read Vector child indices from EdnNode at idx")
          :code $ quote $ defn as-vec (doc idx)
            match
              &list:nth (:nodes doc) idx
              (:vec xs) (Result :ok xs)
              _ $ Result :err "|Expected [] Vector in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List Number) String
        'close-frames-to-depth $ %{} 'CodeEntry
          :doc "|Close all open stack frames with depth >= target"
          :code $ quote $ defn close-frames-to-depth (st target)
            let
                stack $ :stack st
                sn $ &list:count stack
              if (&= sn 0) st $ let
                  top $ &list:nth stack $ &- sn 1
                if
                  &>= (:depth top) target
                  recur (pop-top-frame st) target
                  , st
          :examples $ []
          :schema $ quote $ Fn CirruParseState Number (-> CirruParseState)
        'count-leading-spaces $ %{} 'CodeEntry (:doc "|Count leading ASCII space characters in a line")
          :code $ quote $ defn count-leading-spaces (line idx n)
            if (&>= idx n) n $ if
              &=
                &str:slice line idx $ &+ idx 1
                , "| "
              recur line (&+ idx 1) n
              , idx
          :examples $ []
          :schema $ quote $ Fn String Number Number (-> Number)
        'eval-cirru-items $ %{} 'CodeEntry
          :doc "|Evaluate AstNode children into vec or set EdnNode"
          :code $ quote $ defn eval-cirru-items (cirru-nodes items idx total acc st depth kind)
            if (&>= idx total)
              let
                  node $ if (&= kind |set) (EdnNode :set acc) (EdnNode :vec acc)
                Result :ok $ add-edn-node st node
              match
                eval-cirru-node cirru-nodes (&list:nth items idx) st depth
                (:err msg) (Result :err msg)
                (:ok res)
                  recur cirru-nodes items (&+ idx 1) total
                    append acc $ :idx res
                    :st res
                    , depth kind
          :examples $ []
          :schema $ quote $ Fn (List AstNode) (List Number) Number Number (List Number) EdnBuildState Number String
            -> $ Result EdnStep String
        'eval-cirru-list $ %{} 'CodeEntry (:doc "|Evaluate a AstNode :list items into EdnNode")
          :code $ quote $ defn eval-cirru-list (cirru-nodes items st depth)
            if
              &<= (&list:count items) 0
              Result :err "|Empty list is invalid in Cirru EDN"
              let
                  head-node $ &list:nth cirru-nodes $ &list:nth items 0
                match head-node
                  (:list _)
                    Result :err "|Expected operator symbol at start of Cirru EDN list"
                  (:leaf op)
                    cond
                        &= op |do
                        let
                            cnt $ &list:count items
                          if (&<= cnt 1)
                            Result :ok $ add-edn-node st $ EdnNode :nil
                            eval-cirru-node cirru-nodes
                              &list:nth items $ &- cnt 1
                              , st $ &+ depth 1
                      (or (&= op |{}) (&= op |&{}))
                        eval-cirru-map cirru-nodes items 1 (&list:count items) ([]) st $ &+ depth 1
                      (or (&= op |[]) (or (&= op |') (&= op |list)))
                        eval-cirru-items cirru-nodes items 1 (&list:count items) ([]) st (&+ depth 1) |vec
                      (&= op |#{})
                        eval-cirru-items cirru-nodes items 1 (&list:count items) ([]) st (&+ depth 1) |set
                      (&= op |::)
                        eval-cirru-tuple cirru-nodes items st $ &+ depth 1
                      true $ Result :err $ &str:concat "|Unsupported Cirru EDN operator: " op
          :examples $ []
          :schema $ quote $ Fn (List AstNode) (List Number) EdnBuildState Number
            -> $ Result EdnStep String
        'eval-cirru-map $ %{} 'CodeEntry (:doc "|Evaluate {} pair list entries into EdnNode :map")
          :code $ quote $ defn eval-cirru-map (cirru-nodes items idx total acc st depth)
            if (&>= idx total)
              Result :ok $ add-edn-node st $ EdnNode :map acc
              let
                  entry-node $ &list:nth cirru-nodes $ &list:nth items idx
                match entry-node
                  (:leaf _) (Result :err "|Expected (key val) pair inside {} map")
                  (:list pair)
                    if
                      not $ &= (&list:count pair) 2
                      Result :err "|Expected 2-element pair inside {} map"
                      match
                        eval-cirru-node cirru-nodes (&list:nth pair 0) st depth
                        (:err msg) (Result :err msg)
                        (:ok k-res)
                          match
                            eval-cirru-node cirru-nodes (&list:nth pair 1) (:st k-res) depth
                            (:err msg) (Result :err msg)
                            (:ok v-res)
                              let
                                  next-acc $ append
                                    append acc $ :idx k-res
                                    :idx v-res
                                recur cirru-nodes items (&+ idx 1) total next-acc (:st v-res) depth
          :examples $ []
          :schema $ quote $ Fn (List AstNode) (List Number) Number Number (List Number) EdnBuildState Number
            -> $ Result EdnStep String
        'eval-cirru-node $ %{} 'CodeEntry
          :doc "|Evaluate a single AstNode at node-idx into EdnNode arena"
          :code $ quote $ defn eval-cirru-node (cirru-nodes node-idx st depth)
            if (&> depth 64) (Result :err "|Cirru EDN nesting depth exceeds 64")
              match (&list:nth cirru-nodes node-idx)
                (:leaf s)
                  let
                      len $ &str:count s
                    cond
                        &= s |nil
                        Result :ok $ add-edn-node st $ EdnNode :nil
                      (&= s |true)
                        Result :ok $ add-edn-node st $ EdnNode :bool true
                      (&= s |false)
                        Result :ok $ add-edn-node st $ EdnNode :bool false
                      (and (&> len 0) (&= (&str:slice s 0 1) ||))
                        Result :ok $ add-edn-node st $ EdnNode :string (&str:slice s 1 len)
                      (and (&> len 1) (or (&= (&str:slice s 0 1) |:) (&= (&str:slice s 0 1) |')))
                        Result :ok $ add-edn-node st $ EdnNode :tag (&str:slice s 1 len)
                      true $ match (parse-float s)
                        (:ok n)
                          Result :ok $ add-edn-node st $ EdnNode :number n
                        (:err _)
                          Result :err $ &str:concat "|Invalid Cirru EDN atom: " s
                (:list items) (eval-cirru-list cirru-nodes items st depth)
          :examples $ []
          :schema $ quote $ Fn (List AstNode) Number EdnBuildState Number
            -> $ Result EdnStep String
        'eval-cirru-tuple $ %{} 'CodeEntry (:doc "|Evaluate :: tag payload... into EdnNode :tuple")
          :code $ quote $ defn eval-cirru-tuple (cirru-nodes items st depth)
            if
              &< (&list:count items) 2
              Result :err "|:: tuple requires at least a tag"
              match
                eval-cirru-items cirru-nodes items 1 (&list:count items) ([]) st depth |vec
                (:err msg) (Result :err msg)
                (:ok res)
                  let
                      vec-idx $ :idx res
                      next-st $ :st res
                    match
                      &list:nth (:nodes next-st) vec-idx
                      (:vec indices)
                        if
                          &< (&list:count indices) 1
                          Result :err "|:: tuple empty"
                          match
                            &list:nth (:nodes next-st) (&list:nth indices 0)
                            (:tag _)
                              Result :ok $ add-edn-node next-st $ EdnNode :tuple indices
                            _ $ Result :err "|:: tuple first element must be a tag"
                      _ $ Result :err "|Internal error evaluating :: tuple"
          :examples $ []
          :schema $ quote $ Fn (List AstNode) (List Number) EdnBuildState Number
            -> $ Result EdnStep String
        'fmt-bool $ %{} 'CodeEntry (:doc "|Format Bool literal as Cirru EDN token")
          :code $ quote $ defn fmt-bool (b) (if b |true |false)
          :examples $ []
          :schema $ quote $ Fn Bool (-> String)
        'fmt-num $ %{} 'CodeEntry (:doc "|Format Number literal as native Cirru EDN token")
          :code $ quote $ defn fmt-num (n)
            let
                wrapped $ format-cirru-edn n true
              &str:slice wrapped 4 $ &- (&str:count wrapped) 1
          :examples $ []
          :schema $ quote $ Fn Number (-> String)
        'fmt-opt-str $ %{} 'CodeEntry
          :doc "|Format Option String as nil or Cirru EDN string token"
          :code $ quote $ defn fmt-opt-str (o)
            match o
              (:none) |nil
              (:some s) (fmt-str s)
          :examples $ []
          :schema $ quote $ Fn (Option String) (-> String)
        'fmt-str $ %{} 'CodeEntry (:doc "|Format String as exact native Cirru EDN token")
          :code $ quote $ defn fmt-str (s)
            let
                wrapped $ format-cirru-edn s true
              &str:slice wrapped 4 $ &- (&str:count wrapped) 1
          :examples $ []
          :schema $ quote $ Fn String (-> String)
        'fmt-tag $ %{} 'CodeEntry (:doc "|Format Tag name string as :tag token")
          :code $ quote $ defn fmt-tag (t) (&str:concat |: t)
          :examples $ []
          :schema $ quote $ Fn String (-> String)
        'map-get-tag $ %{} 'CodeEntry
          :doc "|Find value index for a :tag key inside EdnNode :map"
          :code $ quote $ defn map-get-tag (doc map-idx key-tag)
            match
              &list:nth (:nodes doc) map-idx
              (:map flat)
                map-get-tag-loop doc flat 0 (&list:count flat) key-tag
              _ None
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number String
            -> $ Option Number
        'map-get-tag-loop $ %{} 'CodeEntry
          :doc "|Linear scan of alternating key/val indices in EdnNode :map"
          :code $ quote $ defn map-get-tag-loop (doc flat idx total key-tag)
            if
              &>= (&+ idx 1) total
              , None $ let
                  k-idx $ &list:nth flat idx
                  v-idx $ &list:nth flat $ &+ idx 1
                match
                  &list:nth (:nodes doc) k-idx
                  (:tag k)
                    if (&= k key-tag) (Some v-idx)
                      recur doc flat (&+ idx 2) total key-tag
                  _ $ recur doc flat (&+ idx 2) total key-tag
          :examples $ []
          :schema $ quote $ Fn EdnDoc (List Number) Number Number String
            -> $ Option Number
        'map-pairs $ %{} 'CodeEntry (:doc "|Extract list of EdnMapPair from EdnNode :map")
          :code $ quote $ defn map-pairs (doc map-idx)
            match
              &list:nth (:nodes doc) map-idx
              (:map flat)
                Result :ok $ map-pairs-loop flat 0 (&list:count flat) ([])
              _ $ Result :err "|Expected {} Map in Cirru EDN"
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number
            -> $ Result (List EdnMapPair) String
        'map-pairs-loop $ %{} 'CodeEntry (:doc "|Build EdnMapPair list from flat map list")
          :code $ quote $ defn map-pairs-loop (flat idx total acc)
            if
              &>= (&+ idx 1) total
              , acc $ recur flat (&+ idx 2) total $ append acc
                EdnMapPair :key (&list:nth flat idx) :val $ &list:nth flat $ &+ idx 1
          :examples $ []
          :schema $ quote $ Fn (List Number) Number Number (List EdnMapPair)
            -> $ List EdnMapPair
        'node-at $ %{} 'CodeEntry (:doc "|Fetch EdnNode at index")
          :code $ quote $ defn node-at (doc idx)
            &list:nth (:nodes doc) idx
          :examples $ []
          :schema $ quote $ Fn EdnDoc Number (-> EdnNode)
        'parse-cirru-ast $ %{} 'CodeEntry (:doc "|Parse Cirru source text into CirruParseResult")
          :code $ quote $ defn parse-cirru-ast (text)
            let
                lines $ split-cr-lines text 0 0 (&str:count text) ([])
                init-st $ CirruParseState :nodes ([]) :stack ([]) :roots $ []
              parse-cirru-ast-lines lines 0 (&list:count lines) init-st
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result CirruParseResult String
        'parse-cirru-ast-lines $ %{} 'CodeEntry (:doc "|Fold physical lines into CirruParseState")
          :code $ quote $ defn parse-cirru-ast-lines (lines idx total st)
            if (&>= idx total)
              let
                  final-st $ close-frames-to-depth st 0
                Result :ok $ CirruParseResult :roots (:roots final-st) :nodes $ :nodes final-st
              let
                  line $ &list:nth lines idx
                  len $ &str:count line
                  spaces $ count-leading-spaces line 0 len
                if
                  or (&>= spaces len)
                    &=
                      &str:slice line spaces $ &+ spaces 1
                      , |;
                  recur lines (&+ idx 1) total st
                  if
                    not $ &= (bit-and spaces 1) 0
                    Result :err "|Odd indentation in Cirru EDN"
                    match
                      tokenize-line line spaces len $ []
                      (:err msg) (Result :err msg)
                      (:ok toks)
                        if
                          &= (&list:count toks) 0
                          recur lines (&+ idx 1) total st
                          let
                              depth $ bit-shr spaces 1
                              st1 $ close-frames-to-depth st depth
                              stack1 $ :stack st1
                              sn $ &list:count stack1
                              parent-depth $ if (&= sn 0) -1 $ :depth
                                &list:nth stack1 $ &- sn 1
                            if
                              &> depth $ &+ parent-depth 1
                              Result :err "|Invalid indentation jump in Cirru EDN"
                              let
                                  line-frame $ CirruLineFrame :depth depth :is-dollar false :items $ []
                                  st2 $ assoc st1 :stack $ append stack1 line-frame
                                match
                                  apply-line-toks st2 toks 0 (&list:count toks) depth 0
                                  (:err msg) (Result :err msg)
                                  (:ok next-st)
                                    recur lines (&+ idx 1) total next-st
          :examples $ []
          :schema $ quote $ Fn (List String) Number Number CirruParseState
            -> $ Result CirruParseResult String
        'parse-cirru-edn-doc $ %{} 'CodeEntry
          :doc "|Parse full Cirru EDN text (single-line or indented) into EdnDoc"
          :code $ quote $ defn parse-cirru-edn-doc (text)
            match (parse-cirru-ast text)
              (:err msg) (Result :err msg)
              (:ok parsed)
                let
                    roots $ :roots parsed
                    cirru-nodes $ :nodes parsed
                  if
                    not $ &= (&list:count roots) 1
                    Result :err "|Expected single Cirru EDN root expression"
                    let
                        st0 $ EdnBuildState :nodes $ []
                      match
                        eval-cirru-node cirru-nodes (&list:nth roots 0) st0 0
                        (:err msg) (Result :err msg)
                        (:ok res)
                          Result :ok $ EdnDoc :root (:idx res) :nodes $ :nodes (:st res)
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result EdnDoc String
          :tests $ [] $ %{} 'TestEntry (:name |roundtrip-and-errors)
            :code $ quote $ let
                doc1 $ .unwrap $ parse-cirru-edn-doc
                  format-cirru-edn $ :: :user/sign-up $ [] |alice |pw
                top1 $ .unwrap $ as-tuple doc1 (:root doc1)
              assert= (Result :ok |user/sign-up)
                as-tag doc1 $ &list:nth top1 0
              let
                  arr $ .unwrap $ as-vec doc1 (&list:nth top1 1)
                assert= (Result :ok |alice)
                  as-string doc1 $ &list:nth arr 0
                assert= (Result :ok |pw)
                  as-string doc1 $ &list:nth arr 1
              let
                  multiline $ format-cirru-edn
                    {}
                      :sessions $ {}
                      :users $ {} $ |u1
                        {} (:id |u1) (:score -12.5) (:ok? true) (:empty |) (:esc "|a\nb \"q\"")
                    , false
                  doc2 $ .unwrap $ parse-cirru-edn-doc multiline
                  root2 $ :root doc2
                  users-idx $ .unwrap $ map-get-tag doc2 root2 |users
                  u-pairs $ .unwrap $ map-pairs doc2 users-idx
                  u1-val $ :val $ &list:nth u-pairs 0
                  esc-idx $ .unwrap $ map-get-tag doc2 u1-val |esc
                  score-idx $ .unwrap $ map-get-tag doc2 u1-val |score
                  ok-idx $ .unwrap $ map-get-tag doc2 u1-val |ok?
                  empty-idx $ .unwrap $ map-get-tag doc2 u1-val |empty
                assert= (Result :ok "|a\nb \"q\"") (as-string doc2 esc-idx)
                assert= (Result :ok -12.5) (as-number doc2 score-idx)
                assert= (Result :ok true) (as-bool doc2 ok-idx)
                assert= (Result :ok |) (as-string doc2 empty-idx)
              assert "|unclosed paren returns Err" $ .err? $ parse-cirru-edn-doc "|:: :user/sign-up ([] |a"
              assert "|empty doc returns Err" $ .err? $ parse-cirru-edn-doc "|   \n; comment only\n"
        'pop-paren-frame $ %{} 'CodeEntry
          :doc "|Close dollar frames until matching open-paren frame at same depth"
          :code $ quote $ defn pop-paren-frame (st depth)
            let
                stack $ :stack st
                sn $ &list:count stack
              if (&= sn 0) (Result :err "|Unmatched ')' in Cirru EDN")
                let
                    top $ &list:nth stack $ &- sn 1
                  if
                    not $ &= (:depth top) depth
                    Result :err "|Mismatched ')' depth in Cirru EDN"
                    let
                        next-st $ pop-top-frame st
                      if (:is-dollar top) (recur next-st depth) (Result :ok next-st)
          :examples $ []
          :schema $ quote $ Fn CirruParseState Number
            -> $ Result CirruParseState String
        'pop-top-frame $ %{} 'CodeEntry
          :doc "|Finalize top frame into AstNode :list and append its index to enclosing frame or roots"
          :code $ quote $ defn pop-top-frame (st)
            let
                stack $ :stack st
                sn $ &list:count stack
                top $ &list:nth stack $ &- sn 1
                rest-stack $ &list:slice stack 0 $ &- sn 1
                list-idx $ &list:count $ :nodes st
                next-nodes $ append (:nodes st)
                  AstNode :list $ :items top
                rsn $ &list:count rest-stack
              if (&= rsn 0)
                -> st (assoc :nodes next-nodes)
                  assoc :stack $ []
                  assoc :roots $ append (:roots st) list-idx
                let
                    parent $ &list:nth rest-stack $ &- rsn 1
                    prefix $ &list:slice rest-stack 0 $ &- rsn 1
                    next-parent $ assoc parent :items $ append (:items parent) list-idx
                  -> st (assoc :nodes next-nodes)
                    assoc :stack $ append prefix next-parent
          :examples $ []
          :schema $ quote $ Fn CirruParseState (-> CirruParseState)
        'scan-atom $ %{} 'CodeEntry
          :doc "|Scan an unquoted Cirru atom token until space or paren"
          :code $ quote $ defn scan-atom (line start idx n)
            if (&>= idx n)
              ScanTextStep :text (&str:slice line start idx) :next idx
              let
                  ch $ &str:slice line idx $ &+ idx 1
                if
                  or (&= ch "| ")
                    or (&= ch "|(") (&= ch "|)")
                  ScanTextStep :text (&str:slice line start idx) :next idx
                  recur line start (&+ idx 1) n
          :examples $ []
          :schema $ quote $ Fn String Number Number Number (-> ScanTextStep)
        'scan-quoted $ %{} 'CodeEntry
          :doc "|Scan a double-quoted Cirru token handling escape sequences"
          :code $ quote $ defn scan-quoted (line idx n acc)
            if (&>= idx n) (Result :err "|Unterminated quoted string in Cirru EDN")
              let
                  ch $ &str:slice line idx $ &+ idx 1
                cond
                    &= ch "|\""
                    Result :ok $ ScanTextStep :text acc :next $ &+ idx 1
                  (&= ch |\)
                    if
                      &>= (&+ idx 1) n
                      Result :err "|Trailing backslash inside Cirru EDN string"
                      let
                          esc $ &str:slice line (&+ idx 1) (&+ idx 2)
                          next-idx $ &+ idx 2
                        cond
                            &= esc "|\""
                            recur line next-idx n $ &str:concat acc "|\""
                          (&= esc |\)
                            recur line next-idx n $ &str:concat acc |\
                          (&= esc |n)
                            recur line next-idx n $ &str:concat acc "|\n"
                          (&= esc |t)
                            recur line next-idx n $ &str:concat acc "|\t"
                          (&= esc |r)
                            recur line next-idx n $ &str:concat acc "|"
                          true $ Result :err $ &str:concat "|Unsupported escape in Cirru EDN: \\" esc
                  true $ recur line (&+ idx 1) n $ &str:concat acc ch
          :examples $ []
          :schema $ quote $ Fn String Number Number String
            -> $ Result ScanTextStep String
        'split-cr-lines $ %{} 'CodeEntry (:doc "|Split text into lines stripping optional CR")
          :code $ quote $ defn split-cr-lines (text start idx n acc)
            if (&>= idx n)
              if (&< start n)
                let
                    raw $ &str:slice text start n
                    rlen $ &str:count raw
                    clean $ if
                      and (&> rlen 0)
                        &=
                          &str:slice raw (&- rlen 1) rlen
                          , "|"
                      &str:slice raw 0 $ &- rlen 1
                      , raw
                  append acc clean
                , acc
              if
                &=
                  &str:slice text idx $ &+ idx 1
                  , "|\n"
                let
                    raw $ &str:slice text start idx
                    rlen $ &str:count raw
                    clean $ if
                      and (&> rlen 0)
                        &=
                          &str:slice raw (&- rlen 1) rlen
                          , "|"
                      &str:slice raw 0 $ &- rlen 1
                      , raw
                  recur text (&+ idx 1) (&+ idx 1) n $ append acc clean
                recur text start (&+ idx 1) n acc
          :examples $ []
          :schema $ quote $ Fn String Number Number Number (List String)
            -> $ List String
        'tokenize-line $ %{} 'CodeEntry (:doc "|Tokenize a single physical Cirru line")
          :code $ quote $ defn tokenize-line (line idx n acc)
            if (&>= idx n) (Result :ok acc)
              let
                  ch $ &str:slice line idx $ &+ idx 1
                cond
                    &= ch "| "
                    recur line (&+ idx 1) n acc
                  (&= ch |;) (Result :ok acc)
                  (&= ch "|(")
                    recur line (&+ idx 1) n $ append acc $ CirruTok :open
                  (&= ch "|)")
                    recur line (&+ idx 1) n $ append acc $ CirruTok :close
                  (&= ch |$)
                    let
                        is-delim $ or
                          &= (&+ idx 1) n
                          let
                              next-ch $ &str:slice line (&+ idx 1) (&+ idx 2)
                            or (&= next-ch "| ") (&= next-ch "|)")
                      if is-delim
                        recur line (&+ idx 1) n $ append acc $ CirruTok :dollar
                        let
                            atom-res $ scan-atom line idx (&+ idx 1) n
                          recur line (:next atom-res) n $ append acc $ CirruTok :atom (:text atom-res)
                  (&= ch "|\"")
                    match
                      scan-quoted line (&+ idx 1) n |
                      (:err msg) (Result :err msg)
                      (:ok res)
                        recur line (:next res) n $ append acc $ CirruTok :atom (:text res)
                  true $ let
                      atom-res $ scan-atom line idx (&+ idx 1) n
                      atom-s $ :text atom-res
                      next-idx $ :next atom-res
                    if (&= atom-s |,) (recur line next-idx n acc)
                      recur line next-idx n $ append acc $ CirruTok :atom atom-s
          :examples $ []
          :schema $ quote $ Fn String Number Number (List CirruTok)
            -> $ Result (List CirruTok) String
      :ns $ %{} 'NsEntry
        :doc "|Pure Static Core Cirru EDN parser and leaf formatter for WASI components"
        :code $ quote $ ns app.wasi-cirru
    'app.wasi-model $ %{} 'FileEntry
      :defs $ {}
        'ApplyOutcome $ %{} 'CodeEntry
          :doc "|Result of applying one operation to PumilaDb, flagging persistence dirty bit"
          :code $ quote $ defstruct ApplyOutcome (:db app.wasi-model/PumilaDb) (:dirty Bool)
          :examples $ []
          :schema $ quote StructDef
        'CredentialsPair $ %{} 'CodeEntry (:doc "|Decoded username and password pair")
          :code $ quote $ defstruct CredentialsPair (:username String) (:password String)
          :examples $ []
          :schema $ quote StructDef
        'EmotionDraft $ %{} 'CodeEntry
          :doc "|Wire payload for creating or updating an emotion"
          :code $ quote $ defstruct EmotionDraft
            :id $ Option String
            :text $ Option String
            :score $ Option Number
            :color $ Option String
          :examples $ []
          :schema $ quote StructDef
        'EmotionRecord $ %{} 'CodeEntry (:doc "|Closed emotion entity stored in PumilaDb")
          :code $ quote $ defstruct EmotionRecord (:id String) (:text String) (:score Number) (:color String)
          :examples $ []
          :schema $ quote StructDef
        'MessageRecord $ %{} 'CodeEntry (:doc "|Transient session feedback notification record")
          :code $ quote $ defstruct MessageRecord (:id String) (:text String)
          :examples $ []
          :schema $ quote StructDef
        'MoodDraft $ %{} 'CodeEntry (:doc "|Wire payload for logging a mood entry")
          :code $ quote $ defstruct MoodDraft
            :emotion-id $ Option String
            :text String
          :examples $ []
          :schema $ quote StructDef
        'MoodRecord $ %{} 'CodeEntry (:doc "|Closed mood log entity stored in PumilaDb")
          :code $ quote $ defstruct MoodRecord (:id String)
            :emotion-id $ Option String
            :text String
            :time Number
          :examples $ []
          :schema $ quote StructDef
        'PumilaDb $ %{} 'CodeEntry (:doc "|Closed root application database state")
          :code $ quote $ defstruct PumilaDb
            :sessions $ Map Number app.wasi-model/SessionRecord
            :users $ Map String app.wasi-model/UserRecord
          :examples $ []
          :schema $ quote StructDef
        'RouterState $ %{} 'CodeEntry (:doc "|Session client route state")
          :code $ quote $ defstruct RouterState (:name Tag)
            :data $ Option String
            :title $ Option String
          :examples $ []
          :schema $ quote StructDef
        'SessionRecord $ %{} 'CodeEntry (:doc "|Connected client session record")
          :code $ quote $ defstruct SessionRecord (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router app.wasi-model/RouterState
            :messages $ Map String app.wasi-model/MessageRecord
          :examples $ []
          :schema $ quote StructDef
        'UserRecord $ %{} 'CodeEntry (:doc "|Persisted user account record")
          :code $ quote $ defstruct UserRecord (:id String) (:name String) (:nickname String)
            :avatar $ Option String
            :password String
            :emotions $ Map String app.wasi-model/EmotionRecord
            :moods $ Map String app.wasi-model/MoodRecord
          :examples $ []
          :schema $ quote StructDef
        'WireOp $ %{} 'CodeEntry
          :doc "|Closed client wire operation matching ws-edn protocol"
          :code $ quote $ defenum WireOp (:session/remove-message String) (:user/log-in String String) (:user/sign-up String String) (:user/log-out) (:router/change app.wasi-model/RouterState) (:emotion/create-one app.wasi-model/EmotionDraft) (:emotion/remove-one String) (:mood/create-one app.wasi-model/MoodDraft) (:mood/remove-one String)
          :examples $ []
          :schema $ quote EnumDef
        'apply-connect $ %{} 'CodeEntry (:doc "|Register a new session in PumilaDb")
          :code $ quote $ defn apply-connect (db sid)
            let
                sess $ empty-session sid
                next-sessions $ assoc (:sessions db) sid sess
              ApplyOutcome :db (assoc db :sessions next-sessions) :dirty false
          :examples $ []
          :schema $ quote $ Fn PumilaDb Number (-> ApplyOutcome)
        'apply-disconnect $ %{} 'CodeEntry (:doc "|Remove a closed session from PumilaDb")
          :code $ quote $ defn apply-disconnect (db sid)
            ApplyOutcome :db
              assoc db :sessions $ dissoc (:sessions db) sid
              , :dirty false
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn PumilaDb String Number (-> ApplyOutcome)
        'apply-session-remove-message $ %{} 'CodeEntry (:doc "|Dismiss a feedback message from session")
          :code $ quote $ defn apply-session-remove-message (db msg-id sid)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  empty-session sid
                next-sess $ assoc sess :messages $ dissoc (:messages sess) msg-id
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :examples $ []
          :schema $ quote $ Fn PumilaDb String Number (-> ApplyOutcome)
        'apply-user-log-in $ %{} 'CodeEntry
          :doc "|Authenticate session against stored user and calcit.std.pure/md5 digest"
          :code $ quote $ defn apply-user-log-in (db username password sid op-id)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  empty-session sid
                found $ find-user-by-name (:users db) username
                next-sess $ match found
                  (:some user)
                    if
                      &= (std-pure/md5 password) (:password user)
                      assoc sess :user-id $ Some $ :id user
                      let
                          msg $ MessageRecord :id op-id :text $ &str:concat "|Wrong password for " username
                        assoc sess :messages $ assoc (:messages sess) op-id msg
                  (:none)
                    let
                        msg $ MessageRecord :id op-id :text $ &str:concat "|No user named: " username
                      assoc sess :messages $ assoc (:messages sess) op-id msg
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :examples $ []
          :schema $ quote $ Fn PumilaDb String String Number String (-> ApplyOutcome)
        'apply-user-log-out $ %{} 'CodeEntry (:doc "|Clear authenticated user on session")
          :code $ quote $ defn apply-user-log-out (db sid)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  empty-session sid
                next-sess $ assoc sess :user-id None
              ApplyOutcome :db
                assoc db :sessions $ assoc (:sessions db) sid next-sess
                , :dirty false
          :examples $ []
          :schema $ quote $ Fn PumilaDb Number (-> ApplyOutcome)
        'apply-user-sign-up $ %{} 'CodeEntry
          :doc "|Register a new user with calcit.std.pure/md5 digest or emit duplicate-name message"
          :code $ quote $ defn apply-user-sign-up (db username password sid op-id)
            let
                sess $ .unwrap-or
                  &map:get (:sessions db) sid
                  empty-session sid
                found $ find-user-by-name (:users db) username
              match found
                (:some _)
                  let
                      msg $ MessageRecord :id op-id :text $ &str:concat "|Name is taken: " username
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
          :examples $ []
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
                      empty-session sid
                    next-sess $ assoc sess :router router
                  ApplyOutcome :db
                    assoc db :sessions $ assoc (:sessions db) sid next-sess
                    , :dirty false
              (:emotion/create-one draft) (apply-emotion-create db draft sid op-id)
              (:emotion/remove-one eid) (apply-emotion-remove db eid sid)
              (:mood/create-one draft) (apply-mood-create db draft sid op-id op-time)
              (:mood/remove-one mid) (apply-mood-remove db mid sid)
          :examples $ []
          :schema $ quote $ Fn PumilaDb WireOp Number String Number (-> ApplyOutcome)
        'apply-wire-op-db $ %{} 'CodeEntry
          :doc "|Pure PumilaDb reducer adapter compatible with cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defn apply-wire-op-db (db op sid op-id op-time)
            :db $ apply-wire-op db op sid op-id op-time
          :examples $ []
          :schema $ quote $ Fn PumilaDb WireOp Number String Number (-> PumilaDb)
        'cat $ %{} 'CodeEntry (:doc "|Concatenate a list of strings")
          :code $ quote $ defn cat (xs)
            foldl xs | $ fn (acc s) (&str:concat acc s)
          :examples $ []
          :schema $ quote $ Fn (List String) (-> String)
        'default-router $ %{} 'CodeEntry
          :doc "|Default initial router state matching schema/session"
          :code $ quote $ defn default-router () (RouterState :name :home :data None :title None)
          :examples $ []
          :schema $ quote $ Fn (-> RouterState)
        'diff-client-twig $ %{} 'CodeEntry
          :doc "|Diff previous TwigVal option against next TwigVal using recollect.edn-diff"
          :code $ quote $ defn diff-client-twig (prev? next-twig)
            let
                changes $ match prev?
                  (:none)
                    [] $ edn-diff/TwigChange :replace next-twig
                  (:some prev) (edn-diff/diff-twig-val prev next-twig)
              if
                &= 0 $ &list:count changes
                , None $ Some $ edn-diff/format-patch-frame changes
          :examples $ []
          :schema $ quote $ Fn (Option edn-diff/TwigVal) edn-diff/TwigVal
            -> $ Option String
          :tests $ [] $ %{} 'TestEntry (:name |compat-with-apply-server-patch)
            :code $ quote $ let
                db0 $ empty-db
                c1 $ apply-connect db0 1
                db1 $ :db c1
                signup-wire $ format-cirru-edn $ :: :user/sign-up ([] |alice |123456)
                op1 $ .unwrap $ parse-wire-op signup-wire
                s1 $ apply-wire-op db1 op1 1 |u1 100
                db2 $ :db s1
                emo-wire $ format-cirru-edn $ :: :emotion/create-one
                  {} (:text |Calm) (:score |8) (:color |#44aa88)
                op2 $ .unwrap $ parse-wire-op emo-wire
                s2 $ apply-wire-op db2 op2 1 |e1 101
                db3 $ :db s2
                mood-wire $ format-cirru-edn $ :: :mood/create-one
                  {} (:emotion-id |e1) (:text |Morning)
                op3 $ .unwrap $ parse-wire-op mood-wire
                s3 $ apply-wire-op db3 op3 1 |m1 102
                db4 $ :db s3
                v1 $ project-client-twig db2
                  .unwrap $ &map:get (:sessions db2) 1
                  , 1 100
                v2 $ project-client-twig db4
                  .unwrap $ &map:get (:sessions db4) 1
                  , 3 102
                patch1 $ .unwrap $ diff-client-twig None v1
                patch2 $ .unwrap $ diff-client-twig (Some v1) v2
                parsed-p1 $ parse-cirru-edn patch1
                parsed-p2 $ parse-cirru-edn patch2
                changes1 $ recollect.schema/decode-changes $ .unwrap (nth parsed-p1 1)
                changes2 $ recollect.schema/decode-changes $ .unwrap (nth parsed-p2 1)
                store1 $ .unwrap $ app.schema/apply-server-patch None changes1
                store2 $ .unwrap $ app.schema/apply-server-patch (Some store1) changes2
                snap $ fmt-db-snapshot db4
                restored $ .unwrap $ parse-db-snapshot snap
              assert= (Some true) (get store2 :logged-in?)
              assert= (Result :ok |alice)
                get-in store2 $ [] :user :name
              assert= (Result :ok 8)
                get-in store2 $ [] :router :data :emotions |e1 :score
              assert= (Result :ok |Morning)
                get-in store2 $ [] :router :data :moods |m1 :text
              assert= (Some true)
                .map
                  &map:get (:users restored) |u1
                  fn (u)
                    = (:password u) (std-pure/md5 |123456)
            :tags $ #{} :unit
        'empty-db $ %{} 'CodeEntry (:doc "|Construct empty PumilaDb")
          :code $ quote $ defn empty-db ()
            PumilaDb :sessions ({}) :users $ {}
          :examples $ []
          :schema $ quote $ Fn (-> PumilaDb)
        'empty-session $ %{} 'CodeEntry
          :doc "|Construct fresh disconnected SessionRecord for sid"
          :code $ quote $ defn empty-session (sid)
            SessionRecord :id sid :user-id None :nickname None :router (default-router) :messages $ {}
          :examples $ []
          :schema $ quote $ Fn Number (-> SessionRecord)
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
          :examples $ []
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
                    &str:concat (join-spaces user-entries) "|)"
              &str:concat "|{} (:sessions ({})) (:users " $ &str:concat users-body "|)\n"
          :examples $ []
          :schema $ quote $ Fn PumilaDb (-> String)
        'fmt-emotion $ %{} 'CodeEntry (:doc "|Format EmotionRecord as plain {} Cirru EDN map")
          :code $ quote $ defn fmt-emotion (e)
            &str:concat "|({} (:id " $ &str:concat
              cirru/fmt-str $ :id e
              &str:concat "|) (:text " $ &str:concat
                cirru/fmt-str $ :text e
                &str:concat "|) (:score " $ &str:concat
                  cirru/fmt-num $ :score e
                  &str:concat "|) (:color " $ &str:concat
                    cirru/fmt-str $ :color e
                    , "|))"
          :examples $ []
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
                , "|({})" $ &str:concat "|({} " $ &str:concat (join-spaces entries) "|)"
          :examples $ []
          :schema $ quote $ Fn (Map String EmotionRecord) (-> String)
        'fmt-mood $ %{} 'CodeEntry (:doc "|Format MoodRecord as plain {} Cirru EDN map")
          :code $ quote $ defn fmt-mood (m)
            &str:concat "|({} (:id " $ &str:concat
              cirru/fmt-str $ :id m
              &str:concat "|) (:emotion-id " $ &str:concat
                cirru/fmt-opt-str $ :emotion-id m
                &str:concat "|) (:text " $ &str:concat
                  cirru/fmt-str $ :text m
                  &str:concat "|) (:time " $ &str:concat
                    cirru/fmt-num $ :time m
                    , "|))"
          :examples $ []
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
                , "|({})" $ &str:concat "|({} " $ &str:concat (join-spaces entries) "|)"
          :examples $ []
          :schema $ quote $ Fn (Map String MoodRecord) (-> String)
        'fmt-user-record $ %{} 'CodeEntry
          :doc "|Format UserRecord as plain {} Cirru EDN map for persistence"
          :code $ quote $ defn fmt-user-record (u)
            cat $ [] "|({} (:id "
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
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn (List MoodRecord) MoodRecord Number (List MoodRecord) Bool
            -> $ List MoodRecord
        'join-spaces $ %{} 'CodeEntry (:doc "|Join a list of strings with single spaces")
          :code $ quote $ defn join-spaces (xs)
            foldl xs | $ fn (acc s)
              if (&= acc |) s $ &str:concat acc $ &str:concat "| " s
          :examples $ []
          :schema $ quote $ Fn (List String) (-> String)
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
          :examples $ []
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
                          Result :ok $ CredentialsPair :username u :password p
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result CredentialsPair String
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
                      Result :ok $ RouterState :name rname :data rd :title rt
          :examples $ []
          :schema $ quote $ Fn cirru/EdnDoc Number
            -> $ Result RouterState String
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result WireOp String
        'parse-wire-op-doc $ %{} 'CodeEntry (:doc "|Decode parsed wire tuple into closed WireOp")
          :code $ quote $ defn parse-wire-op-doc (doc items tag)
            if
              &< (&list:count items) 2
              Result :err "|Wire operation tuple requires tag and payload"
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
          :examples $ []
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
                base-entries $ []
                  edn-diff/twig-entry-tag |logged-in? $ edn-diff/TwigVal :bool logged-in?
                  edn-diff/twig-entry-tag |session $ twig-session sess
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
                            twig-profile-map $ project-members (:sessions db) (:users db)
                          true $ edn-diff/TwigVal :map $ []
                        rview $ edn-diff/TwigVal :map $ []
                          edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ route-tag->str rname
                          edn-diff/twig-entry-tag |title $ twig-opt-str $ :title router
                          edn-diff/twig-entry-tag |data rdata
                        color $ std-pure/hex-color-from-seed $ &+ now-ms (&* reel-length 65793)
                      concat base-entries $ []
                        edn-diff/twig-entry-tag |user $ twig-user-view user
                        edn-diff/twig-entry-tag |router rview
                        edn-diff/twig-entry-tag |count $ edn-diff/TwigVal :number $ &map:count (:sessions db)
                        edn-diff/twig-entry-tag |color $ edn-diff/TwigVal :string color
              edn-diff/TwigVal :map all-entries
          :examples $ []
          :schema $ quote $ Fn PumilaDb SessionRecord Number Number (-> edn-diff/TwigVal)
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
          :examples $ []
          :schema $ quote $ Fn (Map Number SessionRecord) (Map String UserRecord)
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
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
          :examples $ []
          :schema $ quote $ Fn (Map String MoodRecord)
            -> $ Map String MoodRecord
        'twig-emotion $ %{} 'CodeEntry (:doc "|Encode EmotionRecord into TwigVal")
          :code $ quote $ defn twig-emotion (e)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id e
              edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text e
              edn-diff/twig-entry-tag |score $ edn-diff/TwigVal :number $ :score e
              edn-diff/twig-entry-tag |color $ edn-diff/TwigVal :string $ :color e
          :examples $ []
          :schema $ quote $ Fn EmotionRecord (-> edn-diff/TwigVal)
        'twig-emotion-map $ %{} 'CodeEntry (:doc "|Encode Map String EmotionRecord into TwigVal")
          :code $ quote $ defn twig-emotion-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k e)
                append acc $ edn-diff/twig-entry-str k $ twig-emotion e
          :examples $ []
          :schema $ quote $ Fn (Map String EmotionRecord) (-> edn-diff/TwigVal)
        'twig-message $ %{} 'CodeEntry (:doc "|Encode MessageRecord into TwigVal")
          :code $ quote $ defn twig-message (m)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id m
              edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text m
          :examples $ []
          :schema $ quote $ Fn MessageRecord (-> edn-diff/TwigVal)
        'twig-messages-map $ %{} 'CodeEntry (:doc "|Encode Map String MessageRecord into TwigVal")
          :code $ quote $ defn twig-messages-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k msg)
                append acc $ edn-diff/twig-entry-str k $ twig-message msg
          :examples $ []
          :schema $ quote $ Fn (Map String MessageRecord) (-> edn-diff/TwigVal)
        'twig-mood $ %{} 'CodeEntry (:doc "|Encode MoodRecord into TwigVal")
          :code $ quote $ defn twig-mood (m)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id m
              edn-diff/twig-entry-tag |emotion-id $ twig-opt-str $ :emotion-id m
              edn-diff/twig-entry-tag |text $ edn-diff/TwigVal :string $ :text m
              edn-diff/twig-entry-tag |time $ edn-diff/TwigVal :number $ :time m
          :examples $ []
          :schema $ quote $ Fn MoodRecord (-> edn-diff/TwigVal)
        'twig-mood-map $ %{} 'CodeEntry (:doc "|Encode Map String MoodRecord into TwigVal")
          :code $ quote $ defn twig-mood-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k mood)
                append acc $ edn-diff/twig-entry-str k $ twig-mood mood
          :examples $ []
          :schema $ quote $ Fn (Map String MoodRecord) (-> edn-diff/TwigVal)
        'twig-opt-str $ %{} 'CodeEntry (:doc "|Encode Option String into TwigVal")
          :code $ quote $ defn twig-opt-str (o)
            match o
              (:none) (edn-diff/TwigVal :nil)
              (:some s) (edn-diff/TwigVal :string s)
          :examples $ []
          :schema $ quote $ Fn (Option String) (-> edn-diff/TwigVal)
        'twig-profile-map $ %{} 'CodeEntry
          :doc "|Encode Map Number (Option String) profile map into TwigVal"
          :code $ quote $ defn twig-profile-map (m)
            edn-diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc sid uname?)
                append acc $ edn-diff/twig-entry-num sid $ twig-opt-str uname?
          :examples $ []
          :schema $ quote $ Fn
            Map Number $ Option String
            -> edn-diff/TwigVal
        'twig-router-state $ %{} 'CodeEntry (:doc "|Encode RouterState into TwigVal")
          :code $ quote $ defn twig-router-state (r)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :tag $ route-tag->str (:name r)
              edn-diff/twig-entry-tag |data $ twig-opt-str $ :data r
              edn-diff/twig-entry-tag |title $ twig-opt-str $ :title r
          :examples $ []
          :schema $ quote $ Fn RouterState (-> edn-diff/TwigVal)
        'twig-session $ %{} 'CodeEntry (:doc "|Encode SessionRecord into TwigVal")
          :code $ quote $ defn twig-session (s)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :number $ :id s
              edn-diff/twig-entry-tag |user-id $ twig-opt-str $ :user-id s
              edn-diff/twig-entry-tag |nickname $ twig-opt-str $ :nickname s
              edn-diff/twig-entry-tag |router $ twig-router-state $ :router s
              edn-diff/twig-entry-tag |messages $ twig-messages-map $ :messages s
          :examples $ []
          :schema $ quote $ Fn SessionRecord (-> edn-diff/TwigVal)
        'twig-user-view $ %{} 'CodeEntry
          :doc "|Encode UserRecord public projection (excluding password and moods) into TwigVal"
          :code $ quote $ defn twig-user-view (u)
            edn-diff/TwigVal :map $ []
              edn-diff/twig-entry-tag |id $ edn-diff/TwigVal :string $ :id u
              edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :string $ :name u
              edn-diff/twig-entry-tag |nickname $ edn-diff/TwigVal :string $ :nickname u
              edn-diff/twig-entry-tag |avatar $ twig-opt-str $ :avatar u
              edn-diff/twig-entry-tag |emotions $ twig-emotion-map $ :emotions u
          :examples $ []
          :schema $ quote $ Fn UserRecord (-> edn-diff/TwigVal)
      :ns $ %{} 'NsEntry
        :doc "|Closed-type domain model, ws-edn codec, and ecosystem-backed TwigVal projector for WASI"
        :code $ quote $ ns app.wasi-model
          :require (app.wasi-cirru :as cirru) (calcit.std.pure :as std-pure) (recollect.edn-diff :as edn-diff)
    'app.wasi-server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry
          :doc "|Per-session cached TwigVal projections for incremental diffing"
          :code $ quote $ defref *client-caches ({})
          :examples $ []
          :schema $ quote $ Ref (Map Number edn-diff/TwigVal)
        '*reel $ %{} 'CodeEntry
          :doc "|Closed typed Cumulo reel state driven by cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defref *reel
            assert-type
              reel/init-typed-reel $ model/empty-db
              reel/TypedReelState model/PumilaDb model/WireOp Number String
          :examples $ []
          :schema $ quote $ Ref (reel/TypedReelState model/PumilaDb model/WireOp Number String)
        'EngineError $ %{} 'CodeEntry
          :doc "|Closed Component boundary error enum in intentional non-alphabetical order"
          :code $ quote $ defenum EngineError (:invalid-wire String) (:invalid-snapshot String) (:unknown-op String)
          :examples $ []
          :schema $ quote EnumDef
        'OutboundFrame $ %{} 'CodeEntry
          :doc "|Outbound ws-edn patch frame addressed to a client session"
          :code $ quote $ defstruct OutboundFrame (:sid UInt32) (:payload String)
          :examples $ []
          :schema $ quote StructDef
        'StepResult $ %{} 'CodeEntry
          :doc "|Batch step outcome in intentional non-alphabetical field order"
          :code $ quote $ defstruct StepResult
            :frames $ List app.wasi-server/OutboundFrame
            :dirty Bool
            :reel-length UInt32
          :examples $ []
          :schema $ quote StructDef
        'SyncAcc $ %{} 'CodeEntry
          :doc "|Pure accumulator holding updated session TwigVal caches and outbound patch frames"
          :code $ quote $ defstruct SyncAcc
            :caches $ Map Number edn-diff/TwigVal
            :frames $ List OutboundFrame
          :examples $ []
          :schema $ quote StructDef
        'export-snapshot $ %{} 'CodeEntry
          :doc "|Serialize persisted user database to storage.cirru Cirru EDN"
          :code $ quote $ defwasm-export export-snapshot ()
            model/fmt-db-snapshot $ :db @*reel
          :examples $ []
          :schema $ quote $ Fn (-> String) (:features :state)
        'init-state $ %{} 'CodeEntry
          :doc "|Initialize or restore server state from storage.cirru Cirru EDN"
          :code $ quote $ defwasm-export init-state (snapshot-edn)
            match (model/parse-db-snapshot snapshot-edn)
              (:err msg)
                Result :err $ EngineError :invalid-snapshot msg
              (:ok next-db)
                do
                  reset! *reel $ assert-type (reel/init-typed-reel next-db) (reel/TypedReelState model/PumilaDb model/WireOp Number String)
                  reset! *client-caches $ {}
                  Result :ok &unit
          :examples $ []
          :schema $ quote $ Fn String
            -> $ Result Unit EngineError
            :features :state
        'main! $ %{} 'CodeEntry
          :doc "|Entry stub for native calcit check/test compatibility"
          :code $ quote $ defn main! () &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit)
        'on-connect $ %{} 'CodeEntry (:doc "|Handle a newly connected WebSocket session sid")
          :code $ quote $ defwasm-export on-connect (sid now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
                r @*reel
                outcome $ model/apply-connect (:db r) sid-num
                next-reel $ reel/TypedReelState :base (:base r) :db (:db outcome) :records (:records r) :merged? $ :merged? r
              reset! *reel next-reel
              let
                  frames $ sync-all-sessions! now-num
                Result :ok $ StepResult :frames frames :dirty false :reel-length $ to-u32
                  &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 UInt64
            -> $ Result StepResult EngineError
            :features :state
        'on-disconnect $ %{} 'CodeEntry
          :doc "|Handle WebSocket disconnect and notify interested sessions"
          :code $ quote $ defwasm-export on-disconnect (sid now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
                r @*reel
                outcome $ model/apply-disconnect (:db r) sid-num
                next-reel $ reel/TypedReelState :base (:base r) :db (:db outcome) :records (:records r) :merged? $ :merged? r
              reset! *reel next-reel
              swap! *client-caches dissoc sid-num
              let
                  frames $ sync-all-sessions! now-num
                Result :ok $ StepResult :frames frames :dirty false :reel-length $ to-u32
                  &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 UInt64
            -> $ Result StepResult EngineError
            :features :state
        'on-message $ %{} 'CodeEntry
          :doc "|Decode and apply one ws-edn client message via cumulo-reel.core/reel-reducer-pure"
          :code $ quote $ defwasm-export on-message (sid payload op-id now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
              match (model/parse-reel-op payload)
                (:err msg)
                  if
                    and
                      &>= (&str:count msg) 8
                      &= (&str:slice msg 0 8) "|Unknown "
                    Result :err $ EngineError :unknown-op msg
                    Result :err $ EngineError :invalid-wire msg
                (:ok action)
                  let
                      prev-reel @*reel
                      dirty $ model/reel-op-mutates-users? (:db prev-reel) action sid-num
                      next-reel $ reel/reel-reducer-pure prev-reel model/apply-wire-op-db action sid-num op-id now-num true
                    reset! *reel next-reel
                    let
                        frames $ sync-all-sessions! now-num
                      Result :ok $ StepResult :frames frames :dirty dirty :reel-length $ to-u32
                        &list:count $ :records next-reel
          :examples $ []
          :schema $ quote $ Fn UInt32 String String UInt64
            -> $ Result StepResult EngineError
            :features :state
          :tests $ [] $ %{} 'TestEntry (:name |multi-session-and-snapshot-restore)
            :code $ quote $ let
                _0 $ .unwrap $ init-state |
                r0 $ .unwrap $ on-connect (app.wasi-server/to-u32 1) (app.wasi-server/to-u64 100)
                _1 $ assert= 1 $ &list:count (:frames r0)
                r1 $ .unwrap $ on-message (app.wasi-server/to-u32 1)
                  format-cirru-edn $ :: :user/sign-up $ [] |alice |123456
                  , |u1 (app.wasi-server/to-u64 101)
                _2 $ assert= true $ :dirty r1
                _3 $ assert= 1 $ &+ (:reel-length r1) 0
                r2 $ .unwrap $ on-connect (app.wasi-server/to-u32 2) (app.wasi-server/to-u64 102)
                r3 $ .unwrap $ on-message (app.wasi-server/to-u32 2)
                  format-cirru-edn $ :: :user/log-in $ [] |alice |123456
                  , |op2 (app.wasi-server/to-u64 103)
                r4 $ .unwrap $ on-message (app.wasi-server/to-u32 1)
                  format-cirru-edn $ :: :emotion/create-one $ {} (:text |Calm) (:score 8) (:color |#44aa88)
                  , |e1 (app.wasi-server/to-u64 104)
                r5 $ .unwrap $ on-message (app.wasi-server/to-u32 1)
                  format-cirru-edn $ :: :mood/create-one $ {} (:emotion-id |e1) (:text |Sunny)
                  , |m1 (app.wasi-server/to-u64 105)
                frames5 $ :frames r5
                snap $ export-snapshot
                _4 $ assert= true $ .err? (init-state "|:: :bad (")
                _5 $ assert= true $ .err?
                  on-message (app.wasi-server/to-u32 1) "|:: :bogus/op nil" |bad $ app.wasi-server/to-u64 106
                _6 $ .unwrap $ init-state snap
                r6 $ .unwrap $ on-connect (app.wasi-server/to-u32 3) (app.wasi-server/to-u64 200)
                patch6 $ :payload $ &list:nth (:frames r6) 0
                parsed6 $ parse-cirru-edn patch6
                changes6 $ recollect.schema/decode-changes $ .unwrap (nth parsed6 1)
                store6 $ .unwrap $ app.schema/apply-server-patch None changes6
                r7 $ .unwrap $ on-message (app.wasi-server/to-u32 3)
                  format-cirru-edn $ :: :user/log-in $ [] |alice |123456
                  , |op3 (app.wasi-server/to-u64 201)
                patch7 $ :payload $ &list:nth (:frames r7) 0
                parsed7 $ parse-cirru-edn patch7
                changes7 $ recollect.schema/decode-changes $ .unwrap (nth parsed7 1)
                store7 $ .unwrap $ app.schema/apply-server-patch (Some store6) changes7
              assert= 2 $ &list:count frames5
              assert= (Some true) (get store7 :logged-in?)
              assert= (Result :ok |Calm)
                get-in store7 $ [] :router :data :emotions |e1 :text
              assert= (Result :ok |Sunny)
                get-in store7 $ [] :router :data :moods |m1 :text
            :tags $ #{} :unit
        'reload! $ %{} 'CodeEntry (:doc "|Reload hook stub")
          :code $ quote $ defn reload! () &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit)
        'sync-all-sessions! $ %{} 'CodeEntry
          :doc "|Compute incremental TwigVal patches for all active sessions"
          :code $ quote $ defn sync-all-sessions! (now-ms)
            let
                r @*reel
                db $ :db r
                rlen $ &list:count $ :records r
                caches @*client-caches
                init-acc $ SyncAcc :caches caches :frames $ []
                next-state $ &map:fold-kv (:sessions db) init-acc $ fn (acc sid sess)
                  let
                      next-view $ model/project-client-twig db sess rlen now-ms
                      prev? $ &map:get caches sid
                      patch? $ model/diff-client-twig prev? next-view
                    match patch?
                      (:none) acc
                      (:some payload)
                        let
                            next-caches $ assoc (:caches acc) sid next-view
                            next-frames $ append (:frames acc)
                              OutboundFrame :sid (to-u32 sid) :payload payload
                          SyncAcc :caches next-caches :frames next-frames
              reset! *client-caches $ :caches next-state
              :frames next-state
          :examples $ []
          :schema $ quote $ Fn Number
            -> $ List OutboundFrame
            :features :state
        'to-u32 $ %{} 'CodeEntry
          :doc "|Clamp runtime Number to UInt32 refinement for WIT boundary"
          :code $ quote $ defn to-u32 (n)
            match (number->uint32 n)
              (:ok v) v
              (:err _)
                .unwrap $ number->uint32 0
          :examples $ []
          :schema $ quote $ Fn Number (-> UInt32)
        'to-u64 $ %{} 'CodeEntry
          :doc "|Clamp runtime Number to UInt64 refinement for WIT boundary"
          :code $ quote $ defn to-u64 (n)
            match (number->uint64 n)
              (:ok v) v
              (:err _)
                .unwrap $ number->uint64 0
          :examples $ []
          :schema $ quote $ Fn Number (-> UInt64)
      :ns $ %{} 'NsEntry
        :doc "|WASI Component boundary server adapter for Pumila backed by cumulo-reel.core and recollect.edn-diff"
        :code $ quote $ ns app.wasi-server
          :require (app.wasi-model :as model) (cumulo-reel.core :as reel) (recollect.edn-diff :as edn-diff)
