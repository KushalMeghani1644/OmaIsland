import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.SystemTray
import Quickshell.Services.Notifications
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "ui"
import "BatteryModel.js" as BatteryModel
import "ClipboardModel.js" as ClipboardModel
import "ClipboardShortcut.js" as ClipboardShortcut
import "ConfirmModel.js" as ConfirmModel
import "LauncherModel.js" as LauncherModel
import "IslandMenus.js" as IslandMenus
import "Lyrics.js" as Lyrics
import "NotificationModel.js" as NotificationModel
import "Settings.js" as Settings
import "SystemModel.js" as SystemModel
import "IslandCore.js" as IslandCore
import "/usr/share/omarchy/shell/plugins/menu/MenuModel.js" as OmarchyMenuModel
Item { id: root; property var shell: null; property var manifest: null; property var settings: ({}); property var stringsObj: strings; readonly property date clockDate: clock.date; readonly property bool idle: takeover===""&&!expanded
  readonly property bool cardsHidden: settingsMenuOpen||trayMenuOpen||launcherOpen||terminalOpen; readonly property bool card0: takeover===""&&expanded&&!cardsHidden&&page===0
  readonly property bool card1: takeover===""&&expanded&&!cardsHidden&&page===1; readonly property bool card2: takeover===""&&expanded&&!cardsHidden&&page===2; readonly property bool card3: takeover===""&&expanded&&!cardsHidden&&page===3
  property var launcherInput: null; property var launcherList: null; property var trayMenuList: null; property var terminalFocus: null; property var wifiPasswordInput: null; property var wifiIdentityInput: null; property var clipboardInput: null; property var clipboardList: null; property var systemInput: null; property var systemList: null; property var storageList: null
  property var activePowerProfileProcRef: activePowerProfileProc; property var agentsProcRef: agentsProc; property var barWidgetsProcRef: barWidgetsProc; property var batteryStatusProcRef: batteryStatusProc
  property var batteryUsageFileRef: batteryUsageFile; property var chargeFillAnimRef: chargeFillAnim; property var chargePopAnimRef: chargePopAnim; property var clipboardHistoryFileRef: clipboardHistoryFile; property var clipboardBindProcRef: clipboardBindProc; property var clipboardProcRef: clipboardProc; property var clipboardTextProcRef: clipboardTextProc; property var clipboardOpenProcRef: clipboardOpenProc; property var systemProcRef: systemProc; property var systemRefreshDebounceRef: systemRefreshDebounce; property var storageProcRef: storageProc; property var clockHoldTimerRef: clockHoldTimer
  property var keyCatcherRef: keyCatcher; property var launcherFileDebounceRef: launcherFileDebounce; property var launcherKeybindingsProcRef: launcherKeybindingsProc; property var launcherMenuCatalogProcRef: launcherMenuCatalogProc
  property var launcherMenuGuardProcRef: launcherMenuGuardProc; property var launcherMenuLanguageProcRef: launcherMenuLanguageProc; property var launcherMenuProviderProcRef: launcherMenuProviderProc
  property var launcherSearchComponentRef: launcherSearchComponent; property var leaveTimerRef: leaveTimer; property var lyricNudgeTimerRef: lyricNudgeTimer; property var lyricsGetProcRef: lyricsGetProc
  property var lyricsSearchProcRef: lyricsSearchProc; property var panelFoldRef: panelFold; property var peekTimerRef: peekTimer; property var powerProfileRecheckRef: powerProfileRecheck; property var powerProfilesProcRef: powerProfilesProc
  property var restoreRetryRef: restoreRetry; property var setPowerProfileProcRef: setPowerProfileProc; property var settingsCacheRef: settingsCache; property var settingsMenuSwitchTimerRef: settingsMenuSwitchTimer
  property var statusProcRef: statusProc; property var statusRecheckRef: statusRecheck; property var sudoRecheckRef: sudoRecheck; property var takeTimerRef: takeTimer; property var terminalFocusPrimeTimerRef: terminalFocusPrimeTimer
  property var terminalProcRef: terminalProc; property var tipTimerRef: tipTimer; property var toastKillRef: toastKill; property var trayOpenerComponentRef: trayOpenerComponent; property var weatherProcRef: weatherProc
  property var wifiConnectProcRef: wifiConnectProc; property var wifiVerifyProcRef: wifiVerifyProc
  readonly property var coreEnv: ({Qt,Quickshell,Settings,IslandMenus,LauncherModel,Lyrics,SystemModel,BatteryModel,ClipboardModel,ClipboardShortcut,ConfirmModel,NotificationModel,Hyprland,NotificationUrgency,Commons,Bluetooth,Networking,UPower,Mpris,OmarchyMenuModel,WifiSecurityType,UPowerDeviceState,ListView})
  readonly property string pluginId: manifest&&manifest.id?manifest.id:"io.github.kushalmeghani1644.island"; property string omarchyPath: Quickshell.env("OMARCHY_PATH")||"/usr/share/omarchy"; readonly property string fetchScript: Qt.resolvedUrl("fetch.sh").toString().replace("file://","")
  readonly property string searchScript: Qt.resolvedUrl("search.sh").toString().replace("file://",""); readonly property string barWidgetScript: Qt.resolvedUrl("bar-widgets.sh").toString().replace("file://",""); readonly property string systemScript: Qt.resolvedUrl("system.sh").toString().replace("file://","")
  readonly property string homeDir: Quickshell.env("HOME")||""; readonly property int lyricsMaxBytes: 524288; readonly property int weatherMaxBytes: 65536; readonly property string stateDir: { var home=Quickshell.env("XDG_STATE_HOME");if(!home)home=Quickshell.env("HOME")+"/.local/state";return home }
  readonly property string settingsCachePath: stateDir+"/omarchy/oma-island-settings.json"; property var savedSettings: ({}); property bool savedSettingsReady: false; property var configEntry: null; property bool configReady: false
  readonly property string clipboardHistoryPath: root.stateDir+"/omarchy/clipboard-history.json"; readonly property string clipboardImageDir: root.stateDir+"/omarchy/clipboard-images"; readonly property int clipboardHistoryLimit: 500
  readonly property string notificationStateDir: root.stateDir+"/omarchy/notifications"
  property bool notifStoreReady: false; property bool notifLiveLoaded: false; property bool notifHistoryLoaded: false; property bool notifQuietLoaded: false
  property var notificationLiveEntries: []; property var notificationHistory: []; property var notificationUnsaved: ({}); property var notificationLiveMap: ({}); property var notificationOrder: []; property var notificationDeadlines: ({})
  property int notificationLiveCount: 0; property int notificationKeySeed: 0; property bool notificationDnd: false
  property var notificationInput: null; property var notificationMenuList: null; property string notificationQuery: ""; property var notificationExpanded: []; property string notificationHoverGroup: ""; property string notificationSuppressedHoverGroup: ""
  property var notifLiveFileRef: notifLiveFile; property var notifHistoryFileRef: notifHistoryFile; property var notifQuietFileRef: notifQuietFile; property var notifSaveTimerRef: notifSaveTimer; property var notifExpireTimerRef: notifExpireTimer
  signal notificationDeleteBurst(string key)
  signal notificationClearBurst()
  function notificationCopyRow(row) { var out={}; for(var k in row) out[k]=row[k]; return out }
  function notificationTimeText(ts) { var n=Number(ts)||0; if(n<=0)return ""; var d=new Date(n*1000); if(isNaN(d.getTime()))return ""; var now=new Date(); var same=d.getFullYear()===now.getFullYear()&&d.getMonth()===now.getMonth()&&d.getDate()===now.getDate(); return Qt.formatDateTime(d,same?"HH:mm":"d MMM HH:mm") }
  readonly property var notificationLiveRows: { var order=(root.notificationOrder||[]).slice().reverse(); var map=root.notificationLiveMap||{}; var tokens=NotificationModel.queryTokens(root.notificationQuery); var out=[];
    for(var i=0;i<order.length;i++){ var entry=map[order[i]]; if(!entry||!entry.row)continue; if(!NotificationModel.rowMatches(entry.row,tokens))continue; var row=root.notificationCopyRow(entry.row);
      row.live=true; row.key=String(entry.row.key||order[i]); row.deeds=root.notificationRowDeeds(entry.row,entry.actions||[]); row.timeText=root.notificationTimeText(entry.row.ts); out.push(row) } return out }
  readonly property var notificationHistoryGroups: {
    var groups=NotificationModel.groupRows(root.notificationHistory||[],{query:root.notificationQuery});
    for(var i=0;i<groups.length;i++){
      var g=groups[i]; var rows=[];
      for(var j=0;j<g.rows.length;j++){ var row=root.notificationCopyRow(g.rows[j]); row.deeds=root.notificationRowDeeds(row,[]); row.timeText=root.notificationTimeText(row.ts); row.closedText=root.notificationTimeText(row.closed_ts); rows.push(row) }
      g.displayRows=rows
    }
    return groups
  }
  readonly property string notificationMenuStatus: { if(!root.notifLiveLoaded||!root.notifHistoryLoaded)return strings.t("notifications.loading"); var q=root.notificationQuery.trim();
    if(q!==""){ var matches=(root.notificationLiveRows||[]).length; var groups=root.notificationHistoryGroups||[]; for(var i=0;i<groups.length;i++)matches+=Number(groups[i].count)||0; return strings.tn("notifications.matches",matches).arg(Commons.I18n.formatNumber(matches)) }
    var hist=(root.notificationHistory||[]).length; var live=root.notificationLiveCount||0; if(hist===0&&live===0)return strings.t("notifications.none"); var status=strings.tn("notifications.entries",hist).arg(Commons.I18n.formatNumber(hist));
    if(live>0)status=strings.t("notifications.active").arg(Commons.I18n.formatNumber(live))+" · "+status; return status }
  readonly property string notificationEmptyText: { if(!root.notifLiveLoaded||!root.notifHistoryLoaded)return strings.t("notifications.loading"); var q=root.notificationQuery.trim(); if(q!=="")return strings.t("notifications.noMatches").arg(q); return strings.t("notifications.empty") }
  property int restoreAttempts: 0; onShellChanged: { if(shell)root.reconcileSettings() }
  FileView { id: configFile; path: (Quickshell.env("XDG_CONFIG_HOME")||Quickshell.env("HOME")+"/.config")+"/omarchy/shell.json"; watchChanges: true; onFileChanged: reload(); onLoaded: { try{var cfg=JSON.parse(text());var list=cfg&&Array.isArray(cfg.plugins)?cfg.plugins:[];var entry=null;for(var i=0;i<list.length;i++)if(list[i]&&list[i].id===root.pluginId){entry=list[i];
    break}root.configEntry=entry;root.configReady=true;root.reconcileSettings();var ids={};var zones=[];root.weatherUnit="";var layout=cfg&&cfg.bar&&cfg.bar.layout?cfg.bar.layout:null;
    if(layout)for(var section in layout){var entries=layout[section];if(!Array.isArray(entries))continue;for(var j=0;j<entries.length;j++){var barEntry=entries[j];var eid=barEntry&&typeof barEntry==="object"?barEntry.id:barEntry;
    if(typeof eid==="string"&&eid!=="")ids[eid]=true;if(eid==="omarchy.weather"&&barEntry&&typeof barEntry==="object")root.weatherUnit=String(barEntry.unit||"");if(eid==="omarchy.elsewhen"&&barEntry&&Array.isArray(barEntry.cities))for(var k=0;
    k<barEntry.cities.length&&zones.length<6;k++){var city=barEntry.cities[k];if(!city||typeof city.zone!=="string"||city.zone==="")continue;if(!/^[A-Za-z0-9_+\-\/]+$/.test(city.zone))continue;
    zones.push({label:String(city.name||city.zone.split("/").pop()),tz:city.zone})}}}root.barWidgetIds=ids;root.barClockZones=zones;root.refreshBarWidgets()}catch(e){} } }
  FileView { id: settingsCache; path: root.settingsCachePath; watchChanges: true; atomicWrites: true; printErrors: false; onFileChanged: reload(); onLoaded: { var parsed=null;if(text().trim()){try{parsed=JSON.parse(text())}catch(e){parsed=null}}root.savedSettings=Settings.isRecord(parsed)?parsed:{};root.savedSettingsReady=true;root.reconcileSettings() }
    onLoadFailed: function(error){root.savedSettings={};root.savedSettingsReady=true;root.reconcileSettings()}; onSaveFailed: function(error){console.warn("OmaIsland: cannot save its settings cache:",FileViewError.toString(error))} }
  FileView { id: clipboardHistoryFile; path: root.clipboardHistoryPath; watchChanges: true; atomicWrites: true; printErrors: false; onFileChanged: reload(); onLoaded: root.acceptClipboardHistory(text(),false); onLoadFailed: root.acceptClipboardHistory("[]",true)
    onSaveFailed: function(error){console.warn("OmaIsland: cannot save clipboard history:",FileViewError.toString(error))} }
  FileView { id: notifLiveFile; path: root.notifStoreReady?root.notificationStateDir+"/live.json":""; atomicWrites: true; printErrors: false; onLoaded: root.acceptNotificationLive(text()); onLoadFailed: root.acceptNotificationLive("")
    onSaveFailed: function(error){console.warn("OmaIsland: cannot save live notifications:",FileViewError.toString(error))} }
  FileView { id: notifHistoryFile; path: root.notifStoreReady?root.notificationStateDir+"/history.json":""; atomicWrites: true; printErrors: false; onLoaded: root.acceptNotificationHistory(text()); onLoadFailed: root.acceptNotificationHistory("")
    onSaveFailed: function(error){console.warn("OmaIsland: cannot save notification history:",FileViewError.toString(error))} }
  FileView { id: notifQuietFile; path: root.notifStoreReady?root.notificationStateDir+"/quiet.json":""; atomicWrites: true; printErrors: false; onLoaded: root.acceptNotificationQuiet(text()); onLoadFailed: root.acceptNotificationQuiet("")
    onSaveFailed: function(error){console.warn("OmaIsland: cannot save notification quiet state:",FileViewError.toString(error))} }
  Process { id: notifStorePrepare; running: true; command: ["bash","-c","umask 077\ndir=$1\nmkdir -p -- \"$dir\" && chmod 700 -- \"$dir\" || exit 1\nfor name in live.json history.json quiet.json; do\n  file=$dir/$name\n  if [[ -L $file ]]; then rm -f -- \"$file\"; fi\n  if [[ -f $file ]]; then chmod 600 -- \"$file\"; elif [[ ! -e $file ]]; then : >\"$file\"; fi\ndone\n","notif-state-prepare",root.notificationStateDir]
    onExited: function(code){ root.notifyStorePrepared(code) } }
  Timer { id: notifSaveTimer; interval: 250; repeat: false; onTriggered: root.flushNotificationStore(false) }
  Timer { id: notifExpireTimer; interval: 250; repeat: true; running: false; onTriggered: root.expireNotificationsDue() }
  NotificationServer { id: notificationServer; keepOnReload: false; actionsSupported: true; imageSupported: true; bodyMarkupSupported: true; bodyHyperlinksSupported: true; persistenceSupported: true
    onNotification: function(notification){ root.handleNotification(notification) } }
  Timer { id: restoreRetry; interval: 500; repeat: false; onTriggered: root.reconcileSettings() }
  Binding { target: App; property: "glass"; value: root.liquidGlassActive }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  readonly property color fg: Theme.fg; readonly property color dim: Theme.dim; readonly property color accent: Theme.accent; readonly property color urgent: Theme.urgent; readonly property color orange: Theme.orange
  readonly property color green: Theme.green; readonly property color yellow: Theme.yellow; readonly property color red: Theme.red; property real dragOpacity: -1
  readonly property bool liquidGlassEnabled: Settings.liquidGlassEnabled(settings); readonly property bool liquidGlassActive: liquidGlassEnabled
  readonly property real bodyOpacity: Settings.bodyOpacity(settings,dragOpacity,liquidGlassEnabled); readonly property color bodyColor: Qt.rgba(0,0,0,bodyOpacity)
  readonly property color surfaceColor: terminalOpen||(launcherOpen&&!liquidGlassActive)?Qt.rgba(0,0,0,1):bodyColor; readonly property color chip: Qt.rgba(fg.r,fg.g,fg.b,.12); readonly property var player: pickPlayer()
  // Neutral modern dark-glass tint inspired by liquidglass.onemorethink.dev:
  // keeps white ink razor-legible over bright pages while letting refracted
  // screen colors glow vividly through the glass.
  readonly property color glassTint: Qt.rgba(0.055,0.062,0.078,1)
  readonly property real glassTintAlpha: launcherOpen||terminalOpen?Math.max(.74,Math.min(.88,bodyOpacity*.86)):(expanded?.20:.16)
  readonly property bool hasMedia: player!==null&&(player.trackTitle||player.trackArtist); readonly property bool playing: player!==null&&player.isPlaying; property real pos: 0; property real len: 0; property bool posFallback: false
  property double fallbackBase: 0; property double fallbackAnchor: 0; property string clockTrack: ""; property bool clockHold: false; Timer { id: clockHoldTimer; interval: 400; onTriggered: { root.clockHold=false;root.syncPosition() } }
  Timer { interval: 250; repeat: true; running: root.expanded&&root.hasMedia&&root.page===0; triggeredOnStart: true; onTriggered: root.tickPosition() }
  Timer { interval: 50; repeat: true; running: root.expanded&&root.hasMedia&&root.page===root.lyricsPage; triggeredOnStart: true; onTriggered: root.tickPosition() }
  readonly property bool lyricsEnabled: Settings.lyricsEnabled(settings); readonly property string lyricsUA: "OmaIsland/"+(manifest&&manifest.version?manifest.version:"1.20.1")+" (+https://github.com/KushalMeghani1644/OmaIsland)"
  property var lyrics: null; property var lyricsCache: ({}); property var lyricsCacheOrder: []; property int lyricsSerial: 0; property int lyricsStep: 0; property var lyricsQueue: []; property var lyricsWanted: null
  property string lyricsQueryKey: ""; property real lyricOffset: 0; property string lyricNudge: ""; readonly property int lyricsPage: 3; readonly property int pageCount: lyricsEnabled?4:3
  readonly property bool hasSyncedLines: !!lyrics&&lyrics.lines.length>0; readonly property bool hasPlainLines: !!lyrics&&lyrics.plain!==""; readonly property real lyricPosition: pos+lyricOffset+.12
  readonly property int lyricIndex: hasSyncedLines?Lyrics.activeLine(lyrics.lines,lyricPosition):-1; onLyricsEnabledChanged: { if(page>pageCount-1)page=0;if(lyricsEnabled)lyricsDebounce.restart();else{lyrics=null;lyricsSerial++;lyricsQueue=[];lyricsDebounce.stop();lyricsGetProc.running=false;lyricsSearchProc.running=false} }
  onLenChanged: { if(lyricsEnabled&&lyrics&&lyrics.empty&&len>0&&hasMedia)lyricsDebounce.restart() }
  Timer { id: lyricsDebounce; interval: 800; onTriggered: root.fetchLyrics() }
  Timer { id: lyricNudgeTimer; interval: 1800; onTriggered: root.lyricNudge="" }
  Process { id: lyricsGetProc; property int mySerial: -1; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.handleGetLyrics(text) } }
  Process { id: lyricsSearchProc; property int mySerial: -1; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.handleSearchLyrics(text) } }
  Process { id: terminalProc; command: [root.terminalRunner]; workingDirectory: root.homeDir; stdinEnabled: true; stdout: SplitParser {
      onRead: function(line){root.handleTerminalMessage(line)} }
    stderr: SplitParser {
      onRead: function(line){var message=String(line||"");if(message==="")return;root.terminalError=message.slice(0,500);console.warn("OmaIsland terminal renderer:",message)} }
    onStarted: { root.terminalProcReady=true;root.terminalError="";root.terminalSend({type:"init",columns:root.terminalColumns,rows:root.terminalRows,palette:root.terminalPalette(),clipboardWrites:root.terminalClipboardWritesEnabled}
    );Qt.callLater(function(){root.terminalResize()});Qt.callLater(function(){root.terminalFlush()}) }
    onExited: function(code,status){root.terminalProcReady=false;root.terminalRunning=false;root.terminalBackgroundCount=0;root.terminalBackgroundAlive=false;root.terminalBackgroundRunning=false;root.terminalBackgroundCommands=[];root.terminalCursor=null;root.terminalStatus=root.terminalOpen?"renderer stopped":"hidden";if(root.terminalOpen&&code!==0)root.terminalError="Terminal renderer exited; reopen to retry."} }
  Process { id: clipboardProc; command: ["wl-paste","-n"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.terminalSend({type:"paste",text}) } }
  Process { id: clipboardBindProc; command: ["hyprctl","-j","binds"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applyClipboardShortcutBinding(text) }
    onExited: { if(root.clipboardBindPending){root.clipboardBindPending=false;root.syncClipboardShortcut()} } }
  Process { id: clipboardTextProc; property string payload: ""; property string action: "copy"
    stdinEnabled: false
    onStarted: { if(stdinEnabled){write(payload);payload="";stdinEnabled=false} }
    onExited: function(exitCode){if(exitCode!==0)console.warn("OmaIsland: clipboard "+action+" failed") } }
  Process { id: clipboardOpenProc; property string payload: ""
    stdinEnabled: false
    onStarted: { if(stdinEnabled){write(payload);payload="";stdinEnabled=false} }
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.openClipboardFile(text) }
    onExited: function(exitCode){if(exitCode!==0)console.warn("OmaIsland: cannot write clipboard text to open in the editor") } }
  Component.onDestruction: { root.flushNotificationStore(true);if(notifStorePrepare.running)notifStorePrepare.running=false;if(terminalProc.running)terminalProc.running=false;if(clipboardProc.running)clipboardProc.running=false;if(clipboardBindProc.running)clipboardBindProc.running=false;if(clipboardTextProc.running)clipboardTextProc.running=false;if(clipboardOpenProc.running)clipboardOpenProc.running=false }
  property string takeover: ""; property string tIcon: ""; property string tGlyph: ""; property string tImage: ""; property string tBodyRich: ""; property string tAppName: ""; property string tTitle: ""; property string tBody: ""; property var notificationActions: []; property real tValue: 0; property bool tHasAction: false
  property bool keepToast: false; property bool hovered: false; property bool peek: false; property bool forcedOpen: false; property bool settingsMenuOpen: false; property string settingsFocus: "battery"
  property string pendingSettingsFocus: "battery"; property bool menuSwitching: false; readonly property var menuSections: ["battery","wifi","bluetooth","weather","clocks","agents","clipboard","system","storage","notifications","timer"]; property bool pendingLyricsPage: false
  property var clipboardHistory: []; property bool clipboardHistoryLoaded: false; property var clipboardTombstones: ({}); property string clipboardQuery: ""; property int clipboardSelected: 0
  property var systemSnapshot: null; property var systemPrevSnapshot: null; property var systemProcesses: []; property int systemSelectedPid: -1; property string systemQuery: ""; property string systemSort: "cpu"; property bool systemAppsOnly: false; property bool systemPaused: false; property bool systemLoading: false; property string systemError: ""; property int systemParentPid: 0; property double systemUpdatedAt: 0; property real tempNow: -1; property string tempLabel: ""; property var loadNow: [0,0,0]
  property var storageSnapshot: null; property var storageMounts: []; property int storageSelected: 0; property bool storageLoading: false; property string storageError: ""; property double storageUpdatedAt: 0
  property bool confirmOpen: false; property int confirmSelected: 1; property string confirmKind: ""; property string confirmTitle: ""; property string confirmBody: ""; property string confirmLabel: ""; property string confirmCancelLabel: ""; property string confirmIcon: ""; property bool confirmDanger: true; property var confirmPayload: ({})
  property var confirmFocus: null; readonly property bool clipboardConfirmOpen: root.confirmOpen; readonly property bool clipboardClearConfirmOpen: root.confirmOpen&&root.confirmKind==="clipboardClear"; readonly property int clipboardClearConfirmSelected: root.confirmSelected; property double clipboardLayerOpenedAt: 0; property bool clipboardBindPending: false
  property bool settingsContextOpen: false; property string settingsContextKind: ""; property var settingsContextRow: null; property real settingsContextX: 0; property real settingsContextY: 0; property bool wifiPromptOpen: false
  // Set while an interactive control (slider, toggle, tab bar) owns the
  // pointer so the pill-level page swipe never steals its drag.
  property bool controlDragging: false
  property string wifiPromptSsid: ""; property string wifiPromptPassword: ""; property string wifiPromptIdentity: ""; property bool wifiPromptEnterprise: false; property bool wifiPromptBusy: false; property string wifiPromptError: ""
  property int page: 0; property bool controlsMoreOpen: false; property bool systemMoreOpen: false; property bool terminalOpen: false; property var terminalRowsHtml: []; property var terminalRowsBackground: []; property var terminalMenu: null; property var terminalMenuLast: null; property bool terminalDimmed: false
  property int terminalColumns: 80; property int terminalRows: 24; property var terminalCursor: null; property string terminalStatus: "ready"; property bool terminalRunning: false; property int terminalBackgroundCount: 0
  property bool terminalConfirm: false; property bool terminalApplicationCursor: false; property bool terminalBackgroundAlive: false; property bool terminalBackgroundRunning: false; property var terminalBackgroundCommands: []; Timer {
    id: terminalFocusPrimeTimer; interval: 75; onTriggered: { if(root.terminalOpen&&terminalFocus)terminalFocus.forceActiveFocus() } }
  property bool terminalProcReady: false; property var terminalPendingMessages: []; property string terminalError: ""; readonly property bool terminalClipboardWritesEnabled: Settings.terminalClipboardWritesEnabled(settings)
  onTerminalClipboardWritesEnabledChanged: { if(root.terminalProcReady)root.terminalSend({type:"settings",clipboardWrites:root.terminalClipboardWritesEnabled}) }
  property bool launcherOpen: false; property string launcherQuery: ""; property int launcherIndex: 0; property bool launcherSearching: false; property var launcherFileResults: []; property var launcherCommands: []
  property bool launcherCommandsLoaded: false; property var launcherMenuBaseItems: []; property var launcherMenuExtensionItems: []; property bool launcherMenuBaseLoaded: false; property bool launcherMenuExtensionLoaded: false
  property bool launcherMenuLanguageLoaded: false; property bool launcherMenuCatalogLoaded: false; property string launcherMenuLanguage: "en"; property var launcherMenuCatalog: ({}); property bool launcherMenuLoaded: false
  property bool launcherMenuView: false; property string launcherMenuMode: "menu"; property string launcherMenuActive: "root"; property var launcherMenuStack: []; property var launcherMenuItemsById: ({})
  property var launcherMenuItemOrder: []; property var launcherMenuWhen: ({}); property var launcherMenuChecked: ({}); property var launcherMenuDisabled: ({}); property bool launcherMenuGuardsReady: false
  property bool launcherMenuGuardsPending: false; property bool launcherMenuAltHeld: false; property var launcherMenuProvidersLoaded: ({}); property var launcherMenuProviderQueue: []; property var launcherKeybindings: []
  property bool launcherKeybindingsLoaded: false; property var launcherSearchProc: null; property int launcherSearchSerial: 0; readonly property real launcherWidth: root.launcherMenuView?520:640
  readonly property real launcherHeight: root.launcherMenuView?500:420; readonly property real terminalWidth: 680; readonly property real terminalHeight: 430; readonly property real terminalHeaderHeight: 58
  readonly property real terminalFooterHeight: 24; readonly property real terminalMargin: 12; readonly property real terminalBodyWidth: terminalWidth-2*terminalMargin
  readonly property real terminalBodyHeight: terminalHeight-terminalHeaderHeight-terminalFooterHeight-terminalMargin; readonly property int terminalFontSize: Style.font.body; FontMetrics {
    id: terminalFontMetrics; font.family: Style.font.family; font.pixelSize: root.terminalFontSize }
  readonly property real terminalCellW: terminalFontMetrics.averageCharacterWidth>0?terminalFontMetrics.averageCharacterWidth:7.2; readonly property real terminalCellH: terminalFontMetrics.height>0?terminalFontMetrics.height:15
  readonly property string terminalRunner: decodeURIComponent(Qt.resolvedUrl("quick-terminal/run.sh").toString().replace("file://",""))
  readonly property bool expanded: !menuSwitching&&(hovered||peek||forcedOpen||settingsMenuOpen||trayMenuOpen||wifiPromptOpen||launcherOpen||terminalOpen||confirmOpen); Timer { id: forcedTimer; interval: 3e4; onTriggered: root.forcedOpen=false }
  Timer { id: settingsMenuSwitchTimer; interval: 350; onTriggered: { root.settingsFocus=root.pendingSettingsFocus;root.menuSwitching=false;if(root.pendingLyricsPage){root.pendingLyricsPage=false;root.page=root.lyricsPage;root.forcedOpen=true}else{root.settingsMenuOpen=true} } }
  onForcedOpenChanged: { if(forcedOpen){forcedTimer.restart();leaveTimer.stop()} }
  Timer { id: takeTimer; onTriggered: root.finishTakeover() }
  Timer { id: peekTimer; interval: 3e3; onTriggered: root.peek=false }
  Timer { id: leaveTimer; interval: root.settingsMenuOpen||root.trayMenuOpen?700:root.expanded?500:250; onTriggered: { if(root.confirmOpen)return;if(root.wifiPromptOpen&&root.wifiPromptBusy)return;root.hovered=false;root.forcedOpen=false;if(root.settingsMenuOpen)root.closeSettingsMenu();if(root.trayMenuOpen)root.closeTrayMenu() } }
  Process { id: cursorPosProc; command: ["hyprctl","-j","cursorpos"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { if(!root.hovered)return;var px=NaN,py=NaN;try{var p=JSON.parse(text);px=Number(p.x);py=Number(p.y)}catch(e){return}if(!isFinite(px)||!isFinite(py)||!win.screen||win.width<=0)return;
      var originX=win.screen.x+(win.screen.width-win.width)/2;var originY=win.screen.y;var inside=px>=originX+hitZone.x&&px<=originX+hitZone.x+hitZone.width&&py>=originY+hitZone.y&&py<=originY+hitZone.y+hitZone.height;
      if(inside)leaveTimer.stop();else if(!leaveTimer.running)leaveTimer.start() } } }
  Timer { id: cursorPosWatch; interval: 500; repeat: true; running: root.hovered&&root.autoHide; onTriggered: { if(!cursorPosProc.running)cursorPosProc.running=true } }
  property string lastTrack: ""; readonly property string trackKey: hasMedia?player.trackTitle+"|"+player.trackArtist:""; onTrackKeyChanged: { if(trackKey!==""&&trackKey!==lastTrack&&playing)peekPop(3e3);lastTrack=trackKey;lyricOffset=0;lyricNudge="";anchorPosition(0);syncPosition();if(!lyricsEnabled)return;if(trackKey===""){
  lyrics=null;return}var info=root.lyricsInfo();var cached=root.cachedLyrics(info);if(cached){lyricsDebounce.stop();lyrics=cached}else{lyrics=null;lyricsDebounce.restart()} }
  function notificationRowIconSource(row) {
    if(!row)return "";
    var image=String(row.image||"");
    if(image!==""){ if(/^image:\/\/qsimage\/[0-9]+\/[0-9]+$/.test(image))return image; var local=NotificationModel.localImageUrl(image); if(local!=="")return local }
    var icon=BatteryModel.safeIconName(row.appIcon);
    return icon?Quickshell.iconPath(icon,true):""
  }
  readonly property string notificationIconSource: root.notificationRowIconSource({image:root.tImage,appIcon:root.tIcon})
  Timer { id: toastKill; interval: 60 }
  readonly property var sink: Pipewire.defaultAudioSink; PwObjectTracker { objects: root.sink?[root.sink]:[] }
  readonly property real vol: sink&&sink.audio?sink.audio.volume:-1; readonly property bool muted: sink&&sink.audio?sink.audio.muted:false; readonly property var source: Pipewire.defaultAudioSource; PwObjectTracker {
    objects: root.source?[root.source]:[] }
  readonly property real micVol: source&&source.audio?source.audio.volume:-1; readonly property bool micMuted: source&&source.audio?source.audio.muted:false; property bool volReady: false; Timer {
    interval: 1500; running: true; onTriggered: root.volReady=true }
  onVolChanged: { if(volReady&&vol>=0)showVolume() }
  onMutedChanged: { if(volReady)showVolume() }
  property string backlightPath: ""; property real brightMax: 1; property real lastBright: -1; property real brightVal: 0; Process { running: true; command: ["sh","-c","ls -d /sys/class/backlight/* 2>/dev/null | head -1"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.backlightPath=text.trim() } }
  readonly property bool brightnessAvailable: backlightPath!==""; FileView { path: root.backlightPath===""?"":root.backlightPath+"/max_brightness"; onLoaded: { root.brightMax=Math.max(1,parseInt(text()));if(root.backlightPath!=="")brightFile.reload() } }
  FileView { id: brightFile; path: root.backlightPath===""?"":root.backlightPath+"/brightness"; watchChanges: true; onFileChanged: reload(); onLoaded: { var b=parseInt(text());root.brightVal=Math.min(1,Math.max(0,b/root.brightMax));var first=root.lastBright<0;var changed=b!==root.lastBright;root.lastBright=b;if(first||!changed)return;
    root.showTakeover("brightness","󰃠",Math.round(root.brightVal*100)+"%","",root.brightVal,1400) } }
  property string lastWs: ""; readonly property string wsName: Hyprland.focusedWorkspace?String(Hyprland.focusedWorkspace.name):""; onWsNameChanged: { if(wsName==="")return;if(lastWs!==""&&wsName!==lastWs)showTakeover("workspace","󰍹",wsName,"",0,1e3);lastWs=wsName }
  property string capsPath: ""; property int capsState: -1; Process { running: true; command: ["sh","-c","ls -d /sys/class/leds/*capslock 2>/dev/null | head -1"]; stdout: StdioCollector {
      waitForEnd: true; onStreamFinished: root.capsPath=text.trim() } }
  Timer { interval: 500; repeat: true; running: root.capsPath!==""; onTriggered: capsFile.reload() }
  FileView { id: capsFile; path: root.capsPath!==""?root.capsPath+"/brightness":""; onLoaded: { var v=parseInt(text())>0?1:0;var first=root.capsState<0;var changed=v!==root.capsState;root.capsState=v;if(first||!changed)return;root.showTakeover("caps","󰪛",v?"Caps Lock On":"Caps Lock Off",
    "",0,1200) } }
  readonly property var audioNodes: Pipewire.nodes?Pipewire.nodes.values:[]; readonly property var audioNodeNames: { var names=[];for(var i=0;i<audioNodes.length;i++)if(audioNodes[i]&&audioNodes[i].name)names.push(String(audioNodes[i].name));return names }
  readonly property bool micOn: { for(var i=0;i<audioNodes.length;i++){var node=audioNodes[i];if(!node||!node.isStream||node.isSink!==false)continue;if(Commons.AudioNodes.isShellLevelMeter(String(node.name||"")))continue;
  if(Commons.AudioNodes.platformHides(String(node.name||""),audioNodeNames))continue;if(node.audio&&node.audio.muted)continue;return true}return false }
  property bool camOn: false; Process { id: camProc; command: ["sh","-c","fuser /dev/video* >/dev/null 2>&1"]; onExited: function(code){root.camOn=code===0} }
  Timer { interval: 3e3; running: true; repeat: true; triggeredOnStart: true; onTriggered: { if(!camProc.running)camProc.running=true } }
  property bool stDnd: false; property bool stNight: false; property bool stAwake: false; property bool stSudo: false; property bool stRec: false; property int stRem: 0; property var clocks: []; property var clockOffsets: []
  property var barClockZones: []; property string weather: ""; property var weatherReport: null; property bool weatherLoading: false; property bool weatherRefreshPending: false; property bool weatherRequestTracking: false
  property string weatherRequestUrl: ""; property string weatherRequestLocationQuery: ""; property string weatherRequestCountry: ""; property string weatherRequestUnit: ""; property string weatherRequestLocale: ""
  property string weatherError: ""; property string weatherLocationRaw: ""; property string weatherUnit: ""; property var agentRows: []; property bool agentsLoading: false; readonly property string usageDir: stateDir+"/omarchy/agents/usage"
  readonly property string weatherLocationQuery: IslandMenus.weatherLocationQuery(weatherLocationRaw); readonly property string weatherCountry: IslandMenus.weatherCountry(weatherLocationRaw)
  readonly property string weatherUrl: "https://wttr.in/"+weatherLocationQuery+"?format=j1"
  readonly property var configuredClockZones: settings&&Array.isArray(settings.clocks)?settings.clocks.filter(function(c){return c&&typeof c.tz==="string"&&/^[A-Za-z0-9_+\-\/]+$/.test(c.tz)}).slice(0,3):[]
  readonly property var clockZones: configuredClockZones.length>0?configuredClockZones:barClockZones; readonly property var clockLabels: clockZones.map(function(c){return String(c.label||c.tz.split("/").pop())})
  readonly property bool weatherEnabled: !!(settings&&settings.weather===true); readonly property string weatherMeasurementLocale: Quickshell.env("LC_ALL")||Quickshell.env("LC_MEASUREMENT")||Quickshell.env("LANG")||Qt.locale().name
  onWeatherUrlChanged: refreshWeatherIfShown(); onWeatherCountryChanged: refreshWeatherIfShown(); onWeatherUnitChanged: refreshWeatherIfShown(); onWeatherEnabledChanged: refreshWeatherIfShown(); readonly property var weatherDetails: { var r=weatherReport;if(!r)return[];return[{label:strings.t("weather.feels"),value:r.feels||"—"},{label:strings.t("weather.humidity"),value:r.humidity||"—"},{label:strings.t("weather.wind"),
  value:r.wind||"—"},{label:strings.t("weather.rain"),value:r.precip||"—"}] }
  readonly property var weatherDays: weatherReport&&Array.isArray(weatherReport.days)?weatherReport.days:[]; readonly property string weatherMenuStatus: { if(!weatherReport)return weatherLoading?strings.t("weather.updating"):weatherError!==""?weatherError:"—";var status=(weatherReport.location!==""?weatherReport.location+" · ":"")+weatherReport.condition;
  return weatherError!==""?status+" · "+weatherError:status }
  readonly property var clockRows: { var out=[];var localOffset=-(new Date).getTimezoneOffset();var now=clock.date;out.push({label:strings.t("clocks.local"),time:Qt.formatTime(now,"HH:mm"),sub:Qt.formatDate(now,"ddd, d MMM"),
  offset:"",day:now.getHours()>=6&&now.getHours()<18});for(var i=0;i<clockZones.length;i++){var time=i<clocks.length?String(clocks[i]||""):"";out.push({label:clockLabels[i]||String(clockZones[i].tz).split("/").pop(),
  time,sub:clockZones[i].tz,offset:IslandMenus.offsetLabel(clockOffsets[i],localOffset),day:IslandMenus.isDayTime(time)})}return out }
  readonly property string clocksMenuStatus: clockZones.length>0?strings.tn("clocks.count",clockZones.length).arg(clockZones.length):strings.t("clocks.empty"); readonly property bool agentsAlert: IslandMenus.anyLimitNear(agentRows)
  readonly property string agentsMenuStatus: agentRows.length>0?strings.tn("agents.count",agentRows.length).arg(agentRows.length)+" · "+IslandMenus.formatTokens(IslandMenus.totalToday(agentRows))+" "+strings.t("agents.today"):agentsLoading?strings.t("agents.reading"):strings.t("agents.empty")
  readonly property var clipboardRows: ClipboardModel.displayRows(root.clipboardHistory,root.clipboardQuery,root.clipboardHistoryLimit,function(key,fallback){return strings.t(key,fallback)},function(key,count,fallback){return strings.tn(key,count,fallback?(count===1?fallback.one:fallback.other):key)},function(value){return Commons.I18n.formatNumber(value)})
  readonly property var clipboardActiveRow: root.clipboardSelected>=0&&root.clipboardSelected<root.clipboardRows.length?root.clipboardRows[root.clipboardSelected]:null
  readonly property string clipboardMenuStatus: { if(!root.clipboardHistoryLoaded)return strings.t("clipboard.loading");if(root.clipboardHistory.length===0)return strings.t("clipboard.none");var count=root.clipboardRows.length;if(root.clipboardQuery.trim()!=="")return strings.tn("clipboard.matches",count).arg(Commons.I18n.formatNumber(count));return strings.tn("clipboard.entries",root.clipboardHistory.length).arg(Commons.I18n.formatNumber(root.clipboardHistory.length)) }
  readonly property string clipboardEmptyText: { if(!root.clipboardHistoryLoaded)return strings.t("clipboard.loading");if(root.clipboardHistory.length===0)return strings.t("clipboard.empty");return strings.t("clipboard.noMatches").arg(root.clipboardQuery) }
  readonly property var systemVisibleProcesses: SystemModel.filterProcesses(root.systemProcesses,root.systemQuery,root.systemAppsOnly,root.systemSort)
  readonly property int systemSelectedIndex: SystemModel.selectionIndex(root.systemVisibleProcesses,root.systemSelectedPid)
  readonly property var systemActiveRow: { var rows=root.systemVisibleProcesses;var pid=root.systemSelectedPid;for(var i=0;i<rows.length;i++)if(rows[i].pid===pid)return rows[i];return null }
  readonly property int systemAppCount: SystemModel.countApps(root.systemProcesses)
  readonly property string systemSortLabel: root.systemSort==="mem"?strings.t("system.sortMemory"):root.systemSort==="name"?strings.t("system.sortName"):strings.t("system.sortCpu")
  readonly property string systemMenuStatus: { if(root.systemError!=="")return root.systemError;var paused=root.systemPaused;var total=root.systemProcesses.length;if(root.systemQuery.trim()!==""||root.systemAppsOnly){var matches=root.systemVisibleProcesses.length;var label=strings.tn("system.matches",matches).arg(matches);if(paused)label=strings.t("system.paused")+" · "+label;return label}if(total===0)return root.systemLoading?strings.t("system.loading"):"—";var status=strings.tn("system.count",total).arg(total);var apps=root.systemAppCount;if(apps>0)status+=" · "+strings.tn("system.appCount",apps).arg(apps);if(paused)status=strings.t("system.paused")+" · "+status;return status }
  readonly property var storageSummary: SystemModel.storageSummary(root.storageMounts,root.storageSnapshot?root.storageSnapshot.swap:null)
  readonly property string storageMenuStatus: { if(root.storageError!=="")return root.storageError;var summary=root.storageSummary;if(root.storageMounts.length===0)return root.storageLoading?strings.t("storage.loading"):"—";var text=strings.tn("storage.count",summary.mountCount).arg(summary.mountCount)+" · "+Math.round(summary.percent)+"% "+strings.t("storage.used");if(summary.warningCount>0)text+=" · "+strings.tn("storage.warnings",summary.warningCount).arg(summary.warningCount);return text }
  onClipboardRowsChanged: { if(root.clipboardSelected>=root.clipboardRows.length)root.clipboardSelected=Math.max(0,root.clipboardRows.length-1);else if(root.clipboardSelected<0)root.clipboardSelected=0 }
  readonly property var statusItems: [{kind:"dnd",label:"Silence notifications",glyph:"󰂛",on:stDnd,urgent:false},{kind:"night",label:"Night light",glyph:"󰔎",on:stNight,urgent:false},{kind:"awake",label:"Stay awake",glyph:"󰅶",on:stAwake,urgent:false},{kind:"sudo",label:"Passwordless sudo",glyph:"󰟵",on:stSudo,urgent:true},{kind:"rec",label:"Screen recording",glyph:"󰻂",on:stRec,urgent:true},{kind:"rem",label:"Reminders",glyph:"󰢌",on:stRem>0,urgent:false}]
  readonly property var privacyItems: [{glyph:"󰍬",on:micOn,tint:orange},{glyph:"󰄀",on:camOn,tint:green}]
  readonly property int activeCount: statusItems.filter(function(i){return i.on}).length+privacyItems.filter(function(i){return i.on}).length; Timer { id: statusRecheck; interval: 1500; onTriggered: root.refreshStatus() }
  Process { id: statusProc; command: [Qt.resolvedUrl("status.sh").toString().replace("file://","")].concat(root.clockZones.map(function(c){return c.tz})); stdout: StdioCollector {
      waitForEnd: true; onStreamFinished: { var tz=[];var offsets=[];text.split("\n").forEach(function(l){if(l.indexOf("rec=")===0)root.stRec=l.slice(4)==="1";else if(l.indexOf("rem=")===0)root.stRem=parseInt(l.slice(4))||0;
      else if(l.indexOf("tz=")===0){var parts=l.slice(3).split("|");tz.push(parts[0]||"");offsets.push(parts[1]||"")}else if(l.indexOf("dnd=")===0)root.stDnd=l.slice(4)==="on";else if(l.indexOf("night=")===0)root.stNight=l.slice(6)==="true";
      else if(l.indexOf("awake=")===0)root.stAwake=l.slice(6)==="true"});root.clocks=tz;root.clockOffsets=offsets } } }
  Process { id: sudoProc; command: ["omarchy-sudo-passwordless","--active"]; onExited: function(code){root.stSudo=code===0} }
  FileView { id: weatherLocationFile; path: (Quickshell.env("HOME")||root.homeDir)+"/.local/state/omarchy/settings/weather.json"; watchChanges: true; printErrors: false; onLoaded: root.weatherLocationRaw=text()
    onLoadFailed: root.weatherLocationRaw=""; onFileChanged: reload() }
  Process { id: weatherProc; command: [root.fetchScript,String(root.weatherMaxBytes),root.weatherUrl]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applyWeather(text) }
    onExited: { root.weatherLoading=false;root.weatherRequestTracking=false;if(root.weatherRefreshPending){root.weatherRefreshPending=false;Qt.callLater(function(){root.refreshWeather(true)})} } }
  Process { id: agentsProc; command: ["sh","-c",'for file in "$1"/*.json; do [ -e "$file" ] || continue; rendered=$(jq -c . "$file" 2>/dev/null) && printf \'%s\\n\' "$rendered" || :; done | jq -s \'.\' 2>/dev/null',"sh",root.usageDir]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applyAgents(text) }
    onExited: root.agentsLoading=false }
  Timer { interval: 3e4; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refreshStatus() }
  Timer { interval: 18e5; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refreshWeather(false) }
  Timer { interval: 3e5; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refreshAgents() }
  Timer { interval: 6e4; running: root.settingsMenuOpen&&root.settingsFocus==="agents"; repeat: true; onTriggered: root.refreshAgents() }
  Timer { id: sudoRecheck; interval: 4e3; onTriggered: { if(!sudoProc.running)sudoProc.running=true } }
  Component.onCompleted: { App.root=root;sudoProc.running=true;refreshAgents();root.syncClipboardShortcut();if(!notifStorePrepare.running)notifStorePrepare.running=true;if(!shotProc.running)shotProc.running=true;if(!launcherCommandsProc.running)launcherCommandsProc.running=true;hyprRefreshTimer.restart() }
  onHoveredChanged: { if(hovered){refreshStatus();if(!sudoProc.running)sudoProc.running=true}else{page=0;controlsMoreOpen=false;systemMoreOpen=false}syncWifiScanner() }
  onSettingsFocusChanged: { closeSettingsContext();syncWifiScanner() }
  Process { id: wifiConnectProc; property string pendingPassword: ""; property string errText: ""; stdinEnabled: true; stdout: StdioCollector { waitForEnd: true }
    stderr: StdioCollector { waitForEnd: true; onStreamFinished: wifiConnectProc.errText=text }
    onStarted: { if(pendingPassword!=="")write(pendingPassword+"\n");pendingPassword="" }
    onExited: function(code){if(!root.wifiPromptBusy)return;if(!root.hovered){root.wifiPromptBusy=false;root.closeSettingsMenu();return}if(code!==0){console.warn("island: wifi connect failed:",String(errText||"").trim());root.wifiConnectFailed();return}wifiVerifyProc.running=true} }
  Process { id: wifiVerifyProc; property bool handled: false; command: ["omarchy-network-wifi","status","--json"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { if(wifiVerifyProc.handled)return;wifiVerifyProc.handled=true;var ok=false;try{ok=String(JSON.parse(text).ssid||"")===root.wifiPromptSsid}catch(e){}if(ok)root.wifiConnectSucceeded();
      else root.wifiConnectFailed() } }
    onExited: function(code){if(handled||code===0)return;handled=true;root.wifiConnectFailed()}; onRunningChanged: { if(running)handled=false } }
  property var cpuHist: []; property var netHist: []; property real cpuNow: 0; property int memNow: 0; property real rxRate: 0; property real txRate: 0; property var lastCpu: null; property var lastNet: null; property double lastNetAt: 0
  readonly property int histLen: 24
  Process { id: systemQuickProc; command: [root.systemScript,"--quick"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applySystemQuick(text) } }
  Timer { id: systemQuickTimer; interval: 1500; repeat: true; running: root.card2; triggeredOnStart: true; onTriggered: { if(!systemQuickProc.running)systemQuickProc.running=true } }
  Process { id: systemProc; command: [root.systemScript,"--full"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applySystemSnapshot(text) }
    onExited: function(code){ if(code!==0){ root.systemLoading=false; if(root.settingsMenuOpen&&root.settingsFocus==="system"&&root.systemError==="")root.systemError=root.stringsObj.t("system.error") } } }
  Timer { id: systemPollTimer; interval: 1500; repeat: true; running: root.settingsMenuOpen&&root.settingsFocus==="system"&&!root.systemPaused; triggeredOnStart: true; onTriggered: root.refreshSystem() }
  Timer { id: systemRefreshDebounce; interval: 300; onTriggered: root.refreshSystem() }
  Process { id: storageProc; command: [root.systemScript,"--storage"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applyStorageSnapshot(text) }
    onExited: function(code){ if(code!==0){ root.storageLoading=false; if(root.settingsMenuOpen&&root.settingsFocus==="storage"&&root.storageError==="")root.storageError=root.stringsObj.t("storage.error") } } }
  Timer { id: storagePollTimer; interval: 10000; repeat: true; running: root.settingsMenuOpen&&root.settingsFocus==="storage"; onTriggered: root.refreshStorage() }
  ShellIpc { target: "notifications"
    function ping(): string { return "ok" }
    function isDnd(): string { return root.notificationDnd?"on":"off" }
    function toggleDnd(): string { return root.toggleNotificationDnd() }
    function setDnd(value: string): string { return root.setNotificationDnd(String(value||"").toLowerCase()) }
    function act(): string { return root.notificationIpcAct() }
    function dismissOne(): string { return root.dismissNotification() }
    function dismissAll(): string { root.clearAllLiveNotifications("dismissed"); return "ok" }
    function invokeLast(): string { return root.activateNewestNotification() }
    function invokeAction(n: int): string { return root.invokeNotification(Number(n) - 1) }
    function keyboard(): string { if(root.settingsMenuOpen&&root.settingsFocus==="notifications"){ root.closeSettingsMenu(); return "off" } root.openNotificationsMenu(); return "on" }
    function showHistory(): string { root.openNotificationsMenu(); return "ok" }
    function dismiss(summary: string): string { return root.dismissNotificationsBySummary(String(summary||""))>0?"ok":"none" }
    function count(): string { return String(root.notificationLiveCount||0) }
    function expand(on: string): string { var v=String(on===undefined||on===null?"":on); if(v==="1"||v==="true")root.forcedOpen=true; else if(v==="0"||v==="false")root.forcedOpen=false; else root.forcedOpen=!root.forcedOpen; return root.forcedOpen?"expanded":"collapsed" }
    function probe(): string { return root.notificationProbe() }
  }
  ShellIpc { target: "io.github.kushalmeghani1644.island"; function press(kind: string): string { root.pressStatus(kind);return"ok" }
    function media(action: string): string { var p=root.player;if(!p)return"none";if(action==="prev")p.previous();else if(action==="next")p.next();else p.togglePlaying();return"ok" }
    function expand(on: string): string { root.forcedOpen=on==="1";return"ok" }
    function setOpacity(v: string): string { var f=parseFloat(v);if(isNaN(f))return"invalid";root.saveOpacity(Math.max(.3,Math.min(1,f)));return"ok" }
    function liquidGlass(mode: string): string { var s=String(mode||"").toLowerCase();if(s===""||s==="toggle")return root.toggleLiquidGlass();if(s==="1"||s==="true"||s==="on")return root.saveLiquidGlass(true);if(s==="0"||s==="false"||s==="off")return root.saveLiquidGlass(false);return"invalid" }
    function setPage(n: string): string { root.page=Math.max(0,Math.min(root.pageCount-1,parseInt(n)||0));return"ok" }
    function menu(section: string): string { var s=String(section||"");if(root.menuSections.indexOf(s)<0)return"invalid";root.toggleSettingsMenu(s);return root.settingsMenuOpen?root.settingsFocus:"closed" }
    function lyrics(): string { return root.openLyricsPage() }
    function launcher(): string { root.toggleLauncher();return root.launcherOpen?"open":"closed" }
    function terminal(): string { root.toggleTerminal();return root.terminalOpen?"open":"closed" }
    function terminalOpen(): string { root.openTerminal();return"ok" }
    function terminalClose(): string { root.closeTerminal();return"ok" }
    function terminalKill(): string { root.killTerminal();return"ok" }
    function terminalCancel(): string { root.cancelTerminal();return"ok" }
    function terminalClear(): string { root.clearTerminal();return"ok" }
    function terminalState(): string { return JSON.stringify({open:root.terminalOpen,running:root.terminalRunning,status:root.terminalStatus,background:root.terminalBackgroundCount,backgroundAlive:root.terminalBackgroundAlive,
    backgroundRunning:root.terminalBackgroundRunning,commands:root.terminalBackgroundCommands,confirm:root.terminalConfirm,error:root.terminalError,columns:root.terminalColumns,rows:root.terminalRows}
    ) }
    function search(query: string): string { root.openLauncher(String(query||""));return"ok" }
    function preview(kind: string): string { var k=String(kind||"");if(k==="charging"||k==="plug"){root.playChargingArrival();return root.takeover==="charging"?"ok":"suppressed"}if(k==="unplugged"||k==="battery"){root.chargeFill=root.batteryFraction;
    root.showTakeover("unplugged","",strings.t("battery.onBattery"),"",root.batteryFraction,2400);return root.takeover==="unplugged"?"ok":"suppressed"}return"invalid" }
    function scroll(dir: string): string { root.scrollVolume(dir==="up"?1:-1);return"ok" }
    function tray(action: string, id: string): string { if(String(action)!=="open")return"invalid";var items=root.trayItems;for(var i=0;i<items.length;i++){if(String(items[i].id||"")===String(id||"")){root.openTrayMenu(items[i]);return root.trayMenuOpen?"open":"closed"}
    }return"not-found" }
    function context(kind: string, key: string): string { if(kind!=="wifi"&&kind!=="bluetooth")return"invalid";var rows=kind==="wifi"?root.wifiNetworkRows:root.bluetoothRows;for(var i=0;i<rows.length;i++){var row=rows[i];var id=kind==="wifi"?row.ssid:row.address;
    if(String(id)===String(key||"")){root.openSettingsContext(kind,row,18,54+16+2+i*27);return root.settingsContextOpen?"open":"closed"}}return"not-found" }
    function prompt(ssid: string): string { var rows=root.wifiNetworkRows;for(var i=0;i<rows.length;i++){if(String(rows[i].ssid)===String(ssid||"")){root.openWifiPrompt(rows[i]);return root.wifiPromptOpen?"open":"closed"}}return"not-found" }
    function panel(name: string): string { var map={wifi:"omarchy.network",network:"omarchy.network",bluetooth:"omarchy.bluetooth",volume:"omarchy.audio",audio:"omarchy.audio",ai:"omarchy.agents",agents:"omarchy.agents",power:"omarchy.power",
    display:"omarchy.monitor",monitor:"omarchy.monitor"};var target=map[String(name||"").toLowerCase()]||String(name||"");root.openPanel(target);return"ok" }
    function state(): string { return JSON.stringify({dnd:root.stDnd,night:root.stNight,awake:root.stAwake,sudo:root.stSudo,rec:root.stRec,rem:root.stRem,media:root.hasMedia,playing:root.playing,weather:root.weather,
    mic:root.micOn,cam:root.camOn,caps:root.capsState,page:root.page,pos:root.pos,len:root.len,cpu:root.cpuNow,mem:root.memNow,rx:root.rxRate,tx:root.txRate,hasAction:root.tHasAction,tip:root.tipText,
    tipPending:root.tipPending,tipCx:root.tipCx,clocks:root.clocks,takeover:root.takeover,expanded:root.expanded,w:root.targetW,h:root.targetH,lyrics:root.lyricsEnabled,lyricIdx:root.lyricIndex,liquidGlass:root.liquidGlassEnabled,glassActive:root.liquidGlassActive,bodyOpacity:root.bodyOpacity,
    lyricLines:root.hasSyncedLines?root.lyrics.lines.length:0,pillW:Math.round(pill.width),pillY:Math.round(pill.y),wifi:root.wifiLabel,bt:root.btLabel,bright:Math.round(Math.max(0,root.brightVal)*100),
    tucked:root.tucked,home:root.desktopEmpty,obstructed:root.pillObstructedNow,idleSplit:root.idleLayout.split,idleKind:root.idleLayout.primaryKind,timerActive:root.timerActive,timerText:root.timerText,peek:root.peek,panel:root.panelOpen,hovered:root.hovered,forced:root.forcedOpen,settingsMenu:root.settingsMenuOpen,settingsFocus:root.settingsFocus,
    menuSwitching:root.menuSwitching,pendingSettingsFocus:root.pendingSettingsFocus,pendingLyricsPage:root.pendingLyricsPage,switchTimerRunning:settingsMenuSwitchTimer.running,settingsContext:root.settingsContextOpen,
    clipboardLoaded:root.clipboardHistoryLoaded,clipboardCount:root.clipboardHistory.length,clipboardRows:root.clipboardRows.length,clipboardQuery:root.clipboardQuery,clipboardSelected:root.clipboardSelected,
    clipboardConfirm:root.clipboardClearConfirmOpen,clipboardConfirmOpen:root.confirmOpen,clipboardConfirmKind:root.confirmKind,clipboardConfirmSelected:root.confirmSelected,clipboardConfirmTitle:root.confirmTitle,confirmOpen:root.confirmOpen,confirmKind:root.confirmKind,confirmSelected:root.confirmSelected,confirmTitle:root.confirmTitle,clipboardTombstones:Object.keys(root.clipboardTombstones).length,clipboardActive:root.clipboardActiveRow?root.clipboardActiveRow.previewText:"",
    clipboardActiveType:root.clipboardActiveRow?root.clipboardActiveRow.entryType:"",clipboardInputFocus:root.clipboardInput?root.clipboardInput.activeFocus:false,
    settingsKind:root.settingsContextKind,wifiPrompt:root.wifiPromptOpen,wifiPromptSsid:root.wifiPromptSsid,wifiPromptBusy:root.wifiPromptBusy,wifiPromptError:root.wifiPromptError,launcher:root.launcherOpen,
    launcherQuery:root.launcherQuery,launcherIndex:root.launcherIndex,launcherResults:root.launcherResults.length,launcherSearching:root.launcherSearching,launcherFiles:root.launcherFileResults.length,
    trayMenu:root.trayMenuOpen,trayTitle:root.trayMenuTitle,trayDepth:root.trayMenuDepth,tray:root.trayItems.map(function(t){return String(t.id||"")}),systemMenu:root.settingsMenuOpen&&root.settingsFocus==="system",systemCount:root.systemProcesses.length,systemRows:root.systemVisibleProcesses.length,systemApps:root.systemAppCount,systemQuery:root.systemQuery,systemSelected:root.systemSelectedPid,systemSelectedIndex:root.systemSelectedIndex,systemSelectedName:root.systemActiveRow?root.systemActiveRow.comm:"",systemSelectedCpu:root.systemActiveRow?root.systemActiveRow.cpu:0,systemSelectedMem:root.systemActiveRow?root.systemActiveRow.memPercent:0,systemSelectedApp:root.systemActiveRow?root.systemActiveRow.isApp:false,systemSelectedProtected:root.systemActiveRow?root.systemActiveRow.protected:false,systemSort:root.systemSort,systemAppsOnly:root.systemAppsOnly,systemPaused:root.systemPaused,systemLoading:root.systemLoading,systemError:root.systemError,systemTemp:root.tempNow,systemTempLabel:root.tempLabel,systemLoad:root.loadNow,systemUpdatedAt:root.systemUpdatedAt,systemParentPid:root.systemParentPid,systemInputFocus:root.systemInput?root.systemInput.activeFocus:false,storageMenu:root.settingsMenuOpen&&root.settingsFocus==="storage",storageCount:root.storageMounts.length,storageFilesystems:root.storageSummary.filesystemCount,storagePercent:root.storageSummary.percent,storageWarnings:root.storageSummary.warningCount,storageSelected:root.storageSelected,storageLoading:root.storageLoading,storageError:root.storageError,storageUpdatedAt:root.storageUpdatedAt,zone:[Math.round(hitZone.x),Math.round(hitZone.y),
    Math.round(hitZone.width),Math.round(hitZone.height)],pillH:Math.round(pill.height),controls:root.panelControls.map(function(c){return c.id}),widgets:root.barWidgets.map(function(w){
    return w.id})}) } }
  readonly property var launcherResults: { var query=root.launcherQuery.trim();if(root.launcherMenuView)return root.embeddedMenuResults(query);var out=[];var apps=DesktopEntries.applications?DesktopEntries.applications.values:[];
  var appLibrary=root.shell?root.shell.appLibrary:null;var matches=LauncherModel.rankApps(apps,query,query===""?10:6,appLibrary&&typeof appLibrary.isHiddenEntry==="function"?function(entry){
  return appLibrary.isHiddenEntry(entry)}:null);for(var i=0;i<matches.length;i++){var entry=matches[i];out.push({key:"app:"+String(entry.id||""),kind:"app",title:String(entry.name||entry.id||""),
  subtitle:String(entry.genericName||entry.comment||strings.t("launcher.application")),icon:String(entry.icon||""),entry})}if(query===""){out.push({key:"menu-root",kind:"menu-root",title:strings.t("launcher.omarchyMenu"),
  subtitle:strings.t("launcher.omarchyMenuHint"),glyph:"󰍜",menuId:"root"});return out}if(LauncherModel.queryHasWord(query,"menu")||query.trim().toLowerCase()==="omarchy"){out.unshift({
  key:"menu-root",kind:"menu-root",title:strings.t("launcher.omarchyMenu"),subtitle:strings.t("launcher.omarchyMenuHint"),glyph:"󰍜",menuId:"root"})}var menuItems=root.rankLauncherMenuMatches(query,
  8);for(var m=0;m<menuItems.length;m++){var menuMatch=menuItems[m];out.push({key:"menu-entry:"+String(menuMatch.row.itemId),kind:"menu-entry",title:menuMatch.row.path,subtitle:menuMatch.row.detail||menuMatch.entry.description||strings.t("launcher.omarchyMenuHint"),
  glyph:menuMatch.row.icon||menuMatch.entry.icon||(menuMatch.entry.kind==="action"?"󰐊":"󰍜"),iconFont:menuMatch.row.iconFont||menuMatch.entry.iconFont||"",appIcon:menuMatch.row.appIcon||"",
  menuId:menuMatch.entry.id,menuRow:menuMatch.row})}var commands=LauncherModel.rankCommands(root.launcherCommands,query,6);for(var c=0;c<commands.length;c++){var command=commands[c];
  out.push({key:"command:"+String(command.route),kind:"command",title:String(command.route),subtitle:String(command.summary||"")+(command.args?" · "+command.args:""),glyph:"󰆍",command}
  )}if(LauncherModel.isUrl(query)){var address=LauncherModel.normalizeUrl(query);out.unshift({key:"url:"+address,kind:"url",title:address,subtitle:strings.t("launcher.openAddress"),glyph:"󰖟",
  url:address})}var files=root.launcherFileResults||[];for(var j=0;j<files.length&&j<8;j++){var file=files[j];out.push({key:(file.isDir?"folder:":"file:")+file.path,kind:file.isDir?"folder":"file",
  title:file.title,subtitle:file.subtitle,glyph:file.isDir?"󰉋":"󰈔",path:file.path})}if(query.indexOf("/")<0&&query.indexOf("~")!==0){out.push({key:"web:search",kind:"web",title:strings.t("launcher.webSearch").arg(query),
  subtitle:strings.t("launcher.webHint"),glyph:"󰖟",url:LauncherModel.searchUrl(query)})}return out }
  Component { id: launcherSearchComponent; Process { id: searchProc; property int serial: 0; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.acceptLauncherFiles(text,searchProc.serial) }
      onExited: function(code){if(searchProc.serial===root.launcherSearchSerial)root.launcherSearching=false} } }
  Timer { id: launcherFileDebounce; interval: 220; onTriggered: root.startLauncherFileSearch() }
  Process { id: launcherCommandsProc; command: ["omarchy","commands","--json"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { var parsed=null;try{parsed=JSON.parse(text)}catch(e){parsed=null}root.launcherCommands=parsed&&parsed.ok&&Array.isArray(parsed.commands)?parsed.commands:[];root.launcherCommandsLoaded=true } }
    onExited: function(code){if(code!==0)root.launcherCommandsLoaded=true} }
  FileView { id: launcherMenuFile; path: (Quickshell.env("OMARCHY_PATH")||"/usr/share/omarchy")+"/default/omarchy/omarchy-menu.jsonc"; watchChanges: true; printErrors: false; onLoaded: root.acceptLauncherMenu(text(),false); onLoadFailed: { if(!root.launcherMenuBaseLoaded)root.acceptLauncherMenu("",false) } }
  FileView { id: launcherMenuExtensionFile; path: root.homeDir+"/.config/omarchy/extensions/omarchy-menu.jsonc"; watchChanges: true; printErrors: false; onLoaded: root.acceptLauncherMenu(text(),true); onLoadFailed: { if(!root.launcherMenuExtensionLoaded)root.acceptLauncherMenu("",true) } }
  Process { id: launcherMenuLanguageProc; readonly property string languagePath: Quickshell.env("OMARCHY_LANGUAGE_FILE")||(Quickshell.env("XDG_CONFIG_HOME")||root.homeDir+"/.config")+"/omarchy/language"
    command: ["bash","-lc",'if [ -r "$1" ]; then cat -- "$1"; fi',"island-menu-language",languagePath]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.acceptLauncherMenuLanguage(text) } }
  Process { id: launcherMenuCatalogProc; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.acceptLauncherMenuCatalog(text) } }
  Process { id: launcherKeybindingsProc; command: ["omarchy-menu-keybindings","--records"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { var parsed=OmarchyMenuModel.parseKeybindingsRecords(text);root.launcherKeybindings=parsed.entries;root.launcherKeybindingsLoaded=true } }
    onExited: function(code){if(code!==0)root.launcherKeybindingsLoaded=true} }
  Process { id: launcherMenuGuardProc; property string collected: ""; stdout: SplitParser { onRead: function(data){launcherMenuGuardProc.collected+=data+"\n"} }
    onExited: function(exitCode,exitStatus){if(exitCode!==0||exitStatus!==0){if(root.launcherMenuGuardsPending)Qt.callLater(function(){root.evaluateLauncherMenuGuards()});else root.launcherMenuGuardsReady=true;return}var nextWhen={};var nextChecked={};var nextDisabled={};var lines=launcherMenuGuardProc.collected.split("\n");for(var i=0;i<lines.length;i++){var line=lines[i].trim();if(!line)continue;var colon=line.lastIndexOf(":");if(colon<0)continue;var value=line.substring(colon+1)==="1";var rest=line.substring(0,colon);var tagAt=rest.lastIndexOf(":");if(tagAt<0)continue;var id=rest.substring(0,tagAt);var tag=rest.substring(tagAt+1);if(tag==="w")nextWhen[id]=value;else if(tag==="c")nextChecked[id]=value;else if(tag==="d")nextDisabled[id]=value}root.launcherMenuWhen=nextWhen;root.launcherMenuChecked=nextChecked;root.launcherMenuDisabled=nextDisabled;root.launcherMenuGuardsReady=true;if(root.launcherQuery.trim())root.loadLauncherMenuProvidersForSearch(root.launcherQuery);if(root.launcherMenuGuardsPending)Qt.callLater(function(){root.evaluateLauncherMenuGuards()})} }
  Process { id: launcherMenuProviderProc; property string collected: ""; property string menuId: ""; property string provider: ""; stdout: SplitParser {
      onRead: function(data){launcherMenuProviderProc.collected+=data+"\n"} }
    onExited: { root.mergeLauncherMenuProviderRows(launcherMenuProviderProc.collected,launcherMenuProviderProc.menuId,launcherMenuProviderProc.provider);if(root.launcherMenuProviderQueue.length>0){
    var queue=root.launcherMenuProviderQueue.slice();var nextId=queue.shift();root.launcherMenuProviderQueue=queue;Qt.callLater(function(){root.loadLauncherMenuProvider(nextId)})} } }
  Connections { target: root.shell?root.shell.appLibrary:null; function onAppsChanged() { if(root.launcherMenuProvidersLoaded.apps)root.loadLauncherMenuProvider("apps") } }
  property int hyprTick: 0
  Timer { id: hyprRefreshTimer; interval: 120; repeat: false; onTriggered: { Hyprland.refreshMonitors(); Hyprland.refreshWorkspaces(); Hyprland.refreshToplevels(); root.hyprTick++ } }
  function scheduleHyprRefresh(name) {
    var e = String(name || "")
    if (e === "openwindow" || e === "closewindow" || e === "movewindow" || e === "movewindowv2" || e === "resizeactive" || e === "changefloatingmode" || e === "workspace" || e === "workspacev2" || e === "focusedmon" || e === "fullscreen" || e === "activespecial" || e === "pin" || e === "monitoradded" || e === "monitorremoved" || e === "configreloaded") {
      hyprRefreshTimer.restart()
    }
  }
  Connections { target: Hyprland; function onRawEvent(event) { root.handleHyprlandEvent(event.name,event.data); root.scheduleHyprRefresh(event.name) } }
  readonly property bool pomodoroInstalled: root.hasBarEntry("kushal.pomodoro")
  property bool pomodoroRunning: false; property int pomodoroRemainingSec: 0; property string pomodoroMode: "focus"; property int pomodoroCycle: 0; property int pomodoroTotalFocus: 0
  property int pomodoroTotalSec: 0; property int pomodoroFocusMinutes: 25; property int pomodoroShortMinutes: 5; property int pomodoroLongMinutes: 15
  Process { id: pomodoroProc; command: ["omarchy-shell","kushal.pomodoro","state"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { try { var s=JSON.parse(text); root.pomodoroRunning=!!(s&&s.running===true); root.pomodoroRemainingSec=Math.max(0,Math.floor(Number(s&&s.remainingSec)||0)); root.pomodoroMode=String((s&&s.mode)||"focus"); root.pomodoroCycle=Math.max(0,Math.floor(Number(s&&s.completedInCycle)||0)); root.pomodoroTotalFocus=Math.max(0,Math.floor(Number(s&&s.totalFocus)||0)); root.pomodoroTotalSec=Math.max(0,Math.floor(Number(s&&s.totalSec)||0)); root.pomodoroFocusMinutes=Math.max(1,Math.floor(Number(s&&s.focusMinutes)||25)); root.pomodoroShortMinutes=Math.max(1,Math.floor(Number(s&&s.shortMinutes)||5)); root.pomodoroLongMinutes=Math.max(1,Math.floor(Number(s&&s.longMinutes)||15)) } catch(e) {} } } }
  Timer { id: pomodoroQuickPoll; interval: 180; repeat: false; onTriggered: { if(!pomodoroProc.running)pomodoroProc.running=true } }
  function pomodoroRefreshSoon() { pomodoroQuickPoll.restart() }
  function openTimerMenu() { root.settingsFocus="timer"; root.settingsMenuOpen=true; root.pomodoroRefreshSoon() }
  function activateIdleTarget(target, pin) {
    var t=String(target||"")
    if(t==="main"){ leaveTimer.stop();root.forcedOpen=false;root.hovered=true;return }
    if(t==="media"){ leaveTimer.stop();root.page=0;if(pin===true)root.forcedOpen=true;else{root.forcedOpen=false;root.hovered=true}return }
    if(t==="timer"){ leaveTimer.stop();root.openTimerMenu();return }
    if(t==="terminal"){ leaveTimer.stop();root.openTerminal();return }
  }
  Timer { id: pomodoroPoll; interval: root.pomodoroRunning?1000:5000; repeat: true; running: root.pomodoroInstalled; triggeredOnStart: true; onTriggered: { if(!pomodoroProc.running)pomodoroProc.running=true } }
  readonly property bool timerActive: root.pomodoroRunning&&root.pomodoroRemainingSec>0
  readonly property string timerText: root.timerActive?root.fmt(root.pomodoroRemainingSec):""
  property var barWidgetIds: ({})
  readonly property var panelCatalog: [{id:"omarchy.network",glyph:"󰤨",label:"Wi-Fi"},{id:"omarchy.bluetooth",glyph:"󰂯",label:"Bluetooth"},{id:"omarchy.audio",glyph:"󰕾",label:"Volume"},{id:"omarchy.agents",glyph:"󱚣",label:"AI usage"},{id:"omarchy.power",glyph:"󰁹",label:"Power"},{id:"omarchy.monitor",glyph:"󰃠",label:"Display"}]
  readonly property var panelControls: panelCatalog.filter(function(c){return hasBarEntry(c.id)})
  readonly property var footerPanels: panelCatalog.filter(function(c){return c.id!=="omarchy.network"&&c.id!=="omarchy.bluetooth"&&c.id!=="omarchy.audio"&&c.id!=="omarchy.monitor"&&c.id!=="omarchy.agents"&&hasBarEntry(c.id)})
  property var barWidgets: []
  readonly property var nativeBarWidgets: ["omarchy.clock","omarchy.workspaces","omarchy.menu","omarchy.tray","omarchy.indicators","omarchy.spacer","omarchy.active-window","omarchy.microphone","omarchy.network","omarchy.bluetooth","omarchy.audio","omarchy.agents","omarchy.power","omarchy.monitor","omarchy.weather","omarchy.elsewhen","crmne.lyrics"]
  readonly property var barWidgetGlyphs: ({"omarchy.weather":"󰖐","omarchy.elsewhen":"󰥔","omarchy.mv7plus":"󰍬","omarchy.system-update":"󰚰","omarchy.keyboard-layout":"󰌌","kushal.pomodoro":"󰔛","devinblack001.sysinfo":"󰍛","crmne.lyrics":"󰍰","lutfi.glass":"󰾆","kushal.nightlight-schedule":"󰔎"})
  Process { id: barWidgetsProc; command: [root.barWidgetScript,"list"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.applyBarWidgets(text) } }
  property int barWidgetTries: 0; Timer { interval: 1500; running: root.barWidgetTries<3; repeat: true; onTriggered: { root.barWidgetTries++;root.refreshBarWidgets() } }
  Timer { id: panelFold; interval: 600; onTriggered: root.hovered=false }
  onPanelOpenChanged: { if(panelOpen&&panelFold.running){panelFold.stop();hovered=false} }
  readonly property var settingsContextActions: {
    var row=settingsContextRow;if(!row)return[];
    var out=[];var danger=[];
    if(settingsContextKind==="wifi"){
      out.push({id:"toggle",glyph:row.connected?"󰤮":"󰤨",label:row.connected?strings.t("wifi.disconnect"):strings.t("wifi.connect")});
      if(hasBarEntry("omarchy.network"))out.push({id:"panel",glyph:"󰒓",label:strings.t("wifi.settings")});
      if(row.known)danger.push({id:"forget",glyph:"󰆴",label:strings.t("wifi.forget"),danger:true});
    }else{
      out.push({id:"toggle",glyph:row.connected?"󰂲":"󰂯",label:row.connected?strings.t("bluetooth.disconnect"):row.known?strings.t("bluetooth.connect"):strings.t("bluetooth.pair")});
      if(row.known)out.push({id:"trust",glyph:row.trusted?"󰅖":"󰄬",label:row.trusted?strings.t("bluetooth.untrust"):strings.t("bluetooth.trust")});
      if(hasBarEntry("omarchy.bluetooth"))out.push({id:"panel",glyph:"󰒓",label:strings.t("bluetooth.settings")});
      if(row.known)danger.push({id:"forget",glyph:"󰆴",label:strings.t("bluetooth.forget"),danger:true});
    }
    if(danger.length>0&&out.length>0)out.push({separator:true});
    for(var i=0;i<danger.length;i++)out.push(danger[i]);
    return out
  }
  onSettingsMenuOpenChanged: { root.controlDragging=false;syncWifiScanner();if(!settingsMenuOpen){closeSettingsContext();if(wifiPromptOpen)closeWifiPrompt();root.resetClipboardMenu();root.resetSystemMenu();root.resetStorageMenu();root.resetNotificationMenu()}if(settingsMenuOpen){if(settingsFocus==="weather")refreshWeather(true);else if(settingsFocus==="agents")refreshAgents();else if(settingsFocus==="clipboard")root.openClipboardMenu();else if(settingsFocus==="system")root.openSystemMenu();else if(settingsFocus==="storage")root.openStorageMenu();else if(settingsFocus==="notifications")root.openNotificationMenu();
  Qt.callLater(function(){if(root.settingsMenuOpen&&root.settingsFocus==="clipboard"&&root.clipboardInput)root.clipboardInput.forceActiveFocus();else if(root.settingsMenuOpen&&root.settingsFocus==="system"&&root.systemInput)root.systemInput.forceActiveFocus();else if(root.settingsMenuOpen&&root.settingsFocus==="notifications"&&root.notificationInput)root.notificationInput.forceActiveFocus();else if(keyCatcher)keyCatcher.forceActiveFocus()})} }
  readonly property var trayItems: { var values=SystemTray.items?SystemTray.items.values:[];var out=[];for(var i=0;i<values.length;i++){var item=values[i];if(!item||item.status===Status.Passive)continue;out.push(item)}
  return out }
  readonly property bool trayRowVisible: trayItems.length>0; readonly property var trayVisibleItems: trayItems.length>12?trayItems.slice(0,11):trayItems
  readonly property int trayOverflow: Math.max(0,trayItems.length-trayVisibleItems.length); property var trayMenuOwner: null; property var trayMenuStack: []; readonly property bool trayMenuOpen: trayMenuOwner!==null
  readonly property int trayMenuDepth: trayMenuStack.length; readonly property var trayMenuEntries: { var model=trayMenuDepth>0?trayMenuStack[trayMenuDepth-1].opener.children:trayMenuOpener.children;return model&&model.values?model.values:[] }
  readonly property string trayMenuTitle: { if(trayMenuDepth>0)return String(trayMenuStack[trayMenuDepth-1].title||"");if(!trayMenuOwner)return"";var title=String(trayMenuOwner.title||"").trim();return title!==""?title:trayLabel(trayMenuOwner) }
  Component { id: trayOpenerComponent; QsMenuOpener {} }
  onTrayMenuOpenChanged: { if(trayMenuOpen)Qt.callLater(function(){if(keyCatcher)keyCatcher.forceActiveFocus()}) }
  onTrayItemsChanged: { if(trayMenuOwner&&trayItems.indexOf(trayMenuOwner)===-1)closeTrayMenu() }
  readonly property var netDevices: Networking.devices?Networking.devices.values:[]; readonly property var wifiDevice: findNetDevice(DeviceType.Wifi); readonly property var connectedWifi: { var nets=wifiDevice&&wifiDevice.networks?wifiDevice.networks.values:[];for(var i=0;i<nets.length;i++)if(nets[i]&&nets[i].connected)return nets[i];return null }
  readonly property bool wifiTogglable: Networking.backend===NetworkBackendType.NetworkManager
  readonly property string wifiLabel: !wifiTogglable?"Network unavailable":!Networking.wifiEnabled?"Wi-Fi off":connectedWifi&&connectedWifi.name?String(connectedWifi.name):wifiDevice&&wifiDevice.connected?"Connected":"Not connected"
  readonly property var btAdapter: Bluetooth.defaultAdapter; readonly property var btDevices: Bluetooth.devices?Bluetooth.devices.values:[]; readonly property string btConnectedName: { for(var i=0;i<btDevices.length;i++)if(btDevices[i]&&btDevices[i].connected)return String(btDevices[i].name||"Connected");return"" }
  readonly property string btLabel: !btAdapter?"No adapter":!btAdapter.enabled?"Bluetooth off":btConnectedName!==""?btConnectedName:"Not connected"; property int menuTick: 0; Timer {
    interval: 2e3; repeat: true; running: root.settingsMenuOpen; triggeredOnStart: true; onTriggered: root.menuTick++ }
  readonly property var wifiNetworkRows: { var tick=root.menuTick;if(tick<0)return[];var nets=root.wifiDevice&&root.wifiDevice.networks?root.wifiDevice.networks.values:[];var rows=[];for(var i=0;i<nets.length;i++){var n=nets[i];
  if(!n||!n.name||String(n.name)==="")continue;if(!n.connected&&!n.known&&!(Number(n.signalStrength)>.05))continue;rows.push({ssid:String(n.name),connected:!!n.connected,known:!!n.known,
  signal:Number(n.signalStrength)||0,secured:root.wifiIsSecured(n.security),enterprise:n.security===WifiSecurityType.WpaEap||n.security===WifiSecurityType.Wpa2Eap})}rows.sort(function(a,
  b){if(a.connected!==b.connected)return a.connected?-1:1;if(a.known!==b.known)return a.known?-1:1;return b.signal-a.signal});return rows }
  readonly property var bluetoothRows: { var tick=root.menuTick;if(tick<0)return[];var list=Bluetooth.devices?Bluetooth.devices.values:[];var rows=[];for(var i=0;i<list.length;i++){var d=list[i];if(!d)continue;var known=root.bluetoothKnown(d);
  if(!d.connected&&!known&&!(root.btAdapter&&root.btAdapter.discovering))continue;var label=root.bluetoothLabel(d);if(label==="")continue;rows.push({address:String(d.address||""),name:label,
  connected:!!d.connected,known,trusted:!!(d.trusted||d.bonded),battery:d.batteryAvailable?Number(d.battery):-1})}rows.sort(function(a,b){if(a.connected!==b.connected)return a.connected?-1:1;
  if(a.known!==b.known)return a.known?-1:1;return a.name.localeCompare(b.name)});return rows }
  readonly property bool btScanning: settingsMenuOpen&&settingsFocus==="bluetooth"&&btAdapter!==null&&btAdapter.enabled; property bool btOwesStop: false; Timer { interval: 1e3; repeat: true; triggeredOnStart: true
    running: root.btScanning&&!root.btAdapter.discovering; onTriggered: { root.btOwesStop=true;root.btAdapter.discovering=true } }
  Timer { interval: 1e3; repeat: true; running: !root.btScanning&&root.btOwesStop&&root.btAdapter!==null&&root.btAdapter.discovering; onTriggered: root.btAdapter.discovering=false }
  Connections { target: root.btAdapter; function onDiscoveringChanged() { if(root.btAdapter&&!root.btAdapter.discovering)root.btOwesStop=false } }
  readonly property string settingsTitle: settingsFocus==="storage"?strings.t("storage.title"):settingsFocus==="system"?strings.t("system.title"):settingsFocus==="notifications"?strings.t("notifications.title"):settingsFocus==="clipboard"?strings.t("clipboard.title"):settingsFocus==="wifi"?strings.t("wifi.title"):settingsFocus==="bluetooth"?strings.t("bluetooth.title"):settingsFocus==="weather"?strings.t("weather.title"):settingsFocus==="clocks"?strings.t("clocks.title"):settingsFocus==="agents"?strings.t("agents.title"):strings.t("battery.title")
  readonly property string settingsGlyph: settingsFocus==="storage"?"󰋊":settingsFocus==="system"?"󰍛":settingsFocus==="notifications"?"󰂚":settingsFocus==="clipboard"?"󰅌":settingsFocus==="wifi"?root.connectedWifi?"󰤨":Networking.wifiEnabled?"󰤭":"󰤮":settingsFocus==="bluetooth"?root.btAdapter&&root.btAdapter.enabled?root.btConnectedName!==""?"󰂱":"󰂯":"󰂲":settingsFocus==="weather"?root.weatherReport?root.weatherReport.glyph:"󰖐":settingsFocus==="clocks"?"󰥔":settingsFocus==="agents"?"󱚣":root.batteryGlyph
  readonly property string settingsStatus: settingsFocus==="storage"?root.storageMenuStatus:settingsFocus==="system"?root.systemMenuStatus:settingsFocus==="notifications"?root.notificationMenuStatus:settingsFocus==="clipboard"?root.clipboardMenuStatus:settingsFocus==="wifi"?root.wifiLabel:settingsFocus==="bluetooth"?root.btLabel:settingsFocus==="weather"?root.weatherMenuStatus:settingsFocus==="clocks"?root.clocksMenuStatus:settingsFocus==="agents"?root.agentsMenuStatus:root.batteryStateLabel+(root.batteryInfo.rate?" · "+root.batteryReading("rate"):"")
  readonly property var batteryDevice: UPower.displayDevice; readonly property bool batteryPresent: !!(batteryDevice&&batteryDevice.isPresent)
  readonly property real batteryFraction: batteryPresent?Math.max(0,Math.min(1,Number(batteryDevice.percentage)||0)):0; readonly property color batteryLevelColor: batteryFraction>.7?green:batteryFraction>=.3?yellow:red
  readonly property string batteryGlyph: { if(!batteryPresent)return"󰂑";if(!UPower.onBattery&&batteryDevice.state!==UPowerDeviceState.FullyCharged){var chargingIcons=["󰢜","󰂆","󰂇","󰂈","󰢝","󰂉","󰢞","󰂊","󰂋","󰂅"];return chargingIcons[Math.max(0,
  Math.min(9,Math.floor(batteryFraction*10)))]}var icons=["󰁺","󰁻","󰁼","󰁽","󰁾","󰁿","󰂀","󰂁","󰂂","󰁹"];return icons[Math.max(0,Math.min(9,Math.floor(batteryFraction*10)))] }
  readonly property bool batteryPageActive: settingsMenuOpen&&settingsFocus==="battery"; readonly property string batteryStateLabel: { if(!batteryPresent)return strings.t("battery.notDetected");if(batteryDevice.state===UPowerDeviceState.FullyCharged)return strings.t("battery.fullyCharged");return UPower.onBattery?strings.t("battery.discharging"):strings.t("battery.charging") }
  readonly property bool acOnline: !UPower.onBattery; property bool powerReady: false; property bool lastAcOnline: false; property real chargeFill: 0; property real chargePop: 1; Timer {
    interval: 2e3; running: true; onTriggered: { root.lastAcOnline=root.acOnline;root.powerReady=true } }
  NumberAnimation { id: chargeFillAnim; target: root; property: "chargeFill"; from: 0; to: root.batteryFraction; duration: 900; easing.type: Easing.OutCubic }
  NumberAnimation { id: chargePopAnim; target: root; property: "chargePop"; from: .4; to: 1; duration: 480; easing.type: Easing.OutBack }
  readonly property string chargeTitle: batteryDevice&&batteryDevice.state===UPowerDeviceState.FullyCharged?strings.t("battery.fullyCharged"):strings.t("battery.charging"); readonly property string powerSubtitle: { var reading=root.batteryReading("time");return reading&&reading!=="—"?reading:"" }
  onAcOnlineChanged: { if(!powerReady||!batteryPresent)return;if(acOnline===lastAcOnline)return;lastAcOnline=acOnline;refreshBattery();if(acOnline)playChargingArrival();else{chargeFill=batteryFraction;showTakeover("unplugged",
  "",strings.t("battery.onBattery"),"",batteryFraction,2400)} }
  property var batteryInfo: ({}); property var batteryUsage: ({}); property var batteryHistory: ({columns:[],screen:0,used:0}); property var powerProfiles: []; property string activePowerProfile: ""
  readonly property string batteryStateDir: { var stateHome=Quickshell.env("XDG_STATE_HOME");if(!stateHome)stateHome=Quickshell.env("HOME")+"/.local/state";return stateHome+"/omarchy/battery" }
  FileView { id: batteryUsageFile; path: root.batteryStateDir+"/usage.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: { var raw=text();if(raw.length>65536)return;try{var parsed=JSON.parse(raw);if(!parsed||typeof parsed!=="object"||Array.isArray(parsed))return;root.batteryUsage=parsed;root.batteryHistory=BatteryModel.usageSummary(parsed,
    Math.floor(Date.now()/1e3))}catch(e){} } }
  Process { id: batteryStatusProc; command: ["omarchy-battery-status","--shell"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { var parsed=BatteryModel.parseStatus(text);if(Object.keys(parsed).length>0)root.batteryInfo=parsed } } }
  Process { id: powerProfilesProc; command: ["powerprofilesctl","list"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.powerProfiles=BatteryModel.parseProfiles(text) } }
  Process { id: activePowerProfileProc; command: ["powerprofilesctl","get"]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: { var profile=text.trim();if(/^[A-Za-z0-9_-]{1,32}$/.test(profile))root.activePowerProfile=profile } } }
  Process { id: setPowerProfileProc }
  Timer { interval: 3e4; running: root.batteryPageActive; repeat: true; triggeredOnStart: true; onTriggered: root.refreshBattery() }
  Timer { id: powerProfileRecheck; interval: 1500; onTriggered: root.refreshBattery() }
  onBatteryPageActiveChanged: { if(batteryPageActive)refreshBattery() }
  property string tipText: ""; property string tipPending: ""; property var tipItem: null; property real tipCx: 0; Timer { id: tipTimer; interval: 280; onTriggered: { if(!root.tipItem)return;root.tipCx=root.tipItem.mapToItem(win.contentItem,root.tipItem.width/2,0).x;root.tipText=root.tipPending } }
  onPageChanged: { tipItem=null;tipText="";controlsMoreOpen=false;systemMoreOpen=false;controlDragging=false }
  onExpandedChanged: { if(!expanded){ controlsMoreOpen=false;systemMoreOpen=false } }
  onTakeoverChanged: { tipItem=null;tipText="" }
  FontMetrics { id: pillBaseMetrics; font.family: Style.font.family; font.pixelSize: 13; font.bold: true }
  FontMetrics { id: pillBodyMetrics; font.family: Style.font.family; font.pixelSize: 12 }
  FontMetrics { id: pillTitleMetrics; font.family: Style.font.family; font.pixelSize: 14; font.bold: true }
  FontMetrics { id: pillActionMetrics; font.family: Style.font.family; font.pixelSize: 10; font.bold: true }
  FontMetrics { id: pillGlyphMetrics; font.family: Style.font.family; font.pixelSize: 13 }
  FontMetrics { id: pillBadgeGlyphMetrics; font.family: Style.font.family; font.pixelSize: 18 }
  FontMetrics { id: pillWorkspaceMetrics; font.family: Style.font.family; font.pixelSize: 22; font.bold: true }
  FontMetrics { id: pillCapsMetrics; font.family: Style.font.family; font.pixelSize: 15; font.bold: true }
  FontMetrics { id: pillPowerPctMetrics; font.family: Style.font.family; font.pixelSize: 21; font.bold: true }
  FontMetrics { id: pillPowerSubMetrics; font.family: Style.font.family; font.pixelSize: 11 }
  readonly property string pillFontStamp: Style.font.family
  function pillTextWidth(role,text) {
    if(pillFontStamp===null)return 0
    var value=text===undefined||text===null?"":String(text)
    if(role==="base")return pillBaseMetrics.advanceWidth(value)
    if(role==="body")return pillBodyMetrics.advanceWidth(value)
    if(role==="title")return pillTitleMetrics.advanceWidth(value)
    if(role==="action")return pillActionMetrics.advanceWidth(value)
    if(role==="glyph")return pillGlyphMetrics.advanceWidth(value)
    if(role==="badgeGlyph")return pillBadgeGlyphMetrics.advanceWidth(value)
    if(role==="workspace")return pillWorkspaceMetrics.advanceWidth(value)
    if(role==="caps")return pillCapsMetrics.advanceWidth(value)
    if(role==="powerPct")return pillPowerPctMetrics.advanceWidth(value)
    if(role==="powerSub")return pillPowerSubMetrics.advanceWidth(value)
    return 0
  }
  function notificationActionWidth(label) { return IslandCore.pillActionWidth(pillTextWidth,label) }
  readonly property string powerTakeoverTitle: takeover==="charging"?chargeTitle:strings.t("battery.onBattery")
  readonly property var notificationLayout: IslandCore.pillNotificationLayout(pillTextWidth,notificationActions,tTitle,tBody)
  readonly property var volumeLayout: IslandCore.pillVolumeLayout(pillTextWidth,tTitle)
  readonly property var powerLayout: IslandCore.pillPowerLayout(pillTextWidth,Math.round(batteryFraction*100)+"%",powerTakeoverTitle,powerSubtitle)
  readonly property var badgeLayout: IslandCore.pillBadgeLayout(pillTextWidth,takeover,tTitle,tIcon)
  readonly property bool idleCharging: root.batteryPresent&&root.acOnline&&root.batteryDevice.state!==UPowerDeviceState.FullyCharged
  readonly property string idlePercentText: root.batteryPresent?Math.round(root.batteryFraction*100)+"%":""
  readonly property var idleToggleItems: root.statusItems.filter(function(i){return i.on&&(i.kind==="night"||i.kind==="awake"||i.kind==="dnd"||i.kind==="rec")})
  readonly property var idleToggleChips: root.idleToggleItems.map(function(i){return {kind:i.kind,glyph:i.glyph,label:i.label,urgent:i.urgent}})
  readonly property var idleTrailingStatusItems: root.statusItems.filter(function(i){return i.on&&!(i.kind==="night"||i.kind==="awake"||i.kind==="dnd"||i.kind==="rec")})
  readonly property var idleLayout: IslandCore.pillIdleLayout(pillTextWidth,{
    charging:root.idleCharging,
    hasMedia:root.hasMedia,
    terminal:root.terminalBackgroundAlive&&!root.terminalOpen,
    timer:root.timerActive,
    timerText:root.timerText,
    clockText:Qt.formatTime(root.clockDate,"h:mm AP"),
    percentText:root.idlePercentText,
    mediaTitle:root.hasMedia?String(root.player.trackTitle||""):"",
    toggleChips:root.idleToggleChips,
    privacyGlyphs:root.privacyItems.filter(function(i){return i.on}).map(function(i){return i.glyph}),
    statusGlyphs:root.idleTrailingStatusItems.map(function(i){return i.glyph})
  })
  readonly property bool idleSplitActive: root.idle&&root.idleLayout.split
  readonly property real compactW: root.idleLayout.primaryWidth
  readonly property real compactH: 32; readonly property real topGap: 4; readonly property real maxCardW: 460
  readonly property real pageTop: 14; readonly property real tabBarHeight: 52; readonly property real tabBarBottomMargin: 10; readonly property real pageTabGap: 8; readonly property real tabReserve: 70
  readonly property int controlsFooterChips: root.footerPanels.length + root.barWidgets.length + root.trayVisibleItems.length + (root.trayOverflow > 0 ? 1 : 0)
  readonly property real controlsFooterHeight: IslandCore.pillFooterHeight({ chips: root.controlsFooterChips })
  readonly property real maxCardH: 246; readonly property real systemMenuHeight: 380; readonly property real storageMenuHeight: 380; readonly property real timerMenuHeight: 332; readonly property real notifMenuWidth: 540; readonly property real notifMenuHeight: 440;
  readonly property real nowHeight: IslandCore.pillNowHeight({ hasMedia: root.hasMedia })
  readonly property real controlsHeight: IslandCore.pillControlsHeight({ hasSource: root.source !== null, brightness: root.brightnessAvailable, footerHeight: root.controlsFooterHeight, moreOpen: root.controlsMoreOpen }) + (root.controlsMoreOpen ? 32 : 0)
  readonly property real systemHeight: IslandCore.pillSystemHeight({ moreOpen: root.systemMoreOpen })
  readonly property var tabBarTabs: {
    var tabs = [
      { key: "media", glyph: "󰎈", label: strings.t("tabs.media"), tip: strings.t("tabs.mediaTip") },
      { key: "audio", glyph: "󰕾", label: strings.t("tabs.audio"), tip: strings.t("tabs.audioTip") },
      { key: "system", glyph: "󰍛", label: strings.t("tabs.system"), tip: strings.t("tabs.systemTip") }
    ]
    if (root.lyricsEnabled) tabs.push({ key: "lyrics", glyph: "󰐤", label: strings.t("tabs.lyrics"), tip: strings.t("tabs.lyricsTip") })
    return tabs
  }
  readonly property bool autoHide: !(settings&&settings.autoHide===false); readonly property real tuckedPeek: 3; readonly property real hoverMargin: 24; readonly property bool desktopEmpty: { var ws=Hyprland.focusedWorkspace;return!(ws&&ws.toplevels&&ws.toplevels.values.length>0) }
  readonly property bool pillObstructedNow: { var _tick=root.hyprTick; return _tick>=0&&IslandCore.hyprlandPillObstructed(root,coreEnv) }
  readonly property bool panelOpen: { var list=Quickshell.windows?Quickshell.windows.values:[];for(var i=0;i<list.length;i++){var w=list[i];if(!w||w.open!==true)continue;var owner=w.owner;var id=owner?String(owner.moduleName||""):"";
  if(id==="")continue;for(var j=0;j<panelCatalog.length;j++)if(sameWidget(id,panelCatalog[j].id))return true;for(var k=0;k<barWidgets.length;k++)if(sameWidget(id,barWidgets[k].id))return true}
  return false }
  readonly property bool tucked: autoHide&&!menuSwitching&&pillObstructedNow&&takeover===""&&!expanded&&!panelOpen&&!terminalBackgroundRunning; onPlayingChanged: { if(playing&&hasMedia)peekPop(3e3);if(root.hasMedia){root.clockHold=true;clockHoldTimer.restart()} }
  readonly property string screenshotDir: { var env=Quickshell.env("OMARCHY_SCREENSHOT_DIR");return env!==undefined&&env!==null&&String(env)!==""?String(env):Quickshell.env("HOME")+"/Pictures/Screenshots" }
  property string lastShot: ""; property bool shotBaseline: false; Process { id: shotProc; command: ["sh","-c",'ls -t1 "$1" 2>/dev/null | head -1',"sh",root.screenshotDir]; stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.noteShot(text.trim()) } }
  FileView { path: root.screenshotDir+"/"; watchChanges: true; printErrors: false; onFileChanged: { if(!shotProc.running)shotProc.running=true } }
  readonly property real targetW: { if(menuSwitching)return compactW;if(terminalOpen)return terminalWidth;if(launcherOpen)return launcherWidth;if(trayMenuOpen)return maxCardW;if(settingsMenuOpen&&settingsFocus==="notifications")return notifMenuWidth;if(takeover==="notif")return notificationLayout.width;
  if(takeover==="volume"||takeover==="brightness")return volumeLayout.width;if(takeover==="charging"||takeover==="unplugged")return powerLayout.width;if(takeover==="workspace"||takeover==="caps")return badgeLayout.width;
  if(expanded)return maxCardW;return compactW }
  readonly property real targetH: { if(menuSwitching)return compactH;if(terminalOpen)return terminalHeight;if(launcherOpen)return launcherHeight;if(trayMenuOpen){var rows=trayMenuRows();var content=0;for(var i=0;i<rows.length;
  i++)content+=rows[i].isSeparator?9:28;return Math.max(132,Math.min(maxCardH,62+content+4))}if(takeover==="notif")return 68;if(takeover==="volume"||takeover==="brightness")return 48;
  if(takeover==="charging"||takeover==="unplugged")return 58;if(takeover==="workspace"||takeover==="caps")return 44;if(settingsMenuOpen)return settingsFocus==="system"?systemMenuHeight:settingsFocus==="storage"?storageMenuHeight:settingsFocus==="timer"?timerMenuHeight:settingsFocus==="notifications"?notifMenuHeight:maxCardH;if(expanded)return page===0?root.nowHeight:page===1?root.controlsHeight:page===2?root.systemHeight:maxCardH;
  return compactH }
  QsMenuOpener { id: trayMenuOpener; menu: root.trayMenuOwner?root.trayMenuOwner.menu:null }
  function reconcileSettings() { return IslandCore.reconcileSettings(root,coreEnv) }
  function saveSettingsCache() { return IslandCore.saveSettingsCache(root,coreEnv) }
  function restoreSettings(effective) { return IslandCore.restoreSettings(root,coreEnv,effective) }
  function saveOpacity(v) { return IslandCore.saveOpacity(root,coreEnv,v) }
  function saveLiquidGlass(on) { return IslandCore.saveLiquidGlass(root,coreEnv,on) }
  function toggleLiquidGlass() { return IslandCore.toggleLiquidGlass(root,coreEnv) }
  function pickPlayer() { return IslandCore.pickPlayer(root,coreEnv) }
  function fmt(sec) { return IslandCore.fmt(root,coreEnv,sec) }
  function anchorPosition(seconds) { return IslandCore.anchorPosition(root,coreEnv,seconds) }
  function syncPosition() { return IslandCore.syncPosition(root,coreEnv) }
  function tickPosition() { return IslandCore.tickPosition(root,coreEnv) }
  function lyricsInfo() { return IslandCore.lyricsInfo(root,coreEnv) }
  function lyricsQueries(info) { return IslandCore.lyricsQueries(root,coreEnv,info) }
  function cachedLyrics(info) { return IslandCore.cachedLyrics(root,coreEnv,info) }
  function fetchLyrics() { return IslandCore.fetchLyrics(root,coreEnv) }
  function nextLyricsQuery(serial) { return IslandCore.nextLyricsQuery(root,coreEnv,serial) }
  function adoptLyrics(raw) { return IslandCore.adoptLyrics(root,coreEnv,raw) }
  function cacheLyrics(built) { return IslandCore.cacheLyrics(root,coreEnv,built) }
  function handleGetLyrics(text) { return IslandCore.handleGetLyrics(root,coreEnv,text) }
  function handleSearchLyrics(text) { return IslandCore.handleSearchLyrics(root,coreEnv,text) }
  function seekTo(seconds) { return IslandCore.seekTo(root,coreEnv,seconds) }
  function nudgeLyrics(delta) { return IslandCore.nudgeLyrics(root,coreEnv,delta) }
  function hexColor(c) { return IslandCore.hexColor(root,coreEnv,c) }
  function mixColor(from, to, amount) { return IslandCore.mixColor(root,coreEnv,from,to,amount) }
  function smoothstep(edge0, edge1, x) { return IslandCore.smoothstep(root,coreEnv,edge0,edge1,x) }
  function escapeHtml(text) { return IslandCore.escapeHtml(root,coreEnv,text) }
  function lyricHeat(word) { return IslandCore.lyricHeat(root,coreEnv,word) }
  function lyricHtml(line) { return IslandCore.lyricHtml(root,coreEnv,line) }
  function lyricGlowHtml(line) { return IslandCore.lyricGlowHtml(root,coreEnv,line) }
  function showTakeover(kind, icon, title, body, value, ms) { return IslandCore.showTakeover(root,coreEnv,kind,icon,title,body,value,ms) }
  function endTakeover() { return IslandCore.endTakeover(root,coreEnv) }
  function handleNotification(notification) { return IslandCore.handleNotification(root,coreEnv,notification) }
  function notifyStorePrepared(code) { var ok=IslandCore.notificationPrepareDone(root,coreEnv,code); if(!ok)console.warn("OmaIsland: cannot prepare notification state folder"); return ok }
  function flushNotificationStore(closing) { var left=IslandCore.flushNotificationStore(root,coreEnv,closing); if(!closing&&left&&(left.live||left.history||left.quiet)&&root.notifSaveTimerRef&&!root.notifSaveTimerRef.running)root.notifSaveTimerRef.running=true; return left }
  function acceptNotificationLive(raw) { var n=IslandCore.acceptNotificationLive(root,coreEnv,raw); if(root.notifLiveLoaded&&root.notificationUnsaved&&root.notificationUnsaved.live)root.flushNotificationStore(false); return n }
  function acceptNotificationHistory(raw) { var n=IslandCore.acceptNotificationHistory(root,coreEnv,raw); if(root.notifHistoryLoaded&&root.notificationUnsaved&&root.notificationUnsaved.history)root.flushNotificationStore(false); return n }
  function acceptNotificationQuiet(raw) { var n=IslandCore.acceptNotificationQuiet(root,coreEnv,raw); if(root.notifQuietLoaded&&root.notificationUnsaved&&root.notificationUnsaved.quiet)root.flushNotificationStore(false); return n }
  function expireNotificationsDue() { return IslandCore.expireNotificationsDue(root,coreEnv) }
  function finishTakeover() { return IslandCore.finishTakeover(root,coreEnv) }
  function dismissNotification() { return IslandCore.dismissNotification(root,coreEnv) }
  function invokeNotification(actionIndex) { return IslandCore.invokeNotification(root,coreEnv,actionIndex) }
  function openNotificationActions() { return IslandCore.openNotificationActions(root,coreEnv) }
  function notificationRowDeeds(row, senderActions) { return IslandCore.notificationRowDeeds(root,coreEnv,row,senderActions) }
  function activateNewestNotification() { return IslandCore.activateLiveNotification(root,coreEnv) }
  function activateLiveNotification(key) { return IslandCore.activateLiveNotification(root,coreEnv,key) }
  function invokeLiveNotification(key, index) { return IslandCore.invokeLiveNotification(root,coreEnv,key,index) }
  function invokeHistoryNotification(key, index) { return IslandCore.invokeHistoryNotification(root,coreEnv,key,index) }
  function dismissLiveNotification(key) { return IslandCore.dismissLiveNotification(root,coreEnv,key) }
  function clearAllLiveNotifications(reason) { return IslandCore.clearAllLiveNotifications(root,coreEnv,reason) }
  function dismissNotificationsBySummary(summary) { return IslandCore.dismissNotificationsBySummary(root,coreEnv,summary) }
  function requestNotificationClear() { return IslandCore.requestNotificationClear(root,coreEnv) }
  function requestNotificationDelete(key) { return IslandCore.requestNotificationDelete(root,coreEnv,key) }
  function resetNotificationMenu() { return IslandCore.resetNotificationMenu(root,coreEnv) }
  function openNotificationMenu() { return IslandCore.openNotificationMenu(root,coreEnv) }
  function openNotificationsMenu() { return IslandCore.openNotificationsMenu(root,coreEnv) }
  function setNotificationQuery(value) { return IslandCore.setNotificationQuery(root,coreEnv,value) }
  function setNotificationHoverGroup(key) { return IslandCore.setNotificationHoverGroup(root,coreEnv,key) }
  function clearNotificationHoverGroup(key) { return IslandCore.clearNotificationHoverGroup(root,coreEnv,key) }
  function expandNotificationGroup(key) { return IslandCore.expandNotificationGroup(root,coreEnv,key) }
  function toggleNotificationGroup(key, currentlyExpanded) { return IslandCore.toggleNotificationGroup(root,coreEnv,key,currentlyExpanded) }
  function handleNotificationKey(event) { return IslandCore.handleNotificationKey(root,coreEnv,event) }
  function setNotificationDnd(value) { return IslandCore.setNotificationDnd(root,coreEnv,value===true||value==="on"||value==="1"||value==="true"||value==="yes") }
  function toggleNotificationDnd(value) { return IslandCore.toggleNotificationDnd(root,coreEnv,value) }
  function notificationProbe() { return IslandCore.notificationProbe(root,coreEnv) }
  function notificationIpcAct() { return IslandCore.notificationIpcAct(root,coreEnv) }
  function showVolume() { return IslandCore.showVolume(root,coreEnv) }
  function weatherImperial(raw) { return IslandCore.weatherImperial(root,coreEnv,raw) }
  function refreshWeatherIfShown() { return IslandCore.refreshWeatherIfShown(root,coreEnv) }
  function pressStatus(kind) { return IslandCore.pressStatus(root,coreEnv,kind) }
  function applyWeather(raw) { return IslandCore.applyWeather(root,coreEnv,raw) }
  function refreshWeather(force) { return IslandCore.refreshWeather(root,coreEnv,force) }
  function applyAgents(raw) { return IslandCore.applyAgents(root,coreEnv,raw) }
  function refreshAgents() { return IslandCore.refreshAgents(root,coreEnv) }
  function refreshStatus() { return IslandCore.refreshStatus(root,coreEnv) }
  function syncWifiScanner() { return IslandCore.syncWifiScanner(root,coreEnv) }
  function pushHist(arr, v) { return IslandCore.pushHist(root,coreEnv,arr,v) }
  function rate(bytes) { return IslandCore.rate(root,coreEnv,bytes) }
  function scrollVolume(dir) { return IslandCore.scrollVolume(root,coreEnv,dir) }
  function toggleMute() { return IslandCore.toggleMute(root,coreEnv) }
  function toggleMicMute() { return IslandCore.toggleMicMute(root,coreEnv) }
  function volGlyph() { return IslandCore.volGlyph(root,coreEnv) }
  function launch(cmd) { return IslandCore.launch(root,coreEnv,cmd) }
  function rankLauncherMenuMatches(query, limit) { return IslandCore.rankLauncherMenuMatches(root,coreEnv,query,limit) }
  function embeddedMenuResults(query) { return IslandCore.embeddedMenuResults(root,coreEnv,query) }
  function launcherMenuTitle() { return IslandCore.launcherMenuTitle(root,coreEnv) }
  function launcherMenuCanGoBack() { return IslandCore.launcherMenuCanGoBack(root,coreEnv) }
  function enterLauncherMenu(id, pushHistory) { return IslandCore.enterLauncherMenu(root,coreEnv,id,pushHistory) }
  function enterLauncherKeybindings() { return IslandCore.enterLauncherKeybindings(root,coreEnv) }
  function backLauncherMenu() { return IslandCore.backLauncherMenu(root,coreEnv) }
  function launcherMenuProviderSpec(name) { return IslandCore.launcherMenuProviderSpec(root,coreEnv,name) }
  function launcherMenuShellQuote(value) { return IslandCore.launcherMenuShellQuote(root,coreEnv,value) }
  function launcherProviderAction(provider, value) { return IslandCore.launcherProviderAction(root,coreEnv,provider,value) }
  function launcherProviderIcon(provider) { return IslandCore.launcherProviderIcon(root,coreEnv,provider) }
  function launcherProviderLabel(provider, value) { return IslandCore.launcherProviderLabel(root,coreEnv,provider,value) }
  function loadLauncherMenuProvider(id) { return IslandCore.loadLauncherMenuProvider(root,coreEnv,id) }
  function markLauncherMenuProviderLoaded(id) { return IslandCore.markLauncherMenuProviderLoaded(root,coreEnv,id) }
  function mergeLauncherMenuProviderRows(raw, id, provider) { return IslandCore.mergeLauncherMenuProviderRows(root,coreEnv,raw,id,provider) }
  function loadLauncherMenuProvidersForSearch(query) { return IslandCore.loadLauncherMenuProvidersForSearch(root,coreEnv,query) }
  function activateLauncherMenuEntry(entry) { return IslandCore.activateLauncherMenuEntry(root,coreEnv,entry) }
  function runLauncherMenuAction(id, action) { return IslandCore.runLauncherMenuAction(root,coreEnv,id,action) }
  function evaluateLauncherMenuGuards() { return IslandCore.evaluateLauncherMenuGuards(root,coreEnv) }
  function terminalColorToHex(value) { return IslandCore.terminalColorToHex(root,coreEnv,value) }
  function terminalPalette() { return IslandCore.terminalPalette(root,coreEnv) }
  function terminalSend(message) { return IslandCore.terminalSend(root,coreEnv,message) }
  function terminalFlush() { return IslandCore.terminalFlush(root,coreEnv) }
  function terminalResize() { return IslandCore.terminalResize(root,coreEnv) }
  function handleTerminalMessage(line) { return IslandCore.handleTerminalMessage(root,coreEnv,line) }
  function openTerminal() { return IslandCore.openTerminal(root,coreEnv) }
  function closeTerminal() { return IslandCore.closeTerminal(root,coreEnv) }
  function toggleTerminal() { return IslandCore.toggleTerminal(root,coreEnv) }
  function killTerminal() { return IslandCore.killTerminal(root,coreEnv) }
  function requestTerminalKill() { return IslandCore.requestTerminalKill(root,coreEnv) }
  function cancelTerminal() { return IslandCore.cancelTerminal(root,coreEnv) }
  function clearTerminal() { return IslandCore.clearTerminal(root,coreEnv) }
  function terminalPaste() { return IslandCore.terminalPaste(root,coreEnv) }
  function terminalCopy() { return IslandCore.terminalCopy(root,coreEnv) }
  function terminalShortcut(event) { return IslandCore.terminalShortcut(root,coreEnv,event) }
  function terminalKeyPressed(event) { return IslandCore.terminalKeyPressed(root,coreEnv,event) }
  function terminalModifier(event) { return IslandCore.terminalModifier(root,coreEnv,event) }
  function terminalCsi(final, event, code) { return IslandCore.terminalCsi(root,coreEnv,final,event,code) }
  function terminalKeySequence(event) { return IslandCore.terminalKeySequence(root,coreEnv,event) }
  function openLauncher(query) { return IslandCore.openLauncher(root,coreEnv,query) }
  function closeLauncher() { return IslandCore.closeLauncher(root,coreEnv) }
  function toggleLauncher() { return IslandCore.toggleLauncher(root,coreEnv) }
  function setLauncherQuery(value) { return IslandCore.setLauncherQuery(root,coreEnv,value) }
  function moveLauncher(delta) { return IslandCore.moveLauncher(root,coreEnv,delta) }
  function activateLauncher() { return IslandCore.activateLauncher(root,coreEnv) }
  function activateLauncherResult(result) { return IslandCore.activateLauncherResult(root,coreEnv,result) }
  function launchDesktopEntry(entry) { return IslandCore.launchDesktopEntry(root,coreEnv,entry) }
  function stopLauncherFileSearch() { return IslandCore.stopLauncherFileSearch(root,coreEnv) }
  function startLauncherFileSearch() { return IslandCore.startLauncherFileSearch(root,coreEnv) }
  function acceptLauncherFiles(raw, serial) { return IslandCore.acceptLauncherFiles(root,coreEnv,raw,serial) }
  function acceptLauncherMenu(raw, extension) { return IslandCore.acceptLauncherMenu(root,coreEnv,raw,extension) }
  function rebuildLauncherMenuModel() { return IslandCore.rebuildLauncherMenuModel(root,coreEnv) }
  function acceptLauncherMenuLanguage(raw) { return IslandCore.acceptLauncherMenuLanguage(root,coreEnv,raw) }
  function acceptLauncherMenuCatalog(raw) { return IslandCore.acceptLauncherMenuCatalog(root,coreEnv,raw) }
  function sameWidget(left, right) { return IslandCore.sameWidget(root,coreEnv,left,right) }
  function hasBarEntry(id) { return IslandCore.hasBarEntry(root,coreEnv,id) }
  function isNativeBarWidget(id) { return IslandCore.isNativeBarWidget(root,coreEnv,id) }
  function barWidgetGlyph(id, name) { return IslandCore.barWidgetGlyph(root,coreEnv,id,name) }
  function hasAccessibleBarWidget(id) { return IslandCore.hasAccessibleBarWidget(root,coreEnv,id) }
  function refreshBarWidgets() { return IslandCore.refreshBarWidgets(root,coreEnv) }
  function applyBarWidgets(raw) { return IslandCore.applyBarWidgets(root,coreEnv,raw) }
  function menuForBarWidget(id) { return IslandCore.menuForBarWidget(root,coreEnv,id) }
  function openPanel(id) { return IslandCore.openPanel(root,coreEnv,id) }
  function toggleSettingsMenu(section) { return IslandCore.toggleSettingsMenu(root,coreEnv,section) }
  function closeSettingsMenu() { return IslandCore.closeSettingsMenu(root,coreEnv) }
  function openClipboardMenu() { return IslandCore.openClipboardMenu(root,coreEnv) }
  function resetClipboardMenu() { return IslandCore.resetClipboardMenu(root,coreEnv) }
  function acceptClipboardHistory(raw, failed) { return IslandCore.acceptClipboardHistory(root,coreEnv,raw,failed) }
  function reloadClipboardHistory() { return IslandCore.reloadClipboardHistory(root,coreEnv) }
  function saveClipboardHistory(entries) { return IslandCore.saveClipboardHistory(root,coreEnv,entries) }
  function setClipboardQuery(value) { return IslandCore.setClipboardQuery(root,coreEnv,value) }
  function selectClipboard(index) { return IslandCore.selectClipboard(root,coreEnv,index) }
  function moveClipboard(delta) { return IslandCore.moveClipboard(root,coreEnv,delta) }
  function pasteClipboardRow(index) { return IslandCore.pasteClipboardRow(root,coreEnv,index) }
  function copyClipboardRow(index) { return IslandCore.copyClipboardRow(root,coreEnv,index) }
  function openClipboardRow(index) { return IslandCore.openClipboardRow(root,coreEnv,index) }
  function deleteClipboardRow(index) { return IslandCore.deleteClipboardRow(root,coreEnv,index) }
  function requestClipboardDelete(index) { return IslandCore.deleteClipboardRow(root,coreEnv,index) }
  function requestClipboardClear() { return IslandCore.requestClipboardClear(root,coreEnv) }
  function cancelClipboardClear() { return IslandCore.cancelClipboardClear(root,coreEnv) }
  function openSystemMenu() { return IslandCore.openSystemMenu(root,coreEnv) }
  function resetSystemMenu() { return IslandCore.resetSystemMenu(root,coreEnv) }
  function applySystemQuick(raw) { return IslandCore.applySystemQuick(root,coreEnv,raw) }
  function applySystemSnapshot(raw) { return IslandCore.applySystemSnapshot(root,coreEnv,raw) }
  function refreshSystem() { return IslandCore.refreshSystem(root,coreEnv) }
  function toggleSystemPause() { return IslandCore.toggleSystemPause(root,coreEnv) }
  function setSystemQuery(value) { return IslandCore.setSystemQuery(root,coreEnv,value) }
  function selectSystem(pid) { return IslandCore.selectSystem(root,coreEnv,pid) }
  function moveSystem(delta) { return IslandCore.moveSystem(root,coreEnv,delta) }
  function cycleSystemSort(dir) { return IslandCore.cycleSystemSort(root,coreEnv,dir) }
  function toggleSystemAppsOnly() { return IslandCore.toggleSystemAppsOnly(root,coreEnv) }
  function requestSystemKill(signal) { return IslandCore.requestSystemKill(root,coreEnv,signal) }
  function handleSystemKey(event) { return IslandCore.handleSystemKey(root,coreEnv,event) }
  function openStorageMenu() { return IslandCore.openStorageMenu(root,coreEnv) }
  function resetStorageMenu() { return IslandCore.resetStorageMenu(root,coreEnv) }
  function applyStorageSnapshot(raw) { return IslandCore.applyStorageSnapshot(root,coreEnv,raw) }
  function refreshStorage() { return IslandCore.refreshStorage(root,coreEnv) }
  function selectStorage(index) { return IslandCore.selectStorage(root,coreEnv,index) }
  function moveStorage(delta) { return IslandCore.moveStorage(root,coreEnv,delta) }
  function handleStorageKey(event) { return IslandCore.handleStorageKey(root,coreEnv,event) }
  function confirmClipboardClear() { return IslandCore.confirmClipboardClear(root,coreEnv) }
  function cancelConfirmation() { return IslandCore.cancelConfirmation(root,coreEnv) }
  function confirmPendingAction() { return IslandCore.confirmPendingAction(root,coreEnv) }
  function handleConfirmKey(event) { return IslandCore.handleConfirmKey(root,coreEnv,event) }
  function handleClipboardKey(event) { return IslandCore.handleClipboardKey(root,coreEnv,event) }
  function clipboardFileUrl(path) { return IslandCore.clipboardFileUrl(root,coreEnv,path) }
  function openClipboardFile(path) { return IslandCore.openClipboardFile(root,coreEnv,path) }
  function syncClipboardShortcut() { return IslandCore.syncClipboardShortcut(root,coreEnv) }
  function applyClipboardShortcutBinding(raw) { return IslandCore.applyClipboardShortcutBinding(root,coreEnv,raw) }
  function handleHyprlandEvent(name, data) { return IslandCore.handleHyprlandEvent(root,coreEnv,name,data) }
  function openLyricsPage() { return IslandCore.openLyricsPage(root,coreEnv) }
  function openWifiPrompt(row) { return IslandCore.openWifiPrompt(root,coreEnv,row) }
  function closeWifiPrompt() { return IslandCore.closeWifiPrompt(root,coreEnv) }
  function wifiConnectSucceeded() { return IslandCore.wifiConnectSucceeded(root,coreEnv) }
  function wifiConnectFailed() { return IslandCore.wifiConnectFailed(root,coreEnv) }
  function submitWifiPrompt() { return IslandCore.submitWifiPrompt(root,coreEnv) }
  function openSettingsContext(kind, row, x, y) { return IslandCore.openSettingsContext(root,coreEnv,kind,row,x,y) }
  function closeSettingsContext() { return IslandCore.closeSettingsContext(root,coreEnv) }
  function settingsContextAction(action) { return IslandCore.settingsContextAction(root,coreEnv,action) }
  function trayLabel(item) { return IslandCore.trayLabel(root,coreEnv,item) }
  function trayMenuRows() { return IslandCore.trayMenuRows(root,coreEnv) }
  function resetTrayMenu() { return IslandCore.resetTrayMenu(root,coreEnv) }
  function openTrayMenu(item) { return IslandCore.openTrayMenu(root,coreEnv,item) }
  function closeTrayMenu() { return IslandCore.closeTrayMenu(root,coreEnv) }
  function enterTraySubmenu(entry, title) { return IslandCore.enterTraySubmenu(root,coreEnv,entry,title) }
  function leaveTraySubmenu() { return IslandCore.leaveTraySubmenu(root,coreEnv) }
  function pressTrayItem(item, button) { return IslandCore.pressTrayItem(root,coreEnv,item,button) }
  function triggerTrayEntry(entry) { return IslandCore.triggerTrayEntry(root,coreEnv,entry) }
  function trayIconSymbolic(icon) { return IslandCore.trayIconSymbolic(root,coreEnv,icon) }
  function findNetDevice(type) { return IslandCore.findNetDevice(root,coreEnv,type) }
  function wifiSignalGlyph(strength) { return IslandCore.wifiSignalGlyph(root,coreEnv,strength) }
  function wifiIsSecured(security) { return IslandCore.wifiIsSecured(root,coreEnv,security) }
  function wifiNetworkFor(ssid) { return IslandCore.wifiNetworkFor(root,coreEnv,ssid) }
  function pressWifiRow(row) { return IslandCore.pressWifiRow(root,coreEnv,row) }
  function forgetWifiNetwork(row) { return IslandCore.forgetWifiNetwork(root,coreEnv,row) }
  function toggleWifiRadio() { return IslandCore.toggleWifiRadio(root,coreEnv) }
  function bluetoothLabel(dev) { return IslandCore.bluetoothLabel(root,coreEnv,dev) }
  function bluetoothKnown(dev) { return IslandCore.bluetoothKnown(root,coreEnv,dev) }
  function bluetoothDeviceFor(address) { return IslandCore.bluetoothDeviceFor(root,coreEnv,address) }
  function pressBluetoothRow(row) { return IslandCore.pressBluetoothRow(root,coreEnv,row) }
  function forgetBluetoothDevice(row) { return IslandCore.forgetBluetoothDevice(root,coreEnv,row) }
  function toggleBluetoothTrust(row) { return IslandCore.toggleBluetoothTrust(root,coreEnv,row) }
  function toggleBluetoothRadio() { return IslandCore.toggleBluetoothRadio(root,coreEnv) }
  function playChargingArrival() { return IslandCore.playChargingArrival(root,coreEnv) }
  function refreshBattery() { return IslandCore.refreshBattery(root,coreEnv) }
  function batteryReading(key) { return IslandCore.batteryReading(root,coreEnv,key) }
  function setPowerProfile(profile) { return IslandCore.setPowerProfile(root,coreEnv,profile) }
  function showTip(text, item) { return IslandCore.showTip(root,coreEnv,text,item) }
  function hideTip(item) { return IslandCore.hideTip(root,coreEnv,item) }
  function peekPop(ms) { return IslandCore.peekPop(root,coreEnv,ms) }
  function noteShot(name) { return IslandCore.noteShot(root,coreEnv,name) }
  PanelWindow { id: win; screen: Quickshell.screens.length>0?Quickshell.screens[0]:null; anchors { top: true }
    margins.top: 0; implicitWidth: 720; implicitHeight: 520; color: "transparent"; exclusionMode: ExclusionMode.Ignore; WlrLayershell.layer: WlrLayer.Top; WlrLayershell.namespace: "maestro-island"
    BackgroundEffect.blurRegion: root.liquidGlassActive && !glassBackdrop.ready ? pillBlurRegion : null
    Region { id: pillBlurRegion; x: Math.round(pill.x); y: Math.round(pill.y); width: Math.round(pill.width); height: Math.round(pill.height); radius: Math.round(pill.radius) }
    GlassBackdrop { id: glassBackdrop; anchors.fill: parent; hostWindow: win; active: root.liquidGlassActive; z: -10 }
    WlrLayershell.keyboardFocus: root.settingsMenuOpen||root.trayMenuOpen||root.wifiPromptOpen||root.launcherOpen||root.terminalOpen||root.confirmOpen?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None; mask: Region {
      item: hitZone }
    Item { id: keyCatcher; anchors.fill: parent; focus: (root.settingsMenuOpen||root.trayMenuOpen)&&!root.wifiPromptOpen&&!root.confirmOpen&&!(root.settingsMenuOpen&&(root.settingsFocus==="clipboard"||root.settingsFocus==="system"||root.settingsFocus==="notifications")); Keys.onPressed: function(event){ if(root.confirmOpen){root.handleConfirmKey(event);return} if(root.settingsMenuOpen&&root.settingsFocus==="storage"){root.handleStorageKey(event);return} if(event.key!==Qt.Key_Escape)return;event.accepted=true;if(root.terminalOpen)root.terminalSend({type:"escape"});else if(root.wifiPromptOpen)root.closeWifiPrompt();else if(root.trayMenuOpen){if(root.trayMenuDepth>0)root.leaveTraySubmenu();
      else root.closeTrayMenu()}else if(root.settingsContextOpen)root.closeSettingsContext();else root.closeSettingsMenu() } }
    Item { id: hitZone; readonly property bool wide: root.hovered||root.settingsMenuOpen||root.trayMenuOpen||root.forcedOpen||root.launcherOpen||root.terminalOpen||root.confirmOpen
      readonly property real spanW: root.terminalOpen?root.terminalWidth:root.launcherOpen?root.launcherWidth:root.settingsMenuOpen&&root.settingsFocus==="notifications"?root.notifMenuWidth:root.maxCardW
      readonly property real spanH: root.terminalOpen?root.terminalHeight:root.launcherOpen?root.launcherHeight:root.settingsMenuOpen&&root.settingsFocus==="system"?root.systemMenuHeight:root.settingsMenuOpen&&root.settingsFocus==="storage"?root.storageMenuHeight:root.settingsMenuOpen&&root.settingsFocus==="timer"?root.timerMenuHeight:root.settingsMenuOpen&&root.settingsFocus==="notifications"?root.notifMenuHeight:root.expanded?Math.max(root.maxCardH,root.targetH):root.maxCardH; x: wide?(parent.width-spanW)/2-root.hoverMargin:pill.x; y: 0; width: wide?spanW+2*root.hoverMargin:(pill.width+(root.idleSplitActive?root.idleLayout.gap+companionPill.width:0))
      height: wide?root.topGap+spanH+root.hoverMargin:pill.y+pill.height
      HoverHandler { id: islandHover; Component.onCompleted: parent=win.contentItem
        function overMainPill() {
          if (!root.idleSplitActive) return true
          return IslandCore.pillIdleHoverTarget(root.idleLayout, point.position.x - pill.x) === "main"
        }
        onHoveredChanged: {
          if (hovered) {
            leaveTimer.stop()
            if (root.expanded || overMainPill()) {
              root.forcedOpen = false
              root.hovered = true
            }
          } else {
            leaveTimer.restart()
          }
        }
        onPointChanged: {
          if (hovered && !root.hovered && !root.expanded && overMainPill()) {
            leaveTimer.stop()
            root.forcedOpen = false
            root.hovered = true
          }
        }
      } }
    Rectangle { id: pill
      readonly property real groupOffset: root.idleSplitActive ? -(root.idleLayout.companionWidth + root.idleLayout.gap) / 2 : 0
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.horizontalCenterOffset: groupOffset
      y: root.tucked?root.tuckedPeek-root.compactH:root.topGap; color: root.liquidGlassActive?"transparent":root.surfaceColor; clip: true; width: root.targetW; height: root.targetH
      radius: Math.min(root.targetH/2,28)
      readonly property bool animate: Style.duration(1) > 0
      // Liquid-glass pointer light, interactive press glow, and spring flex.
      property real ptrX: 0.5
      property real ptrY: 0.0
      property real ptrActive: pillPtrHover.hovered ? 1 : 0
      property real glowX: 0.5
      property real glowY: 0.5
      property real glowAmount: 0
      property real flexAmount: Math.min(1, (Math.abs(width - root.targetW) + Math.abs(height - root.targetH)) / 90)
      property real expandedAmount: root.expanded ? 1 : 0
      readonly property rect backdropRect: Qt.rect(
        pill.x / Math.max(1, win.width),
        pill.y / Math.max(1, win.height),
        pill.width / Math.max(1, win.width),
        pill.height / Math.max(1, win.height)
      )
      Behavior on ptrX { enabled: pill.animate; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
      Behavior on ptrY { enabled: pill.animate; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
      Behavior on ptrActive { enabled: pill.animate; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
      Behavior on glowAmount { enabled: pill.animate; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
      Behavior on expandedAmount { enabled: pill.animate; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
      // Anchored dead-center so width springs never cause horizontal drift.
      // Only horizontalCenterOffset springs when splitting/merging a companion capsule.
      Behavior on anchors.horizontalCenterOffset { enabled: pill.animate; SpringAnimation { spring: 6.2; damping: 0.64; epsilon: 0.25 } }
      Behavior on y { enabled: pill.animate; SpringAnimation { spring: 6.0; damping: 0.64; epsilon: 0.25 } }
      Behavior on width { enabled: pill.animate; SpringAnimation { spring: 6.2; damping: 0.62; epsilon: 0.25 } }
      Behavior on height { enabled: pill.animate; SpringAnimation { spring: 5.4; damping: 0.60; epsilon: 0.25 } }
      Behavior on radius { enabled: pill.animate; SpringAnimation { spring: 6.0; damping: 0.66; epsilon: 0.2 } }
      HoverHandler {
        id: pillPtrHover
        onPointChanged: {
          if (pill.width > 0 && pill.height > 0) {
            pill.ptrX = Math.max(0, Math.min(1, point.position.x / pill.width))
            pill.ptrY = Math.max(0, Math.min(1, point.position.y / pill.height))
          }
        }
      }
      PointHandler {
        acceptedButtons: Qt.LeftButton
        onActiveChanged: {
          if (active && pill.width > 0 && pill.height > 0) {
            pill.glowX = Math.max(0, Math.min(1, point.position.x / pill.width))
            pill.glowY = Math.max(0, Math.min(1, point.position.y / pill.height))
            pill.glowAmount = 1.0
            glowFade.restart()
          }
        }
      }
      Timer { id: glowFade; interval: 110; repeat: false; onTriggered: pill.glowAmount = 0 }
      property real hAcc: 0; property real vAcc: 0; property bool swiped: false; property bool dragged: false; WheelHandler {
        acceptedDevices: PointerDevice.Mouse|PointerDevice.TouchPad; orientation: Qt.Horizontal
        onWheel: function(event){gestureEnd.restart();if(pill.swiped||root.takeover!==""||root.settingsMenuOpen||root.trayMenuOpen||root.launcherOpen||root.terminalOpen)return;pill.hAcc+=event.angleDelta.x;if(Math.abs(pill.hAcc)>=60){root.page=pill.hAcc<0?(root.page+1)%root.pageCount:(root.page+root.pageCount-1)%root.pageCount;pill.swiped=true;pill.hAcc=0}} }
      WheelHandler { acceptedDevices: PointerDevice.Mouse|PointerDevice.TouchPad; orientation: Qt.Vertical
        onWheel: function(event){var dy=event.angleDelta.y;gestureEnd.restart();if(event.modifiers&Qt.ShiftModifier&&dy!==0&&!pill.swiped&&!root.settingsMenuOpen&&!root.trayMenuOpen&&!root.launcherOpen&&!root.terminalOpen){pill.hAcc+=dy;if(Math.abs(pill.hAcc)>=60){root.page=pill.hAcc<0?(root.page+1)%root.pageCount:(root.page+root.pageCount-1)%root.pageCount;pill.swiped=true;pill.hAcc=0}return}pill.vAcc+=dy;while(Math.abs(pill.vAcc)>=120){if(root.settingsMenuOpen||root.trayMenuOpen||root.launcherOpen||root.terminalOpen){pill.vAcc=0;return}root.scrollVolume(pill.vAcc);pill.vAcc-=pill.vAcc>0?120:-120}} }
      DragHandler { target: null; acceptedButtons: Qt.LeftButton; xAxis.enabled: true; yAxis.enabled: false; onTranslationChanged: { if(!active||pill.dragged||root.controlDragging||!root.expanded||root.takeover!==""||root.settingsMenuOpen||root.trayMenuOpen||root.launcherOpen||root.terminalOpen||Math.abs(translation.x)<40)return;root.page=translation.x<0?(root.page+1)%root.pageCount:(root.page+root.pageCount-1)%root.pageCount;
        pill.dragged=true }
        onActiveChanged: { if(!active)pill.dragged=false } }
      Timer { id: gestureEnd; interval: 220; onTriggered: { pill.swiped=false;pill.hAcc=0;pill.vAcc=0 } }
      TapHandler { acceptedButtons: Qt.MiddleButton; enabled: !root.terminalOpen; onTapped: Quickshell.execDetached(["wpctl","set-mute","@DEFAULT_AUDIO_SINK@","toggle"]) }
      SystemClock { id: clock; precision: root.expanded&&root.takeover===""&&root.page===0&&!root.hasMedia?SystemClock.Seconds:SystemClock.Minutes }
      LiquidGlass { id: glassBase; visible: root.liquidGlassActive; anchors.fill: parent; radius: pill.radius; tint: root.glassTint; tintAlpha: root.glassTintAlpha; sheen: 1; chroma: 0.52; backdrop: glassBackdrop.texture; backdropRect: pill.backdropRect; hasBackdrop: glassBackdrop.ready; pointerX: pill.ptrX; pointerY: pill.ptrY; pointerActive: pill.ptrActive; glowX: pill.glowX; glowY: pill.glowY; glowAmount: pill.glowAmount; flex: pill.flexAmount; expandedAmount: pill.expandedAmount; z: 0 }
      readonly property font baseFont: Qt.font({family:Style.font.family,pixelSize:13,bold:true}); Item { id: view; anchors.fill: parent; readonly property bool idle: root.takeover===""&&!root.expanded
        readonly property bool cardsHidden: root.settingsMenuOpen||root.trayMenuOpen||root.launcherOpen||root.terminalOpen; readonly property bool card0: root.takeover===""&&root.expanded&&!cardsHidden&&root.page===0
        readonly property bool card1: root.takeover===""&&root.expanded&&!cardsHidden&&root.page===1; readonly property bool card2: root.takeover===""&&root.expanded&&!cardsHidden&&root.page===2
        readonly property bool card3: root.takeover===""&&root.expanded&&!cardsHidden&&root.page===3
        Row { id: idlePrimaryRow; anchors.centerIn: parent; spacing: 10; opacity: view.idle?1:0; visible: opacity>0
          scale: view.idle ? 1.0 : 0.96
          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: view.idle ? Style.duration(50) : 0 }
              NumberAnimation { duration: Style.duration(view.idle ? 220 : 90); easing.type: Easing.OutCubic }
            }
          }
          Behavior on scale { enabled: pill.animate; SpringAnimation { spring: 6.2; damping: 0.66; epsilon: 0.005 } }
          DialNumber { text: Qt.formatTime(clock.date,"h:mm AP"); color: root.fg; font: pill.baseFont; anchors.verticalCenter: parent.verticalCenter }
          // Inline charging state: ring + bolt + percentage.
          Item { id: idleChargeRing; visible: root.idleCharging; width: 24; height: 24; anchors.verticalCenter: parent.verticalCenter
            scale: visible ? 1.0 : 0.72
            Behavior on scale { enabled: pill.animate; SpringAnimation { spring: 6.8; damping: 0.48; epsilon: 0.005 } }
            Canvas { id: idleChargeArc; anchors.fill: parent
              readonly property real level: Math.max(0,Math.min(1,root.batteryFraction))
              readonly property color levelColor: root.batteryLevelColor
              onLevelChanged: requestPaint()
              onLevelColorChanged: requestPaint()
              Component.onCompleted: requestPaint()
              onPaint: {
                var ctx=getContext("2d"); ctx.reset()
                var cx=width/2, cy=height/2, lw=2.4, r=Math.min(cx,cy)-lw/2-0.5
                ctx.lineWidth=lw; ctx.lineCap="round"
                ctx.beginPath(); ctx.arc(cx,cy,r,0,Math.PI*2)
                ctx.strokeStyle=Qt.rgba(levelColor.r,levelColor.g,levelColor.b,0.22); ctx.stroke()
                if(level>0.001){
                  ctx.beginPath(); ctx.arc(cx,cy,r,-Math.PI/2,-Math.PI/2+Math.PI*2*level)
                  ctx.strokeStyle=levelColor; ctx.stroke()
                }
              }
            }
            G { anchors.centerIn: parent; text: ""; color: root.batteryLevelColor; font.pixelSize: 11 }
          }
          DialNumber { visible: root.idleCharging&&root.idlePercentText!==""; text: root.idlePercentText; color: root.batteryLevelColor; font: pill.baseFont; anchors.verticalCenter: parent.verticalCenter }
          // Media state inside primary pill (when NOT charging — otherwise moves to companion pill).
          Item { visible: root.hasMedia&&!root.idleCharging; width: 16; height: 14; anchors.verticalCenter: parent.verticalCenter
            Repeater { model: [380,520,440,600]; delegate: Rectangle {
              required property int modelData; required property int index; x: index*4.5; width: 3; radius: 1.5; anchors.verticalCenter: parent.verticalCenter; color: root.playing?root.green:root.dim; height: 4
              SequentialAnimation on height { running: root.playing&&view.idle&&!root.idleCharging; loops: Animation.Infinite; NumberAnimation { to: 14; duration: modelData; easing.type: Easing.InOutSine }
                NumberAnimation { to: 3; duration: modelData*.9; easing.type: Easing.InOutSine } } } } }
          T { visible: root.hasMedia&&!root.idleCharging; width: Math.min(96,Math.ceil(root.pillTextWidth("body",text))); text: root.hasMedia?String(root.player.trackTitle||""):""; elide: Text.ElideRight; color: root.fg; anchors.verticalCenter: parent.verticalCenter }
          // Monochrome glyphs for active toggles (night light, stay awake, DND, recording).
          Repeater { model: root.idleToggleChips; delegate: Item {
            required property var modelData
            width: Math.max(14, Math.ceil(root.pillTextWidth("glyph", modelData.glyph)))
            height: 22; anchors.verticalCenter: parent.verticalCenter
            scale: toggleChipMouse.pressed ? 0.88 : (toggleChipMouse.containsMouse ? 1.08 : 1.0)
            Behavior on scale { enabled: pill.animate; SpringAnimation { spring: 7.2; damping: 0.52; epsilon: 0.004 } }
            G { anchors.centerIn: parent; text: modelData.glyph; color: root.fg; font.pixelSize: 13
              SequentialAnimation on opacity { running: modelData.kind==="rec"&&view.idle; loops: Animation.Infinite
                NumberAnimation { to: 0.45; duration: 750; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0; duration: 750; easing.type: Easing.InOutSine } } }
            MouseArea { id: toggleChipMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              onEntered: root.showTip(modelData.label||"",parent)
              onExited: root.hideTip(parent)
              onClicked: root.pressStatus(modelData.kind) } } }
          Repeater { model: root.privacyItems.filter(function(i){return i.on}); delegate: G { required property var modelData; text: modelData.glyph; color: modelData.tint; anchors.verticalCenter: parent.verticalCenter } }
          Repeater { model: root.idleTrailingStatusItems; delegate: G { required property var modelData; text: modelData.glyph; color: modelData.urgent?root.urgent:root.dim; anchors.verticalCenter: parent.verticalCenter } } }
        Row { anchors { fill: parent; leftMargin: 18; rightMargin: 14 }
          spacing: 12; opacity: root.takeover==="notif"?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation { duration: Style.duration(130) } }
          Rectangle { width: 38; height: 38; radius: 11; color: root.chip; anchors.verticalCenter: parent.verticalCenter; T { visible: takeoverNotifIcon.status!==Image.Ready; anchors.centerIn: parent
              text: root.tGlyph!==""?root.tGlyph:(root.tAppName?root.tAppName.charAt(0).toUpperCase():"󰂚"); color: root.fg; font.pixelSize: root.tGlyph!==""?19:16; font.bold: true }
            Image { id: takeoverNotifIcon; anchors.centerIn: parent; width: 24; height: 24; source: root.notificationIconSource; sourceSize: Qt.size(48,48); fillMode: Image.PreserveAspectFit; visible: status===Image.Ready; smooth: true } }
          Column { anchors.verticalCenter: parent.verticalCenter; width: root.notificationLayout.columnWidth; spacing: 1; T {
              width: parent.width; text: root.tTitle; elide: Text.ElideRight; color: root.fg; font.pixelSize: 14; font.bold: true }
            T { width: parent.width; text: root.tBody; elide: Text.ElideRight; font.pixelSize: 12 }
            TapHandler { onTapped: root.activateNewestNotification() } }
          Row { anchors.verticalCenter: parent.verticalCenter; spacing: 6; visible: root.notificationActions.length>0; Repeater { model: root.notificationActions.slice(0,2); delegate: Rectangle {
                required property var modelData; width: root.notificationActionWidth(modelData.label); height: 28; radius: 14; color: "transparent"
                GlassSurface {
                  anchors.fill: parent; radius: 14; tint: root.accent
                  tintAlpha: notificationActionArea.pressed ? 0.52 : notificationActionArea.containsMouse ? 0.44 : 0.32
                  sheen: notificationActionArea.containsMouse ? 1.05 : 0.86; rim: 1.0
                  hover: notificationActionArea.containsMouse ? 1 : 0; depth: 0.88
                }
                Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.55) }
                T {
                  id: actionText; anchors.centerIn: parent; width: parent.width-12; horizontalAlignment: Text.AlignHCenter; text: modelData.label; elide: Text.ElideRight; color: "#ffffff"; font.pixelSize: 10; font.bold: true }
                MouseArea { id: notificationActionArea; anchors.fill: parent; hoverEnabled: true; onClicked: root.invokeNotification(modelData.index) } } }
            Rectangle { visible: root.notificationActions.length>2; width: 48; height: 28; radius: 14; color: "transparent"
              GlassSurface {
                anchors.fill: parent; radius: 14
                tintAlpha: moreActionsArea.containsMouse ? 0.14 : 0.085; sheen: moreActionsArea.containsMouse ? 0.95 : 0.74
                rim: moreActionsArea.containsMouse ? 0.95 : 0.76; hover: moreActionsArea.containsMouse ? 1 : 0; depth: 0.85
              }
              Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border.width: 1; border.color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.18) }
              T {
                anchors.centerIn: parent; text: strings.t("notifications.more"); color: root.fg; font.pixelSize: 10 }
              MouseArea { id: moreActionsArea; anchors.fill: parent; hoverEnabled: true; onClicked: root.openNotificationActions() } }
            IconBtn { glyph: "󰅖"; ink: root.dim; box: 28; anchors.verticalCenter: parent.verticalCenter; onHit: root.dismissNotification() } } }
        Row { anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
          spacing: 12; opacity: root.takeover==="volume"||root.takeover==="brightness"?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
              duration: Style.duration(120) } }
          G { width: 24; anchors.verticalCenter: parent.verticalCenter; text: root.tIcon; font.pixelSize: 20 }
          Rectangle { width: root.volumeLayout.sliderWidth; height: 6; radius: 3; anchors.verticalCenter: parent.verticalCenter; color: root.chip; Rectangle { height: parent.height; radius: 3; color: root.fg; width: parent.width*root.tValue
              Behavior on width { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } } } }
          Item { width: root.volumeLayout.valueWidth; height: 20; anchors.verticalCenter: parent.verticalCenter
            DialNumber { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: root.tTitle; color: root.fg; font: pill.baseFont } } }
        Row { anchors.centerIn: parent; spacing: 10; opacity: root.takeover==="workspace"||root.takeover==="caps"?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
              duration: Style.duration(100) } }
          G { width: root.badgeLayout.glyphWidth; text: root.tIcon; color: root.takeover==="caps"?root.accent:root.dim; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
          DialNumber { width: root.badgeLayout.titleWidth; text: root.tTitle; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:root.takeover==="caps"?15:22,bold:true}); anchors.verticalCenter: parent.verticalCenter } }
        Item { anchors.fill: parent; opacity: root.takeover==="charging"||root.takeover==="unplugged"?1:0; visible: opacity>0; Behavior on opacity { NumberAnimation {
              duration: Style.duration(120) } }
          Row { anchors.centerIn: parent; spacing: 12; scale: root.takeover==="charging"?1:.94; Behavior on scale { SpringAnimation { spring: 4.8; damping: .5; epsilon: .01 } }
            Item { id: powerRing; width: 42; height: 42; anchors.verticalCenter: parent.verticalCenter; Rectangle { anchors.centerIn: parent; width: 52; height: 52; radius: 26
                color: Qt.rgba(root.batteryLevelColor.r,root.batteryLevelColor.g,root.batteryLevelColor.b,.15); visible: root.takeover==="charging"; SequentialAnimation on scale {
                  running: root.takeover==="charging"; loops: Animation.Infinite; NumberAnimation { to: 1.1; duration: 1100; easing.type: Easing.InOutSine }
                  NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine } } }
              Canvas { id: powerRingArc; anchors.fill: parent; readonly property real level: Math.max(0,Math.min(1,root.chargeFill)); readonly property color levelColor: root.batteryLevelColor; onLevelChanged: requestPaint()
                onLevelColorChanged: requestPaint(); Component.onCompleted: requestPaint(); onPaint: { var ctx=getContext("2d");ctx.reset();var cx=width/2,cy=height/2;var lw=4;var r=Math.min(cx,cy)-lw/2-.5;ctx.lineWidth=lw;ctx.lineCap="round";ctx.beginPath();ctx.arc(cx,cy,r,0,Math.PI*2);
                ctx.strokeStyle=Qt.rgba(levelColor.r,levelColor.g,levelColor.b,.18);ctx.stroke();if(level>.001){ctx.beginPath();var start=-Math.PI/2;ctx.arc(cx,cy,r,start,start+Math.PI*2*level);ctx.strokeStyle=levelColor;
                ctx.stroke()} } }
              G { anchors.centerIn: parent; text: root.takeover==="charging"?"":root.batteryGlyph; color: root.batteryLevelColor; font.pixelSize: root.takeover==="charging"?18:19; scale: root.takeover==="charging"?root.chargePop:1 } }
            DialNumber { width: root.powerLayout.pctWidth; anchors.verticalCenter: parent.verticalCenter; text: Math.round(root.batteryFraction*100)+"%"; color: root.batteryLevelColor; font: Qt.font({family:Style.font.family,pixelSize:21,bold:true}) }
            Column { anchors.verticalCenter: parent.verticalCenter; width: root.powerLayout.columnWidth; spacing: 1; T { width: parent.width; text: root.powerTakeoverTitle; elide: Text.ElideRight; color: root.fg; font.pixelSize: 14; font.bold: true }
              DialNumber { width: parent.width; visible: text!==""; text: root.powerSubtitle; color: root.dim; font: Qt.font({family:Style.font.family,pixelSize:11}) } } } }
        Item { id: menuContentFade; anchors.fill: parent
          opacity: root.confirmOpen ? 0.10 : 1
          Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }
        Lazy { anchors.fill: parent; active: root.card0; source: Qt.resolvedUrl("IslandPageNow.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.card1; source: Qt.resolvedUrl("IslandPageControls.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.card2; source: Qt.resolvedUrl("IslandPageSystem.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.settingsMenuOpen&&root.settingsFocus!=="clipboard"&&root.settingsFocus!=="system"&&root.settingsFocus!=="storage"&&root.settingsFocus!=="timer"&&root.settingsFocus!=="notifications"; source: Qt.resolvedUrl("IslandSettings.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.settingsMenuOpen&&root.settingsFocus==="timer"; source: Qt.resolvedUrl("IslandTimer.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.settingsMenuOpen&&root.settingsFocus==="clipboard"; source: Qt.resolvedUrl("IslandClipboard.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.settingsMenuOpen&&root.settingsFocus==="notifications"; source: Qt.resolvedUrl("IslandNotifications.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.settingsMenuOpen&&root.settingsFocus==="system"; source: Qt.resolvedUrl("IslandSystem.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.settingsMenuOpen&&root.settingsFocus==="storage"; source: Qt.resolvedUrl("IslandStorage.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.trayMenuOpen; source: Qt.resolvedUrl("IslandTray.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; active: root.card3; source: Qt.resolvedUrl("IslandLyrics.qml"); props: ({island:root}) }
        Row { id: settingsShortcutButtons; x: parent.width-width-16; y: 14; width: 110; height: 24; spacing: 4; z: 10
          readonly property bool shown: root.takeover===""&&root.expanded&&!root.settingsMenuOpen&&!root.trayMenuOpen&&!root.launcherOpen&&!root.terminalOpen&&root.page===0
          opacity: shown ? 1 : 0
          visible: opacity > 0.01
          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: settingsShortcutButtons.shown ? Style.duration(55) : 0 }
              NumberAnimation { duration: Style.duration(settingsShortcutButtons.shown ? 220 : 90); easing.type: Easing.OutCubic }
            }
          }
          Rectangle { width: 54; height: 24; radius: 12; color: root.liquidGlassActive?"transparent":root.chip
            scale: batteryShortcutMouse.pressed ? 0.90 : (batteryShortcutMouse.containsMouse ? 1.05 : 1.0)
            Behavior on scale { enabled: pill.animate; SpringAnimation { spring: 7.4; damping: 0.46; epsilon: 0.002 } }
            GlassSurface {
              visible: root.liquidGlassActive
              anchors.fill: parent; radius: 12
              tint: Qt.rgba(0.90, 0.93, 1.0, 1)
              tintAlpha: batteryShortcutMouse.pressed ? 0.16 : batteryShortcutMouse.containsMouse ? 0.105 : 0.06
              sheen: batteryShortcutMouse.containsMouse ? 1.0 : 0.72
              rim: batteryShortcutMouse.containsMouse ? 1.08 : 0.78
              hover: batteryShortcutMouse.containsMouse ? 1 : 0; depth: 0.85
            }
            Row {
              anchors.centerIn: parent; spacing: 3; G { text: root.batteryPresent?root.batteryGlyph:"󰂑"; color: root.batteryFraction<=.15?root.urgent:root.fg; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
              DialNumber { visible: root.batteryPresent; text: Commons.I18n.formatNumber(Math.round(root.batteryFraction*100))+"%"; color: root.fg; font: Qt.font({family:Style.font.family,pixelSize:10}); anchors.verticalCenter: parent.verticalCenter } }
            MouseArea { id: batteryShortcutMouse; anchors.fill: parent; hoverEnabled: true; onEntered: root.showTip(strings.t("battery.title")+" settings",parent); onExited: root.hideTip(parent); onClicked: root.toggleSettingsMenu("battery") } }
          RoundChip { box: 24; glyph: root.connectedWifi?"󰤨":Networking.wifiEnabled?"󰤭":"󰤮"; ink: root.connectedWifi?root.fg:root.dim; tip: "Wi-Fi settings"; onHit: root.toggleSettingsMenu("wifi") }
          RoundChip { box: 24; glyph: root.btConnectedName!==""?"󰂱":root.btAdapter&&root.btAdapter.enabled?"󰂯":"󰂲"; ink: root.btAdapter&&root.btAdapter.enabled?root.fg:root.dim; tip: "Bluetooth settings"
            onHit: root.toggleSettingsMenu("bluetooth") } }
          Column {
            anchors { right: settingsShortcutButtons.right; top: settingsShortcutButtons.bottom; topMargin: 4 }
            width: settingsShortcutButtons.width
            spacing: 1
            opacity: settingsShortcutButtons.opacity
            visible: settingsShortcutButtons.visible
            z: 10
            DialNumber {
              width: parent.width; horizontalAlignment: Text.AlignRight
              text: Qt.formatTime(root.clockDate, "h:mm AP")
              color: root.fg
              font: Qt.font({family:Style.font.family,pixelSize:10,bold:true})
            }
            DialNumber {
              width: parent.width; horizontalAlignment: Text.AlignRight
              text: Qt.formatDate(root.clockDate, "ddd, d MMM")
              color: root.dim
              font: Qt.font({family:Style.font.family,pixelSize:9})
            }
          }
        }
        GlassTabBar {
          id: glassTabBar
          x: 16
          y: parent.height - root.tabBarBottomMargin - root.tabBarHeight
          width: parent.width - 32
          height: root.tabBarHeight
          z: 20
          tabs: root.tabBarTabs
          currentIndex: root.page
          readonly property bool shown: root.takeover===""&&root.expanded&&!root.settingsMenuOpen&&!root.trayMenuOpen&&!root.launcherOpen&&!root.terminalOpen
          opacity: shown ? 1 : 0
          visible: opacity > 0.01
          Behavior on opacity {
            SequentialAnimation {
              PauseAnimation { duration: Style.duration(glassTabBar.shown ? 65 : 0) }
              NumberAnimation { duration: Style.duration(glassTabBar.shown ? 220 : 90); easing.type: Easing.OutCubic }
            }
          }
          onSelected: function(index) { root.page = index }
        }
        Lazy { anchors.fill: parent; z: 25; active: root.terminalOpen; source: Qt.resolvedUrl("IslandTerminal.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; z: 25; active: root.launcherOpen; source: Qt.resolvedUrl("IslandLauncher.qml"); props: ({island:root}) }
        Lazy { anchors.fill: parent; z: 120; active: root.confirmOpen; source: Qt.resolvedUrl("IslandConfirm.qml"); props: ({island:root}) } }
      LiquidGlass { id: glassRim; visible: root.liquidGlassActive; anchors.fill: parent; radius: pill.radius; foreground: true; sheen: 1; chroma: 0.28; pointerX: pill.ptrX; pointerY: pill.ptrY; pointerActive: pill.ptrActive; glowX: pill.glowX; glowY: pill.glowY; glowAmount: pill.glowAmount; expandedAmount: pill.expandedAmount; z: 300 }
    }
    // Companion capsule for split idle states (mini visualizer while charging,
    // running timer, background terminal — combined cleanly with no divider).
    Rectangle { id: companionPill
      readonly property bool shown: root.idleSplitActive
      x: pill.x + pill.width + root.idleLayout.gap
      y: pill.y
      width: root.idleLayout.companionWidth
      height: root.compactH
      radius: height / 2
      clip: true
      color: root.liquidGlassActive ? "transparent" : root.surfaceColor
      opacity: shown ? 1 : 0
      visible: opacity > 0.01
      transformOrigin: Item.Left
      scale: shown ? (companionHover.hovered ? 1.05 : 1.0) : 0.48
      HoverHandler { id: companionHover }
      readonly property rect backdropRect: Qt.rect(
        companionPill.x / Math.max(1, win.width),
        companionPill.y / Math.max(1, win.height),
        companionPill.width / Math.max(1, win.width),
        companionPill.height / Math.max(1, win.height)
      )
      Behavior on opacity {
        SequentialAnimation {
          PauseAnimation { duration: companionPill.shown ? Style.duration(40) : 0 }
          NumberAnimation { duration: Style.duration(companionPill.shown ? 240 : 120); easing.type: Easing.OutCubic }
        }
      }
      Behavior on scale { enabled: pill.animate; SpringAnimation { spring: 6.2; damping: 0.60; epsilon: 0.004 } }
      Behavior on width { enabled: pill.animate; SpringAnimation { spring: 6.2; damping: 0.62; epsilon: 0.25 } }
      LiquidGlass { visible: root.liquidGlassActive; anchors.fill: parent; radius: companionPill.radius; tint: root.glassTint; tintAlpha: root.glassTintAlpha; sheen: 1; chroma: 0.46; backdrop: glassBackdrop.texture; backdropRect: companionPill.backdropRect; hasBackdrop: glassBackdrop.ready; pointerX: 0.5; pointerY: 0.0; pointerActive: 0; glowX: 0.5; glowY: 0.5; glowAmount: 0; flex: 0; expandedAmount: 0; z: 0 }
      Row { anchors.centerIn: parent; spacing: 8; z: 2
        Item { id: companionVisualizer; visible: root.idleCharging&&root.hasMedia; width: 16; height: 14; anchors.verticalCenter: parent.verticalCenter
          Repeater { model: [380,520,440,600]; delegate: Rectangle {
            required property int modelData; required property int index; x: index*4.5; width: 3; radius: 1.5; anchors.verticalCenter: parent.verticalCenter; color: root.playing?root.green:root.dim; height: 4
            SequentialAnimation on height { running: root.playing&&companionPill.shown&&root.idleCharging&&root.hasMedia; loops: Animation.Infinite; NumberAnimation { to: 14; duration: modelData; easing.type: Easing.InOutSine }
              NumberAnimation { to: 3; duration: modelData*.9; easing.type: Easing.InOutSine } } } } }
        Item { id: companionTimer; visible: root.timerActive; width: companionTimerRow.implicitWidth; height: companionTimerRow.implicitHeight; anchors.verticalCenter: parent.verticalCenter
          Row { id: companionTimerRow; spacing: 6
            G { text: "󰔛"; color: root.pomodoroMode==="long"?root.urgent:root.accent; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
            DialNumber { visible: root.timerText!==""; text: root.timerText; color: root.fg; font: pill.baseFont; anchors.verticalCenter: parent.verticalCenter } } }
        Item { id: terminalBackgroundChip; visible: root.terminalBackgroundAlive&&!root.terminalOpen; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
          G { id: terminalBackgroundGlyph; anchors.centerIn: parent; text: ""; color: root.terminalBackgroundRunning?root.accent:root.dim; opacity: root.terminalBackgroundRunning?1:.62; font.pixelSize: 14
            SequentialAnimation on opacity { running: root.terminalBackgroundRunning&&companionPill.shown; loops: Animation.Infinite; NumberAnimation { to: .42; duration: 900; easing.type: Easing.InOutSine }
              NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine } } } }
      }
      MouseArea { id: companionMouse; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton; cursorShape: Qt.PointingHandCursor; z: 5
        function targetAt(mx) {
          return IslandCore.pillIdleHoverTarget(root.idleLayout, root.idleLayout.primaryWidth + root.idleLayout.gap + mx)
        }
        function openAt(mx, pin) {
          if (!companionPill.shown || !root.idleSplitActive) return
          var target = targetAt(mx)
          if (target !== "" && target !== "main") root.activateIdleTarget(target, pin)
        }
        onEntered: openAt(mouseX, false)
        onPositionChanged: function(mouse) { if (companionPill.shown && root.idleSplitActive && !root.expanded) openAt(mouse.x, false) }
        onClicked: function(mouse) { openAt(mouse.x, true) }
      }
      LiquidGlass { visible: root.liquidGlassActive; anchors.fill: parent; radius: companionPill.radius; foreground: true; sheen: 1; chroma: 0.24; pointerX: 0.5; pointerY: 0.0; pointerActive: 0; glowX: 0.5; glowY: 0.5; glowAmount: 0; expandedAmount: 0; z: 300 }
    }
    Rectangle { id: tip; opacity: root.tipText!==""&&root.expanded&&root.takeover===""?1:0; visible: opacity>.01; Behavior on opacity { NumberAnimation {
          duration: Style.duration(100); easing.type: Easing.OutCubic } }
      width: tipLabel.implicitWidth+20; height: tipLabel.implicitHeight+10; radius: height/2; color: root.bodyColor; border.width: 1; border.color: root.chip; x: Math.max(4,Math.min(win.width-width-4,root.tipCx-width/2))
      y: pill.y+pill.height+6; T { id: tipLabel; anchors.centerIn: parent; text: root.tipText; color: root.fg; font.pixelSize: 11 } } } }
