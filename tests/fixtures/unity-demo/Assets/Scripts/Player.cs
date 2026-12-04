using UnityEngine;
public class Player : MonoBehaviour {
    void FixedUpdate() {
        float h = Input.GetAxis("Horizontal");
        transform.position += Vector3.right * h * 5f * Time.fixedDeltaTime;
    }
    void Update() {
        if (Input.GetKeyDown(KeyCode.Space)) Jump();
    }
    void Jump() {}
}
