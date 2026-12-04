using System.IO;
public class SaveSystem {
    public void Save(string path, object data) {
        File.WriteAllText(path, Newtonsoft.Json.JsonConvert.SerializeObject(data));
    }
    public object Load(string path) {
        var json = File.ReadAllText(path);
        return Newtonsoft.Json.JsonConvert.DeserializeObject(json);
    }
}
