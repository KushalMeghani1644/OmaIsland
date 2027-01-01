.pragma library
var CONFIRM_SYSTEM_KINDS=["shutdown","reboot","firmware","logout","suspend","hibernate","factoryReset","snapshot"];
var CONFIRM_ICONS={shutdown:"󰐥",reboot:"󰜉",firmware:"󰘚",logout:"󰍃",suspend:"󰒲",hibernate:"󰤁",factoryReset:"󰈸",snapshot:"󰦛",clipboardClear:"󰆴",clipboardDelete:"󰆴",terminalKill:"󰆴",processTerminate:"󰆴",processForceKill:"󰆴",notificationClear:"󰂚",notificationDelete:"󰂚"};
function confirmationCopy(root,env,kind){var k=String(kind||"generic");if(k==="clipboardClear")return{title:root.stringsObj.t("clipboard.deleteHistory"),body:"",action:root.stringsObj.t("clipboard.confirmClear"),cancel:root.stringsObj.t("clipboard.cancel"),icon:CONFIRM_ICONS[k],danger:true};
if(k==="clipboardDelete")return{title:root.stringsObj.t("clipboard.deleteEntry"),body:root.stringsObj.t("clipboard.deleteEntryBody"),action:root.stringsObj.t("clipboard.delete"),cancel:root.stringsObj.t("clipboard.cancel"),icon:CONFIRM_ICONS[k],danger:true};
if(k==="notificationClear")return{title:root.stringsObj.t("notifications.clearTitle"),body:root.stringsObj.t("notifications.clearBody"),action:root.stringsObj.t("notifications.clearAction"),cancel:root.stringsObj.t("notifications.cancel"),icon:CONFIRM_ICONS[k],danger:true};
if(k==="notificationDelete")return{title:root.stringsObj.t("notifications.deleteTitle"),body:root.stringsObj.t("notifications.deleteBody"),action:root.stringsObj.t("notifications.deleteAction"),cancel:root.stringsObj.t("notifications.cancel"),icon:CONFIRM_ICONS[k],danger:true};
if(k==="processTerminate"||k==="processForceKill"){var payload=root.confirmPayload||({});var name=String(payload.name||"process");var pid=String(payload.pid||"");return{title:root.stringsObj.t("confirm.title."+k),body:root.stringsObj.t("confirm.body."+k).arg(name).arg(pid),action:root.stringsObj.t("confirm.action."+k),cancel:root.stringsObj.t("confirm.cancel"),icon:CONFIRM_ICONS[k],danger:true}}
if(CONFIRM_SYSTEM_KINDS.indexOf(k)<0&&k!=="terminalKill")k="generic";return{title:root.stringsObj.t("confirm.title."+k),body:root.stringsObj.t("confirm.body."+k),action:root.stringsObj.t("confirm.action."+k),cancel:root.stringsObj.t("confirm.cancel"),icon:CONFIRM_ICONS[k]||"",danger:true}}
function showConfirmation(root,env,kind,payload){root.confirmPayload=payload||({});var copy=confirmationCopy(root,env,kind);root.confirmKind=String(kind||"generic");root.confirmTitle=copy.title||"";root.confirmBody=copy.body||"";root.confirmLabel=copy.action||"";
root.confirmCancelLabel=copy.cancel||"";root.confirmIcon=copy.icon||"";root.confirmDanger=copy.danger!==false;root.confirmSelected=1;root.confirmOpen=true;
env.Qt.callLater(function(){if(root.confirmOpen&&root.confirmFocus)root.confirmFocus.forceActiveFocus()})}
function clearConfirmation(root,env){if(!root.confirmOpen&&root.confirmKind==="")return;root.confirmOpen=false;root.confirmSelected=1;root.confirmKind="";root.confirmTitle="";root.confirmBody="";root.confirmLabel="";root.confirmCancelLabel="";
root.confirmIcon="";root.confirmDanger=true;root.confirmPayload=({})}
function confirmationPayloadType(root){return root.confirmPayload&&root.confirmPayload.type?String(root.confirmPayload.type):""}
function dismissConfirmationTypes(root,env,types){if(!root.confirmOpen||!types)return;if(types.indexOf(confirmationPayloadType(root))>=0)clearConfirmation(root,env)}
function restoreConfirmationFocus(root,env,type){env.Qt.callLater(function(){if(type==="launcher-action"||type==="launcher-command"){if(root.launcherOpen&&root.launcherInput)root.launcherInput.forceActiveFocus();return}
if(type==="terminal-kill"){if(root.terminalOpen&&root.terminalFocus)root.terminalFocus.forceActiveFocus();return}if(type==="clipboard-clear"||type==="clipboard-delete"){if(root.settingsMenuOpen&&root.settingsFocus==="clipboard"&&root.clipboardInput)root.clipboardInput.forceActiveFocus();return}
if(type==="process-kill"){if(root.settingsMenuOpen&&root.settingsFocus==="system"&&root.systemInput)root.systemInput.forceActiveFocus();else if(root.keyCatcherRef&&(root.settingsMenuOpen||root.trayMenuOpen))root.keyCatcherRef.forceActiveFocus();return}
if(type==="notification-clear"||type==="notification-delete"){if(root.settingsMenuOpen&&root.settingsFocus==="notifications"&&root.notificationInput)root.notificationInput.forceActiveFocus();else if(root.keyCatcherRef&&(root.settingsMenuOpen||root.trayMenuOpen))root.keyCatcherRef.forceActiveFocus();return}
if(root.launcherOpen&&root.launcherInput)root.launcherInput.forceActiveFocus();else if(root.terminalOpen&&root.terminalFocus)root.terminalFocus.forceActiveFocus();else if(root.settingsMenuOpen&&root.settingsFocus==="clipboard"&&root.clipboardInput)root.clipboardInput.forceActiveFocus();else if(root.settingsMenuOpen&&root.settingsFocus==="notifications"&&root.notificationInput)root.notificationInput.forceActiveFocus();else if(root.keyCatcherRef&&(root.settingsMenuOpen||root.trayMenuOpen))root.keyCatcherRef.forceActiveFocus()})}
function cancelConfirmation(root,env){if(!root.confirmOpen)return"none";var type=confirmationPayloadType(root);clearConfirmation(root,env);restoreConfirmationFocus(root,env,type);return"cancelled"}
function confirmPendingAction(root,env){if(!root.confirmOpen)return"none";var payload=root.confirmPayload||({});var type=confirmationPayloadType(root);clearConfirmation(root,env);if(type==="launcher-action")return executeLauncherMenuAction(root,env,payload.id,payload.action);
if(type==="launcher-command"){var argv=Array.isArray(payload.argv)?payload.argv:[];if(root.launcherOpen)root.closeLauncher();if(argv.length>0)env.Quickshell.execDetached(argv);return"ok"}if(type==="exec")return performLaunch(root,env,payload.cmd);
if(type==="clipboard-clear")return performClipboardClear(root,env);if(type==="clipboard-delete")return performDeleteClipboardRow(root,env,payload.entry);
if(type==="notification-clear")return performNotificationClear(root,env);if(type==="notification-delete")return performNotificationDelete(root,env,payload.key);if(type==="terminal-kill"){root.killTerminal();return"ok"}if(type==="process-kill"){var killed=performSystemKill(root,env,payload.pid,payload.signal,payload.start);if(root.settingsMenuOpen&&root.settingsFocus==="system"&&root.systemInput)root.systemInput.forceActiveFocus();return killed}return"none"}
function handleConfirmKey(root,env,event){if(!event)return;if(!root.confirmOpen){event.accepted=true;return}var Qt=env.Qt;var key=event.key;if(key===Qt.Key_Escape){root.cancelConfirmation();event.accepted=true;return}
if(key===Qt.Key_Left||key===Qt.Key_Right||key===Qt.Key_Tab||key===Qt.Key_Backtab||key===Qt.Key_H||key===Qt.Key_L){root.confirmSelected=root.confirmSelected===0?1:0;event.accepted=true;return}if(key===Qt.Key_Return||key===Qt.Key_Enter){if(root.confirmSelected===0)root.cancelConfirmation();else root.confirmPendingAction();event.accepted=true;return}event.accepted=true}
function reconcileSettings(root,env){if(!root.configReady||!root.savedSettingsReady)return;var result=env.Settings.fill(root.configEntry,root.savedSettings);if(!env.Settings.equal(result.cache,
root.savedSettings)){root.savedSettings=result.cache;root.saveSettingsCache()}root.settings=result.settings;if(!result.missing)return;root.restoreSettings(result.settings)}function saveSettingsCache(root,
env){var next=JSON.stringify(root.savedSettings);if(next===root.settingsCacheRef.text())return;root.settingsCacheRef.setText(next)}function restoreSettings(root,env,effective){if(!root.shell||typeof root.shell.updateEntryInline!=="function")return;
var entry={id:root.pluginId};for(var key in effective)entry[key]=effective[key];var restored=false;try{restored=root.shell.updateEntryInline(root.pluginId,entry)===true}catch(e){restored=false}
if(!restored&&root.restoreAttempts<4){root.restoreAttempts++;root.restoreRetryRef.restart()}else{root.restoreAttempts=0}}function saveOpacity(root,env,v){if(env.Settings.liquidGlassEnabled&&env.Settings.liquidGlassEnabled(root.settings))v=.3;
var entry={id:root.pluginId};for(var k in root.settings)if(k!=="id")entry[k]=root.settings[k];entry.opacity=Math.round(v*100)/100;root.settings=entry;root.dragOpacity=-1;
if(root.shell&&typeof root.shell.updateEntryInline==="function")root.shell.updateEntryInline(entry.id,entry)}function saveLiquidGlass(root,env,on){var enabled=on===true;var entry={id:root.pluginId}
;for(var k in root.settings)if(k!=="id")entry[k]=root.settings[k];entry.liquidGlass=enabled;entry.opacity=enabled?.3:1;root.settings=entry;root.dragOpacity=-1;
if(root.shell&&typeof root.shell.updateEntryInline==="function")root.shell.updateEntryInline(entry.id,entry);return enabled?"on":"off"}function toggleLiquidGlass(root,env){return saveLiquidGlass(root,env,!env.Settings.liquidGlassEnabled(root.settings))}
function pickPlayer(root,env){var list=env.Mpris.players?env.Mpris.players.values:[];var fallback=null;for(var i=0;i<list.length;i++){if(list[i].isPlaying)return list[i];if(!fallback)fallback=list[i]}
return fallback}function fmt(root,env,sec){sec=Math.max(0,Math.floor(sec));var m=Math.floor(sec/60),s=sec%60;return m+":"+(s<10?"0":"")+s}function anchorPosition(root,env,seconds){
var at=Math.max(0,Number(seconds)||0);root.pos=at;root.fallbackBase=at;root.fallbackAnchor=Date.now();root.clockTrack=root.trackKey}function syncPosition(root,env){var p=root.player;
if(!p){root.pos=0;root.len=0;root.posFallback=false;return}if(p.positionSupported){p.positionChanged();var at=Number(p.position);if(isFinite(at)&&at>=0)root.pos=at;root.posFallback=false}
else if(!root.posFallback){root.posFallback=true;root.fallbackBase=Math.max(0,root.pos);root.fallbackAnchor=Date.now()}root.len=p.lengthSupported?Math.max(0,Number(p.length)||0):0}
function tickPosition(root,env){var p=root.player;if(!p){root.pos=0;root.len=0;root.posFallback=false;return}if(root.trackKey!==root.clockTrack){root.clockTrack=root.trackKey;root.posFallback=false;
root.fallbackBase=0;root.fallbackAnchor=Date.now()}var duration=p.lengthSupported?Number(p.length):0;if(!isFinite(duration)||duration<0)duration=0;root.len=duration;if(root.clockHold)return;
if(p.positionSupported){root.posFallback=false;var at=Number(p.position);if(isFinite(at)&&at>=0)root.pos=duration>0?Math.min(at,duration):at}else{var now=Date.now();if(!root.posFallback){
root.posFallback=true;root.fallbackBase=Math.max(0,root.pos);root.fallbackAnchor=now}else if(!p.isPlaying){root.fallbackBase=root.pos;root.fallbackAnchor=now}if(p.isPlaying)root.pos=root.fallbackBase+(now-root.fallbackAnchor)/1e3;
if(duration>0)root.pos=Math.min(root.pos,duration)}}function lyricsInfo(root,env){var p=root.player;var rawTitle=p?String(p.trackTitle||""):"";var rawArtist=p?String(p.trackArtist||""):"";
var rawAlbum=p?String(p.trackAlbum||""):"";var albumArtist=p?String(p.trackAlbumArtist||""):"";var artist=env.Lyrics.cleanArtist(rawArtist);if(artist===""||/^unknown artist$/i.test(artist))artist=env.Lyrics.cleanArtist(albumArtist);
var title=env.Lyrics.cleanTitle(rawTitle,artist);var album=rawAlbum.trim();if(/^(unknown|untitled|various)( album)?$/i.test(album))album="";var duration=p&&p.lengthSupported?Math.round(Number(p.length)||0):0;
return{title,artist,album,albumArtist,duration,rawTitle,rawArtist}}function lyricsQueries(root,env,info){var list=[];var seen={};function add(mode,path){var url="https://lrclib.net/api/"+path;
if(seen[url])return;seen[url]=true;list.push({mode,url})}var album=info.album!==""?"&album_name="+encodeURIComponent(info.album):"";var duration=info.duration>0?"&duration="+info.duration:"";
var pairs=env.Lyrics.queryPairs(info.rawTitle,info.rawArtist,info.albumArtist);for(var i=0;i<pairs.length;i++){add("get","get?artist_name="+encodeURIComponent(pairs[i].artist)+"&track_name="+encodeURIComponent(pairs[i].title)+album+duration)}
var query=(info.artist!==""?info.artist+" ":"")+info.title;if(query.trim()!=="")add("search","search?q="+encodeURIComponent(query.trim()));if(info.title!==""&&info.title!==query.trim())add("search",
"search?q="+encodeURIComponent(info.title));var parsed=env.Lyrics.splitTitleArtist(info.rawTitle);if(parsed&&!env.Lyrics.looseMatch(parsed.right,info.title))add("search","search?q="+encodeURIComponent(parsed.right));
return list}function cachedLyrics(root,env,info){var key=env.Lyrics.cacheKey(info.title,info.artist,info.album,info.duration);return root.lyricsCache[key]||null}function fetchLyrics(root,
env){if(!root.lyricsEnabled||!root.hasMedia||!root.player)return;var info=root.lyricsInfo();if(info.title===""&&info.artist===""){root.lyrics=env.Lyrics.build(null,root.trackKey);return}
var cached=root.cachedLyrics(info);if(cached){root.lyrics=cached;return}root.lyricsSerial++;root.lyricsWanted=info;root.lyricsQueryKey=env.Lyrics.cacheKey(info.title,info.artist,info.album,
info.duration);root.lyricsQueue=root.lyricsQueries(info);root.lyricsStep=0;root.lyricsGetProcRef.running=false;root.lyricsSearchProcRef.running=false;root.nextLyricsQuery(root.lyricsSerial)}
function nextLyricsQuery(root,env,serial){if(serial!==root.lyricsSerial)return;if(root.lyricsStep>=root.lyricsQueue.length){root.adoptLyrics(null);return}var query=root.lyricsQueue[root.lyricsStep++];
var proc=query.mode==="get"?root.lyricsGetProcRef:root.lyricsSearchProcRef;proc.mySerial=serial;proc.running=false;proc.command=[root.fetchScript,String(root.lyricsMaxBytes),query.url,
"-A",root.lyricsUA,"-H","Accept: application/json"];proc.running=true}function adoptLyrics(root,env,raw){var built=env.Lyrics.build(env.Lyrics.isRecord(raw)?raw:null,root.lyricsQueryKey);
root.lyrics=built;if(!built.empty&&built.for)root.cacheLyrics(built)}function cacheLyrics(root,env,built){var cache=root.lyricsCache;cache[built.for]=built;if(root.lyricsCacheOrder.indexOf(built.for)<0)root.lyricsCacheOrder.push(built.for);
while(root.lyricsCacheOrder.length>40){var old=root.lyricsCacheOrder.shift();delete cache[old]}root.lyricsCache=cache}function handleGetLyrics(root,env,text){if(root.lyricsGetProcRef.mySerial!==root.lyricsSerial)return;
var rec=null;try{rec=JSON.parse(text)}catch(e){rec=null}if(env.Lyrics.isRecord(rec)){root.adoptLyrics(rec);return}root.nextLyricsQuery(root.lyricsSerial)}function handleSearchLyrics(root,
env,text){if(root.lyricsSearchProcRef.mySerial!==root.lyricsSerial)return;var list=null;try{list=JSON.parse(text)}catch(e){list=null}var info=root.lyricsWanted||{};var candidate=Array.isArray(list)?env.Lyrics.pickCandidate(list,
info.artist||"",info.title||"",info.duration||0,info.album||""):null;if(candidate){root.adoptLyrics(candidate);return}root.nextLyricsQuery(root.lyricsSerial)}function seekTo(root,env,
seconds){var p=root.player;if(!p||!p.canSeek)return;var at=Math.max(0,Number(seconds)||0);if(p.positionSupported)p.position=at;else if(typeof p.seek==="function")p.seek(at-root.pos);
root.anchorPosition(at);root.clockHold=false;root.clockHoldTimerRef.stop();root.syncPosition()}function nudgeLyrics(root,env,delta){root.lyricOffset=Math.max(-10,Math.min(10,Math.round((root.lyricOffset+delta)*100)/100));
if(root.lyricOffset===0)root.lyricNudge="";else root.lyricNudge=(root.lyricOffset>0?"Earlier ":"Later ")+Math.abs(root.lyricOffset).toFixed(2)+"s";root.lyricNudgeTimerRef.restart()}
function hexColor(root,env,c){function part(v){var n=Math.round(Math.max(0,Math.min(1,Number(v)||0))*255);var s=n.toString(16);return s.length<2?"0"+s:s}return"#"+part(c.r)+part(c.g)+part(c.b)}
function mixColor(root,env,from,to,amount){var t=Math.max(0,Math.min(1,Number(amount)||0));function parts(c){if(typeof c==="string"){var h=c.charAt(0)==="#"?c.slice(1):c;return{r:parseInt(h.slice(0,
2),16)/255,g:parseInt(h.slice(2,4),16)/255,b:parseInt(h.slice(4,6),16)/255}}return{r:Number(c.r)||0,g:Number(c.g)||0,b:Number(c.b)||0}}var a=parts(from);var b=parts(to);function part(x,
y){var n=Math.round(Math.max(0,Math.min(1,x+(y-x)*t))*255);var s=n.toString(16);return s.length<2?"0"+s:s}return"#"+part(a.r,b.r)+part(a.g,b.g)+part(a.b,b.b)}function smoothstep(root,
env,edge0,edge1,x){var t=Math.max(0,Math.min(1,(x-edge0)/Math.max(1e-4,edge1-edge0)));return t*t*(3-2*t)}function escapeHtml(root,env,text){return String(text||"").replace(/&/g,"&amp;").replace(/</g,
"&lt;").replace(/>/g,"&gt;")}function lyricHeat(root,env,word){var t=root.lyricPosition;var start=Number(word.time)||0;var arrival=root.smoothstep(start-.22,start+.05,t);var flare=root.smoothstep(start-.03,
start+.09,t)*(1-root.smoothstep(start+.18,start+.62,t));return{arrival,flare}}function lyricHtml(root,env,line){if(!line)return"";if(!line.words||line.words.length===0)return line.text;
var dim=root.hexColor(root.dim);var accent=root.hexColor(root.accent);var out="";for(var i=0;i<line.words.length;i++){var word=line.words[i];var heat=root.lyricHeat(word);var color=root.mixColor(dim,
accent,heat.arrival);color=root.mixColor(color,root.fg,heat.flare*.9);out+='<font color="'+color+'">'+root.escapeHtml(word.text)+"</font>"}return out}function lyricGlowHtml(root,env,
line){if(!line)return"";if(!line.words||line.words.length===0)return"";var accent=root.hexColor(root.accent);var out="";for(var i=0;i<line.words.length;i++){var word=line.words[i];
var heat=root.lyricHeat(word);var strength=heat.arrival*(.38+.62*heat.flare);var alpha=Math.round(255*Math.max(0,Math.min(1,strength)));var alphaHex=alpha.toString(16);if(alphaHex.length<2)alphaHex="0"+alphaHex;
out+='<font color="#'+alphaHex+accent.slice(1)+'">'+root.escapeHtml(word.text)+"</font>"}return out}function showTakeover(root,env,kind,icon,title,body,value,ms){if(root.hovered||root.forcedOpen||root.settingsMenuOpen||root.trayMenuOpen||root.launcherOpen||root.terminalOpen||root.confirmOpen)return;
root.takeover=kind;root.tIcon=icon;root.tTitle=title;root.tBody=body;root.tValue=value;if(kind!=="notif"){root.tHasAction=false;root.keepToast=false;root.tAppName="";root.tGlyph="";root.tImage="";root.tBodyRich="";root.notificationActions=[]}root.takeTimerRef.interval=ms;root.takeTimerRef.restart()}
function endTakeover(root,env){root.takeover="";root.takeTimerRef.stop();if(root.keepToast){root.keepToast=false;if(root.toastKillRef)root.toastKillRef.restart()}}function showVolume(root,env){var v=root.muted?0:root.vol;
root.showTakeover("volume",root.muted?"󰝟":v<.34?"󰕿":v<.67?"󰖀":"󰕾",root.muted?"Muted":Math.round(v*100)+"%","",Math.min(1,v),1400)}function weatherImperial(root,env,raw){return env.IslandMenus.useImperial(root.weatherMeasurementLocale,
root.weatherCountry||env.IslandMenus.weatherReportCountry(raw),root.weatherUnit)}function refreshWeatherIfShown(root,env){if(root.weatherEnabled||root.settingsMenuOpen&&root.settingsFocus==="weather")root.refreshWeather(true)}
function pressStatus(root,env,kind){if(kind==="dnd"){toggleNotificationDnd(root,env)}else if(kind==="night"){root.stNight=!root.stNight;
env.Quickshell.execDetached(["omarchy","toggle","nightlight"])}else if(kind==="awake"){root.stAwake=!root.stAwake;env.Quickshell.execDetached(["omarchy","toggle","idle","toggle"])}
else if(kind==="rem")env.Quickshell.execDetached(["omarchy-reminder","-i"]);else if(kind==="rec"){if(root.stRec)env.Quickshell.execDetached(["omarchy-capture-screenrecording","--stop-recording"]);
else env.Quickshell.execDetached(["omarchy-menu","toggle","trigger.capture.screenrecord"])}else if(kind==="sudo"){if(root.stSudo)env.Quickshell.execDetached(["omarchy-sudo-passwordless",
"--disable"]);else env.Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation","omarchy-sudo-passwordless"]);root.sudoRecheckRef.restart()}root.statusRecheckRef.restart()}
function applyWeather(root,env,raw){if(root.weatherRequestTracking&&(root.weatherRequestUrl!==root.weatherUrl||root.weatherRequestLocationQuery!==root.weatherLocationQuery||root.weatherRequestCountry!==root.weatherCountry||root.weatherRequestUnit!==root.weatherUnit||root.weatherRequestLocale!==root.weatherMeasurementLocale))return;
var report=null;try{report=env.IslandMenus.parseWttrReport(raw,root.weatherImperial(raw),Date.now())}catch(e){report=null}if(report){root.weatherReport=report;root.weather=report.temp;
root.weatherError=""}else{root.weatherError=root.stringsObj.t("weather.unavailable")}root.weatherLoading=false}function refreshWeather(root,env,force){if(root.weatherProcRef.running){
if(force)root.weatherRefreshPending=true;return}if(!force&&!root.weatherEnabled&&!(root.settingsMenuOpen&&root.settingsFocus==="weather"))return;root.weatherRequestUrl=root.weatherUrl;
root.weatherRequestLocationQuery=root.weatherLocationQuery;root.weatherRequestCountry=root.weatherCountry;root.weatherRequestUnit=root.weatherUnit;root.weatherRequestLocale=root.weatherMeasurementLocale;
root.weatherRequestTracking=true;root.weatherLoading=true;root.weatherProcRef.running=true}function applyAgents(root,env,raw){var rows=[];try{rows=env.IslandMenus.parseAgents(raw)}
catch(e){rows=[]}root.agentRows=rows;root.agentsLoading=false}function refreshAgents(root,env){if(root.agentsProcRef.running)return;root.agentsLoading=true;root.agentsProcRef.running=true}
function refreshStatus(root,env){if(!root.statusProcRef.running)root.statusProcRef.running=true}function syncWifiScanner(root,env){if(root.wifiDevice)root.wifiDevice.scannerEnabled=root.hovered||root.settingsMenuOpen&&root.settingsFocus==="wifi"}
function pushHist(root,env,arr,v){var next=arr.concat([v]);return next.length>root.histLen?next.slice(next.length-root.histLen):next}function rate(root,env,bytes){return env.SystemModel.rate(bytes)}
function scrollVolume(root,env,dir){env.Quickshell.execDetached(["wpctl","set-volume","-l","1.0","@DEFAULT_AUDIO_SINK@","2%"+(dir>0?"+":"-")])}function toggleMute(root,env){if(root.sink&&root.sink.audio)root.sink.audio.muted=!root.sink.audio.muted;
else env.Quickshell.execDetached(["wpctl","set-mute","@DEFAULT_AUDIO_SINK@","toggle"])}function toggleMicMute(root,env){if(root.source&&root.source.audio)root.source.audio.muted=!root.source.audio.muted;
else env.Quickshell.execDetached(["wpctl","set-mute","@DEFAULT_AUDIO_SOURCE@","toggle"])}function volGlyph(root,env){var v=root.muted?0:root.vol;return root.muted||root.vol<0?"󰝟":v<.34?"󰕿":v<.67?"󰖀":"󰕾"}
function performLaunch(root,env,cmd){root.hovered=false;env.Quickshell.execDetached(["sh","-c",'sleep 0.4; exec "$@"',"sh"].concat(cmd))}function launch(root,env,cmd){var argv=Array.isArray(cmd)?cmd:[];var kind=env.ConfirmModel.classifyArgv(argv);if(kind!==""){showConfirmation(root,env,kind,{type:"exec",cmd:argv});return"confirm"}performLaunch(root,env,argv);return"ok"}function rankLauncherMenuMatches(root,env,query,limit){
var out=[];if(!root.launcherMenuGuardsReady||!root.launcherMenuItemsById)return out;var needle=String(query||"").trim();if(!needle)return out;var active=root.launcherMenuView?root.launcherMenuActive:"root";
for(var i=0;i<root.launcherMenuItemOrder.length;i++){var entry=root.launcherMenuItemsById[root.launcherMenuItemOrder[i]];if(!entry||entry.id==="root"||!env.OmarchyMenuModel.isDescendantOf(root.launcherMenuItemsById,
entry.id,active))continue;var visible=env.OmarchyMenuModel.isVisible(root.launcherMenuItemsById,root.launcherMenuItemOrder,root.launcherMenuWhen,entry);if(!visible||env.OmarchyMenuModel.isDisabled(root.launcherMenuDisabled,
entry)||!env.OmarchyMenuModel.matchesQuery(entry,needle,true))continue;var detail=env.OmarchyMenuModel.parentPathFor(root.launcherMenuItemsById,entry.id);var row=env.OmarchyMenuModel.displayRow(root.launcherMenuItemsById,
root.launcherMenuItemOrder,root.launcherMenuChecked,root.launcherMenuDisabled,entry,detail,env.OmarchyMenuModel.searchScore(root.launcherMenuItemsById,entry,needle),"");out.push({entry,
row})}out.sort(function(a,b){if(a.row.score!==b.row.score)return a.row.score-b.row.score;return String(a.row.path).localeCompare(String(b.row.path))});return out.slice(0,Math.max(0,
Number(limit)||0))}function embeddedMenuResults(root,env,query){if(root.launcherMenuMode==="keybindings"){if(!root.launcherKeybindingsLoaded)return[{key:"menu:keybindings-loading",
kind:"menu-info",title:root.stringsObj.t("launcher.keybindingsLoading"),subtitle:"",glyph:"󰔟"}];var keybindings=[];var keyQuery=String(query||"").trim().toLowerCase();for(var k=0;k<root.launcherKeybindings.length;
k++){var binding=root.launcherKeybindings[k];if(keyQuery&&String(binding.label||"").toLowerCase().indexOf(keyQuery)<0)continue;keybindings.push({key:"keybinding:"+k,kind:"menu-keybinding",
title:binding.label,subtitle:root.stringsObj.t("launcher.keybindingRun"),glyph:"󰌌",keybinding:binding})}return keybindings}if(!root.launcherMenuGuardsReady){return[{key:"menu:loading",
kind:"menu-info",title:root.stringsObj.t("launcher.omarchyMenuLoading"),subtitle:"",glyph:"󰔟"}]}var out=[];var active=root.launcherMenuItemsById[root.launcherMenuActive]?root.launcherMenuActive:"root";
if(query){var matches=root.rankLauncherMenuMatches(query,80);for(var m=0;m<matches.length;m++){var found=matches[m];out.push({key:"menu-row:"+found.entry.id,kind:"menu-row",title:found.row.label,
subtitle:found.row.detail||found.entry.description||found.row.path,glyph:found.row.icon||(found.entry.kind==="menu"?"󰍜":"󰐊"),iconFont:found.row.iconFont||"",appIcon:found.row.appIcon||"",
childCount:found.row.childCount,menuId:found.entry.id,menuEntry:found.entry,disabled:found.row.disabled})}return out}var altIds=env.OmarchyMenuModel.altVariantIds(root.launcherMenuItemsById,
root.launcherMenuItemOrder);for(var i=0;i<root.launcherMenuItemOrder.length;i++){var entry=root.launcherMenuItemsById[root.launcherMenuItemOrder[i]];if(!entry||entry.parent!==active||altIds[entry.id])continue;
if(!env.OmarchyMenuModel.isVisible(root.launcherMenuItemsById,root.launcherMenuItemOrder,root.launcherMenuWhen,entry))continue;var displayed=root.launcherMenuAltHeld?env.OmarchyMenuModel.altVariant(root.launcherMenuItemsById,
root.launcherMenuWhen,root.launcherMenuDisabled,entry)||entry:entry;var row=env.OmarchyMenuModel.displayRow(root.launcherMenuItemsById,root.launcherMenuItemOrder,root.launcherMenuChecked,
root.launcherMenuDisabled,displayed,displayed.description,displayed.order,"");out.push({key:"menu-row:"+displayed.id,kind:displayed.kind==="app"?"menu-app":"menu-row",title:row.label,
subtitle:query||displayed.snapshotTitle?row.detail:"",glyph:row.icon||(row.childCount>0?"󰍜":"󰐊"),iconFont:row.iconFont||"",appIcon:row.appIcon||"",childCount:row.childCount,menuId:displayed.id,
menuEntry:displayed,disabled:row.disabled})}return out}function launcherMenuTitle(root,env){if(root.launcherMenuMode==="keybindings")return root.stringsObj.t("launcher.keybindingsTitle");
var entry=root.launcherMenuItemsById[root.launcherMenuActive];return entry?entry.title||entry.label||"Go":"Go"}function launcherMenuCanGoBack(root,env){return root.launcherMenuView&&root.launcherMenuMode!=="keybindings"&&root.launcherMenuActive!=="root"}
function enterLauncherMenu(root,env,id,pushHistory){var target=root.launcherMenuItemsById[id];if(!target&&id!=="root")id="root";target=root.launcherMenuItemsById[id];if(target&&target.kind==="link")id=target.target||"root";
if(pushHistory&&id!==root.launcherMenuActive)root.launcherMenuStack=root.launcherMenuStack.concat([root.launcherMenuActive]);root.launcherMenuView=true;root.launcherMenuActive=id||"root";
root.launcherQuery="";if(root.launcherInput)root.launcherInput.text="";root.launcherIndex=0;var providerEntry=root.launcherMenuItemsById[root.launcherMenuActive];if(providerEntry&&providerEntry.provider&&providerEntry.provider!=="apps"){
var loaded={};for(var key in root.launcherMenuProvidersLoaded)loaded[key]=root.launcherMenuProvidersLoaded[key];delete loaded[root.launcherMenuActive];root.launcherMenuProvidersLoaded=loaded}
root.loadLauncherMenuProvider(root.launcherMenuActive);env.Qt.callLater(function(){if(root.launcherOpen&&root.launcherInput)root.launcherInput.forceActiveFocus()})}function enterLauncherKeybindings(root,
env){root.launcherMenuView=true;root.launcherMenuMode="keybindings";root.launcherMenuActive="root";root.launcherMenuStack=[];root.launcherQuery="";if(root.launcherInput)root.launcherInput.text="";
root.launcherIndex=0;if(!root.launcherKeybindingsLoaded&&!root.launcherKeybindingsProcRef.running)root.launcherKeybindingsProcRef.running=true;env.Qt.callLater(function(){if(root.launcherOpen&&root.launcherInput)root.launcherInput.forceActiveFocus()}
)}function backLauncherMenu(root,env){if(root.launcherMenuStack.length>0){var previous=root.launcherMenuStack[root.launcherMenuStack.length-1];root.launcherMenuStack=root.launcherMenuStack.slice(0,
-1);root.enterLauncherMenu(previous,false);return true}var current=root.launcherMenuItemsById[root.launcherMenuActive];if(current&&current.parent&&current.parent!=="root"){root.enterLauncherMenu(current.parent,
false);return true}return false}function launcherMenuProviderSpec(root,env,name){if(name==="fonts")return{script:'current=$(omarchy-font-current 2>/dev/null); omarchy-font-list 2>/dev/null | while read -r f; do [[ -z $f ]] && continue; printf \'%s\\t%s\\t%s\\n\' "$f" "$f" "$current"; done'}
;if(name==="power-profiles")return{script:'current=$(powerprofilesctl get 2>/dev/null); omarchy-powerprofiles-list 2>/dev/null | while read -r p; do [[ -z $p ]] && continue; printf \'%s\\t%s\\t%s\\n\' "$p" "$p" "$current"; done'}
;if(name==="kernels")return{script:'current=$(omarchy-kernel get 2>/dev/null); omarchy-kernel list 2>/dev/null | while read -r k; do [[ -z $k ]] && continue; printf \'%s\\t%s\\t%s\\n\' "$k" "$k" "$current"; done'}
;if(name==="snapshots")return{script:"[[ $(omarchy-boot-backend) == systemd-boot ]] || exit 0; omarchy-snapshot list 2>/dev/null | while IFS=$'\\t' read -r n title; do [[ -z $n ]] && continue; printf '%s\\t%s\\t\\n' \"$title\" \"$n\"; done"}
;if(name==="languages")return{script:'current=$(omarchy-language 2>/dev/null); omarchy-language list 2>/dev/null | while IFS=$\'\\t\' read -r name code english; do [[ -z $code ]] && continue; printf \'%s\\t%s\\t%s\\t%s\\n\' "$name" "$code" "$current" "$english"; done'}
;return null}function launcherMenuShellQuote(root,env,value){return"'"+String(value||"").replace(/'/g,"'\\''")+"'"}function launcherProviderAction(root,env,provider,value){var quoted=root.launcherMenuShellQuote(value);
if(provider==="fonts")return"omarchy-font-set "+quoted;if(provider==="power-profiles")return"omarchy-powerprofiles-set autodetect "+quoted;if(provider==="kernels")return"omarchy-kernel set "+quoted;
if(provider==="snapshots")return"omarchy-launch-floating-terminal-with-presentation omarchy-snapshot boot "+quoted;if(provider==="languages")return"omarchy-language "+quoted;return""}
function launcherProviderIcon(root,env,provider){if(provider==="fonts")return"";if(provider==="power-profiles")return"󰾆";if(provider==="kernels")return"";if(provider==="snapshots")return"󰁯";
if(provider==="languages")return"󰗊";return""}function launcherProviderLabel(root,env,provider,value){if(provider==="power-profiles"){if(value==="power-saver")return root.stringsObj.t("menu.powerProfilePowerSaver");
if(value==="balanced")return root.stringsObj.t("menu.powerProfileBalanced");if(value==="performance")return root.stringsObj.t("menu.powerProfilePerformance")}return value}function loadLauncherMenuProvider(root,
env,id){var entry=root.launcherMenuItemsById[id];if(!entry||!entry.provider)return;if(entry.provider==="apps"){var appLibrary=root.shell?root.shell.appLibrary:null;if(!appLibrary||typeof appLibrary.sortedEntries!=="function")return;
var appRows=[];var sorted=appLibrary.sortedEntries("");for(var i=0;i<sorted.length;i++){var desktop=sorted[i].entry;var appId=String(desktop&&desktop.id||"");if(!appId)continue;var subtext=appLibrary.entrySubtext(desktop);
var aliases=subtext?[subtext]:[];try{if(desktop.keywords&&typeof desktop.keywords.join==="function")aliases=aliases.concat(desktop.keywords)}catch(e){}appRows.push({id:"apps."+appId,
parent:"apps",kind:"app",icon:"",iconFont:"",appIcon:String(desktop.icon||""),appId,label:appLibrary.entryName(desktop),title:"",target:"",description:subtext,action:"",provider:"",
aliases,searchTerms:[],when:"",checked:"",disabled:"",order:0})}var mergedApps=env.OmarchyMenuModel.mergeAppRows(root.launcherMenuItemsById,root.launcherMenuItemOrder,appRows);root.launcherMenuItemsById=mergedApps.items;
root.launcherMenuItemOrder=mergedApps.itemOrder;root.markLauncherMenuProviderLoaded(id);return}var spec=root.launcherMenuProviderSpec(entry.provider);if(!spec)return;if(root.launcherMenuProviderProcRef.running){
if(root.launcherMenuProviderQueue.indexOf(id)<0)root.launcherMenuProviderQueue=root.launcherMenuProviderQueue.concat([id]);return}root.markLauncherMenuProviderLoaded(id);root.launcherMenuProviderProcRef.menuId=id;
root.launcherMenuProviderProcRef.provider=entry.provider;root.launcherMenuProviderProcRef.command=["bash","-lc",spec.script];root.launcherMenuProviderProcRef.collected="";root.launcherMenuProviderProcRef.running=true}
function markLauncherMenuProviderLoaded(root,env,id){var next={};for(var key in root.launcherMenuProvidersLoaded)next[key]=root.launcherMenuProvidersLoaded[key];next[id]=true;root.launcherMenuProvidersLoaded=next}
function mergeLauncherMenuProviderRows(root,env,raw,id,provider){var lines=String(raw||"").split("\n");var rows=[];var used={};for(var i=0;i<lines.length;i++){var parts=lines[i].trim().split("\t");
var rawLabel=parts[0]||"";if(!rawLabel)continue;var value=parts[1]||rawLabel;var current=parts[2]||"";var labelParts=provider==="snapshots"?env.OmarchyMenuModel.snapshotTitleParts(rawLabel):[rawLabel,
""];var label=root.launcherProviderLabel(provider,labelParts[0]);if(!label)continue;var rowId=id+"."+env.OmarchyMenuModel.slugify(value);while(used[rowId]||root.launcherMenuItemsById[rowId])rowId+="-";
used[rowId]=true;rows.push({id:rowId,parent:id,kind:"action",icon:value===current?"✓":root.launcherProviderIcon(provider),iconFont:"",label,title:"",target:"",description:labelParts[1],
snapshotTitle:provider==="snapshots"?rawLabel:"",action:root.launcherProviderAction(provider,value),provider:"",aliases:[],searchTerms:(parts[3]?[parts[3]]:[]).concat(label!==rawLabel?[rawLabel]:[]),
when:"",checked:"",disabled:"",order:root.launcherMenuItemOrder.length})}var merged=env.OmarchyMenuModel.swapProviderRows(root.launcherMenuItemsById,root.launcherMenuItemOrder,id,rows);
root.launcherMenuItemsById=merged.items;root.launcherMenuItemOrder=merged.itemOrder;root.evaluateLauncherMenuGuards()}function loadLauncherMenuProvidersForSearch(root,env,query){if(!String(query||"").trim()||!root.launcherMenuGuardsReady)return;
for(var i=0;i<root.launcherMenuItemOrder.length;i++){var entry=root.launcherMenuItemsById[root.launcherMenuItemOrder[i]];if(!entry||!entry.provider||root.launcherMenuProvidersLoaded[entry.id])continue;
if(env.OmarchyMenuModel.isVisible(root.launcherMenuItemsById,root.launcherMenuItemOrder,root.launcherMenuWhen,entry))root.loadLauncherMenuProvider(entry.id)}}function activateLauncherMenuEntry(root,
env,entry){if(!entry||!root.launcherMenuGuardsReady)return;if(entry.when&&root.launcherMenuWhen[entry.id]===false)return;if(env.OmarchyMenuModel.isDisabled(root.launcherMenuDisabled,
entry))return;if(entry.kind==="menu"||entry.kind==="link"){root.enterLauncherMenu(entry.target||entry.id,true);return}if(entry.kind==="app"){var appLibrary=root.shell?root.shell.appLibrary:null;
root.closeLauncher();if(appLibrary&&typeof appLibrary.launch==="function")appLibrary.launch(entry.appId,entry.label);return}root.runLauncherMenuAction(entry.id,entry.action)}function runLauncherMenuAction(root,
env,id,action){var command=String(action||"");if(!command)return"none";var kind=env.ConfirmModel.classifyCommand(command);if(kind!==""){showConfirmation(root,env,kind,{type:"launcher-action",id:id,action:command});return"confirm"}
return executeLauncherMenuAction(root,env,id,action)}function executeLauncherMenuAction(root,env,id,action){var command=String(action||"");if(!command)return"none";root.closeLauncher();var summon=env.OmarchyMenuModel.summonAction(command);if(summon){if(summon.id==="omarchy.menu"){
var payload={};try{payload=JSON.parse(summon.payload||"{}")}catch(e){payload={}}root.openLauncher("");if(payload.mode==="keybindings")root.enterLauncherKeybindings();else root.enterLauncherMenu(payload.initialMenu||payload.menu||"root",
false);return"ok"}if(root.shell&&root.shell.summon(summon.id,summon.payload))return"ok"}env.Quickshell.execDetached(["bash","-lc",command]);return"ok"}function evaluateLauncherMenuGuards(root,env){if(!root.launcherMenuLoaded)return;
if(root.launcherMenuGuardProcRef.running){root.launcherMenuGuardsPending=true;return}root.launcherMenuGuardsPending=false;var script=env.OmarchyMenuModel.guardScript(root.launcherMenuItemsById);
if(!script){root.launcherMenuWhen={};root.launcherMenuChecked={};root.launcherMenuDisabled={};root.launcherMenuGuardsReady=true;return}root.launcherMenuGuardsReady=false;root.launcherMenuGuardProcRef.collected="";
root.launcherMenuGuardProcRef.command=["bash","-lc",script];root.launcherMenuGuardProcRef.running=true}function terminalColorToHex(root,env,value){var raw=value&&value.toString?value.toString():String(value||"");
if(!raw||raw.charAt(0)!=="#")return raw||"#ffffff";return raw.length===9?"#"+raw.slice(3):raw}function terminalPalette(root,env){var blendedChip=env.Qt.rgba(root.fg.r*.12,root.fg.g*.12,
root.fg.b*.12,1);return{fg:root.terminalColorToHex(root.fg),dim:root.terminalColorToHex(root.dim),accent:root.terminalColorToHex(root.accent),chip:root.terminalColorToHex(blendedChip),
bg:"#000000",success:root.terminalColorToHex(root.green),urgent:root.terminalColorToHex(root.urgent),orange:root.terminalColorToHex(root.orange)}}function terminalSend(root,env,message){
var line=JSON.stringify(message);if(!root.terminalProcReady||!root.terminalProcRef.running){var pending=root.terminalPendingMessages.slice();pending.push(line);root.terminalPendingMessages=pending.slice(-100);
return}root.terminalProcRef.write(line+"\n")}function terminalFlush(root,env){if(!root.terminalProcReady||!root.terminalProcRef.running||root.terminalPendingMessages.length===0)return;
var pending=root.terminalPendingMessages.slice();root.terminalPendingMessages=[];for(var i=0;i<pending.length;i++)root.terminalProcRef.write(pending[i]+"\n")}function terminalResize(root,
env){var nextColumns=Math.max(20,Math.floor(root.terminalBodyWidth/root.terminalCellW));var nextRows=Math.max(8,Math.floor(root.terminalBodyHeight/root.terminalCellH));root.terminalColumns=nextColumns;
root.terminalRows=nextRows;root.terminalSend({type:"resize",columns:nextColumns,rows:nextRows})}function handleTerminalMessage(root,env,line){var message=null;try{message=JSON.parse(String(line||""))}
catch(e){return}if(!message||typeof message!=="object")return;if(message.type==="frame"){var nextColumns=Math.max(1,Number(message.columns)||1);var nextRows=Math.max(1,Number(message.rows)||1);
var reset=message.full===true||nextRows!==root.terminalRows||nextColumns!==root.terminalColumns||root.terminalRowsHtml.length!==nextRows;root.terminalColumns=nextColumns;root.terminalRows=nextRows;
if(reset){var html=[];var backgrounds=[];for(var i=0;i<nextRows;i++){html.push("");backgrounds.push([])}root.terminalRowsHtml=html;root.terminalRowsBackground=backgrounds}if(Array.isArray(message.lines)&&message.lines.length>0){
var nextHtml=root.terminalRowsHtml.slice();var nextBackgrounds=root.terminalRowsBackground.slice();for(var j=0;j<message.lines.length;j++){var row=message.lines[j];if(!row||row.y<0||row.y>=nextRows)continue;
nextHtml[row.y]=String(row.h||"");nextBackgrounds[row.y]=Array.isArray(row.b)?row.b:[]}root.terminalRowsHtml=nextHtml;root.terminalRowsBackground=nextBackgrounds}var nextMenu=message.confirm===true&&message.menu&&Array.isArray(message.menu.items)?message.menu:null;
root.terminalMenu=nextMenu;if(nextMenu!==null)root.terminalMenuLast=nextMenu;root.terminalDimmed=message.dimmed===true;root.terminalCursor=message.cursor||null;root.terminalStatus=String(message.status||"ready");
root.terminalRunning=message.running===true;root.terminalBackgroundCount=Number(message.background)||0;root.terminalConfirm=message.confirm===true;root.terminalApplicationCursor=message.applicationCursor===true;
if(root.terminalRunning)root.terminalBackgroundAlive=true;return}if(message.type==="status"){root.terminalBackgroundAlive=message.alive===true;root.terminalBackgroundRunning=message.running===true;
root.terminalBackgroundCommands=Array.isArray(message.commands)?message.commands:[];return}if(message.type==="copy"){var explicitCopy=message.explicit===true;var automaticCopy=message.automatic===true&&root.terminalClipboardWritesEnabled&&root.terminalOpen;
if(!explicitCopy&&!automaticCopy)return;var copyText=String(message.text||"");if(copyText!=="")clipboardTextAction(root,env,"copy",copyText);return}if(message.type==="close"){
root.terminalBackgroundAlive=true;root.terminalBackgroundRunning=message.running===true;root.terminalBackgroundCommands=Array.isArray(message.commands)?message.commands:[];root.closeTerminal();
return}if(message.type==="kill"){root.killTerminal();return}if(message.type==="shell-exit"){root.killTerminal();return}if(message.type==="error"){root.terminalError=String(message.message||"Terminal renderer error").slice(0,
500);return}}function openTerminal(root,env){if(root.terminalOpen)return;dismissConfirmationTypes(root,env,["terminal-kill"]);if(root.launcherOpen)root.closeLauncher();if(root.settingsMenuOpen)root.closeSettingsMenu();if(root.trayMenuOpen)root.closeTrayMenu();
if(root.wifiPromptOpen)root.closeWifiPrompt();if(root.menuSwitching){root.settingsMenuSwitchTimerRef.stop();root.menuSwitching=false;root.pendingLyricsPage=false}root.endTakeover();
root.peek=false;root.peekTimerRef.stop();root.leaveTimerRef.stop();root.terminalOpen=true;root.terminalError="";root.terminalCursor=null;root.terminalConfirm=false;root.forcedOpen=true;
root.terminalFocusPrimeTimerRef.restart();if(!root.terminalProcRef.running)root.terminalProcRef.running=true;env.Qt.callLater(function(){if(root.terminalOpen)root.terminalSend({type:"show"}
);if(root.terminalOpen)root.terminalResize()});env.Qt.callLater(function(){if(root.terminalOpen&&root.terminalFocus)root.terminalFocus.forceActiveFocus()})}function closeTerminal(root,env){dismissConfirmationTypes(root,env,["terminal-kill"]);if(!root.terminalOpen)return;
root.terminalOpen=false;root.terminalCursor=null;root.terminalConfirm=false;root.terminalDimmed=false;root.terminalMenu=null;root.terminalBackgroundAlive=root.terminalProcRef.running;
root.terminalStatus="hidden";root.terminalFocusPrimeTimerRef.stop();if(root.forcedOpen)root.forcedOpen=false;root.terminalSend({type:"hide"})}function toggleTerminal(root,env){if(root.terminalOpen)root.closeTerminal();
else root.openTerminal()}function requestTerminalKill(root,env){if(!root.terminalOpen)return"none";showConfirmation(root,env,"terminalKill",{type:"terminal-kill"});return"confirm"}function killTerminal(root,env){dismissConfirmationTypes(root,env,["terminal-kill"]);root.terminalSend({type:"kill"});if(root.terminalProcRef.running)root.terminalProcRef.running=false;root.terminalProcReady=false;
root.terminalPendingMessages=[];root.terminalRowsHtml=[];root.terminalRowsBackground=[];root.terminalMenu=null;root.terminalCursor=null;root.terminalDimmed=false;root.terminalRunning=false;
root.terminalBackgroundCount=0;root.terminalConfirm=false;root.terminalStatus="killed";root.terminalBackgroundAlive=false;root.terminalBackgroundRunning=false;root.terminalBackgroundCommands=[];
root.terminalFocusPrimeTimerRef.stop();root.terminalOpen=false;if(root.forcedOpen)root.forcedOpen=false}function cancelTerminal(root,env){root.terminalSend({type:"cancel"})}function clearTerminal(root,
env){root.terminalSend({type:"clear"})}function terminalPaste(root,env){if(!root.clipboardProcRef.running)root.clipboardProcRef.running=true}function terminalCopy(root,env){root.terminalSend({
type:"copy"})}function terminalShortcut(root,env,event){var key=event.key,name="";if(key===env.Qt.Key_Escape)name="escape";else if(key===env.Qt.Key_Return||key===env.Qt.Key_Enter)name="enter";
else if(key===env.Qt.Key_Backspace)name="backspace";else if(key===env.Qt.Key_Delete)name="delete";else if(key===env.Qt.Key_Insert)name="insert";else if(key===env.Qt.Key_Tab)name="tab";
else if(key===env.Qt.Key_Backtab)return"shift+tab";else if(key===env.Qt.Key_Left)name="left";else if(key===env.Qt.Key_Right)name="right";else if(key===env.Qt.Key_Up)name="up";else if(key===env.Qt.Key_Down)name="down";
else if(key===env.Qt.Key_Home)name="home";else if(key===env.Qt.Key_End)name="end";else if(key===env.Qt.Key_PageUp)name="pageup";else if(key===env.Qt.Key_PageDown)name="pagedown";else if(key===env.Qt.Key_Space)name="space";
else if(key===env.Qt.Key_F1)name="f1";else if(key===env.Qt.Key_F2)name="f2";else if(key===env.Qt.Key_F3)name="f3";else if(key===env.Qt.Key_F4)name="f4";else if(key===env.Qt.Key_F5)name="f5";
else if(key===env.Qt.Key_F6)name="f6";else if(key===env.Qt.Key_F7)name="f7";else if(key===env.Qt.Key_F8)name="f8";else if(key===env.Qt.Key_F9)name="f9";else if(key===env.Qt.Key_F10)name="f10";
else if(key===env.Qt.Key_F11)name="f11";else if(key===env.Qt.Key_F12)name="f12";else if(key>=env.Qt.Key_A&&key<=env.Qt.Key_Z)name=String.fromCharCode(key+32);else if(key>=env.Qt.Key_0&&key<=env.Qt.Key_9)name=String.fromCharCode(key);
else if(event.text&&event.text.length>0)name=event.text;else return"";var parts=[];if(event.modifiers&env.Qt.ControlModifier)parts.push("ctrl");if(event.modifiers&env.Qt.AltModifier)parts.push("alt");
if(event.modifiers&env.Qt.ShiftModifier)parts.push("shift");parts.push(name);return parts.join("+")}function terminalKeyPressed(root,env,event){var key=event.key;if(root.confirmOpen){root.handleConfirmKey(event);return}if(key===env.Qt.Key_Shift||key===env.Qt.Key_Control||key===env.Qt.Key_Alt||key===env.Qt.Key_Meta){
event.accepted=true;return}event.accepted=true;if(root.terminalConfirm){var confirmName=key===env.Qt.Key_Escape?"escape":key===env.Qt.Key_Return||key===env.Qt.Key_Enter?"enter":key===env.Qt.Key_Space?"space":key===env.Qt.Key_Up?"up":key===env.Qt.Key_Down?"down":key===env.Qt.Key_Left?"left":key===env.Qt.Key_Right?"right":key===env.Qt.Key_Tab?event.modifiers&env.Qt.ShiftModifier?"shift+tab":"tab":"";
if(key===env.Qt.Key_Escape)root.terminalSend({type:"escape"});else if(confirmName!=="")root.terminalSend({type:"press",shortcut:confirmName});else if(event.modifiers&env.Qt.ControlModifier&&key===env.Qt.Key_C)root.terminalSend({
type:"press",shortcut:"ctrl+c"});else if(!(event.modifiers&(env.Qt.ControlModifier|env.Qt.AltModifier|env.Qt.MetaModifier))&&key>=env.Qt.Key_A&&key<=env.Qt.Key_Z)root.terminalSend({
type:"press",shortcut:String.fromCharCode(key+32)});return}if(key===env.Qt.Key_Escape){root.terminalSend({type:"escape"});return}var ctrl=(event.modifiers&env.Qt.ControlModifier)!==0;
var shift=(event.modifiers&env.Qt.ShiftModifier)!==0;var alt=(event.modifiers&env.Qt.AltModifier)!==0;var meta=(event.modifiers&env.Qt.MetaModifier)!==0;if(ctrl&&shift&&key===env.Qt.Key_Q){
root.closeTerminal();return}if(ctrl&&shift&&key===env.Qt.Key_C){root.terminalCopy();return}if((ctrl||shift)&&key===env.Qt.Key_V||key===env.Qt.Key_Paste||shift&&key===env.Qt.Key_Insert){
root.terminalPaste();return}if(key===env.Qt.Key_Copy){root.terminalCopy();return}var printable=event.text&&event.text.length>0&&!ctrl&&!alt&&!meta&&key!==env.Qt.Key_Return&&key!==env.Qt.Key_Enter&&key!==env.Qt.Key_Tab&&key!==env.Qt.Key_Backspace&&key!==env.Qt.Key_Escape;
if(printable){root.terminalSend({type:"input",data:event.text});return}if(key===env.Qt.Key_Space&&!ctrl&&!alt&&!meta){root.terminalSend({type:"input",data:" "});return}var data=root.terminalKeySequence(event);
if(data!=="")root.terminalSend({type:"input",data})}function terminalModifier(root,env,event){return 1+(event.modifiers&env.Qt.ShiftModifier?1:0)+(event.modifiers&env.Qt.AltModifier?2:0)+(event.modifiers&env.Qt.ControlModifier?4:0)}
function terminalCsi(root,env,final,event,code){var modifier=root.terminalModifier(event);if(code===undefined)return modifier===1?root.terminalApplicationCursor?"O"+final:"["+final:"[1;"+modifier+final;
return modifier===1?"["+code+final:"["+code+";"+modifier+final}function terminalKeySequence(root,env,event){var key=event.key,ctrl=(event.modifiers&env.Qt.ControlModifier)!==0,shift=(event.modifiers&env.Qt.ShiftModifier)!==0,
alt=(event.modifiers&env.Qt.AltModifier)!==0;var prefix=alt?"":"";if(key===env.Qt.Key_Return||key===env.Qt.Key_Enter)return prefix+"\r";if(key===env.Qt.Key_Backspace)return alt?"":"";
if(key===env.Qt.Key_Delete)return root.terminalCsi("~",event,3);if(key===env.Qt.Key_Insert)return root.terminalCsi("~",event,2);if(key===env.Qt.Key_Tab)return shift?"[Z":alt?"\t":"\t";
if(key===env.Qt.Key_Backtab)return"[Z";if(key===env.Qt.Key_Left)return root.terminalCsi("D",event);if(key===env.Qt.Key_Right)return root.terminalCsi("C",event);if(key===env.Qt.Key_Up)return root.terminalCsi("A",
event);if(key===env.Qt.Key_Down)return root.terminalCsi("B",event);if(key===env.Qt.Key_Home)return root.terminalCsi("H",event);if(key===env.Qt.Key_End)return root.terminalCsi("F",event);
if(key===env.Qt.Key_PageUp)return root.terminalCsi("~",event,5);if(key===env.Qt.Key_PageDown)return root.terminalCsi("~",event,6);if(key===env.Qt.Key_F1)return"OP";if(key===env.Qt.Key_F2)return"OQ";
if(key===env.Qt.Key_F3)return"OR";if(key===env.Qt.Key_F4)return"OS";if(key===env.Qt.Key_F5)return root.terminalCsi("~",event,15);if(key===env.Qt.Key_F6)return root.terminalCsi("~",
event,17);if(key===env.Qt.Key_F7)return root.terminalCsi("~",event,18);if(key===env.Qt.Key_F8)return root.terminalCsi("~",event,19);if(key===env.Qt.Key_F9)return root.terminalCsi("~",
event,20);if(key===env.Qt.Key_F10)return root.terminalCsi("~",event,21);if(key===env.Qt.Key_F11)return root.terminalCsi("~",event,23);if(key===env.Qt.Key_F12)return root.terminalCsi("~",
event,24);if(ctrl&&key===env.Qt.Key_Space)return prefix+"\0";if(ctrl&&key>=env.Qt.Key_A&&key<=env.Qt.Key_Z){var letter=String.fromCharCode(key+32);var controlCode=String.fromCharCode(letter.charCodeAt(0)-96);
return prefix+controlCode}if(ctrl&&key===env.Qt.Key_Backspace)return alt?"":"";if(ctrl&&key===env.Qt.Key_Left)return root.terminalCsi("D",event);if(ctrl&&key===env.Qt.Key_Right)return root.terminalCsi("C",
event);if(ctrl&&key===env.Qt.Key_Up)return root.terminalCsi("A",event);if(ctrl&&key===env.Qt.Key_Down)return root.terminalCsi("B",event);if(alt&&event.text&&event.text.length>0)return""+event.text;
if(key===env.Qt.Key_Space)return prefix+" ";return prefix+(event.text||"")}function openLauncher(root,env,query){var q=typeof query==="string"?query:"";dismissConfirmationTypes(root,env,["launcher-action","launcher-command"]);if(root.terminalOpen)root.closeTerminal();
if(root.settingsMenuOpen)root.closeSettingsMenu();if(root.trayMenuOpen)root.closeTrayMenu();root.endTakeover();root.peek=false;root.peekTimerRef.stop();root.leaveTimerRef.stop();root.tipItem=null;
root.tipText="";root.tipTimerRef.stop();root.launcherOpen=true;root.launcherQuery=q;root.launcherMenuView=false;root.launcherMenuMode="menu";root.launcherMenuActive="root";root.launcherMenuStack=[];
if(root.launcherInput)root.launcherInput.text=q;root.launcherIndex=0;root.launcherFileResults=[];root.launcherSearching=false;if(!root.launcherMenuLanguageLoaded&&!root.launcherMenuLanguageProcRef.running)root.launcherMenuLanguageProcRef.running=true;
if(root.launcherMenuLoaded)root.evaluateLauncherMenuGuards();root.stopLauncherFileSearch();root.launcherFileDebounceRef.stop();if(!root.launcherMenuView&&q.trim().length>=2)root.launcherFileDebounceRef.restart();
env.Qt.callLater(function(){if(!root.launcherOpen||!root.launcherInput)return;if(root.launcherInput.text!==root.launcherQuery)root.launcherInput.text=root.launcherQuery;root.launcherInput.forceActiveFocus();
root.launcherInput.cursorPosition=root.launcherInput.length})}function closeLauncher(root,env){if(!root.launcherOpen)return;dismissConfirmationTypes(root,env,["launcher-action","launcher-command"]);root.launcherOpen=false;root.launcherQuery="";root.launcherMenuView=false;
root.launcherMenuMode="menu";root.launcherMenuActive="root";root.launcherMenuStack=[];root.launcherMenuAltHeld=false;if(root.launcherInput)root.launcherInput.text="";root.launcherIndex=0;
root.launcherFileResults=[];root.launcherSearching=false;root.launcherFileDebounceRef.stop();root.stopLauncherFileSearch()}function toggleLauncher(root,env){if(root.launcherOpen)root.closeLauncher();
else root.openLauncher("")}function setLauncherQuery(root,env,value){var q=String(value||"");if(root.launcherQuery===q)return;root.launcherQuery=q;if(root.launcherInput&&root.launcherInput.text!==q)root.launcherInput.text=q;
root.launcherIndex=0;root.launcherFileResults=[];root.launcherSearching=false;root.stopLauncherFileSearch();root.launcherFileDebounceRef.stop();if(root.launcherOpen&&!root.launcherMenuView&&q.trim().length>=2)root.launcherFileDebounceRef.restart();
if(root.launcherOpen&&root.launcherMenuGuardsReady)root.loadLauncherMenuProvidersForSearch(q)}function moveLauncher(root,env,delta){var count=root.launcherResults.length;if(count===0)return;
var step=delta<0?-1:1;var remaining=Math.abs(delta);var next=root.launcherIndex;while(remaining>0){var attempts=0;do{next=(next+step+count)%count;attempts++}while(attempts<count&&root.launcherResults[next].disabled);
if(!root.launcherResults[next].disabled)remaining--;else break}root.launcherIndex=next;if(root.launcherList)root.launcherList.positionViewAtIndex(next,env.ListView.Contain)}function activateLauncher(root,
env){if(root.launcherIndex<0||root.launcherIndex>=root.launcherResults.length)return;root.activateLauncherResult(root.launcherResults[root.launcherIndex])}function activateLauncherResult(root,
env,result){if(!result)return;if(result.kind==="app"){root.closeLauncher();root.launchDesktopEntry(result.entry);return}if(result.kind==="file"||result.kind==="folder"){var path=String(result.path||"");
root.closeLauncher();if(path!=="")env.Quickshell.execDetached(["xdg-open",path]);return}if(result.kind==="command"){var argv=env.LauncherModel.commandArgv(result.command);var commandKind=env.ConfirmModel.classifyArgv(argv);if(commandKind!==""){showConfirmation(root,env,commandKind,{type:"launcher-command",argv:argv});return}root.closeLauncher();
if(argv.length>0)env.Quickshell.execDetached(argv);return}if(result.kind==="menu-root"){root.enterLauncherMenu("root",false);return}if(result.kind==="menu-keybinding"){var binding=result.keybinding;
root.closeLauncher();if(binding&&binding.dispatcher)env.Quickshell.execDetached(["omarchy-menu-keybindings","--dispatch",binding.dispatcher,binding.arg]);return}if(result.kind==="menu-entry"||result.kind==="menu-row"||result.kind==="menu-app"){
root.activateLauncherMenuEntry(result.menuEntry||root.launcherMenuItemsById[result.menuId]);return}if(result.kind==="menu-back"){root.backLauncherMenu();return}if(result.kind==="menu-info")return;
var url=String(result.url||"");root.closeLauncher();if(url!=="")env.Quickshell.execDetached(["omarchy","launch","browser",url])}function launchDesktopEntry(root,env,entry){if(!entry)return;
var id=String(entry.id||"");if(id==="")return;var appLibrary=root.shell?root.shell.appLibrary:null;if(appLibrary&&typeof appLibrary.launch==="function"){appLibrary.launch(id,String(entry.name||id));
return}var command=[];try{command=(entry.command||[]).filter(function(word){return!/^%[a-zA-Z]$/.test(String(word))})}catch(e){command=[]}if(entry.runInTerminal&&command.length>0){
env.Quickshell.execDetached(["omarchy-launch-tui"].concat(command));return}env.Quickshell.execDetached(["uwsm-app","--","gtk-launch","--",id+".desktop"])}function stopLauncherFileSearch(root,
env){root.launcherSearchSerial++;if(root.launcherSearchProc){root.launcherSearchProc.destroy();root.launcherSearchProc=null}}function startLauncherFileSearch(root,env){if(!root.launcherOpen)return;
var query=root.launcherQuery.trim();root.stopLauncherFileSearch();if(query.length<2){root.launcherFileResults=[];root.launcherSearching=false;return}var serial=root.launcherSearchSerial;
var proc=root.launcherSearchComponentRef.createObject(root,{serial,command:[root.searchScript,query]});if(!proc){root.launcherSearching=false;return}root.launcherSearchProc=proc;proc.running=true;
root.launcherSearching=true}function acceptLauncherFiles(root,env,raw,serial){if(serial!==root.launcherSearchSerial||!root.launcherOpen)return;root.launcherFileResults=env.LauncherModel.parseFileRows(raw,
root.homeDir);root.launcherSearching=false;if(root.launcherIndex>=root.launcherResults.length)root.launcherIndex=Math.max(0,root.launcherResults.length-1)}function acceptLauncherMenu(root,
env,raw,extension){var previous=extension?root.launcherMenuExtensionItems:root.launcherMenuBaseItems;var parsed=env.OmarchyMenuModel.keepMenuRows(previous,raw,!extension);if(extension)root.launcherMenuExtensionItems=parsed;
else root.launcherMenuBaseItems=parsed;if(extension)root.launcherMenuExtensionLoaded=true;else root.launcherMenuBaseLoaded=true;root.rebuildLauncherMenuModel()}function rebuildLauncherMenuModel(root,
env){var translated=env.OmarchyMenuModel.applyTranslations(root.launcherMenuBaseItems,root.launcherMenuCatalog);var rootCatalog=root.launcherMenuCatalog.root||{};var merged=env.OmarchyMenuModel.mergeMenuSources(translated,
root.launcherMenuExtensionItems,rootCatalog.label||"Go");root.launcherMenuItemsById=merged.items;root.launcherMenuItemOrder=merged.itemOrder;root.launcherMenuLoaded=root.launcherMenuBaseLoaded&&root.launcherMenuExtensionLoaded&&root.launcherMenuCatalogLoaded;
if(root.launcherMenuLoaded)root.evaluateLauncherMenuGuards()}function acceptLauncherMenuLanguage(root,env,raw){root.launcherMenuLanguage=String(raw||"").trim()||"en";if(!/^[a-z]{2,3}(-[A-Za-z]{2})?$/.test(root.launcherMenuLanguage))root.launcherMenuLanguage="en";
root.launcherMenuLanguageLoaded=true;root.launcherMenuCatalogProcRef.command=["bash","-lc",'if [ -r "$1" ]; then cat -- "$1"; fi',"island-menu-catalog",(env.Quickshell.env("OMARCHY_PATH")||"/usr/share/omarchy")+"/default/i18n/"+root.launcherMenuLanguage+"/menu.json"];
root.launcherMenuCatalogProcRef.running=true}function acceptLauncherMenuCatalog(root,env,raw){try{root.launcherMenuCatalog=JSON.parse(String(raw||""))||{}}catch(e){root.launcherMenuCatalog={
}}root.launcherMenuCatalogLoaded=true;root.rebuildLauncherMenuModel()}function sameWidget(root,env,left,right){if(left===right)return true;var short=String(right).split(".").pop();
return left.indexOf("."+short)===left.length-short.length-1}function hasBarEntry(root,env,id){for(var key in root.barWidgetIds)if(root.sameWidget(key,id))return true;return false}function isNativeBarWidget(root,
env,id){for(var i=0;i<root.nativeBarWidgets.length;i++)if(root.sameWidget(String(id),root.nativeBarWidgets[i]))return true;return false}function barWidgetGlyph(root,env,id,name){for(var key in root.barWidgetGlyphs)if(root.sameWidget(String(id),
key))return root.barWidgetGlyphs[key];var stem=String(name||id).replace(/^omarchy\./,"");var match=stem.match(/[A-Za-z0-9]/);return match?match[0].toUpperCase():"󰐱"}function hasAccessibleBarWidget(root,
env,id){if(root.hasBarEntry(id))return true;for(var i=0;i<root.barWidgets.length;i++)if(root.barWidgets[i].id===id)return true;return false}function refreshBarWidgets(root,env){if(!root.barWidgetsProcRef.running)root.barWidgetsProcRef.running=true}
function applyBarWidgets(root,env,raw){var list=null;try{list=JSON.parse(raw)}catch(e){list=null}if(!Array.isArray(list)||list.length===0)return;var ids={};var out=[];for(var i=0;i<list.length;
i++){var w=list[i];if(!w||typeof w.id!=="string"||w.id==="")continue;ids[w.id]=true;if(w.interactive!==true)continue;if(root.isNativeBarWidget(w.id))continue;var label=String(w.name||w.id);
out.push({id:w.id,label,category:String(w.category||""),glyph:root.barWidgetGlyph(w.id,label)})}root.barWidgetIds=ids;root.barWidgets=out}function menuForBarWidget(root,env,id){if(root.sameWidget(String(id),
"omarchy.weather"))return"weather";if(root.sameWidget(String(id),"omarchy.elsewhen"))return"clocks";if(root.sameWidget(String(id),"omarchy.agents"))return"agents";return""}function openPanel(root,
env,id){var menu=root.menuForBarWidget(id);if(menu!==""){root.toggleSettingsMenu(menu);return}if(!root.hasAccessibleBarWidget(id))return;root.panelFoldRef.restart();env.Quickshell.execDetached([root.barWidgetScript,
"open",String(id)])}function toggleSettingsMenu(root,env,section){if(root.menuSections.indexOf(section)<0)return;if(root.terminalOpen)root.closeTerminal();if(root.trayMenuOpen)root.closeTrayMenu();
if(root.menuSwitching){root.endTakeover();root.pendingLyricsPage=false;root.pendingSettingsFocus=section;if(root.launcherOpen)root.closeLauncher();root.settingsMenuSwitchTimerRef.restart();return}if(root.settingsMenuOpen&&root.settingsFocus===section&&!root.launcherOpen){
root.settingsMenuOpen=false;root.settingsContextOpen=false;if(root.wifiPromptOpen)root.closeWifiPrompt();return}if(root.launcherOpen||root.settingsMenuOpen||root.expanded&&(root.page===root.lyricsPage||section==="system"||section==="storage"||section==="notifications")){
root.endTakeover();root.pendingLyricsPage=false;root.pendingSettingsFocus=section;root.settingsContextOpen=false;if(root.wifiPromptOpen)root.closeWifiPrompt();root.menuSwitching=true;root.leaveTimerRef.stop();
root.peekTimerRef.stop();if(root.launcherOpen)root.closeLauncher();root.settingsMenuOpen=false;root.hovered=false;root.peek=false;root.forcedOpen=false;root.page=0;root.settingsMenuSwitchTimerRef.restart();
return}root.settingsFocus=section;root.settingsContextOpen=false;root.settingsMenuOpen=true;root.endTakeover();root.peek=false;root.peekTimerRef.stop();root.leaveTimerRef.stop()}function closeSettingsMenu(root,
env){dismissConfirmationTypes(root,env,["clipboard-clear","clipboard-delete","notification-clear","notification-delete","process-kill"]);root.settingsMenuSwitchTimerRef.stop();root.menuSwitching=false;root.settingsMenuOpen=false;root.settingsContextOpen=false;if(root.wifiPromptOpen)root.closeWifiPrompt()}function openLyricsPage(root,
env){if(!root.lyricsEnabled)return"disabled";if(root.terminalOpen)root.closeTerminal();if(root.trayMenuOpen)root.closeTrayMenu();root.endTakeover();if(root.settingsMenuOpen||root.menuSwitching){
root.pendingLyricsPage=true;root.settingsContextOpen=false;if(root.wifiPromptOpen)root.closeWifiPrompt();root.settingsMenuOpen=false;root.menuSwitching=true;root.leaveTimerRef.stop();
root.hovered=false;root.peek=false;root.forcedOpen=false;root.settingsMenuSwitchTimerRef.restart()}else{root.page=root.lyricsPage;root.forcedOpen=true;root.peek=false;root.peekTimerRef.stop();
root.leaveTimerRef.stop()}return"ok"}function openWifiPrompt(root,env,row){if(!row||row.ssid==="")return;if(!root.settingsMenuOpen||root.settingsFocus!=="wifi"){root.settingsFocus="wifi";
root.settingsMenuOpen=true}root.closeSettingsContext();root.wifiPromptSsid=String(row.ssid);root.wifiPromptPassword="";root.wifiPromptIdentity="";root.wifiPromptEnterprise=!!row.enterprise;
root.wifiPromptError="";root.wifiPromptBusy=false;root.wifiPromptOpen=true;root.leaveTimerRef.stop();env.Qt.callLater(function(){if(root.wifiPromptEnterprise&&root.wifiIdentityInput)root.wifiIdentityInput.forceActiveFocus();
else if(root.wifiPasswordInput)root.wifiPasswordInput.forceActiveFocus()})}function closeWifiPrompt(root,env){if(!root.wifiPromptOpen&&!root.wifiConnectProcRef.running)return;root.wifiPromptOpen=false;
root.wifiPromptPassword="";root.wifiPromptIdentity="";root.wifiPromptError="";root.wifiPromptBusy=false;root.wifiVerifyProcRef.handled=true;if(root.wifiVerifyProcRef.running)root.wifiVerifyProcRef.running=false;
if(root.wifiConnectProcRef.running)root.wifiConnectProcRef.running=false;env.Qt.callLater(function(){if(root.settingsMenuOpen&&root.keyCatcherRef)root.keyCatcherRef.forceActiveFocus()}
)}function wifiConnectSucceeded(root,env){if(!root.wifiPromptOpen)return;root.wifiPromptBusy=false;root.wifiPromptOpen=false;root.wifiPromptPassword="";root.wifiPromptIdentity="";root.wifiPromptError="";
root.menuTick++;env.Qt.callLater(function(){if(root.settingsMenuOpen&&root.keyCatcherRef)root.keyCatcherRef.forceActiveFocus()})}function wifiConnectFailed(root,env){if(!root.wifiPromptOpen)return;
root.wifiPromptBusy=false;root.wifiPromptError=root.stringsObj.t("wifi.connectFailed");env.Qt.callLater(function(){if(root.wifiPasswordInput)root.wifiPasswordInput.forceActiveFocus()}
)}function submitWifiPrompt(root,env){if(root.wifiPromptBusy||root.wifiPromptSsid==="")return;if(root.wifiPromptEnterprise&&root.wifiPromptIdentity.trim()===""){root.wifiPromptError=root.stringsObj.t("wifi.identityRequired");
if(root.wifiIdentityInput)root.wifiIdentityInput.forceActiveFocus();return}if(root.wifiPromptPassword===""){root.wifiPromptError=root.stringsObj.t("wifi.passwordRequired");if(root.wifiPasswordInput)root.wifiPasswordInput.forceActiveFocus();
return}root.wifiPromptError="";root.wifiPromptBusy=true;var cmd=["omarchy-network-wifi","connect"];if(root.wifiDevice&&root.wifiDevice.name)cmd=cmd.concat(["--interface",root.wifiDevice.name]);
if(root.wifiPromptEnterprise)cmd=cmd.concat(["--identity",root.wifiPromptIdentity.trim()]);cmd=cmd.concat(["--password-stdin","--",root.wifiPromptSsid]);root.wifiConnectProcRef.pendingPassword=root.wifiPromptPassword;
root.wifiConnectProcRef.command=cmd;root.wifiConnectProcRef.running=true}function openSettingsContext(root,env,kind,row,x,y){if(!row)return;if(!root.settingsMenuOpen||root.settingsFocus!==kind){
root.settingsFocus=kind;root.settingsMenuOpen=true}root.settingsContextKind=kind;root.settingsContextRow=row;root.settingsContextX=x;root.settingsContextY=y;root.settingsContextOpen=true;
root.leaveTimerRef.stop()}function closeSettingsContext(root,env){root.settingsContextOpen=false;root.settingsContextRow=null}function settingsContextAction(root,env,action){var row=root.settingsContextRow;
var kind=root.settingsContextKind;if(!row)return;root.closeSettingsContext();if(action==="panel"){var panelId=kind==="wifi"?"omarchy.network":"omarchy.bluetooth";if(!root.hasBarEntry(panelId))return;
root.closeSettingsMenu();root.openPanel(panelId);return}if(kind==="wifi"){if(action==="forget")root.forgetWifiNetwork(row);else root.pressWifiRow(row);return}if(action==="forget")root.forgetBluetoothDevice(row);
else if(action==="trust")root.toggleBluetoothTrust(row);else root.pressBluetoothRow(row)}function trayLabel(root,env,item){if(!item)return"";var tip=String(item.tooltipTitle||"").trim();
if(tip!=="")return tip;var title=String(item.title||"").trim();if(title!=="")return title;var id=String(item.id||"");var slash=id.lastIndexOf("/");return slash!==-1?id.substring(slash+1):id}
function trayMenuRows(root,env){var entries=root.trayMenuEntries;var out=[];var ownerTitle=String(root.trayMenuOwner?root.trayMenuOwner.title||"":"").toLowerCase();for(var i=0;i<entries.length;
i++){var entry=entries[i];if(!entry)continue;if(root.trayMenuDepth===0&&i===0&&entry.hasChildren&&String(entry.text||"").toLowerCase()===ownerTitle)continue;if(root.trayMenuDepth===0&&i<=1&&entry.isSeparator)continue;
out.push(entry)}return out}function resetTrayMenu(root,env){var openers=root.trayMenuStack;root.trayMenuStack=[];for(var i=openers.length-1;i>=0;i--)openers[i].opener.destroy()}function openTrayMenu(root,
env,item){if(!item)return;if(!item.hasMenu){env.Quickshell.execDetached(["omarchy-tray-context-menu",String(item.id||"")]);return}if(!item.menu)return;if(root.terminalOpen)root.closeTerminal();
if(root.settingsMenuOpen)root.closeSettingsMenu();root.resetTrayMenu();root.trayMenuOwner=item;root.leaveTimerRef.stop();root.endTakeover();root.peek=false;root.peekTimerRef.stop();
env.Qt.callLater(function(){if(root.keyCatcherRef)root.keyCatcherRef.forceActiveFocus()})}function closeTrayMenu(root,env){root.resetTrayMenu();root.trayMenuOwner=null}function enterTraySubmenu(root,
env,entry,title){if(!entry)return;var opener=root.trayOpenerComponentRef.createObject(root,{menu:entry});if(!opener)return;var stack=root.trayMenuStack.slice();stack.push({opener,title:String(title||"")}
);root.trayMenuStack=stack;if(root.trayMenuList)root.trayMenuList.contentY=0}function leaveTraySubmenu(root,env){if(root.trayMenuStack.length===0)return;var stack=root.trayMenuStack.slice();
var top=stack.pop();root.trayMenuStack=stack;top.opener.destroy();if(root.trayMenuList)root.trayMenuList.contentY=0}function pressTrayItem(root,env,item,button){if(!item)return;if(button===env.Qt.RightButton)root.openTrayMenu(item);
else if(button===env.Qt.MiddleButton)item.secondaryActivate();else if(item.onlyMenu)root.openTrayMenu(item);else item.activate()}function triggerTrayEntry(root,env,entry){if(!entry||entry.isSeparator||!entry.enabled)return;
if(entry.hasChildren){root.enterTraySubmenu(entry,entry.text);return}entry.triggered();root.closeTrayMenu()}function trayIconSymbolic(root,env,icon){var name=String(icon||"").split("?")[0];
return name.slice(-9)==="-symbolic"}function findNetDevice(root,env,type){var fallback=null;for(var i=0;i<root.netDevices.length;i++){var d=root.netDevices[i];if(!d||d.type!==type)continue;
if(d.connected)return d;if(!fallback)fallback=d}return fallback}function wifiSignalGlyph(root,env,strength){var s=Number(strength)||0;return s>=.6?"󰤨":s>=.5?"󰤥":s>=.4?"󰤢":s>=.15?"󰤟":"󰤯"}
function wifiIsSecured(root,env,security){return security!==env.WifiSecurityType.Open&&security!==env.WifiSecurityType.Owe}function wifiNetworkFor(root,env,ssid){var nets=root.wifiDevice&&root.wifiDevice.networks?root.wifiDevice.networks.values:[];
for(var i=0;i<nets.length;i++)if(nets[i]&&String(nets[i].name||"")===ssid)return nets[i];return null}function pressWifiRow(root,env,row){if(!row)return;var net=root.wifiNetworkFor(row.ssid);
if(!net)return;if(net.connected){var off=["omarchy-network-wifi","disconnect"];if(root.wifiDevice&&root.wifiDevice.name)off=off.concat(["--",root.wifiDevice.name]);env.Quickshell.execDetached(off);
return}if(!row.known&&row.secured){root.openWifiPrompt(row);return}var on=["omarchy-network-wifi","connect"];if(root.wifiDevice&&root.wifiDevice.name)on=on.concat(["--interface",root.wifiDevice.name]);
on=on.concat(["--",row.ssid]);env.Quickshell.execDetached(on)}function forgetWifiNetwork(root,env,row){if(!row||row.ssid==="")return;env.Quickshell.execDetached(["omarchy-network-wifi",
"forget","--ssid",String(row.ssid)])}function toggleWifiRadio(root,env){env.Quickshell.execDetached(["omarchy-network-wifi",env.Networking.wifiEnabled?"off":"on"])}function bluetoothLabel(root,
env,dev){if(!dev)return"";var name=String(dev.name||dev.deviceName||"");return name!==""?name:String(dev.address||"")}function bluetoothKnown(root,env,dev){return!!(dev&&(dev.paired||dev.bonded||dev.trusted))}
function bluetoothDeviceFor(root,env,address){var list=env.Bluetooth.devices?env.Bluetooth.devices.values:[];for(var i=0;i<list.length;i++)if(list[i]&&String(list[i].address||"")===address)return list[i];
return null}function pressBluetoothRow(root,env,row){if(!row||row.address==="")return;var action=row.connected?"disconnect":row.known?"connect":"pair";env.Quickshell.execDetached(["omarchy-bluetooth",
action,"--",row.address])}function forgetBluetoothDevice(root,env,row){if(!row||row.address==="")return;env.Quickshell.execDetached(["omarchy-bluetooth","forget","--",String(row.address)])}
function toggleBluetoothTrust(root,env,row){if(!row||row.address==="")return;env.Quickshell.execDetached(["omarchy-bluetooth",row.trusted?"untrust":"trust","--",String(row.address)])}
function toggleBluetoothRadio(root,env){if(root.btAdapter)env.Quickshell.execDetached(["omarchy-bluetooth",root.btAdapter.enabled?"off":"on"])}function playChargingArrival(root,env){
var ms=root.batteryDevice&&root.batteryDevice.state===env.UPowerDeviceState.FullyCharged?3200:4200;root.showTakeover("charging","",root.chargeTitle,"",root.batteryFraction,ms);if(root.takeover!=="charging")return;
root.chargeFill=0;root.chargePop=.45;root.chargeFillAnimRef.restart();root.chargePopAnimRef.restart()}function refreshBattery(root,env){if(root.batteryPresent&&!root.batteryStatusProcRef.running)root.batteryStatusProcRef.running=true;
if(!root.powerProfilesProcRef.running)root.powerProfilesProcRef.running=true;if(!root.activePowerProfileProcRef.running)root.activePowerProfileProcRef.running=true;root.batteryUsageFileRef.reload();
root.batteryHistory=env.BatteryModel.usageSummary(root.batteryUsage,Math.floor(Date.now()/1e3))}function batteryReading(root,env,key){return env.BatteryModel.localizeReading(root.batteryInfo[key]||"",
function(value,decimals){return env.Commons.I18n.formatNumber(value,decimals)})}function setPowerProfile(root,env,profile){if(root.powerProfiles.indexOf(profile)<0||root.setPowerProfileProcRef.running)return;
root.activePowerProfile=profile;root.setPowerProfileProcRef.command=["omarchy-powerprofiles-set",env.UPower.onBattery?"battery":"ac",profile];root.setPowerProfileProcRef.running=true;
root.powerProfileRecheckRef.restart()}function showTip(root,env,text,item){root.tipItem=item;root.tipPending=text;root.tipTimerRef.restart()}function hideTip(root,env,item){if(root.tipItem===item){
root.tipItem=null;root.tipTimerRef.stop();root.tipText=""}}function peekPop(root,env,ms){root.peek=true;root.peekTimerRef.interval=Math.max(1e3,ms||3e3);root.peekTimerRef.restart()}
function noteShot(root,env,name){if(name===""){root.lastShot="";root.shotBaseline=true;return}var first=!root.shotBaseline;root.shotBaseline=true;var changed=name!==root.lastShot;root.lastShot=name;if(first||!changed)return;root.peekPop(4e3)}
function clipboardRowAt(root,index){var rows=root.clipboardRows;if(!rows||rows.length===0)return null;var i=index;if(i===undefined||i===null)i=root.clipboardSelected;i=Number(i);if(isNaN(i)||i<0||i>=rows.length)return null;return rows[i]}
function clipboardFileUrl(root,env,path){var value=String(path||"");if(!value)return"";if(value.indexOf("file://")===0)return value;return"file://"+value.split("/").map(encodeURIComponent).join("/")}
function saveClipboardHistory(root,env,entries){var limit=Math.max(0,Number(root.clipboardHistoryLimit)||500);if(root.clipboardHistoryFileRef)root.clipboardHistoryFileRef.setText(JSON.stringify((entries||[]).slice(0,limit),null,2)+"\n")}
function pruneClipboardImages(root,env,previous,next){var removed=env.ClipboardModel.removedImageEntries(previous,next,root.clipboardImageDir);if(removed.length===0)return;var args=[];for(var i=0;i<removed.length;i++)args.push(removed[i].path,removed[i].inode);env.Quickshell.execDetached(["bash","-c","dir=$1; shift\n[[ -d $dir ]] || exit 0\n(\n  flock 9 || exit 0\n  while (( $# >= 2 )); do\n    path=$1; expected_inode=$2; shift 2\n    [[ -f $path && ! -L $path ]] || continue\n    if [[ -n $expected_inode && $(stat -c '%i' -- \"$path\" 2>/dev/null) == \"$expected_inode\" ]]; then\n      rm -f -- \"$path\"\n    fi\n  done\n) 9>\"$dir/.lock\"\n","omarchy-clipboard-prune",root.clipboardImageDir].concat(args))}
function addClipboardTombstones(root,env,entries){var next=env.ClipboardModel.copyTombstones(root.clipboardTombstones);var keys=env.ClipboardModel.tombstoneKeys(entries);for(var key in keys)next[key]=true;root.clipboardTombstones=next}
function acceptClipboardHistory(root,env,raw,failed){var parsed=env.ClipboardModel.parseHistory(raw);var result=env.ClipboardModel.reconcileIncoming(parsed,root.clipboardTombstones);root.clipboardHistoryLoaded=true;root.clipboardTombstones=result.tombstones;root.clipboardHistory=result.history;if(result.changed)saveClipboardHistory(root,env,result.history);return result.history.length}
function reloadClipboardHistory(root,env){if(root.clipboardHistoryFileRef&&typeof root.clipboardHistoryFileRef.reload==="function")root.clipboardHistoryFileRef.reload()}
function resetClipboardMenu(root,env){dismissConfirmationTypes(root,env,["clipboard-clear","clipboard-delete"]);root.clipboardQuery="";root.clipboardSelected=0;if(root.clipboardInput&&root.clipboardInput.text!=="")root.clipboardInput.text=""}
function openClipboardMenu(root,env){dismissConfirmationTypes(root,env,["clipboard-clear","clipboard-delete"]);root.clipboardQuery="";root.clipboardSelected=0;if(root.clipboardInput&&root.clipboardInput.text!=="")root.clipboardInput.text="";reloadClipboardHistory(root,env);env.Qt.callLater(function(){if(root.settingsMenuOpen&&root.settingsFocus==="clipboard"){if(root.clipboardInput)root.clipboardInput.forceActiveFocus();if(root.clipboardList&&root.clipboardList.positionViewAtBeginning)root.clipboardList.positionViewAtBeginning()}})}
function revealClipboardSelection(root,env){var list=root.clipboardList;var index=root.clipboardSelected;if(!list)return;env.Qt.callLater(function(){if(list&&index>=0&&list.count>index)list.positionViewAtIndex(index,env.ListView.Contain)})}
function setClipboardQuery(root,env,value){var q=String(value===undefined||value===null?"":value);if(root.clipboardQuery===q)return;root.clipboardQuery=q;root.clipboardSelected=0;dismissConfirmationTypes(root,env,["clipboard-clear","clipboard-delete"]);if(root.clipboardInput&&root.clipboardInput.text!==q)root.clipboardInput.text=q;if(root.clipboardList&&root.clipboardList.positionViewAtBeginning)root.clipboardList.positionViewAtBeginning();env.Qt.callLater(function(){if(root.clipboardList&&root.clipboardList.positionViewAtBeginning)root.clipboardList.positionViewAtBeginning()})}
function selectClipboard(root,env,index){var rows=root.clipboardRows;if(!rows||rows.length===0){root.clipboardSelected=0;return}var i=Number(index);if(isNaN(i))i=0;root.clipboardSelected=Math.max(0,Math.min(rows.length-1,i));revealClipboardSelection(root,env)}
function moveClipboard(root,env,delta){var rows=root.clipboardRows;var count=rows?rows.length:0;if(count===0){root.clipboardSelected=0;return}var step=Number(delta)||0;var current=Math.max(0,Math.min(count-1,root.clipboardSelected));var next=(current+step)%count;if(next<0)next+=count;root.clipboardSelected=next;revealClipboardSelection(root,env)}
function deleteClipboardRow(root,env,index){var row=clipboardRowAt(root,index);if(!row)return"none";var previous=root.clipboardHistory||[];var target=Number(row.index);if(isNaN(target)||target<0||target>=previous.length)return"none";var entry=env.ClipboardModel.normalizeEntry(previous[target]);if(!entry)return"none";showConfirmation(root,env,"clipboardDelete",{type:"clipboard-delete",entry:entry});return"confirm"}
function performDeleteClipboardRow(root,env,entry){var previous=root.clipboardHistory||[];var target=env.ClipboardModel.findEntryIndex(previous,entry);if(target<0)return"none";var removedEntry=previous[target];var next=env.ClipboardModel.removeEntryAt(previous,target);if(removedEntry)addClipboardTombstones(root,env,[removedEntry]);pruneClipboardImages(root,env,previous,next);root.clipboardHistory=next;saveClipboardHistory(root,env,next);var rows=root.clipboardRows;var count=rows?rows.length:0;if(count===0)root.clipboardSelected=0;else if(root.clipboardSelected>=count)root.clipboardSelected=count-1;revealClipboardSelection(root,env);env.Qt.callLater(function(){if(root.clipboardInput&&root.settingsMenuOpen&&root.settingsFocus==="clipboard")root.clipboardInput.forceActiveFocus()});return"ok"}
function clipboardEntryAt(root,index){var history=root.clipboardHistory||[];var i=Number(index);if(isNaN(i)||i<0||i>=history.length)return null;return history[i]||null}
function clipboardOpenUrl(text){var raw=String(text||"");var web=raw.match(/https?:\/\/[^\s"'<>]+/);if(web)return web[0];var site=raw.trim().match(/^([A-Za-z0-9][A-Za-z0-9.-]+\.[A-Za-z]{2,})(\/\S*)?$/);if(site)return"https://"+site[1]+(site[2]||"");return""}
function openClipboardText(root,env,text){var raw=String(text||"");var url=clipboardOpenUrl(raw);if(url!==""){env.Quickshell.execDetached(["omarchy-launch-browser",url]);return"ok"}var proc=root.clipboardOpenProcRef;if(!proc)return"none";if(proc.running)return"busy";proc.payload=raw;proc.stdinEnabled=true;proc.command=["bash","-c",'umask 077\ndir=$1\n[[ -n $dir ]] || exit 1\nmkdir -p -- "$dir" || exit 1\nfile=$(mktemp --tmpdir="$dir" clipboard.XXXXXX.txt) || exit 1\ncat > "$file" || exit 1\nprintf "%s" "$file"',"sh",String(root.stateDir||"")+"/omarchy/clipboard-open"];proc.running=true;return"ok"}
function openClipboardFile(root,env,path){var file=String(path||"").trim();if(file==="")return"none";env.Quickshell.execDetached(["omarchy-launch-editor",file]);return"ok"}
var CLIPBOARD_TEXT_SCRIPT='wl-copy || exit 1\n[ "$1" = "paste" ] || exit 0\nsleep 0.15\nwtype -M shift -k Insert -m shift 2>/dev/null || true'
function clipboardTextAction(root,env,action,text){var proc=root.clipboardTextProcRef;if(!proc)return"none";if(proc.running)return"busy";root.closeSettingsMenu();proc.payload=text;proc.action=action;proc.stdinEnabled=true;proc.command=["sh","-c",CLIPBOARD_TEXT_SCRIPT,"omarchy-clipboard-paste-text",action];proc.running=true;return"ok"}
function clipboardAction(root,env,index,action){var row=clipboardRowAt(root,index);if(!row)return"none";if(action==="delete")return deleteClipboardRow(root,env,row.index);var entry=env.ClipboardModel.normalizeEntry(clipboardEntryAt(root,row.index));if(!entry)return"none";var bin=String(root.omarchyPath||"/usr/share/omarchy")+"/bin/";if(action==="paste"||action==="copy"){if(entry.type==="image"){root.closeSettingsMenu();var fileArgs=action==="copy"?["--copy-only",entry.mime,entry.path]:[entry.mime,entry.path];env.Quickshell.execDetached([bin+"omarchy-clipboard-paste-file"].concat(fileArgs));return"ok"}var text=String(entry.text||"");if(text==="")return"none";return clipboardTextAction(root,env,action,text)}if(action==="open"){root.closeSettingsMenu();if(entry.type==="image"){env.Quickshell.execDetached(["omasnap","--notify",entry.path]);return"ok"}return openClipboardText(root,env,entry.text)}return"invalid"}
function pasteClipboardRow(root,env,index){return clipboardAction(root,env,index,"paste")}
function copyClipboardRow(root,env,index){return clipboardAction(root,env,index,"copy")}
function openClipboardRow(root,env,index){return clipboardAction(root,env,index,"open")}
function requestClipboardClear(root,env){if((root.clipboardHistory||[]).length===0)return"none";showConfirmation(root,env,"clipboardClear",{type:"clipboard-clear"});return"confirm"}
function cancelClipboardClear(root,env){if(root.confirmOpen&&root.confirmKind==="clipboardClear")return cancelConfirmation(root,env);return"none"}
function performClipboardClear(root,env){var previous=root.clipboardHistory||[];if(previous.length===0)return"none";addClipboardTombstones(root,env,previous);var next=env.ClipboardModel.clearHistory();pruneClipboardImages(root,env,previous,next);root.clipboardHistory=next;root.clipboardSelected=0;root.clipboardQuery="";if(root.clipboardInput&&root.clipboardInput.text!=="")root.clipboardInput.text="";saveClipboardHistory(root,env,next);if(root.clipboardList)root.clipboardList.contentY=0;env.Qt.callLater(function(){if(root.clipboardInput&&root.settingsMenuOpen&&root.settingsFocus==="clipboard")root.clipboardInput.forceActiveFocus()});return"ok"}
function confirmClipboardClear(root,env){if(root.confirmOpen&&root.confirmKind==="clipboardClear")return confirmPendingAction(root,env);return performClipboardClear(root,env)}
function handleClipboardKey(root,env,event){if(!event)return;var key=event.key;var Qt=env.Qt;if(root.confirmOpen){if(root.confirmKind==="clipboardClear"||root.confirmKind==="clipboardDelete")handleConfirmKey(root,env,event);else event.accepted=true;return}if(key===Qt.Key_Escape){if(root.clipboardQuery!==""){root.setClipboardQuery("");if(root.clipboardInput)root.clipboardInput.forceActiveFocus()}else root.closeSettingsMenu();event.accepted=true}else if(key===Qt.Key_Delete){if(event.modifiers&Qt.ShiftModifier)root.requestClipboardClear();else root.deleteClipboardRow();event.accepted=true}else if(key===Qt.Key_Up){root.moveClipboard(-1);event.accepted=true}else if(key===Qt.Key_Down){root.moveClipboard(1);event.accepted=true}else if(key===Qt.Key_PageUp){root.moveClipboard(-6);event.accepted=true}else if(key===Qt.Key_PageDown){root.moveClipboard(6);event.accepted=true}else if(key===Qt.Key_Home){root.selectClipboard(0);event.accepted=true}else if(key===Qt.Key_End){var rows=root.clipboardRows;root.selectClipboard(rows&&rows.length>0?rows.length-1:0);event.accepted=true}else if(key===Qt.Key_Return||key===Qt.Key_Enter){if(event.modifiers&Qt.AltModifier)root.openClipboardRow();else if(event.modifiers&Qt.ShiftModifier)root.copyClipboardRow();else root.pasteClipboardRow();event.accepted=true}else if(key===Qt.Key_Tab||key===Qt.Key_Backtab){event.accepted=true}}
function syncClipboardShortcut(root,env){var proc=root.clipboardBindProcRef;if(!proc)return"none";if(proc.running){root.clipboardBindPending=true;return"pending"}root.clipboardBindPending=false;proc.running=true;return"checking"}
function applyClipboardShortcutBinding(root,env,raw){var command="omarchy-shell io.github.kushalmeghani1644.island menu clipboard";var plan=env.ClipboardShortcut.plan(raw,command,env.ClipboardShortcut.OWN_DESCRIPTION);if(plan.action==="rebind"&&plan.expression!=="")env.Quickshell.execDetached(["hyprctl","eval",plan.expression]);return plan.action}
function handleHyprlandEvent(root,env,name,data){var event=String(name||"");if(event==="configreloaded"){syncClipboardShortcut(root,env);return"configreloaded"}if(event!=="openlayer"||String(data||"")!=="omarchy-clipboard")return"ignore";var now=Date.now();if(root.clipboardLayerOpenedAt&&now-root.clipboardLayerOpenedAt<300)return"debounced";root.clipboardLayerOpenedAt=now;env.Quickshell.execDetached(["omarchy-shell","-q","shell","hide","omarchy.clipboard"]);root.toggleSettingsMenu("clipboard");return"redirected"}

function resetSystemMenu(root,env){dismissConfirmationTypes(root,env,["process-kill"]);root.systemQuery="";root.systemSelectedPid=-1;root.systemPaused=false;root.systemProcesses=[];root.systemSnapshot=null;root.systemPrevSnapshot=null;root.systemParentPid=0;root.systemUpdatedAt=0;root.systemLoading=false;root.systemError="";if(root.systemInput&&root.systemInput.text!=="")root.systemInput.text=""}
function openSystemMenu(root,env){dismissConfirmationTypes(root,env,["process-kill"]);root.systemQuery="";root.systemSelectedPid=-1;root.systemPaused=false;root.systemProcesses=[];root.systemSnapshot=null;root.systemPrevSnapshot=null;root.systemError="";root.systemLoading=true;if(root.systemInput&&root.systemInput.text!=="")root.systemInput.text="";refreshSystem(root,env);env.Qt.callLater(function(){if(root.settingsMenuOpen&&root.settingsFocus==="system"&&root.systemInput)root.systemInput.forceActiveFocus();if(root.systemList&&root.systemList.positionViewAtBeginning)root.systemList.positionViewAtBeginning()})}
function refreshSystem(root,env){var proc=root.systemProcRef;if(!proc)return"none";if(proc.running)return"busy";root.systemLoading=true;proc.running=true;return"refreshing"}
function applySystemMetrics(root,env,snapshot){var now=snapshot.ts||Date.now();if(root.lastCpu){root.cpuNow=env.SystemModel.cpuUsage(root.lastCpu,snapshot.cpu);root.cpuHist=root.pushHist(root.cpuHist,root.cpuNow)}root.lastCpu=snapshot.cpu;root.memNow=snapshot.mem.percent;root.tempNow=snapshot.temp.value===null?-1:snapshot.temp.value;root.tempLabel=snapshot.temp.label;root.loadNow=snapshot.load;if(root.lastNet&&root.lastNetAt>0&&now>root.lastNetAt){var secs=(now-root.lastNetAt)/1000;root.rxRate=Math.max(0,(snapshot.net[0]-root.lastNet[0])/secs);root.txRate=Math.max(0,(snapshot.net[1]-root.lastNet[1])/secs);root.netHist=root.pushHist(root.netHist,root.rxRate+root.txRate)}root.lastNet=snapshot.net;root.lastNetAt=now}
function applySystemQuick(root,env,raw){var snapshot=env.SystemModel.parseSnapshot(raw);if(!snapshot)return null;applySystemMetrics(root,env,snapshot);return snapshot}
function applySystemSnapshot(root,env,raw){var snapshot=env.SystemModel.parseSnapshot(raw);if(!root.settingsMenuOpen||root.settingsFocus!=="system"){root.systemLoading=false;return null}if(!snapshot){root.systemLoading=false;root.systemError=root.stringsObj.t("system.error");return null}applySystemMetrics(root,env,snapshot);var rows=env.SystemModel.buildRows(snapshot,root.systemPrevSnapshot);root.systemPrevSnapshot=snapshot;root.systemSnapshot=snapshot;root.systemParentPid=snapshot.parentPid;root.systemProcesses=rows;root.systemUpdatedAt=snapshot.ts||Date.now();root.systemLoading=false;root.systemError="";ensureSystemSelection(root,env);return rows.length}
function toggleSystemPause(root,env){root.systemPaused=!root.systemPaused;if(root.systemPaused)return"paused";root.systemPrevSnapshot=null;refreshSystem(root,env);return"running"}
function systemVisibleRows(root,env){return env.SystemModel.filterProcesses(root.systemProcesses,root.systemQuery,root.systemAppsOnly,root.systemSort)}
function revealSystemSelection(root,env){var list=root.systemList;var rows=systemVisibleRows(root,env);var index=env.SystemModel.selectionIndex(rows,root.systemSelectedPid);if(!list||index<0)return;env.Qt.callLater(function(){if(list&&index>=0&&list.count>index)list.positionViewAtIndex(index,env.ListView.Contain)})}
function ensureSystemSelection(root,env,reveal){var rows=systemVisibleRows(root,env);var pid=env.SystemModel.ensureSelection(rows,root.systemSelectedPid);if(pid!==root.systemSelectedPid){root.systemSelectedPid=pid;reveal=true}if(reveal)revealSystemSelection(root,env);return pid}
function setSystemQuery(root,env,value){var q=String(value===undefined||value===null?"":value);if(root.systemQuery===q)return;root.systemQuery=q;if(root.systemInput&&root.systemInput.text!==q)root.systemInput.text=q;ensureSystemSelection(root,env,true)}
function selectSystem(root,env,pid){var rows=systemVisibleRows(root,env);var target=Number(pid);for(var i=0;i<rows.length;i++){if(rows[i].pid===target){root.systemSelectedPid=target;revealSystemSelection(root,env);return"ok"}}return"missing"}
function moveSystem(root,env,delta){var rows=systemVisibleRows(root,env);var count=rows.length;if(count===0){root.systemSelectedPid=-1;return}var current=env.SystemModel.selectionIndex(rows,root.systemSelectedPid);if(current<0)current=0;var step=Number(delta)||0;var next=(current+step)%count;if(next<0)next+=count;root.systemSelectedPid=rows[next].pid;revealSystemSelection(root,env)}
function cycleSystemSort(root,env,direction){root.systemSort=env.SystemModel.cycleSort(root.systemSort,direction);ensureSystemSelection(root,env,true);return root.systemSort}
function toggleSystemAppsOnly(root,env){root.systemAppsOnly=!root.systemAppsOnly;ensureSystemSelection(root,env,true);return root.systemAppsOnly}
function requestSystemKill(root,env,signal){var row=root.systemActiveRow;if(!row)return"none";var sig=String(signal||"TERM").toUpperCase()==="KILL"?"KILL":"TERM";if(!env.SystemModel.safeKillProcess(row.pid,row.start,root.systemParentPid))return"protected";showConfirmation(root,env,sig==="KILL"?"processForceKill":"processTerminate",{type:"process-kill",pid:row.pid,start:row.start,signal:sig,name:env.SystemModel.processLabel(row)});return"confirm"}
function performSystemKill(root,env,pid,signal,start){var target=Number(pid);var sig=String(signal||"").toUpperCase();if(sig!=="TERM"&&sig!=="KILL")return"invalid";if(!env.SystemModel.safeKillProcess(target,start,root.systemParentPid))return"protected";var command='pid=$1; start=$2; sig=$3; line=$(cat "/proc/$pid/stat" 2>/dev/null) || exit 1; rest=${line##*) }; set -- $rest; shift 19 2>/dev/null || exit 1; [ "${1:-}" = "$start" ] || exit 1; kill -s "$sig" "$pid"';env.Quickshell.execDetached(["sh","-c",command,"sh",String(target),String(Number(start)),sig]);if(root.systemRefreshDebounceRef)root.systemRefreshDebounceRef.restart();return"ok"}
function handleSystemKey(root,env,event){if(!event)return;var key=event.key;var Qt=env.Qt;if(root.confirmOpen){if(root.confirmKind==="processTerminate"||root.confirmKind==="processForceKill")handleConfirmKey(root,env,event);else event.accepted=true;return}if(key===Qt.Key_Escape){if(root.systemQuery!==""){root.setSystemQuery("");if(root.systemInput)root.systemInput.forceActiveFocus()}else root.closeSettingsMenu();event.accepted=true}else if(key===Qt.Key_Up){root.moveSystem(-1);event.accepted=true}else if(key===Qt.Key_Down){root.moveSystem(1);event.accepted=true}else if(key===Qt.Key_PageUp){root.moveSystem(-6);event.accepted=true}else if(key===Qt.Key_PageDown){root.moveSystem(6);event.accepted=true}else if(key===Qt.Key_Home){var homeRows=root.systemVisibleProcesses;if(homeRows&&homeRows.length>0){root.systemSelectedPid=homeRows[0].pid;revealSystemSelection(root,env)}event.accepted=true}else if(key===Qt.Key_End){var endRows=root.systemVisibleProcesses;if(endRows&&endRows.length>0){root.systemSelectedPid=endRows[endRows.length-1].pid;revealSystemSelection(root,env)}event.accepted=true}else if(key===Qt.Key_Return||key===Qt.Key_Enter){root.requestSystemKill((event.modifiers&Qt.ShiftModifier)?"KILL":"TERM");event.accepted=true}else if(key===Qt.Key_Tab||key===Qt.Key_Backtab){root.cycleSystemSort((event.modifiers&Qt.ShiftModifier)||key===Qt.Key_Backtab?-1:1);event.accepted=true}else if((event.modifiers&Qt.ControlModifier)&&key===Qt.Key_P){root.toggleSystemPause();event.accepted=true}else if(((event.modifiers&Qt.ControlModifier)&&key===Qt.Key_F)||((event.modifiers&Qt.AltModifier)&&key===Qt.Key_A)){root.toggleSystemAppsOnly();event.accepted=true}else if(key===Qt.Key_F5||((event.modifiers&Qt.ControlModifier)&&key===Qt.Key_R)){root.refreshSystem();event.accepted=true}}
function resetStorageMenu(root,env){root.storageSnapshot=null;root.storageMounts=[];root.storageSelected=0;root.storageLoading=false;root.storageError="";root.storageUpdatedAt=0}
function openStorageMenu(root,env){root.storageSnapshot=null;root.storageMounts=[];root.storageSelected=0;root.storageError="";root.storageLoading=true;refreshStorage(root,env);env.Qt.callLater(function(){if(root.settingsMenuOpen&&root.settingsFocus==="storage"&&root.keyCatcherRef)root.keyCatcherRef.forceActiveFocus();if(root.storageList&&root.storageList.positionViewAtBeginning)root.storageList.positionViewAtBeginning()})}
function refreshStorage(root,env){var proc=root.storageProcRef;if(!proc)return"none";if(proc.running)return"busy";root.storageLoading=true;proc.running=true;return"refreshing"}
function applyStorageSnapshot(root,env,raw){var snapshot=env.SystemModel.parseStorage(raw);if(!root.settingsMenuOpen||root.settingsFocus!=="storage"){root.storageLoading=false;return null}if(!snapshot){root.storageLoading=false;root.storageError=root.stringsObj.t("storage.error");return null}root.storageSnapshot=snapshot;root.storageMounts=snapshot.mounts;root.storageUpdatedAt=snapshot.ts||Date.now();root.storageLoading=false;root.storageError="";if(root.storageSelected<0||root.storageSelected>=snapshot.mounts.length)root.storageSelected=0;return snapshot.mounts.length}
function revealStorageSelection(root,env){var list=root.storageList;var index=root.storageSelected;if(!list||index<0)return;env.Qt.callLater(function(){if(list&&list.count>index)list.positionViewAtIndex(index,env.ListView.Contain)})}
function selectStorage(root,env,index){var mounts=root.storageMounts||[];var target=Number(index);if(!isFinite(target)||Math.floor(target)!==target||target<0||target>=mounts.length)return"missing";root.storageSelected=target;revealStorageSelection(root,env);return"ok"}
function moveStorage(root,env,delta){var mounts=root.storageMounts||[];var count=mounts.length;if(count===0){root.storageSelected=0;return"empty"}var current=Math.max(0,Math.min(count-1,Number(root.storageSelected)||0));var step=Number(delta)||0;var next=(current+step)%count;if(next<0)next+=count;root.storageSelected=next;revealStorageSelection(root,env);return"ok"}
function handleStorageKey(root,env,event){if(!event)return;var key=event.key;var Qt=env.Qt;if(key===Qt.Key_Escape){closeSettingsMenu(root,env);event.accepted=true}else if(key===Qt.Key_Up){moveStorage(root,env,-1);event.accepted=true}else if(key===Qt.Key_Down){moveStorage(root,env,1);event.accepted=true}else if(key===Qt.Key_PageUp){moveStorage(root,env,-4);event.accepted=true}else if(key===Qt.Key_PageDown){moveStorage(root,env,4);event.accepted=true}else if(key===Qt.Key_Home){selectStorage(root,env,0);event.accepted=true}else if(key===Qt.Key_End){var endMounts=root.storageMounts||[];if(endMounts.length>0)selectStorage(root,env,endMounts.length-1);event.accepted=true}else if(key===Qt.Key_F5||((event.modifiers&Qt.ControlModifier)&&key===Qt.Key_R)){refreshStorage(root,env);event.accepted=true}else if(key===Qt.Key_Tab||key===Qt.Key_Backtab){event.accepted=true}}

// ---------------------------------------------------------------- notifications
//
// The pill owns Quickshell's NotificationServer directly. Live notifications
// are kept in a JS map and shown as the takeover card; closed rows move into
// the history menu, grouped by app/source in NotificationModel.
function notificationBlocked(root){return !!(root.hovered||root.forcedOpen||root.menuSwitching||root.settingsMenuOpen||root.trayMenuOpen||root.launcherOpen||root.terminalOpen||root.confirmOpen||root.wifiPromptOpen)}
function notificationFullscreen(root,env){try{var Hyprland=env.Hyprland;if(!Hyprland)return false;var monitor=Hyprland.focusedMonitor||null;if(!monitor&&env.Quickshell&&env.Quickshell.screens&&env.Quickshell.screens.length>0&&Hyprland.monitorFor)monitor=Hyprland.monitorFor(env.Quickshell.screens[0]);if(!monitor)return false;var special=monitor.lastIpcObject?monitor.lastIpcObject.specialWorkspace:null;var specialName=special&&special.name?String(special.name):"";if(specialName){var all=Hyprland.toplevels?Hyprland.toplevels.values:[];for(var i=0;i<all.length;i++){var t=all[i];if(!t||!t.workspace||t.workspace.name!==specialName)continue;var tipc=t.lastIpcObject||{};if((Number(tipc.fullscreen)&2)!==0)return true}return false}var ws=monitor.activeWorkspace;if(!ws||!ws.hasFullscreen)return false;var wins=ws.toplevels?ws.toplevels.values:[];for(var j=0;j<wins.length;j++){var ipc=wins[j].lastIpcObject||{};if((Number(ipc.fullscreen)&2)!==0)return true}return false}catch(e){return false}}
function notificationNewestEntry(root){var order=root.notificationOrder||[];var map=root.notificationLiveMap||{};for(var i=order.length-1;i>=0;i--){var entry=map[order[i]];if(entry&&entry.row)return entry}return null}
function notificationEntryAt(root,key){var map=root.notificationLiveMap||{};return key!==undefined&&key!==null?map[String(key)]||null:null}
function notificationNewKey(root){var map=root.notificationLiveMap||{};var seed=Number(root.notificationKeySeed)||0;var key="";do{seed++;key="n"+Date.now().toString(36)+seed.toString(36)}while(map[key]);root.notificationKeySeed=seed;return key}
function senderActionsOf(ref){var out=[];if(!ref||!ref.actions)return out;var actions=ref.actions;var count=Math.min(Number(actions.length)||0,16);for(var i=0;i<count;i++){var a=actions[i];if(!a)continue;var identifier=String(a.identifier||"");if(!identifier||identifier.length>256)continue;if(identifier==="default")continue;var label=String(a.text||identifier).slice(0,256);if(/^settings$/i.test(label)||/^settings$/i.test(identifier))continue;out.push({id:identifier,text:label})}return out}
function notificationKeyForOriginal(root,id){if(!id)return "";var map=root.notificationLiveMap||{};var order=root.notificationOrder||[];for(var i=order.length-1;i>=0;i--){var entry=map[order[i]];if(entry&&entry.ref&&Number(entry.originalId)===Number(id))return String(entry.key)}return ""}
function notificationKeyForDuplicate(root,row,notification){var buttons=JSON.stringify(senderActionsOf(notification));var map=root.notificationLiveMap||{};var order=root.notificationOrder||[];for(var i=order.length-1;i>=0;i--){var entry=map[order[i]];if(!entry||!entry.row)continue;if(envIsDuplicate(entry.row,row)&&JSON.stringify(entry.actions||[])===buttons)return String(entry.key)}return ""}
function envIsDuplicate(shown,row){if(!shown||!row)return false;if(Math.abs(Number(row.ts)-Number(shown.ts))>2)return false;var roles=["app","source","summary","body","execArgv","execActions"];for(var i=0;i<roles.length;i++)if(row[roles[i]]!==shown[roles[i]])return false;return true}
function notificationMapCopy(map){var out={};for(var k in map)out[k]=map[k];return out}
function notificationDeadlinesCopy(map){var out={};for(var k in map)out[k]=map[k];return out}
function notificationSetLiveEntry(root,key,entry){var map=notificationMapCopy(root.notificationLiveMap||{});if(entry)map[key]=entry;else delete map[key];root.notificationLiveMap=map;root.notificationLiveCount=Object.keys(map).length}
function notificationRemoveLiveEntry(root,key){var map=notificationMapCopy(root.notificationLiveMap||{});delete map[key];root.notificationLiveMap=map;var order=(root.notificationOrder||[]).filter(function(k){return k!==key});root.notificationOrder=order;root.notificationLiveCount=order.length;var deadlines=notificationDeadlinesCopy(root.notificationDeadlines||{});delete deadlines[key];root.notificationDeadlines=deadlines}
function notificationStoreSaveSoon(root,env,kind){var unsaved=notificationMapCopy(root.notificationUnsaved||{});unsaved[kind]=true;root.notificationUnsaved=unsaved;var timer=root.notifSaveTimerRef;if(timer&&!timer.running)timer.running=true}
function flushNotificationStore(root,env,closing){var unsaved=root.notificationUnsaved||{};var next={};if(unsaved.live){if(root.notifLiveLoaded&&root.notifLiveFileRef){root.notifLiveFileRef.setText(env.NotificationModel.serialise(root.notificationLiveEntries||[]))}else next.live=true}if(unsaved.history){if(root.notifHistoryLoaded&&root.notifHistoryFileRef){root.notifHistoryFileRef.setText(env.NotificationModel.serialise(root.notificationHistory||[]))}else next.history=true}if(unsaved.quiet){if(root.notifQuietLoaded&&root.notifQuietFileRef){root.notifQuietFileRef.setText(env.NotificationModel.serialiseQuiet({dnd:root.notificationDnd===true}))}else next.quiet=true}root.notificationUnsaved=next;return next}
function notificationPrepareDone(root,env,code){root.notifStoreReady=code===0;return root.notifStoreReady}
function notificationStoredLivePut(root,env,row){if(!row||!row.key)return;var entries=root.notificationLiveEntries||[];if(row.transient===true){notificationStoredLiveDrop(root,env,row.key);return}entries=env.NotificationModel.putLive(entries,env.NotificationModel.persistable(row));root.notificationLiveEntries=entries;notificationStoreSaveSoon(root,env,"live")}
function notificationStoredLiveDrop(root,env,key){var entries=root.notificationLiveEntries||[];var found=env.NotificationModel.liveEntry(entries,key);if(!found)return;root.notificationLiveEntries=env.NotificationModel.dropLive(entries,key);notificationStoreSaveSoon(root,env,"live")}
function recordNotificationHistory(root,env,row,reason){if(!row||row.transient===true)return false;var now=Date.now()/1000;var entry=env.NotificationModel.closedEntry(row,reason,now);root.notificationHistory=env.NotificationModel.addHistory(root.notificationHistory||[],entry,now);notificationStoreSaveSoon(root,env,"history");return true}
function acceptNotificationLive(root,env,raw){if(root.notifLiveLoaded)return 0;var stored=env.NotificationModel.parseLive(raw);root.notifLiveLoaded=true;var map=notificationMapCopy(root.notificationLiveMap||{});var order=(root.notificationOrder||[]).slice();var deadlines=notificationDeadlinesCopy(root.notificationDeadlines||{});var now=Date.now();var saved=[];var restoredKeys=[];for(var i=0;i<stored.length;i++){var entry=stored[i];if(!entry||map[entry.key])continue;var row=env.NotificationModel.restored(entry);if(!row)continue;var duration=Number(row.duration)||0;var live={key:row.key,row:row,ref:null,originalId:row.originalId||0,actions:[],deadline:0,watched:false,refreshQueued:false};if(duration>0){live.deadline=now+duration;deadlines[row.key]=live.deadline}map[row.key]=live;saved.push(entry);restoredKeys.push(row.key)}var merged=restoredKeys.slice();for(var j=0;j<order.length;j++)if(merged.indexOf(order[j])<0)merged.push(order[j]);for(var k in map)if(merged.indexOf(k)<0)merged.push(k);root.notificationLiveMap=map;root.notificationOrder=merged;root.notificationDeadlines=deadlines;root.notificationLiveCount=merged.length;root.notificationLiveEntries=env.NotificationModel.mergeLive(saved,root.notificationLiveEntries||[]);notificationArmExpire(root,env);if(root.takeover===""&&merged.length>0)notificationShowTakeover(root,env,false);if(env.NotificationModel.serialise(root.notificationLiveEntries)!==String(raw||""))notificationStoreSaveSoon(root,env,"live");return stored.length}
function acceptNotificationHistory(root,env,raw){if(root.notifHistoryLoaded)return 0;var stored=env.NotificationModel.parseHistory(raw);var now=Date.now()/1000;root.notifHistoryLoaded=true;root.notificationHistory=env.NotificationModel.mergeHistory(stored,root.notificationHistory||[],now);if(env.NotificationModel.serialise(root.notificationHistory)!==String(raw||""))notificationStoreSaveSoon(root,env,"history");return stored.length}
function acceptNotificationQuiet(root,env,raw){if(root.notifQuietLoaded)return false;var state=env.NotificationModel.parseQuiet(raw);root.notifQuietLoaded=true;root.notificationDnd=state?state.dnd===true:false;root.stDnd=root.notificationDnd;if(env.NotificationModel.serialiseQuiet({dnd:root.notificationDnd})!==String(raw||""))notificationStoreSaveSoon(root,env,"quiet");return root.notificationDnd}
function notificationArmExpire(root,env){var timer=root.notifExpireTimerRef;if(!timer)return;var deadlines=root.notificationDeadlines||{};var has=false;for(var k in deadlines)if(Number(deadlines[k])>0){has=true;break}timer.running=has}
function notificationRowDeeds(root,env,row,senderActions){if(!row)return [];var raw=env.NotificationModel.deeds(row,senderActions||[]);var codes=String(row.codes||row.code||"").split(" ").filter(function(c){return c!==""});var strings=root.stringsObj;var copyOne=strings.t("notifications.copyCode");var copyNamed=strings.t("notifications.copyThisCode");var out=[];for(var i=0;i<raw.length;i++){var deed=raw[i];if(deed.kind==="code"){out.push({kind:"code",value:String(deed.value),label:codes.length>1?String(copyNamed.arg(String(deed.value))):String(copyOne)})}else if(deed.kind==="exec"){out.push({kind:"exec",value:Number(deed.value),label:String(deed.label||""),argv:deed.argv||null})}else if(deed.kind==="action"){out.push({kind:"action",value:String(deed.value),label:String(deed.label||deed.value)})}}if(String(row.link||""))out.push({kind:"link",value:String(row.link),label:String(strings.t("notifications.openLink"))});for(var j=0;j<out.length;j++)out[j].index=j;return out}
function notificationDeedsForRow(root,env,row){return notificationRowDeeds(root,env,row,[])}
function notificationShowTakeover(root,env,force){if(!force&&notificationBlocked(root))return false;if(root.takeover!==""&&root.takeover!=="notif")return false;var entry=notificationNewestEntry(root);if(!entry||!entry.row)return false;var row=entry.row;var deeds=notificationRowDeeds(root,env,row,entry.actions||[]);root.takeover="notif";root.tAppName=String(row.app||"");root.tIcon=String(row.appIcon||"");root.tGlyph=String(row.glyph||"");root.tImage=String(row.image||"");root.tTitle=String(row.summary||row.app||"");root.tBody=String(row.bodyLine||row.body||"");root.tBodyRich=String(row.bodyRich||"");root.notificationActions=deeds;root.tHasAction=deeds.length>0;root.tValue=0;if(root.takeTimerRef)root.takeTimerRef.stop();return true}
function notificationTakeoverLinger(root,env){if(root.takeover!=="notif")return;if(notificationNewestEntry(root)){notificationShowTakeover(root,env,true)}else{root.takeover="";root.notificationActions=[];root.tHasAction=false;root.tAppName="";root.tGlyph="";root.tImage="";root.tBodyRich=""}}
function finishTakeover(root,env){endTakeover(root,env);if(root.takeover===""&&notificationNewestEntry(root)&&!notificationBlocked(root))notificationShowTakeover(root,env,false)}
function closeNotificationEntry(root,env,key,reason,skipRelease,noSync){var map=root.notificationLiveMap||{};var entry=map[key];if(!entry)return "none";notificationRemoveLiveEntry(root,key);if(entry.ref&&!skipRelease){try{if(reason==="expired")entry.ref.expire();else if(reason)entry.ref.dismiss()}catch(e){}}notificationStoredLiveDrop(root,env,key);if(entry.row&&entry.row.transient!==true)recordNotificationHistory(root,env,entry.row,reason||"dismissed");notificationArmExpire(root,env);if(!noSync)notificationTakeoverLinger(root,env);return "ok"}
function expireNotificationsDue(root,env){var now=Date.now();var deadlines=root.notificationDeadlines||{};var due={};var any=false;for(var k in deadlines)if(Number(deadlines[k])>0&&Number(deadlines[k])<=now){due[k]=true;any=true}if(!any){notificationArmExpire(root,env);return 0}var order=(root.notificationOrder||[]).slice();var closed=0;for(var i=0;i<order.length;i++){if(!due[order[i]])continue;var entry=notificationEntryAt(root,order[i]);if(!entry)continue;closeNotificationEntry(root,env,order[i],"expired",false,true);closed++}notificationTakeoverLinger(root,env);notificationArmExpire(root,env);return closed}
function scheduleNotificationRefresh(root,env,notification,key){var map=root.notificationLiveMap||{};var entry=map[key];if(!entry||entry.ref!==notification)return;if(entry.refreshQueued)return;var updated=notificationMapCopy(map);var copy=notificationMapCopy({x:entry}).x;copy.refreshQueued=true;updated[key]=copy;root.notificationLiveMap=updated;env.Qt.callLater(function(){var nowMap=root.notificationLiveMap||{};var current=nowMap[key];if(!current||current.ref!==notification)return;handleNotification(root,env,notification)})}
function watchNotification(root,env,notification,key){try{notification.closed.connect(function(reason){var map=root.notificationLiveMap||{};var entry=map[key];if(!entry||entry.ref!==notification)return;var r=Number(reason);var kind=r===0?"expired":r===1?"dismissed":"closed";closeNotificationEntry(root,env,key,kind,true,true);notificationTakeoverLinger(root,env)})}catch(e){}var signals=[notification.summaryChanged,notification.bodyChanged,notification.appNameChanged,notification.appIconChanged,notification.imageChanged,notification.urgencyChanged,notification.expireTimeoutChanged,notification.hintsChanged,notification.actionsChanged];for(var i=0;i<signals.length;i++){var sig=signals[i];if(sig&&typeof sig.connect==="function"){try{sig.connect(function(){scheduleNotificationRefresh(root,env,notification,key)})}catch(e){}}}}
function handleNotification(root,env,notification){if(!notification)return "none";var known=notificationKeyForOriginal(root,notification.id);var row=env.NotificationModel.snapshot(notification,known||"pending",env.NotificationUrgency);if(!row)return "none";var key=known;if(!key)key=notificationKeyForDuplicate(root,row,notification)||notificationNewKey(root);row.key=key;row=env.NotificationModel.normalise(row);var map=root.notificationLiveMap||{};var previous=map[key]||null;var newRow=!previous;if(newRow&&(root.notificationOrder||[]).length>=100){try{notification.tracked=false}catch(e){}return "none"}var duration=env.NotificationModel.rowDuration(row);row.duration=duration;var fullscreen=notificationFullscreen(root,env);var muted=env.NotificationModel.quietReason(row,root.notificationDnd===true,fullscreen);if(muted){if(previous&&previous.ref){try{previous.ref.tracked=false}catch(e){}}notificationRemoveLiveEntry(root,key);try{notification.tracked=false}catch(e){}notificationStoredLiveDrop(root,env,key);if(!env.NotificationModel.isEphemeral(row))recordNotificationHistory(root,env,row,muted);notificationArmExpire(root,env);notificationTakeoverLinger(root,env);return muted}
var previousEntry=previous;if(previousEntry&&previousEntry.ref&&previousEntry.ref!==notification){try{previousEntry.ref.tracked=false}catch(e){}}try{notification.tracked=true}catch(e){}var deadline=duration>0?Date.now()+duration:0;var entry={key:key,row:row,ref:notification,originalId:notification.id||0,actions:senderActionsOf(notification),deadline:deadline,watched:true,refreshQueued:false};var order=(root.notificationOrder||[]).filter(function(k){return k!==key});order.push(key);root.notificationOrder=order;var deadlines=notificationDeadlinesCopy(root.notificationDeadlines||{});if(deadline>0)deadlines[key]=deadline;else delete deadlines[key];root.notificationDeadlines=deadlines;notificationSetLiveEntry(root,key,entry);if(!previousEntry||previousEntry.ref!==notification){watchNotification(root,env,notification,key)}notificationStoredLivePut(root,env,row);notificationArmExpire(root,env);if(root.takeover===""||root.takeover==="notif")notificationShowTakeover(root,env,root.takeover==="notif");return "ok"}
function notificationClickable(entry){if(!entry||!entry.row)return false;var row=entry.row;if(envParseArgvSafe(row.execArgv))return true;var ref=entry.ref;if(ref&&ref.actions){for(var i=0;i<Math.min(Number(ref.actions.length)||0,16);i++){if(String(ref.actions[i].identifier||"")==="default")return true}}return !!String(row.link||"")}
function envParseArgvSafe(text){try{var parsed=JSON.parse(String(text||""));return Array.isArray(parsed)&&parsed.length>0?parsed:null}catch(e){return null}}
function activateLiveNotification(root,env,key){var entry=key!==undefined&&key!==null?notificationEntryAt(root,key):notificationNewestEntry(root);if(!entry||!entry.row)return "none";var row=entry.row;var argv=env.NotificationModel.parseExecArgv(row.execArgv);if(argv){env.Quickshell.execDetached(argv);closeNotificationEntry(root,env,entry.key,"activated");return "ok"}if(entry.ref&&entry.ref.actions){for(var i=0;i<Math.min(Number(entry.ref.actions.length)||0,16);i++){var act=entry.ref.actions[i];if(String(act.identifier||"")==="default"){try{act.invoke()}catch(e){}closeNotificationEntry(root,env,entry.key,"activated");return "ok"}}}if(String(row.link||"")){env.Quickshell.execDetached(["omarchy-launch-browser",String(row.link)]);closeNotificationEntry(root,env,entry.key,"activated");return "ok"}if(String(row.app||""))env.Quickshell.execDetached(["omarchy-hyprland-focus-app",String(row.app)]);closeNotificationEntry(root,env,entry.key,"activated");return "ok"}
function invokeLiveNotification(root,env,key,index){var entry=notificationEntryAt(root,key);if(!entry)entry=notificationNewestEntry(root);if(!entry)return "none";var deeds=notificationRowDeeds(root,env,entry.row,entry.actions||[]);var deed=deeds[Number(index)];if(!deed)return "none";if(deed.kind==="code"){env.Quickshell.execDetached(["wl-copy",String(deed.value)]);return "ok"}if(deed.kind==="exec"){if(Array.isArray(deed.argv)&&deed.argv.length>0)env.Quickshell.execDetached(deed.argv);closeNotificationEntry(root,env,entry.key,"activated");return "ok"}if(deed.kind==="link"){env.Quickshell.execDetached(["omarchy-launch-browser",String(deed.value)]);closeNotificationEntry(root,env,entry.key,"activated");return "ok"}if(deed.kind==="action"){var ok=false;var ref=entry.ref;if(ref&&ref.actions){var id=String(deed.value||"");for(var i=0;i<Math.min(Number(ref.actions.length)||0,16);i++){if(String(ref.actions[i].identifier||"")===id){try{ref.actions[i].invoke();ok=true}catch(e){}break}}}closeNotificationEntry(root,env,entry.key,"activated");return ok?"ok":"none"}return "none"}
function notificationHistoryEntry(root,key){var history=root.notificationHistory||[];for(var i=0;i<history.length;i++)if(String(history[i].key)===String(key))return history[i];return null}
function invokeHistoryNotification(root,env,key,index){var row=notificationHistoryEntry(root,key);if(!row)return "none";var deeds=notificationRowDeeds(root,env,row,[]);var deed=deeds[Number(index)];if(!deed)return "none";if(deed.kind==="code"){env.Quickshell.execDetached(["wl-copy",String(deed.value)]);return "ok"}if(deed.kind==="exec"){if(Array.isArray(deed.argv)&&deed.argv.length>0)env.Quickshell.execDetached(deed.argv);return "ok"}if(deed.kind==="link"){env.Quickshell.execDetached(["omarchy-launch-browser",String(deed.value)]);return "ok"}return "none"}
function dismissNotification(root,env){var entry=notificationNewestEntry(root);if(!entry)return "none";return closeNotificationEntry(root,env,entry.key,"dismissed")}
function dismissLiveNotification(root,env,key){var id=String(key||"");if(root.notificationLiveMap&&root.notificationLiveMap[id]&&typeof root.notificationDeleteBurst==="function")root.notificationDeleteBurst(id);return closeNotificationEntry(root,env,id,"dismissed")}
function clearAllLiveNotifications(root,env,reason){var order=(root.notificationOrder||[]).slice();if(order.length===0)return 0;for(var i=0;i<order.length;i++){var entry=notificationEntryAt(root,order[i]);if(entry)closeNotificationEntry(root,env,order[i],reason||"dismissed",false,true)}var wasNotif=root.takeover==="notif";if(wasNotif&&notificationNewestEntry(root))notificationShowTakeover(root,env,true);else if(wasNotif){root.takeover="";root.notificationActions=[];root.tHasAction=false}notificationArmExpire(root,env);return order.length}
function dismissNotificationsBySummary(root,env,summary){var needle=String(summary||"");if(!needle)return 0;var order=(root.notificationOrder||[]).slice();var count=0;for(var i=0;i<order.length;i++){var entry=notificationEntryAt(root,order[i]);if(entry&&String(entry.row.summary||"").indexOf(needle)>=0){closeNotificationEntry(root,env,order[i],"dismissed",false,true);count++}}if(count)notificationTakeoverLinger(root,env);return count}
function invokeNotification(root,env,index){var entry=notificationNewestEntry(root);if(!entry)return "none";return invokeLiveNotification(root,env,entry.key,index)}
function openNotificationActions(root,env){return openNotificationsMenu(root,env)}
function requestNotificationClear(root,env){if((root.notificationHistory||[]).length===0)return "none";showConfirmation(root,env,"notificationClear",{type:"notification-clear"});return "confirm"}
function requestNotificationDelete(root,env,key){var row=notificationHistoryEntry(root,key);if(!row)return "none";showConfirmation(root,env,"notificationDelete",{type:"notification-delete",key:String(key)});return "confirm"}
function focusNotificationMenuInput(root,env){if(!env||!env.Qt)return;env.Qt.callLater(function(){if(root.settingsMenuOpen&&root.settingsFocus==="notifications"&&root.notificationInput)root.notificationInput.forceActiveFocus()})}
function performNotificationClear(root,env){if((root.notificationHistory||[]).length===0)return "none";if(typeof root.notificationClearBurst==="function")root.notificationClearBurst();root.notificationHistory=[];notificationStoreSaveSoon(root,env,"history");focusNotificationMenuInput(root,env);return "ok"}
function performNotificationDelete(root,env,key){var id=String(key||"");var previous=root.notificationHistory||[];var next=env.NotificationModel.removeHistory(previous,id);if(next.length===previous.length)return "none";if(typeof root.notificationDeleteBurst==="function")root.notificationDeleteBurst(id);root.notificationHistory=next;notificationStoreSaveSoon(root,env,"history");focusNotificationMenuInput(root,env);return "ok"}
function resetNotificationMenu(root,env){dismissConfirmationTypes(root,env,["notification-clear","notification-delete"]);root.notificationQuery="";root.notificationExpanded=[];root.notificationHoverGroup="";root.notificationSuppressedHoverGroup="";if(root.notificationInput&&root.notificationInput.text!=="")root.notificationInput.text=""}
function openNotificationMenu(root,env){dismissConfirmationTypes(root,env,["notification-clear","notification-delete"]);root.notificationQuery="";root.notificationExpanded=[];root.notificationHoverGroup="";root.notificationSuppressedHoverGroup="";if(root.notificationInput&&root.notificationInput.text!=="")root.notificationInput.text="";focusNotificationMenuInput(root,env)}
function setNotificationQuery(root,env,value){var q=String(value===undefined||value===null?"":value);if(root.notificationQuery===q)return;root.notificationQuery=q;root.notificationHoverGroup="";root.notificationSuppressedHoverGroup="";if(root.notificationInput&&root.notificationInput.text!==q)root.notificationInput.text=q;if(root.notificationMenuList&&root.notificationMenuList.contentY!==undefined)root.notificationMenuList.contentY=0}
function setNotificationHoverGroup(root,env,key){var next=String(key||"");if(!next){if(root.notificationHoverGroup!=="")root.notificationHoverGroup="";return}if(root.notificationSuppressedHoverGroup===next)return;if(root.notificationHoverGroup!==next)root.notificationHoverGroup=next}
function clearNotificationHoverGroup(root,env,key){var id=String(key||"");if(root.notificationHoverGroup===id)root.notificationHoverGroup="";if(root.notificationSuppressedHoverGroup===id)root.notificationSuppressedHoverGroup=""}
function expandNotificationGroup(root,env,key){var id=String(key||"");if(!id||root.confirmOpen)return;if(root.notificationSuppressedHoverGroup===id)return;var list=(root.notificationExpanded||[]).slice();if(list.indexOf(id)<0){list.push(id);root.notificationExpanded=list}if(root.notificationHoverGroup===id)root.notificationHoverGroup=""}
function toggleNotificationGroup(root,env,key,currentlyExpanded){var id=String(key||"");if(!id)return;var list=(root.notificationExpanded||[]).slice();var at=list.indexOf(id);var expanded=currentlyExpanded===undefined?at>=0||root.notificationHoverGroup===id&&root.notificationSuppressedHoverGroup!==id:currentlyExpanded===true;if(expanded){if(at>=0)list.splice(at,1);root.notificationExpanded=list;if(root.notificationHoverGroup===id)root.notificationHoverGroup="";root.notificationSuppressedHoverGroup=id}else{if(at<0)list.push(id);root.notificationExpanded=list;if(root.notificationSuppressedHoverGroup===id)root.notificationSuppressedHoverGroup=""}}
function openNotificationsMenu(root,env){if(root.settingsMenuOpen&&root.settingsFocus==="notifications"){focusNotificationMenuInput(root,env);return "ok"}toggleSettingsMenu(root,env,"notifications");return "ok"}
function handleNotificationKey(root,env,event){if(!event)return;var key=event.key;var Qt=env.Qt;if(root.confirmOpen){if(root.confirmKind==="notificationClear"||root.confirmKind==="notificationDelete")handleConfirmKey(root,env,event);else event.accepted=true;return}if(key===Qt.Key_Escape){if(root.notificationQuery!==""){setNotificationQuery(root,env,"");if(root.notificationInput)root.notificationInput.forceActiveFocus()}else closeSettingsMenu(root,env);event.accepted=true}else if(key===Qt.Key_Tab||key===Qt.Key_Backtab){event.accepted=true}}
function setNotificationDnd(root,env,value){var on=!!value;root.notificationDnd=on;root.stDnd=on;notificationStoreSaveSoon(root,env,"quiet");return on?"on":"off"}
function toggleNotificationDnd(root,env,value){if(value===undefined||value===null)return setNotificationDnd(root,env,!root.notificationDnd);var v=typeof value==="string"?!(value==="false"||value==="0"||value==="off"||value===""):!!value;return setNotificationDnd(root,env,v)}
function notificationProbe(root,env){var screens=env.Quickshell&&env.Quickshell.screens?env.Quickshell.screens:[];var names=[];for(var i=0;i<screens.length;i++)names.push(String(screens[i].name||""));var focused=(env.Hyprland&&env.Hyprland.focusedMonitor&&env.Hyprland.focusedMonitor.name)?String(env.Hyprland.focusedMonitor.name):(names[0]||"");var showing=root.takeover==="notif";var surfaces=[];for(var j=0;j<names.length;j++)surfaces.push({display:names[j],mapped:true,stepAside:false,showing:showing});return JSON.stringify({toasts:root.notificationLiveCount||0,doNotDisturb:root.notificationDnd===true,expanded:showing,keyboardMode:root.settingsMenuOpen&&root.settingsFocus==="notifications",keyboardKey:"",displays:names,focusedDisplay:focused,targetDisplay:focused,notificationDisplays:names,surfaces:surfaces})}
function notificationIpcAct(root,env){var entry=notificationNewestEntry(root);if(!entry)return "none";var deeds=notificationRowDeeds(root,env,entry.row,entry.actions||[]);var click=notificationClickable(entry);if(deeds.length+(click?1:0)>1){openNotificationsMenu(root,env);return "ok"}if(click){activateLiveNotification(root,env,entry.key);return "ok"}if(deeds.length>0){invokeLiveNotification(root,env,entry.key,0);return "ok"}closeNotificationEntry(root,env,entry.key,"dismissed");return "ok"}

// ---------------------------------------------------------------- pill sizing
// Every pill state sizes to the content it is actually showing. The QML layer
// supplies a measure(role, text) callback backed by FontMetrics, so these
// helpers stay deterministic and testable without a running shell.
function pillTextWidth(measure,role,text){var value=text===undefined||text===null?"":String(text);var width=typeof measure==="function"?Number(measure(role,value)):0;return isFinite(width)&&width>0?width:0}
function pillActionWidth(measure,label){return Math.min(76,Math.max(48,Math.ceil(pillTextWidth(measure,"action",label))+18))}
function pillNotificationLayout(measure,actions,title,body){
var list=Array.isArray(actions)?actions:[];
var shown=Math.min(list.length,2),actionWidths=[],actionRowWidth=0;
for(var i=0;i<shown;i++){var w=pillActionWidth(measure,list[i]&&list[i].label);actionWidths.push(w);actionRowWidth+=w}
if(shown>1)actionRowWidth+=6*(shown-1);
if(list.length>2)actionRowWidth+=(shown>0?6:0)+48;
var hasActions=actionRowWidth>0;
var padL=18,padR=14,icon=38,close=28,gap=12;
var fixed=padL+padR+icon+close+gap*2+(hasActions?gap+actionRowWidth:0);
var maxColumn=Math.max(40,540-fixed);
var textWidth=Math.max(pillTextWidth(measure,"title",title),pillTextWidth(measure,"body",body));
var columnWidth=Math.min(maxColumn,Math.ceil(textWidth));
return{width:fixed+columnWidth,columnWidth:columnWidth,actionWidths:actionWidths,actionRowWidth:actionRowWidth,hasActions:hasActions};
}
function pillVolumeLayout(measure,title){
var valueWidth=Math.max(1,Math.ceil(pillTextWidth(measure,"base",title)));
var pad=20,glyph=24,slider=124,gap=12;
return{width:pad*2+glyph+gap+slider+gap+valueWidth,valueWidth:valueWidth,sliderWidth:slider};
}
function pillPowerLayout(measure,percent,title,subtitle){
var pctWidth=Math.max(1,Math.ceil(pillTextWidth(measure,"powerPct",percent)));
var titleWidth=pillTextWidth(measure,"title",title);
var subText=subtitle===undefined||subtitle===null?"":String(subtitle);
var subWidth=subText!==""?pillTextWidth(measure,"powerSub",subText):0;
var columnWidth=Math.min(200,Math.ceil(Math.max(titleWidth,subWidth)));
var pad=24,ring=42,gap=12;
return{width:pad*2+ring+gap+pctWidth+gap+columnWidth,pctWidth:pctWidth,columnWidth:columnWidth};
}
function pillBadgeLayout(measure,kind,title,glyph){
var workspace=kind==="workspace";
var glyphWidth=Math.ceil(pillTextWidth(measure,"badgeGlyph",glyph));
var measuredTitle=Math.ceil(pillTextWidth(measure,workspace?"workspace":"caps",title));
var titleWidth=Math.min(workspace?260:240,measuredTitle);
var pad=20,gap=10;
return{width:pad*2+glyphWidth+gap+titleWidth,titleWidth:titleWidth,glyphWidth:glyphWidth};
}
function pillCompactLayout(measure,options){
var o=options||({});
var widths=[],spacing=10,padding=18;
if(o.hasMedia===true){widths.push(16);widths.push(pillTextWidth(measure,"base",o.clockText));widths.push(Math.min(90,Math.ceil(pillTextWidth(measure,"body",o.mediaTitle))))}
else widths.push(pillTextWidth(measure,"base",o.clockText));
if(o.terminalChip===true)widths.push(18);
var privacy=Array.isArray(o.privacyGlyphs)?o.privacyGlyphs:[];
for(var i=0;i<privacy.length;i++)widths.push(pillTextWidth(measure,"glyph",privacy[i]));
var status=Array.isArray(o.statusGlyphs)?o.statusGlyphs:[];
for(var j=0;j<status.length;j++)widths.push(pillTextWidth(measure,"glyph",status[j]));
var total=padding*2;
for(var k=0;k<widths.length;k++)total+=widths[k];
if(widths.length>1)total+=spacing*(widths.length-1);
return{width:Math.ceil(total),contentWidth:Math.ceil(total-padding*2)};
}
// Idle pill state layout: the pill grows for media, charging and active
// toggles, and splits into at most two capsules: a primary pill plus one
// compact companion capsule for a running timer, a background terminal, and/or
// a mini visualizer when charging takes the primary slot while media plays.
// No divider is drawn inside the combined companion capsule.
function pillIdleLayout(measure, options){
var o=options||({});
var gap=8,height=32,pad=18,sidePad=12,spacing=10,sideSpacing=8;
function textWidth(role,text){return Math.ceil(pillTextWidth(measure,role,text))}
function glyphWidth(glyph){return textWidth("glyph",glyph)}
var charging=o.charging===true;
var media=o.hasMedia===true;
var terminal=o.terminal===true;
var timer=o.timer===true;
var mediaTitle=o.mediaTitle===undefined||o.mediaTitle===null?"":String(o.mediaTitle);
var clockText=o.clockText===undefined||o.clockText===null?"":String(o.clockText);
var pctText=o.percentText===undefined||o.percentText===null?"":String(o.percentText);
var timerText=o.timerText===undefined||o.timerText===null?"":String(o.timerText);
var privacy=Array.isArray(o.privacyGlyphs)?o.privacyGlyphs:[];
var status=Array.isArray(o.statusGlyphs)?o.statusGlyphs:[];
var toggles=Array.isArray(o.toggleChips)?o.toggleChips:[];
function toggleItems(){
var out=[];
for(var i=0;i<toggles.length;i++){
var chip=toggles[i]||({});
out.push({type:"toggleChip",kind:String(chip.kind||""),glyph:String(chip.glyph||""),text:String(chip.label||""),width:Math.max(14,glyphWidth(String(chip.glyph||"")))})
}
return out
}
function glyphItems(){
var out=[];
for(var i=0;i<privacy.length;i++)out.push({type:"privacyGlyph",glyph:String(privacy[i]),width:glyphWidth(privacy[i])});
for(var j=0;j<status.length;j++)out.push({type:"statusGlyph",glyph:String(status[j]),width:glyphWidth(status[j])});
return out
}
function segment(kind,padding,segmentSpacing,items){
var width=padding*2;
for(var i=0;i<items.length;i++)width+=items[i].width;
if(items.length>1)width+=segmentSpacing*(items.length-1);
return{kind:kind,padding:padding,spacing:segmentSpacing,width:Math.ceil(width),items:items}
}
function visualizerItem(){return{type:"visualizer",width:16}}
function titleItem(text,cap){var width=Math.min(cap,textWidth("body",text));return width>0?{type:"title",text:text,width:width}:null}
var segments=[],primaryItems=[];
primaryItems.push({type:"clock",text:clockText,width:textWidth("base",clockText)});
if(charging){
primaryItems.push({type:"chargeRing",glyph:"",width:24});
if(pctText!=="")primaryItems.push({type:"percent",text:pctText,width:textWidth("base",pctText)});
primaryItems=primaryItems.concat(toggleItems(),glyphItems());
segments.push(segment("charging",pad,spacing,primaryItems));
}else if(media){
primaryItems.push(visualizerItem());
var mediaTitleItem=titleItem(mediaTitle,96);
if(mediaTitleItem)primaryItems.push(mediaTitleItem);
primaryItems=primaryItems.concat(toggleItems(),glyphItems());
segments.push(segment("media",pad,spacing,primaryItems));
}else{
primaryItems=primaryItems.concat(toggleItems(),glyphItems());
segments.push(segment("compact",pad,spacing,primaryItems));
}
var companionItems=[];
var companionKinds=[];
if(charging&&media){
companionItems.push(visualizerItem());
companionKinds.push("mediaMini");
}
if(timer){
companionItems.push({type:"timerGlyph",glyph:"󰔛",width:Math.max(12,glyphWidth("󰔛"))});
if(timerText!=="")companionItems.push({type:"timerText",text:timerText,width:textWidth("base",timerText)});
companionKinds.push("timer");
}
if(terminal){
companionItems.push({type:"terminalGlyph",glyph:"",width:Math.max(12,glyphWidth(""))});
companionKinds.push("terminal");
}
if(companionItems.length>0){
var companionKind=companionKinds.length===1?companionKinds[0]:"companion";
segments.push(segment(companionKind,sidePad,sideSpacing,companionItems));
}
var total=0;
for(var s=0;s<segments.length;s++)total+=segments[s].width;
if(segments.length>1)total+=gap*(segments.length-1);
var companion=segments.length>1?segments[1]:null;
return{width:Math.ceil(total),height:height,gap:gap,split:segments.length>1,segments:segments,primaryKind:segments[0].kind,primaryWidth:segments[0].width,companionKind:companion?companion.kind:"",companionWidth:companion?companion.width:0,companionPadding:sidePad,companionSpacing:sideSpacing,companionItems:companion?companion.items:[],charging:charging,media:media,timer:timer,terminal:terminal}
}
// Map a pointer x (relative to the primary pill's left edge) to the split
// panel it belongs to: "main", "media", "timer", "terminal", or "".
// The primary capsule always opens the main expanded pill; the companion
// capsule routes each of its visual items to the feature it represents.
function pillIdleHoverTarget(layout, x){
if(!layout||typeof layout!=="object")return"";
var px=Number(x);
if(!isFinite(px))return"";
var width=Number(layout.primaryWidth)||0;
if(layout.split!==true)return px>=0&&px<=width?"main":"";
var gap=Number(layout.gap)||0;
var slop=Math.min(2,gap/2);
if(px>=0&&px<=width+slop)return"main";
var companionStart=width+gap;
var companionWidth=Number(layout.companionWidth)||0;
if(px<companionStart-slop||px>companionStart+companionWidth+slop)return"";
var items=Array.isArray(layout.companionItems)?layout.companionItems:[];
if(items.length===0)return"";
function targetOf(type){
if(type==="visualizer")return"media";
if(type==="timerGlyph"||type==="timerText")return"timer";
if(type==="terminalGlyph")return"terminal";
return""
}
var padding=Number(layout.companionPadding);
if(!isFinite(padding))padding=12;
var spacing=Number(layout.companionSpacing);
if(!isFinite(spacing))spacing=8;
var ranges=[];
var cursor=companionStart+padding;
for(var i=0;i<items.length;i++){
var item=items[i]||({});
var itemWidth=Math.max(0,Number(item.width)||0);
ranges.push({start:cursor,end:cursor+itemWidth,target:targetOf(String(item.type||""))});
cursor+=itemWidth+spacing;
}
var rel=Math.max(companionStart,Math.min(companionStart+companionWidth,px));
for(var j=0;j<ranges.length;j++){
if(rel>=ranges[j].start&&rel<=ranges[j].end)return ranges[j].target;
}
if(rel<ranges[0].start)return ranges[0].target;
if(rel>ranges[ranges.length-1].end)return ranges[ranges.length-1].target;
for(var k=0;k<ranges.length-1;k++){
if(rel>ranges[k].end&&rel<ranges[k+1].start){
var mid=(ranges[k].end+ranges[k+1].start)/2;
return rel<=mid?ranges[k].target:ranges[k+1].target;
}
}
return""
}
// Decide whether the idle pill should auto-hide based on actual window geometry.
// Small floating/pinned windows away from the top pill (e.g. a bottom dictation
// status pill) do not hide the island; fullscreen, wide/tiled windows, and
// windows overlapping the pill's top-center clearance zone do.
function pillObstructed(options){
var o=options||({});
var monitor=o.monitor||null;
var windows=Array.isArray(o.windows)?o.windows:[];
if(windows.length===0)return false;
var monX=monitor&&isFinite(Number(monitor.x))?Number(monitor.x):0;
var monY=monitor&&isFinite(Number(monitor.y))?Number(monitor.y):0;
var monW=monitor&&isFinite(Number(monitor.width))?Number(monitor.width):0;
var monH=monitor&&isFinite(Number(monitor.height))?Number(monitor.height):0;
var pillTop=isFinite(Number(o.pillTop))?Number(o.pillTop):4;
var pillHeight=isFinite(Number(o.pillHeight))?Number(o.pillHeight):32;
var pillWidth=isFinite(Number(o.pillWidth))&&Number(o.pillWidth)>0?Number(o.pillWidth):180;
var margin=isFinite(Number(o.margin))&&Number(o.margin)>=0?Number(o.margin):16;
var widthRatio=isFinite(Number(o.widthRatio))&&Number(o.widthRatio)>0?Number(o.widthRatio):0.75;
var pillLeft=monW>0?monX+(monW-pillWidth)/2-margin:0;
var pillRight=monW>0?monX+(monW+pillWidth)/2+margin:0;
var pillBottom=monY+pillTop+pillHeight+margin;
for(var i=0;i<windows.length;i++){
var w=windows[i];
if(!w)continue;
if(w.mapped===false||w.hidden===true||w.visible===false)continue;
var fs=Number(w.fullscreen)||0;
var fsc=Number(w.fullscreenClient)||0;
if(fs>0||fsc>0)return true;
var at=Array.isArray(w.at)&&w.at.length>=2?w.at:null;
var size=Array.isArray(w.size)&&w.size.length>=2?w.size:null;
if(!at||!size){
if(monW<=0)return true;
if(w.floating===true)continue;
return true;
}
var wx=Number(at[0]),wy=Number(at[1]),ww=Number(size[0]),wh=Number(size[1]);
if(!isFinite(wx)||!isFinite(wy)||!isFinite(ww)||!isFinite(wh)||ww<=0||wh<=0)continue;
if(monW>0&&ww>=monW*widthRatio)return true;
if(monW>0&&monH>0){
var overlapsX=wx<pillRight&&wx+ww>pillLeft;
var overlapsY=wy<pillBottom&&wy+wh>monY;
if(overlapsX&&overlapsY)return true;
}else{
return true;
}
}
return false;
}
function hyprlandPillObstructed(root,env){
try{
var Hyprland=env?env.Hyprland:null;
if(!Hyprland)return false;
var monitor=Hyprland.focusedMonitor||null;
if(!monitor&&env.Quickshell&&env.Quickshell.screens&&env.Quickshell.screens.length>0&&Hyprland.monitorFor)monitor=Hyprland.monitorFor(env.Quickshell.screens[0]);
var ws=monitor&&monitor.activeWorkspace?monitor.activeWorkspace:Hyprland.focusedWorkspace;
if(!ws)return false;
var monIpc=monitor&&monitor.lastIpcObject?monitor.lastIpcObject:null;
var scale=monitor&&Number(monitor.scale)>0?Number(monitor.scale):1;
var rawW=monIpc&&Number(monIpc.width)>0?Number(monIpc.width):(monitor&&Number(monitor.width)>0?Number(monitor.width):0);
var rawH=monIpc&&Number(monIpc.height)>0?Number(monIpc.height):(monitor&&Number(monitor.height)>0?Number(monitor.height):0);
var transform=monIpc&&isFinite(Number(monIpc.transform))?Number(monIpc.transform):0;
var odd=transform%2===1;
var monW=(odd?rawH:rawW)/scale;
var monH=(odd?rawW:rawH)/scale;
var monX=monIpc&&isFinite(Number(monIpc.x))?Number(monIpc.x):(monitor&&isFinite(Number(monitor.x))?Number(monitor.x):0);
var monY=monIpc&&isFinite(Number(monIpc.y))?Number(monIpc.y):(monitor&&isFinite(Number(monitor.y))?Number(monitor.y):0);
var monId=monIpc&&monIpc.id!==undefined?Number(monIpc.id):(monitor&&monitor.id!==undefined?Number(monitor.id):-1);
var wsName=String(ws.name||"");
var wsId=ws.id!==undefined?Number(ws.id):NaN;
var special=monIpc&&monIpc.specialWorkspace?monIpc.specialWorkspace:null;
var specialName=special&&special.name?String(special.name):"";
var list=Hyprland.toplevels&&Hyprland.toplevels.values?Hyprland.toplevels.values:(ws.toplevels&&ws.toplevels.values?ws.toplevels.values:[]);
var windows=[];
for(var i=0;i<list.length;i++){
var t=list[i];
if(!t)continue;
var ipc=t.lastIpcObject||null;
var tws=t.workspace||(ipc&&ipc.workspace?ipc.workspace:null);
var tWsName=tws&&tws.name!==undefined?String(tws.name):"";
var tWsId=tws&&tws.id!==undefined?Number(tws.id):NaN;
var onActive=wsName!==""&&tWsName===wsName||isFinite(wsId)&&isFinite(tWsId)&&tWsId===wsId;
var onSpecial=specialName!==""&&tWsName===specialName;
var pinnedSameMon=ipc&&ipc.pinned===true&&(monId<0||Number(ipc.monitor)===monId);
if(!onActive&&!onSpecial&&!pinnedSameMon)continue;
windows.push(ipc||{mapped:true,hidden:false,visible:true});
}
return pillObstructed({
monitor:{x:monX,y:monY,width:monW,height:monH},
windows:windows,
pillTop:root.topGap,
pillHeight:root.compactH,
pillWidth:root.idleLayout?root.idleLayout.width:root.compactW,
margin:16,
widthRatio:0.75
});
}catch(e){return false}
}
// Height of the expanded Now Playing card: artwork/transport row, seek block,
// page padding and the shared bottom tab bar. Without media the centered
// clock uses the shorter card.
function pillNowHeight(options){
var o=options||({});
return o.hasMedia===true?214:170;
}
// Footer chip row on the Audio card: a flowing row of 26px glass chips with
// 6px gaps, wrapping after 12 chips per row. Always keeps one chip row for the
// trailing three-dot button.
function pillFooterHeight(options){
var o=typeof options==="number"?{chips:options}:options||({});
var chips=Math.max(0,Number(o.chips!==undefined?o.chips:o.count)||0);
var perRow=Math.max(1,Number(o.perRow)||12);
var rows=Math.max(1,Math.ceil(chips/perRow));
return rows*26+(rows-1)*6;
}
// Height of the expanded Audio controls card from its sliders card, footer
// chip rows, optional three-dot accordion and the shared bottom tab bar.
function pillControlsHeight(options){
var o=options||({});
var sliders=1+(o.hasSource===true?1:0)+(o.brightness===true?1:0);
var slidersHeight=20+sliders*28+Math.max(0,sliders-1)*4;
var footerHeight=Number(o.footerHeight);
if(!(footerHeight>0)){
var chips=(Number(o.footerCount)||0)+(Number(o.widgetCount)||0)+Math.max(0,Number(o.trayCount)||0);
footerHeight=pillFooterHeight({chips:chips});
}
var total=14+slidersHeight+8+footerHeight+70;
if(o.moreOpen===true)total+=8+146;
return Math.ceil(total);
}
// Height of the System card: top icon row, stats card, opacity/glass card,
// optional three-dot accordion and the shared bottom tab bar.
function pillSystemHeight(options){
var o=options||({});
var total=14+36+8+100+8+72+70;
if(o.moreOpen===true)total+=8+144;
return total;
}
