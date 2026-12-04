using System.IO;
public class SaveSystem {
    const int SAVE_VERSION = 3;
    public void Save(string path, SaveData data) {
        data.version = SAVE_VERSION;
        data.checksum = ComputeChecksum(data);
        var tmp = path + ".tmp";
        File.WriteAllText(tmp, Serialize(data));
        if (File.Exists(path)) File.Copy(path, path + ".old", true);
        File.Move(tmp, path);
    }
    public SaveData Load(string path) {
        try {
            var data = Deserialize<SavedData>(File.ReadAllText(path));
            if (data.version != SAVE_VERSION) data = Migrate(data, data.version, SAVE_VERSION);
            if (!VerifyChecksum(data)) return LoadBackup(path);
            return Validate(data);
        } catch { return LoadBackup(path); }
    }
    SaveData Migrate(SaveData d, int from, int to) => d;
    string ComputeChecksum(object d) => "...";
    bool VerifyChecksum(SaveData d) => true;
    SaveData LoadBackup(string path) => null;
    SaveData Validate(SaveData d) => d;
}
