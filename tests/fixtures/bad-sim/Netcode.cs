// deterministic lockstep simulation
public class Netcode {
    void Tick() {
        var roll = Random.Range(0, 100);          // unseeded
        var t = System.DateTime.Now;               // wall clock in sim
        foreach (var kv in entityDict) { Apply(kv.Value); }
    }
}
