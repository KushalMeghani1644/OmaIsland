function isRecord(value){return!!value&&typeof value==="object"&&!Array.isArray(value)}function copy(value){var out={};if(!isRecord(value))return out;for(var key in value){if(key==="id")continue;
out[key]=value[key]}return out}function equal(a,b){return JSON.stringify(a)===JSON.stringify(b)}function lyricsEnabled(value){return isRecord(value)&&value.lyrics===true}function terminalClipboardWritesEnabled(value){
return isRecord(value)&&value.terminalClipboardWrites===true}function fill(entry,saved){var cache=copy(saved);var settings=copy(entry);var missing=null;if(!isRecord(entry))return{settings,
cache,missing};for(var key in settings){if(!equal(cache[key],settings[key]))cache[key]=settings[key]}for(var cached in cache){if(Object.prototype.hasOwnProperty.call(settings,cached))continue;
settings[cached]=cache[cached];if(!missing)missing={};missing[cached]=cache[cached]}return{settings,cache,missing}}if(typeof module!=="undefined"){module.exports={isRecord,copy,equal,
fill,lyricsEnabled,terminalClipboardWritesEnabled}}
