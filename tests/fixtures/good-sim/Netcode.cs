// deterministic lockstep simulation
public class Netcode {
    System.Random rng;
    void Tick() {
        var roll = rng.Next(0, 100);               // seeded
        foreach (var e in sortedEntities) { Apply(e); }  // stable order
    }
}
