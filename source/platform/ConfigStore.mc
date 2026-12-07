import Toybox.Application;
import Toybox.Lang;

//! Remembers the last-used match rules on the watch (Application.Storage).
module ConfigStore {
    const KEY = "matchConfig";

    function load() as MatchConfig {
        return MatchConfig.fromDictionary(Application.Storage.getValue(KEY));
    }

    function save(config as MatchConfig) as Void {
        Application.Storage.setValue(KEY,
            config.toDictionary() as Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
    }

    function clear() as Void {
        Application.Storage.deleteValue(KEY);
    }
}
